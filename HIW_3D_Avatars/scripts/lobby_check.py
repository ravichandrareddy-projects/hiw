"""Measure the final glTF files in a fresh Blender process and make on-model proofs."""
import json
import hashlib
import runpy
import sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"lobby"
name=sys.argv[sys.argv.index("--")+1]
path=OUT/"mobile"/("HIW_"+name+"_V2.glb")
review=runpy.run_path(str(ROOT/"scripts/face_review.py"))
tools=runpy.run_path(str(ROOT/"scripts/validate.py"))
motion=runpy.run_path(str(ROOT/"scripts/lobby.py"))
facial=runpy.run_path(str(ROOT/"scripts/v2_face.py"))
info=tools["inspect_glb"](path)
info["sha256"]=hashlib.sha256(path.read_bytes()).hexdigest()
assert not (set(motion["LENGTHS"])|set(facial["GESTURES"]))-info["animations"].keys()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
bpy.ops.import_scene.gltf(filepath=str(path))
rig=next(o for o in scene.objects if o.type=="ARMATURE")
get=lambda part:review["mesh_for"](scene,name,part)
body,eyes,hair,pants=get("Body"),get("Eyes"),get("Hair"),get("Joggers")
verts=tools["points"]


def play(clip,face="Face_Attentive"):
    for ad,label in [(rig.animation_data,clip)]+[(o.data.shape_keys.animation_data,face)
            for o in scene.objects if o.type=="MESH" and o.data.shape_keys]:
        if not ad: continue
        ad.action=None
        for tr in ad.nla_tracks: tr.mute=tr.name!=label
    for p in rig.pose.bones: p.matrix_basis=Matrix.Identity(4)
    scene.frame_set(1)


def render(label,aim,view,scale,width=376,height=424):
    cam=scene.camera
    cam.data.ortho_scale=scale
    cam.location=Vector(aim)+Vector(view).normalized()*4
    cam.rotation_euler=(Vector(aim)-cam.location).to_track_quat("-Z","Y").to_euler()
    scene.render.resolution_x=width
    scene.render.resolution_y=height
    scene.render.filepath=str(OUT/"previews"/(name+"-"+label+".png"))
    bpy.ops.render.render(write_still=True)


def verify():
    fingers={v.index for v in body.data.vertices if any(g.weight>.35 and
        body.vertex_groups[g.group].name.startswith(("hand_","index_","middle_","thumb_","ring_","pinky_"))
        for g in v.groups)}
    faces=[p.vertices[:] for p in body.data.polygons if all(i in fingers for i in p.vertices)]
    assert len(faces)>50
    results={}
    for clip,duration in motion["LENGTHS"].items():
        play(clip)
        feet=[]
        contacts=0
        angles=[]
        for f in range(0,duration+1):
            scene.frame_set(f+1)
            feet.append([tuple(rig.matrix_world@rig.pose.bones[b].head) for b in ("foot_l","foot_r")])
            angles.append(rig.pose.bones["hair_follow"].rotation_quaternion.angle)
            if f%12==0:
                hand=BVHTree.FromPolygons(verts(body).tolist(),faces)
                contacts=max(contacts,len(hand.overlap(review["surface"](pants)[1])))
        drift=float(np.linalg.norm(np.array(feet)-feet[0],axis=2).max()*1000)
        results[clip]=dict(peakFootDriftMm=round(drift,3),maxHandContacts=contacts,
             hairRangeDegrees=round(float(np.degrees(np.ptp(angles))),3))
    info["bodyChecks"]=results
    if 'linked' in sys.argv:
        info['gaitChecks']={}
        for label,duration,stance in [('Walking',28,.575),('Jogging',20,.395)]:
            play(label)
            swings=[]; heights=[]; joints=[]; overlap=0
            for frame in range(duration+1):
                scene.frame_set(frame+1)
                def joint(key):return np.array(rig.matrix_world@rig.pose.bones[key].head)
                swings.append([joint(part+'_l')[1]-joint(part+'_r')[1] for part in ('hand','foot')])
                joints.append([joint(k) for k in ('hand_l','hand_r','foot_l','foot_r','pelvis')])
                for side,phase in (('l',0.),('r',.5)):
                    if (frame/duration+phase)%1. <= stance-.05:
                        heights.append(joint('foot_'+side)[2])
                hand=BVHTree.FromPolygons(verts(body).tolist(),faces)
                overlap=max(overlap,len(hand.overlap(review['surface'](pants)[1])))
            data=dict(oppositeSwing=round(float(np.corrcoef(np.array(swings).T)[0,1]),4),
                stanceDriftMm=round(float(np.ptp(heights))*1000,3),
                maxHandContacts=overlap,
                loopGapMm=round(float(np.max(np.abs(np.subtract(joints[0],joints[-1]))))*1000,3))
            info['gaitChecks'][label]=data
            print(label,data,flush=True)
    checks={}
    for label in ("Face_Smile","Face_Serious","Face_Frustrated","Face_Attentive",*facial["GESTURES"]):
        play("Idle_Neutral",label)
        state=label.removeprefix("Face_")
        curves,end=facial["performance"](name,state)
        counts=[]
        for frame in [0]+[f for f,w in curves["Eyes_Closed"] if w==1.][:2]+[end]:
            scene.frame_set(frame+1)
            points,eye=review["surface"](eyes)
            _,skin=review["surface"](body)
            hits=[review["visible_samples"](points[points[:,0]*sign>0],eye,skin,51,29) for sign in (-1,1)]
            counts.append(hits)
        checks[label]=counts
    info["eyeVisibility"]=checks
    info["turnResponseMm"]={}
    for o in (hair,get("Hair cards")):
        k=o.data.shape_keys.key_blocks
        assert "Sway_Left" in k and "Sway_Right" in k
        diff=motion["coords"](k["Sway_Left"].data)-motion["coords"](k[0].data)
        info["turnResponseMm"][o.name]=round(float(np.linalg.norm(diff,axis=1).max()*1000),3)
    (OUT/(name+".json")).write_text(json.dumps(info,indent=2),encoding="utf8")
    print(name,info["triangles"],results,checks,flush=True)
    assert all(max(c[1])<=2 and min(c[0])>10 for c in checks.values())
    assert all(c["peakFootDriftMm"]<2 and c["maxHandContacts"]==0 for c in results.values())
    for c in info.get('gaitChecks',{}).values():
        assert c['oppositeSwing']<-.92 and c['loopGapMm']<.5 and c['stanceDriftMm']<4 and not c['maxHandContacts'],c


def preview():
    play("Idle_Neutral","Face_Neutral")
    review["portrait_studio"](scene)
    scene.cycles.samples=8
    scene.render.threads=3
    h=1.78 if name=="Adam" else 1.65
    center=verts(eyes).mean(0)
    center[2]-=.024
    render("face",center,(.02,-1,.018),.32)
    render("profile",(0,-.027,center[2]),(1,-.19,.025),.39,396,432)
    render("hair",(0,.012,center[2]-.048),(.7,1,.28),.443,392,432)
    render("full",(0,0,h*.49),(0,-1,.02),h*1.09,326,560)
    if 'linked' in sys.argv:
        render("side",(0,0,h*.49),(1,-.06,.02),h*1.09,326,560)
        render("portrait",(0,-.025,center[2]-.028),(.37,-1,.055),.43,660,740)
    wrist=rig.matrix_world@rig.pose.bones["hand_r"].head
    render("hand",wrist+Vector((0,0,-.077)),(-.65,-1,.1),.291,350,396)
    play("Idle_Head_Tilt","Idle_Smile")
    scene.frame_set(38)
    render("smile",center,(-.12,-1,.015),.32)
    play("Idle_Neutral","Idle_Blink")
    scene.frame_set(17)
    render("blink",center,(.02,-1,.018),.32)


def gait_preview():
    review["portrait_studio"](scene)
    folder=ROOT.parent/"build/hiw-lobby-backup/gait"
    folder.mkdir(exist_ok=True)
    scene.cycles.samples=3
    scene.render.threads=3
    cam=scene.camera
    cam.data.ortho_scale=1.8
    aim=Vector((0,-.036,.814))
    cam.location=aim+Vector((3.45,-2,.18))
    cam.rotation_euler=(aim-cam.location).to_track_quat("-Z","Y").to_euler()
    scene.render.resolution_x=328
    scene.render.resolution_y=496
    for clip,length in (('Walking',28),('Jogging',20)):
        play(clip)
        for frame in range(length):
            scene.frame_set(frame+1)
            scene.render.filepath=str(folder/(clip+'_%03d.png'%frame))
            bpy.ops.render.render(write_still=True)

if 'stride' in sys.argv:gait_preview()
elif "preview" in sys.argv: preview()
else: verify()
