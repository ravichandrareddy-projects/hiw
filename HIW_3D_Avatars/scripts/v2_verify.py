"""Validate actual reimported GLBs. Generate matched lighting, fixed-scale portraits and pose views."""
import hashlib
import json
import math
import runpy
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/"v2"
PREVIEW = OUT/"previews"
VALID = runpy.run_path(str(ROOT/"scripts/validate.py"))
FACE = runpy.run_path(str(ROOT/"scripts/face_review.py"))
PERF = runpy.run_path(str(ROOT/"scripts/v2_face.py"))
IDLES = runpy.run_path(str(ROOT/"scripts/v2_motion.py"))["IDLES"]
name,mode = sys.argv[sys.argv.index("--")+1:]
version = 1 if mode=="before" else 2
path = ROOT/"mobile"/("HIW_"+name+".glb") if version==1 else OUT/"mobile"/("HIW_"+name+"_V2.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
bpy.ops.import_scene.gltf(filepath=str(path))
rig = next(o for o in scene.objects if o.type=="ARMATURE")
meshes = [o for o in scene.objects if o.type=="MESH" and o.name.startswith(name+" ")]
body = FACE["mesh_for"](scene,name,"Body")
eye = FACE["mesh_for"](scene,name,"Eyes")


def reset(ad,label=None,repeat=False):
    if not ad: return
    ad.action=None
    for track in ad.nla_tracks:
        track.mute=track.name!=label
        if not track.mute and repeat:
            track.strips[0].repeat=5.


def activate(skeleton,facial,repeat=False):
    reset(rig.animation_data,skeleton,repeat)
    for o in meshes:
        keys=o.data.shape_keys
        if keys:
            reset(keys.animation_data,facial,repeat)
            for k in list(keys.key_blocks)[1:]: k.value=0
    for p in rig.pose.bones: p.matrix_basis=Matrix.Identity(4)
    scene.frame_set(1)


def point(bone):
    return np.array(rig.matrix_world @ rig.pose.bones[bone].head)


def check():
    info = VALID["inspect_glb"](path)
    info["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    v1 = VALID["inspect_glb"](ROOT/"mobile"/("HIW_"+name+".glb"))
    info["version_1"] = {k:v1[k] for k in ("triangles","joints","glb_bytes","animations")}
    assert set(v1["animations"]) <= info["animations"].keys()
    assert set(v1["morph_targets"]) <= set(info["morph_targets"])
    assert info["joints"]==54 and len(info["animations"])==23
    assert info["triangles"]>=v1["triangles"]
    assert len(meshes)==10 and all(any(m.type=="ARMATURE" for m in o.modifiers) for o in meshes), [(o.name,list(o.modifiers.keys())) for o in meshes]
    info["unweighted_vertices"] = sum(not any(g.weight>.00001 for g in v.groups) for o in meshes for v in o.data.vertices)
    assert not info["unweighted_vertices"]
    info["performances"]={}
    for state in PERF["PERFORMANCES"]:
        activate("Idle_Settle","Face_"+state)
        curves,last = PERF["performance"](name,state)
        peak=next(f for f,v in curves["Eyes_Closed"] if v==1.)
        results={}
        for label,f in (("open",0),("blink",peak),("reopened",peak+8),("expression",300)):
            scene.frame_set(1+f)
            results[label]=FACE["visibility"](scene,name)
            if label=="blink": assert body.data.shape_keys.key_blocks["Eyes_Closed"].value > .999
        for label in ("Look_Left","Look_Right","Look_Up","Look_Down"):
            if label not in curves: continue
            f=curves[label][2][0]
            scene.frame_set(f+1)
            assert eye.data.shape_keys.key_blocks[label].value>.04,(state,label,f)
        info["performances"][state]=results
    observed={}
    fingers={v.index for v in body.data.vertices if any(g.weight>.35 and
        body.vertex_groups[g.group].name.startswith(("hand_","index_","middle_","thumb_","ring_","pinky_"))
        for g in v.groups)}
    hand_faces=[p.vertices[:] for p in body.data.polygons if all(v in fingers for v in p.vertices)]
    assert len(hand_faces)>50
    pants=FACE["mesh_for"](scene,name,"Joggers")
    for clip, duration in IDLES.items():
        activate(clip,"Face_Attentive",True)
        trajectory=[]
        contacts=[]
        hair_angles=[]
        finger_angles=[]
        for f in range(duration+1):
            scene.frame_set(1+f)
            trajectory.append([point(k) for k in ("foot_l","foot_r","head","hand_l","hand_r","index_03_l")])
            hair_angles.append(rig.pose.bones["hair_follow"].rotation_quaternion.angle)
            finger_angles.append(rig.pose.bones["ring_01_r"].rotation_quaternion.angle)
            if f%24==0:
                hand_tree=BVHTree.FromPolygons(VALID["points"](body).tolist(),hand_faces)
                _,pants_tree=FACE["surface"](pants)
                contacts.append(len(hand_tree.overlap(pants_tree)))
        pts=np.array(trajectory)
        assert np.isfinite(pts).all()
        travel=1000*np.linalg.norm(pts-pts[0],axis=2).max(axis=0)
        observed[clip]={"frames":len(pts),"duration_s":duration/24,"max_foot_drift_mm":round(float(max(travel[:2])),2),
            "max_hand_trouser_intersections":max(contacts),
            "finger_rotation_range_deg":round(math.degrees(max(finger_angles)-min(finger_angles)),3),
            "hair_rotation_range_deg":round(math.degrees(max(hair_angles)-min(hair_angles)),3),
            "left_hand_travel_mm":round(float(travel[3]),2),"head_travel_mm":round(float(travel[2]),2),
            "maximum_loop_endpoint_distance_mm":round(float(1000*np.linalg.norm(pts[-1]-pts[0],axis=1).max()),3)}
    # 18+22+20 seconds of distinct body performances. Scrub every exported frame.
    info["frame_checks"]=observed
    (OUT/(name.lower()+"-validation.json")).write_text(json.dumps(info,indent=2),encoding="utf8")
    for state,states in info["performances"].items():
        for label,result in states.items():
            assert result["rays_reaching_teeth"]==0,(name,state,label,result)
            counts=result["eye_rays_reaching_surface"]
            if label=="blink": assert max(counts)<=3,(name,state,label,counts)
            if label in ("open","reopened"): assert min(counts)>25,(name,state,label,counts)
    for c,item in observed.items():
        assert item["max_foot_drift_mm"]<2 and item["maximum_loop_endpoint_distance_mm"]<1,(name,c,item)
        assert item["finger_rotation_range_deg"]>1 and item["hair_rotation_range_deg"]>.1,(name,c,item)
        assert item["max_hand_trouser_intersections"]==0,(name,c,item)
    print("Verified", name, observed,flush=True)


def previews():
    activate("Idle_Settle" if version==2 else "Breathing","Face_Neutral" if version==2 else "Blink")
    FACE["portrait_studio"](scene)
    camera=scene.camera
    reference=Vector((0,-.09,1.63 if name=="Adam" else 1.50))
    # Use identical studio positions, camera aim and crop for the two versions of each person.
    camera.data.type="ORTHO"
    scene.render.threads=2
    def render(label,target,direction,scale,w,h):
        camera.data.ortho_scale=scale
        camera.location=target+Vector(direction).normalized()*4
        camera.rotation_euler=(target-camera.location).to_track_quat("-Z","Y").to_euler()
        scene.render.resolution_x=w
        scene.render.resolution_y=h
        scene.render.filepath=str(PREVIEW/(name.lower()+"_"+label+".png"))
        bpy.ops.render.render(write_still=True)
    portrait_target=reference+Vector((0,0,-.015))
    if mode!="poses":
        render("v"+str(version)+"_neutral",portrait_target,(.09,-1,.035),.34,420,470)
        if version==1: return
        activate("Idle_Observe","Face_Smile")
        scene.frame_set(68)
        render("v2_smile",portrait_target,(.09,-1,.035),.34,420,470)
        curves,_=PERF["performance"](name,"Smile")
        scene.frame_set(1+next(f for f,v in curves["Eyes_Closed"] if v==1))
        render("v2_blink",portrait_target,(.09,-1,.035),.34,420,470)
    activate("Idle_Settle","Face_Attentive")
    scene.frame_set(135)
    height=1.78 if name=="Adam" else 1.65
    for label,direction in (("front",(0,-1,.018)),("side",(1,0,.018)),("back",(0,1,.018))):
        render("v2_"+label,Vector((0,0,height*.49)),direction,height*1.10,288,456)
    print("Rendered",name,version,flush=True)


if mode=="check": check()
else: previews()
