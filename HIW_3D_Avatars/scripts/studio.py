"""Open the editable library in a standard workspace, or render a clean GLB in isolation.
Run only in a separate Blender process with --background --factory-startup.
"""
import argparse
import os
import sys
from pathlib import Path
import bpy
from mathutils import Matrix,Vector

ROOT=Path(os.environ.get("HIW_AVATAR_OUTPUT",str(Path(__file__).resolve().parents[1])))
HEIGHT={"Adam":1.78,"Eve":1.65}


def save_workspace(name):
    path=ROOT/"source"/("HIW_"+name+".blend")
    original=bpy.context.scene
    with bpy.data.libraries.load(str(path),link=False) as (src,dst):
        dst.scenes=["HIW "+name]
    scene=dst.scenes[0]
    bpy.context.window.scene=scene
    bpy.data.scenes.remove(original)
    # Startup objects alone have no scene users after removing the disposable factory scene.
    bpy.data.orphans_purge(do_recursive=True)
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            s=area.spaces.active
            s.overlay.show_overlays=False
            s.region_3d.view_rotation=Vector((.16,-1,.03)).to_track_quat("Z","Y")
            s.region_3d.view_perspective="ORTHO"
            s.region_3d.view_location=(0,0,HEIGHT[name]*.5)
            s.region_3d.view_distance=2.65
            s.shading.type="MATERIAL"
            s.shading.studio_light="city.exr"
            s.shading.studiolight_intensity=1.0
    bpy.ops.object.select_all(action="DESELECT")
    hero=scene.objects[name+" Body"]
    hero.select_set(True)
    bpy.context.view_layer.objects.active=hero
    bpy.context.preferences.filepaths.save_version=0
    staged=path.with_name(path.stem+".workspace.blend")
    bpy.ops.wm.save_as_mainfile(filepath=str(staged),compress=True)
    staged.replace(path)


def preview(name,angles):
    scene=bpy.data.scenes.new(name+" Preview")
    bpy.context.window.scene=scene
    bpy.ops.import_scene.gltf(filepath=str(ROOT/"mobile"/("HIW_"+name+".glb")))
    rig=next(o for o in scene.objects if o.type=="ARMATURE")
    rig.animation_data.action=None
    for track in rig.animation_data.nla_tracks: track.mute=True
    for bone in rig.pose.bones: bone.matrix_basis=Matrix.Identity(4)
    scene.frame_set(1)
    world=bpy.data.worlds.new("Studio ambient")
    scene.world=world
    world.use_nodes=True
    bg=next(n for n in world.node_tree.nodes if n.type=="BACKGROUND")
    bg.inputs["Color"].default_value=(.76,.83,.90,1)
    bg.inputs["Strength"].default_value=.24
    scene.render.engine="CYCLES"
    scene.cycles.device="CPU"
    scene.cycles.samples=24
    scene.cycles.use_denoising=True
    scene.render.threads_mode="FIXED"
    scene.render.threads=8
    scene.render.resolution_x=600
    scene.render.resolution_y=740
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.film_transparent=False
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.003))
    floor=bpy.context.object
    mat=bpy.data.materials.new("Cool gray cyclorama")
    mat.use_nodes=True
    floor_shader=next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    floor_shader.inputs["Base Color"].default_value=(.21,.26,.27,1)
    floor_shader.inputs["Roughness"].default_value=.90
    floor.data.materials.append(mat)
    camdata=bpy.data.cameras.new("Portrait lens")
    camdata.type="ORTHO"
    camdata.ortho_scale=HEIGHT[name]*1.14
    camera=bpy.data.objects.new("Studio camera",camdata)
    scene.collection.objects.link(camera)
    scene.camera=camera
    aim=Vector((0,0,HEIGHT[name]*.495))
    for label,loc,energy,size,color in (
        ("Large softbox",(-1.7,-2.6,3.6),180,1.7,(1,.94,.88)),
        ("Front fill",(2.1,-2,2.0),62,2.0,(.83,.91,1)),
        ("Rim",(1.0,1.8,3.0),110,1.4,(.88,1,.99)),
        ("Back fill",(-2.0,1.8,2.0),70,2.2,(1,.93,.86))):
        lamp=bpy.data.lights.new(label,"AREA")
        lamp.energy=energy
        lamp.shape="DISK"
        lamp.size=size
        lamp.color=color
        obj=bpy.data.objects.new(label,lamp)
        scene.collection.objects.link(obj)
        obj.location=loc
        obj.rotation_euler=(aim-obj.location).to_track_quat("-Z","Y").to_euler()
    for label in [angle for angle in angles if angle!="faces"]:
        direction={"front":(0,-1,.09),"side":(1,0,.09),"back":(0,1,.09)}[label]
        camera.location=aim+Vector(direction).normalized()*7
        camera.rotation_euler=(aim-camera.location).to_track_quat("-Z","Y").to_euler()
        scene.render.filepath=str(ROOT/"previews"/(name.lower()+"_"+label+".png"))
        bpy.ops.render.render(write_still=True)
    if "faces" in angles:
        floor.visible_camera=False
        camera_bg=world.node_tree.nodes.new("ShaderNodeBackground")
        camera_bg.inputs["Color"].default_value=(.070,.090,.102,1)
        camera_ray=world.node_tree.nodes.new("ShaderNodeLightPath")
        mix=world.node_tree.nodes.new("ShaderNodeMixShader")
        output=next(n for n in world.node_tree.nodes if n.type=="OUTPUT_WORLD")
        world.node_tree.links.new(camera_ray.outputs["Is Camera Ray"],mix.inputs[0])
        world.node_tree.links.new(bg.outputs[0],mix.inputs[1])
        world.node_tree.links.new(camera_bg.outputs[0],mix.inputs[2])
        world.node_tree.links.new(mix.outputs[0],output.inputs["Surface"])
        portrait_eyes=bpy.data.objects.get(name+" Eyes")
        from mathutils import Vector as V
        eyes=sum((portrait_eyes.matrix_world@v.co for v in portrait_eyes.data.vertices),V((0,0,0)))/len(portrait_eyes.data.vertices)
        subject=V((0,eyes.y+.025,eyes.z-.022))
        camdata.type="PERSP"
        camdata.lens=86
        camera.location=subject+V((.096,-1,.045)).normalized()*(.95*HEIGHT[name]/1.78)
        camera.rotation_euler=(subject-camera.location).to_track_quat("-Z","Y").to_euler()
        scene.render.resolution_x=380
        scene.render.resolution_y=440
        scene.cycles.samples=32
        # A corneal highlight and a soft shadow below the brow keep the eyes readable at avatar size.
        eye_light=bpy.data.lights.new("Portrait eye light","AREA")
        eye_light.energy=4
        eye_light.shape="DISK"
        eye_light.size=.23
        eye_obj=bpy.data.objects.new("Portrait eye light",eye_light)
        scene.collection.objects.link(eye_obj)
        eye_obj.location=subject+V((-.26,-.60,.27))
        eye_obj.rotation_euler=(subject-eye_obj.location).to_track_quat("-Z","Y").to_euler()
        for label in ("Neutral","Smile","Serious","Frustrated"):
            for obj in scene.objects:
                if obj.type=="MESH" and obj.data.shape_keys:
                    for key in list(obj.data.shape_keys.key_blocks)[1:]:
                        key.value=float(key.name==label)
            scene.frame_set(1)
            scene.render.filepath=str(ROOT/"previews"/(name.lower()+"_face_"+label.lower()+".png"))
            bpy.ops.render.render(write_still=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("mode",choices=["source","previews"])
    parser.add_argument("name",choices=list(HEIGHT))
    parser.add_argument("angles",nargs="*",default=[])
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    if not bpy.app.background: raise RuntimeError("Use a separate background Blender process.")
    if args.mode=="source":
        save_workspace(args.name)
    else:
        preview(args.name,args.angles or ["front","side","back"])

