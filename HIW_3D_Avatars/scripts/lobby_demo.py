"""Paired turntable from the exported GLBs, with the same damped response used in Flutter."""
from pathlib import Path
from math import sin, cos, pi, exp
import bpy
import runpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
review=runpy.run_path(str(ROOT/"scripts/face_review.py"))
points=runpy.run_path(str(ROOT/"scripts/validate.py"))["points"]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
pivots=[]
hair=[]
for name,x in (("Adam",-.155),("Eve",.155)):
    previous=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/"lobby/mobile"/("HIW_"+name+"_V2.glb")))
    objects=set(scene.objects)-previous
    for o in objects:
        if o.type=="ARMATURE":
            ad=o.animation_data
            selected="Idle_Look_Around"
        elif o.type=="MESH" and o.data.shape_keys:
            keys=o.data.shape_keys
            if "Sway_Left" in keys.key_blocks: hair.append(keys.key_blocks)
            ad=keys.animation_data
            selected="Face_Smile"
        else: continue
        if ad:
            ad.action=None
            for track in ad.nla_tracks: track.mute=track.name!=selected
    scene.frame_set(1)
    eye=review["mesh_for"](scene,name,"Eyes")
    z=points(eye).mean(0)[2]
    pivot=bpy.data.objects.new(name+" pivot",None)
    scene.collection.objects.link(pivot)
    pivot.location=(x,0,1.68-z)
    for o in objects:
        if not o.parent:
            o.parent=pivot
            o.location.y+=.047
    pivots.append(pivot)
review["portrait_studio"](scene)
camera=scene.camera
camera.data.ortho_scale=.675
camera.location=(0,-3,1.63)
camera.rotation_euler=(Vector((0,0,1.61))-camera.location).to_track_quat("-Z","Y").to_euler()
scene.render.resolution_x=544
scene.render.resolution_y=372
scene.cycles.samples=4
scene.render.threads=4
folder=ROOT.parent/"build/hiw-lobby-backup/demo"
folder.mkdir(exist_ok=True)
angle=velocity=spring=0.
for i in range(85):
    for j in range(5):
        t=(i+j/5)/12
        target=2*pi*(.5-.5*cos(pi*max(0,min(1,(t-1.65)/4.05))))
        turn=(target-angle)*(1-exp(-15/60))
        angle+=turn
        velocity+=(-125*spring-14*velocity)/60-22*turn
        velocity=max(-12,min(12,velocity))
        spring=max(-1,min(1,spring+velocity/60))
    scene.frame_set(i*2+1)
    for p in pivots: p.rotation_euler.z=angle
    for keys in hair:
        keys["Sway_Left"].value=max(0,spring)
        keys["Sway_Right"].value=max(0,-spring)
    scene.render.filepath=str(folder/("lobby_%03d.png"%i))
    bpy.ops.render.render(write_still=True)
