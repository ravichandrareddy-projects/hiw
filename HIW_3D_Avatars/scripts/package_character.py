"""Split the sports kit, package the editable file and export selected runtime objects."""
import bpy
from pathlib import Path


def detach_piece(obj,remove_ids):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    for v in obj.data.vertices: v.select=False
    for e in obj.data.edges: e.select=False
    for p in obj.data.polygons: p.select=False
    for i in remove_ids: obj.data.vertices[i].select=True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="VERT")
    bpy.ops.mesh.delete(type="VERT")
    bpy.ops.object.mode_set(mode="OBJECT")


def finish_materials(name):
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    if not scene.objects.get(name+" Training Tee"):
        kit=scene.objects[name+" Kit"]
        shirt,pants=components(kit.data)
        trouser=kit.copy()
        trouser.data=kit.data.copy()
        scene.collection.objects.link(trouser)
        trouser.name=name+" Joggers"
        detach_piece(trouser,shirt)
        detach_piece(kit,pants)
        kit.name=name+" Training Tee"
    skin=bpy.data.materials[name+" Skin"]
    bs=next(n for n in skin.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    bs.inputs["Roughness"].default_value=.57
    bs.inputs["Specular IOR Level"].default_value=.32
    for part in ("Hair","Brows","Lashes"):
        material=bpy.data.objects[name+" "+part].active_material
        bs=next(n for n in material.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
        bs.inputs["Roughness"].default_value=.70
        bs.inputs["Specular IOR Level"].default_value=.24
    for o in scene.objects:
        if o.type=="MESH" and o.get("HIW runtime") and o.data.shape_keys:
            for key in list(o.data.shape_keys.key_blocks)[1:]: key.value=0
    scene.frame_set(1)


def export_character(name):
    import runpy
    playback=runpy.run_path(str(SCRIPTS/"facial_playback.py"))
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    rig=bpy.data.objects[name+" Skeleton"]
    rest(rig)
    bpy.ops.object.select_all(action="DESELECT")
    for o in scene.objects:
        if o.get("HIW runtime"):
            o.select_set(True)
            if o.type=="MESH":
                o.data.name=o.name
    bpy.context.view_layer.objects.active=rig
    scene.render.fps=24
    scene.frame_start=1
    scene.frame_end=117
    frame_view(HEIGHT[name]*.50,2.6,(.10,-1,.02),True)
    path=ROOT/"mobile"/("HIW_"+name+".glb")
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,use_active_scene=True,
        export_cameras=False,export_lights=False,export_animations=True,export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,export_frame_range=False,export_skins=True,export_all_influences=False,
        export_morph=True,export_morph_normal=False,export_try_sparse_sk=True,export_try_omit_sparse_sk=True,
        export_morph_animation=False,export_apply=False,export_image_format="AUTO",export_extras=False,
        export_rest_position_armature=True,export_yup=True)
    playback["add_glb_face_clips"](path,name)
    playback["install_face_tracks"]([o for o in scene.objects if o.get("HIW runtime")],name)
    scene.frame_end=playback["LAST"]+1
    scene.frame_set(1)
    bpy.data.libraries.write(str(ROOT/"source"/("HIW_"+name+".blend")),{scene},fake_user=True,compress=True)
    print("Saved",path,path.stat().st_size)

