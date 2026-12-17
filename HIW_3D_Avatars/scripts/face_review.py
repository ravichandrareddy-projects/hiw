"""Inspect facial playback after GLB import and render the two faces on CPU."""
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def choose_clip(scene, clip):
    for obj in scene.objects:
        if obj.type != "MESH" or not obj.data.shape_keys:
            continue
        ad = obj.data.shape_keys.animation_data
        if ad:
            ad.action = None
            for track in ad.nla_tracks:
                track.mute = track.name != clip


def mesh_for(scene, name, part):
    return next(o for o in scene.objects if o.type == "MESH" and o.name.startswith(name+" "+part))


def surface(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.data
    points = np.empty((len(mesh.vertices), 3), dtype=np.float32)
    mesh.vertices.foreach_get("co", points.ravel())
    matrix = np.array(evaluated.matrix_world)
    points = points@matrix[:3,:3].T + matrix[:3,3]
    tree = BVHTree.FromPolygons(points.tolist(), [poly.vertices[:] for poly in mesh.polygons])
    return points, tree


def visible_samples(points, target, skin, width, height):
    hits = 0
    for x in np.linspace(points[:,0].min(), points[:,0].max(), width):
        for z in np.linspace(points[:,2].min(), points[:,2].max(), height):
            origin = (float(x), float(points[:,1].min()-.4), float(z))
            depth = target.ray_cast(origin, (0,1,0))[3]
            if depth is not None:
                face = skin.ray_cast(origin, (0,1,0))[3]
                hits += face is None or depth < face-.00001
    return int(hits)


def visibility(scene, name):
    _, skin = surface(mesh_for(scene, name, "Body"))
    ep, eyes = surface(mesh_for(scene, name, "Eyes"))
    tp, teeth = surface(mesh_for(scene, name, "Teeth"))
    middle = (ep[:,0].min()+ep[:,0].max())*.5
    eye_hits = [visible_samples(ep[mask], eyes, skin, 69, 43)
                for mask in (ep[:,0] < middle, ep[:,0] > middle)]
    return {"eye_rays_reaching_surface": eye_hits,
            "rays_reaching_teeth": visible_samples(tp, teeth, skin, 81, 39)}


def check_export(scene, name, animation):
    body = mesh_for(scene, name, "Body")
    keys = body.data.shape_keys.key_blocks
    result = {}
    for clip in animation["FACE_CLIPS"]:
        choose_clip(scene, clip)
        curves = animation["envelopes"](name, clip)
        for f in range(121):
            scene.frame_set(1+f)
            for obj in scene.objects:
                if obj.type != "MESH" or not obj.name.startswith(name+" ") or not obj.data.shape_keys:
                    continue
                for label, curve in curves.items():
                    key = obj.data.shape_keys.key_blocks.get(label)
                    if key:
                        assert abs(key.value-animation["value_at"](curve,f)) < .0001, (obj.name, label, f)
        states = {}
        second = curves["Eyes_Closed"][-5][0]  # first fully closed sample of the second blink
        for frame in (1, second+1, second+8, 121):
            scene.frame_set(frame)
            state = visibility(scene, name)
            eyes = state["eye_rays_reaching_surface"]
            if keys["Eyes_Closed"].value > .999:
                assert eyes == [0, 0], (name, clip, frame, eyes)
            else:
                assert min(eyes) > 0, (name, clip, frame, eyes)
            assert state["rays_reaching_teeth"] == 0, (name, frame, state)
            states[str(frame)] = state
        result[clip] = {"sampled_frames": 121, "front_visibility": states}
    return result


def portrait_studio(scene):
    aim = Vector((0, -.035, 1.578))
    world = bpy.data.worlds.new("Portrait studio")
    scene.world = world
    world.use_nodes = True
    tree = world.node_tree
    bg = next(n for n in tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.76,.83,.90,1)
    bg.inputs[1].default_value = .28
    backdrop = tree.nodes.new("ShaderNodeBackground")
    backdrop.inputs[0].default_value = (.066,.085,.10,1)
    mix = tree.nodes.new("ShaderNodeMixShader")
    ray = tree.nodes.new("ShaderNodeLightPath")
    output = next(n for n in tree.nodes if n.type == "OUTPUT_WORLD")
    tree.links.new(ray.outputs["Is Camera Ray"], mix.inputs[0])
    tree.links.new(bg.outputs[0], mix.inputs[1])
    tree.links.new(backdrop.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], output.inputs["Surface"])
    cam = bpy.data.cameras.new("Portrait camera")
    cam.type = "ORTHO"
    cam.ortho_scale = .508
    camera = bpy.data.objects.new(cam.name, cam)
    scene.collection.objects.link(camera)
    camera.location = aim + Vector((0,-1,.025))
    camera.rotation_euler = (aim-camera.location).to_track_quat("-Z","Y").to_euler()
    scene.camera = camera
    for label, offset, watts, size, color in [
        ("Key",(-.65,-.88,.70),42,.86,(1,.94,.88)),
        ("Fill",(.70,-.8,.20),24,1.0,(.88,.94,1)),
        ("Hair light",(.15,.52,.60),26,.75,(.94,.97,1)),
        ("Eye light",(-.07,-.65,.19),3,.22,(1,.98,.95))]:
        data = bpy.data.lights.new(label,"AREA")
        data.energy, data.shape, data.size, data.color = watts, "DISK", size, color
        lamp = bpy.data.objects.new(label,data)
        scene.collection.objects.link(lamp)
        lamp.location = aim + Vector(offset)
        lamp.rotation_euler = (aim-lamp.location).to_track_quat("-Z","Y").to_euler()
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.cycles.seed = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 640, 400
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 6
    scene.render.use_persistent_data = True


def render_frames(scene, folder):
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    # A held pose uses the same pixels. Keep each actual blink sample at 24 fps.
    frames = {1, 25, 26, 27, 28, 29, 30, 31, 32, 33, 35, 36, 37, 38, 39, 40, 41,
              42, 43, 44, 45, 48, 51, 54, 57, 60, 64, 78, 79, 80, 81, 82, 83, 84,
              85, 86, 87, 90, 93, 96, 99, 102, 105, 108, 111}
    for frame in sorted(frames):
        scene.frame_set(frame)
        scene.render.filepath = str(folder/("face_%03d.png" % frame))
        bpy.ops.render.render(write_still=True)


def encode_preview(root):
    import subprocess
    folder = root/"previews"/".facial-frames"
    pictures = sorted(folder.glob("face_*.png"))
    frames = [int(p.stem.split("_")[-1]) for p in pictures]
    assert frames[0] == 1 and frames[-1] == 111 and 80 in frames
    lines = ["ffconcat version 1.0"]
    for picture, frame, following in zip(pictures, frames, frames[1:]+[121]):
        lines += ["file '"+picture.name+"'", "option framerate 24",
                  "duration %.9f" % ((following-frame)/24)]
    lines += ["file '"+pictures[-1].name+"'", "option framerate 24"]
    timeline = folder/"timeline.ffconcat"
    timeline.write_text("\n".join(lines)+"\n", encoding="ascii")
    destination = root/"previews"/"smile_blink.mp4"
    staged = destination.with_suffix(".tmp.mp4")
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0",
                    "-i", str(timeline), "-an", "-r", "24", "-frames:v", "120", "-c:v", "libx264",
                    "-pix_fmt", "yuv420p", "-crf", "17", "-movflags", "+faststart", str(staged)], check=True)
    staged.replace(destination)


def load_export_pair(root):
    from mathutils import Matrix
    scene = bpy.data.scenes.new("HIW facial playback")
    bpy.context.window.scene = scene
    scene.render.fps, scene.frame_end = 24, 121
    for name, offset in (("Adam",-.115), ("Eve",.115)):
        before = set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(root/"mobile"/("HIW_"+name+".glb")))
        group = set(scene.objects)-before
        rig = next(o for o in group if o.type=="ARMATURE")
        rig.animation_data.action = None
        for track in rig.animation_data.nla_tracks:
            track.mute = True
        for bone in rig.pose.bones:
            bone.matrix_basis = Matrix.Identity(4)
        scene.frame_set(1)
        eyes = mesh_for(scene, name, "Eyes")
        eye_height = sum((eyes.matrix_world@v.co).z for v in eyes.data.vertices)/len(eyes.data.vertices)
        for obj in group:
            if not obj.parent:
                obj.location.x += offset
                obj.location.z += 1.6-eye_height
    choose_clip(scene, "Smile_Blink")
    scene.frame_set(1)
    return scene


def save_review_workspace(root):
    # Link the editable figures so the close-up file is small and follows future edits.
    scene = bpy.data.scenes.new("HIW facial playback")
    startup = bpy.context.scene
    bpy.context.window.scene = scene
    bpy.data.scenes.remove(startup)
    scene.render.fps, scene.frame_end = 24, 121
    for name, offset in (("Adam",-.115), ("Eve",.115)):
        path = root/"source"/("HIW_"+name+".blend")
        with bpy.data.libraries.load(str(path), link=True) as (src, dst):
            dst.scenes = ["HIW "+name]
        source = dst.scenes[0]
        group = bpy.data.collections.new(name+" portrait")
        for obj in source.objects:
            if obj.get("HIW runtime"):
                group.objects.link(obj)
        inst = bpy.data.objects.new(name, None)
        scene.collection.objects.link(inst)
        inst.instance_type, inst.instance_collection = "COLLECTION", group
        inst.location.x = offset
    scene.frame_set(1)
    dg = bpy.context.evaluated_depsgraph_get()
    heights = {}
    for item in dg.object_instances:
        if item.object.name in ("Adam Eyes", "Eve Eyes"):
            verts = item.object.data.vertices
            heights[item.object.name.split()[0]] = sum((item.matrix_world@v.co).z for v in verts)/len(verts)
    assert len(heights) == 2
    for name, height in heights.items():
        scene.objects[name].location.z += 1.6-height
    portrait_studio(scene)
    for frame, label in [(1,"Neutral"), (27,"Adam blink"), (39,"Eve blink"),
                         (65,"Closed-lip smile"), (80,"Full closure"), (87,"Eyes open")]:
        scene.timeline_markers.new(label, frame=frame)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.overlay.show_overlays = False
            space.shading.type = "MATERIAL"
            space.shading.studio_light = "city.exr"
            space.region_3d.view_perspective = "CAMERA"
            space.region_3d.view_camera_zoom = 14
    scene.frame_set(65)
    bpy.context.preferences.filepaths.save_version = 0
    dest = root/"previews"/"HIW_Facial_Playback.blend"
    for lib in bpy.data.libraries:
        if lib.name in ("HIW_Adam.blend", "HIW_Eve.blend"):
            lib.filepath = "//../source/"+lib.name
    bpy.ops.wm.save_as_mainfile(filepath=str(dest), relative_remap=False, compress=True)


if __name__ == "__main__":
    import sys
    import runpy
    import json
    root = Path(__file__).resolve().parents[1]
    mode = sys.argv[sys.argv.index("--")+1]
    assert bpy.app.background
    if mode == "workspace":
        save_review_workspace(root)
    elif mode == "render":
        anim = runpy.run_path(str(root/"scripts"/"facial_playback.py"))
        scene = load_export_pair(root)
        folder = root/"previews"/".facial-frames"
        folder.mkdir(exist_ok=True)
        checks = {name: check_export(scene, name, anim) for name in ("Adam","Eve")}
        (folder/"checks.json").write_text(json.dumps(checks, indent=2),encoding="utf-8")
        portrait_studio(scene)
        render_frames(scene, folder)
        encode_preview(root)
    elif mode == "encode":
        encode_preview(root)
    else:
        raise ValueError(mode)
