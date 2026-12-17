"""Package a scene authored via Blender MCP in an isolated standard Blender workspace."""
from pathlib import Path
import runpy
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
name = sys.argv[sys.argv.index("--")+1]
lobby = "lobby" in sys.argv[sys.argv.index("--")+2:]
scene_name = "HIW "+name+(" Lobby" if lobby else " V2")
source = ROOT.parent/"build/avatar-v2-baseline"/("authored_"+name+".blend")
if lobby: source=ROOT.parent/"build/hiw-lobby-backup"/(name+"-authored.blend")
if lobby and 'linked' in sys.argv:
    source=source.with_name(name+'-linked.blend')
    scene_name='HIW '+name+' Motion'
startup = bpy.context.scene
with bpy.data.libraries.load(str(source),link=False) as (src,dst): dst.scenes=[scene_name]
scene = dst.scenes[0]
bpy.context.window.scene = scene
bpy.data.scenes.remove(startup)
bpy.data.orphans_purge(do_recursive=True)
actors = [o for o in scene.objects if o.get("HIW runtime")]
if 'original-hair' in sys.argv:
    with bpy.data.libraries.load(str(source.with_name('Eve-authored.blend')),link=False) as (src,dst):
        dst.scenes=['HIW Eve Lobby']
    original=dst.scenes[0]
    for part in ('Hair','Hair cards'):
        current=next(o for o in actors if o['HIW part']==part)
        previous=next(o for o in original.objects if o.get('HIW part')==part)
        current.data=previous.data.copy()
        assert [g.name for g in current.vertex_groups]==[g.name for g in previous.vertex_groups]
        print('Original',part,len(current.data.vertices),flush=True)
    bpy.data.scenes.remove(original)
    bpy.data.orphans_purge(do_recursive=True)
rig = next(o for o in actors if o.type=="ARMATURE")
for o in actors:
    o.name = name+" "+o["HIW part"]
    o.data.name = o.name
master = next(o for o in scene.objects if "MPFB Base" in o.name)
master.name = name+" MPFB Base"
assert len(actors)==(10 if lobby else 11) and len(rig.data.bones)==54
faces=runpy.run_path(str(ROOT/"scripts/v2_face.py"))
states=faces["PERFORMANCES"]
if lobby:
    faces["install"](scene,name,faces["GESTURES"])
    states+=faces["GESTURES"]
else:
    runpy.run_path(str(ROOT/"scripts/v2_motion.py"))["fit_hands"](scene,name)
bpy.ops.object.select_all(action="DESELECT")
for o in actors: o.select_set(True)
bpy.context.view_layer.objects.active = rig
for track in rig.animation_data.nla_tracks: track.mute = True
for p in rig.pose.bones: p.matrix_basis = Matrix.Identity(4)
for o in actors:
    if o.type!="MESH" or not o.data.shape_keys: continue
    keys = o.data.shape_keys
    if keys.animation_data:
        for track in keys.animation_data.nla_tracks: track.mute = True
    for k in list(keys.key_blocks)[1:]: k.value=0.
scene.frame_set(1)
v2 = ROOT/("lobby" if lobby else "v2")
for folder in ("source","mobile","previews"):
    (v2/folder).mkdir(parents=True,exist_ok=True)
path = v2/"mobile"/("HIW_"+name+"_V2.glb")
# Facial NLA is represented by separate sparse weight channels after the body export.
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,use_active_scene=True,
    export_cameras=False,export_lights=False,export_animations=True,export_animation_mode="NLA_TRACKS",
    export_force_sampling=True,export_frame_range=False,export_skins=True,export_all_influences=False,
    export_frame_step=2 if lobby and 'linked' not in sys.argv else 1,
    export_morph=True,export_morph_normal=False,export_try_sparse_sk=True,export_try_omit_sparse_sk=True,
    export_morph_animation=False,export_apply=False,export_image_format="AUTO",export_extras=False,
    export_rest_position_armature=True,export_yup=True)
faces["append_exports"](path,name,states)
rig.animation_data.nla_tracks["Idle_Look_Around" if lobby else "Idle_Settle"].mute=False
for o in actors:
    if o.type=="MESH" and o.data.shape_keys and o.data.shape_keys.animation_data:
        tr=o.data.shape_keys.animation_data.nla_tracks.get("Face_Attentive")
        if tr: tr.mute=False
scene.frame_end=205 if lobby else 433
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
for area in bpy.context.screen.areas:
    if area.type=="VIEW_3D":
        s=area.spaces.active
        s.overlay.show_overlays=False
        s.region_3d.view_rotation=Vector((.09,-1,.02)).to_track_quat("Z","Y")
        s.region_3d.view_perspective="ORTHO"
        s.region_3d.view_location=(0,0,.91 if name=="Adam" else .84)
        s.region_3d.view_distance=2.62
        s.shading.type="MATERIAL"
        s.shading.studio_light="city.exr"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(v2/"source"/("HIW_"+name+"_V2.blend")),compress=True)
print("V2 export complete", name, path.stat().st_size, flush=True)
