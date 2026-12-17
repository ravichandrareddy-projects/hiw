"""Derive the mobile surface from the editable MPFB master and fit morphs to attached meshes."""
from collections import defaultdict
from functools import lru_cache
from pathlib import Path
import gzip
import bpy
import numpy as np
from bl_ext.blender_org.mpfb.services import LocationService, TargetService

FACE = {
    "Smile": {"mouth-corner-puller": .78, "mouth-upward-retraction": .15},
    "Blink_Left": {"eye-left-closure": 1.0}, "Blink_Right": {"eye-right-closure": 1.0},
    "Eyes_Closed": {"eye-left-closure": 1., "eye-right-closure": 1.},
    "Tired": {"eye-left-closure": .31,"eye-right-closure": .32,"mouth-depression": .16},
    "Relaxed": {"eye-left-slit": .19, "eye-right-slit": .19, "mouth-corner-puller": .12},
    "Happy": {"mouth-corner-puller": .90,"mouth-upward-retraction": .28,"eye-left-slit": .22,"eye-right-slit": .22},
    "Mouth_Open": {"mouth-open": .86},
    "Brow_Raise": {"eyebrows-left-up": .78, "eyebrows-right-up": .78},
}
LOCAL = {
    "Waist_Size":{"torso/measure-waist-circ-incr":.40},
    "Shoulder_Width":{"torso/measure-shoulder-dist-incr":.28},
    "Arm_Size":{s+"-upperarm-muscle-incr":.32 for s in ("arms/l","arms/r")},
    "Leg_Size":{s+"-circ-incr":.38 for s in ("legs/measure-thigh","legs/measure-calf")},
    "Chest_Size":{"torso/measure-bust-circ-incr":.36},
}


@lru_cache(maxsize=120)
def displacement(stem, count):
    filename=Path(LocationService.get_mpfb_data("targets")) / (stem+".target.gz")
    with gzip.open(filename,"rt",encoding="utf8") as f:
        data=np.loadtxt(f,comments="#",ndmin=2)
    delta=np.zeros((count,3),np.float32)
    if data.size==0:
        return delta
    ids=data[:,0].astype(int)
    delta[ids]=data[:,[1,3,2]]*[.1,-.1,.1]
    return delta


def combinations(body):
    count=len(body.data.vertices)
    for label,units in FACE.items():
        delta=np.zeros((count,3),np.float32)
        for race in ("african","asian","caucasian"):
            for unit,strength in units.items():
                delta+=displacement("expression/units/"+race+"/"+unit,count)*(strength/3)
        yield label,delta
    profile=TargetService.get_macro_info_dict_from_basemesh(body)
    original=dict(TargetService.calculate_target_stack_from_macro_info_dict(profile))
    for label,param in (("Body_Weight","weight"),("Muscle_Mass","muscle")):
        other=dict(profile)
        other[param]=min(.95,other[param]+.23)
        updated=dict(TargetService.calculate_target_stack_from_macro_info_dict(other))
        delta=np.zeros((count,3),np.float32)
        for stem in original.keys() | updated.keys():
            coeff=updated.get(stem,0)-original.get(stem,0)
            if abs(coeff)>1e-5:
                delta+=displacement(stem,count)*coeff
        yield label,delta
    for label,stems in LOCAL.items():
        yield label,sum(displacement(stem,count)*gain for stem,gain in stems.items())


def attachments(path, count):
    ids,weights=[],[]
    active=False
    for line in path.read_text(encoding="utf-8-sig",errors="replace").splitlines():
        fields=line.split()
        if not fields or fields[0].startswith("#"):
            continue
        if fields[0]=="verts":
            active=True
            continue
        if not active:
            continue
        if not fields[0].isdigit():
            if not ids:
                continue
            break
        if len(fields)==1:
            ids.append([int(fields[0])]*3)
            weights.append([1,0,0])
        else:
            ids.append([int(x) for x in fields[:3]])
            weights.append([float(x) for x in fields[3:6]])
        if len(ids)==count:
            break
    assert len(ids)==count,(path,len(ids),count)
    return np.array(ids),np.asarray(weights,dtype=np.float32)


def coords(obj):
    data=np.empty((len(obj.data.vertices),3),np.float32)
    obj.data.vertices.foreach_get("co",data.ravel())
    return data


def mobile_body(name, master):
    ids=master.data.attributes.get("hiw_source_vertex") or master.data.attributes.new("hiw_source_vertex","INT","POINT")
    ids.data.foreach_set("value",np.arange(len(master.data.vertices),dtype=np.int32))
    bpy.context.view_layer.update()
    deps=bpy.context.evaluated_depsgraph_get()
    cleaned=bpy.data.meshes.new_from_object(master.evaluated_get(deps),preserve_all_data_layers=True,depsgraph=deps)
    body=master.copy()
    body.data=cleaned
    bpy.context.scene.collection.objects.link(body)
    body.name=name+" Body"
    body.modifiers.clear()
    mod=body.modifiers.new("Skin","ARMATURE")
    mod.object=master.parent
    idx=np.empty(len(cleaned.vertices),np.int32)
    cleaned.attributes["hiw_source_vertex"].data.foreach_get("value",idx)
    cleaned.attributes.remove(cleaned.attributes["hiw_source_vertex"])
    return body,idx


def clean_weights(obj,rig):
    bones={b.name for b in rig.data.bones}
    for group in list(obj.vertex_groups)[::-1]:
        if group.name not in bones:
            obj.vertex_groups.remove(group)
    for v in obj.data.vertices:
        rows=sorted([(g.group,g.weight) for g in v.groups if g.weight>0],key=lambda p:-p[1])
        if not rows:
            raise ValueError(f"{obj.name} has unweighted vertex {v.index}")
        norm=sum(w for _,w in rows[:4])
        for i,w in rows[:4]:
            obj.vertex_groups[i].add([v.index],w/norm,"REPLACE")
        for i,_ in rows[4:]:
            obj.vertex_groups[i].remove([v.index])


def build_shapes(name):
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    master=bpy.data.objects[name+" MPFB Base"]
    rig=master.parent
    existing=scene.objects.get(name+" Body")
    if existing:
        # Discard only this script's derived mesh when retrying a partial build.
        bpy.data.objects.remove(existing,do_unlink=True)
    master.hide_viewport=False
    body,indices=mobile_body(name,master)
    meshes=[body]+[o for o in scene.objects if o.get("asset_folder")]
    mappings={}
    neutral={}
    for obj in meshes:
        clean_weights(obj,rig)
        obj["HIW runtime"]=True
        if obj.data.shape_keys:
            obj.shape_key_clear()
        obj.shape_key_add(name="Basis")
        neutral[obj.name]=coords(obj)
        if obj!=body:
            mappings[obj.name]=attachments(Path(obj["asset_folder"])/(obj["asset_id"]+".mhclo"),len(obj.data.vertices))
    for label,delta in combinations(master):
        for obj in meshes:
            if obj==body:
                offset=delta[indices]
            else:
                ids,weights=mappings[obj.name]
                offset=np.sum(delta[ids]*weights[:,:,None],axis=1)
                if label in FACE and obj.name.endswith(("Trainers","Kit","Hair","Eyes")):
                    continue
            if abs(offset).max()<.000025:
                continue
            key=obj.shape_key_add(name=label)
            key.data.foreach_set("co",(neutral[obj.name]+offset).ravel())
            key.value=0
    for obj in meshes:
        if len(obj.data.shape_keys.key_blocks)==1:
            obj.shape_key_clear()
    master.hide_viewport=True
    master.hide_render=True
    bounds=np.concatenate([coords(obj) for obj in meshes])
    lo,hi=bounds[:,2].min(),bounds[:,2].max()
    scale=HEIGHT[name]/float(hi-lo)
    rig.scale=(scale,)*3
    rig.location.z=-float(lo)*scale
    rig["HIW runtime"]=True
    bpy.context.view_layer.update()
    print(name,"scale",scale,"body",len(indices),"morphs",list(body.data.shape_keys.key_blocks.keys()))

