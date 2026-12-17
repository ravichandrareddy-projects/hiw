"""Render the bundled V2 exports together for a short, silent expression and gaze review."""
from pathlib import Path
import bpy
import runpy

ROOT=Path(__file__).resolve().parents[1]
FACE=runpy.run_path(str(ROOT/"scripts/face_review.py"))
POINTS=runpy.run_path(str(ROOT/"scripts/validate.py"))["points"]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
for name,x in (("Adam",-.108),("Eve",.108)):
    old=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/"v2/mobile"/("HIW_"+name+"_V2.glb")))
    group=set(scene.objects)-old
    for obj in group:
        if obj.type=="ARMATURE":
            ad=obj.animation_data
            ad.action=None
            for tr in ad.nla_tracks: tr.mute=tr.name!="Idle_Observe"
        elif obj.type=="MESH" and obj.data.shape_keys and obj.data.shape_keys.animation_data:
            ad=obj.data.shape_keys.animation_data
            ad.action=None
            for tr in ad.nla_tracks: tr.mute=tr.name!="Face_Smile"
    scene.frame_set(1)
    eyes=next(o for o in group if o.type=="MESH" and o.name.startswith(name+" Eyes"))
    height=POINTS(eyes).mean(0)[2]
    for o in group:
        if not o.parent: o.location.x+=x; o.location.z+=1.6-height
FACE["portrait_studio"](scene)
scene.render.resolution_x,scene.render.resolution_y=600,362
scene.cycles.samples=5
scene.render.threads=3
folder=ROOT.parent/"build/avatar-v2-baseline/portrait-frames"
folder.mkdir(exist_ok=True)
for i,frame in enumerate(range(1,146,2)):
    scene.frame_set(frame)
    scene.render.filepath=str(folder/("frame_%03d.png"%i))
    bpy.ops.render.render(write_still=True)
print("Rendered",i+1,"paired facial frames",flush=True)
