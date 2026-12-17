"""Check a GLB that has been reimported into a fresh Blender scene."""
import bpy
import json
import struct
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree


def inspect_glb(path):
    raw=path.read_bytes()
    magic,ver,total,num,tag=struct.unpack_from("<4sIIII",raw)
    assert magic==b"glTF" and ver==2 and total==len(raw)
    g=json.loads(raw[20:20+num])
    binary=memoryview(raw)[28+num:]
    assert len(g["scenes"])==1 and len(g["skins"])==1
    meshes={}
    textures={}
    for m in g["meshes"]:
        desc={"morphs":m.get("extras",{}).get("targetNames",[]),"triangles":0}
        for p in m["primitives"]:
            assert p.get("mode",4)==4
            assert all(k in p["attributes"] for k in ("POSITION","NORMAL","TEXCOORD_0","WEIGHTS_0","JOINTS_0"))
            desc["triangles"]+=g["accessors"][p["indices"]]["count"]//3
        meshes[m["name"]]=desc
    for img in g["images"]:
        bv=g["bufferViews"][img["bufferView"]]
        offset=bv.get("byteOffset",0)
        assert binary[offset:offset+8].tobytes()==b"\x89PNG\r\n\x1a\n"
        w,h=struct.unpack_from(">II",binary,offset+16)
        textures[img["name"]]={"width":w,"height":h,"embedded_bytes":bv["byteLength"]}
    animations={}
    for a in g["animations"]:
        ends=[g["accessors"][s["input"]]["max"][0] for s in a["samplers"]]
        animations[a["name"]]={"duration_seconds":round(max(ends),4),"channels":len(a["channels"])}
    return dict(glb_bytes=len(raw),triangles=sum(m["triangles"] for m in meshes.values()),
                primitives=sum(len(m["primitives"]) for m in g["meshes"]),materials=len(g["materials"]),
                joints=len(g["skins"][0]["joints"]),meshes=meshes,textures=textures,animations=animations,
                morph_targets=sorted(set(k for m in meshes.values() for k in m["morphs"])),
                extensions_used=g.get("extensionsUsed",[]))


def points(obj):
    e=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    pts=np.empty((len(e.data.vertices),3),np.float32)
    e.data.vertices.foreach_get("co",pts.ravel())
    world=np.array(e.matrix_world)
    return pts@world[:3,:3].T+world[:3,3]


def intersections(body,garment):
    dep=bpy.context.evaluated_depsgraph_get()
    a=BVHTree.FromObject(body,dep)
    b=BVHTree.FromObject(garment,dep)
    # The importer gives the skinned mesh objects the same world transform.
    assert np.allclose(np.array(body.matrix_world),np.array(garment.matrix_world))
    return len(a.overlap(b))


def verify(name):
    sc=bpy.data.scenes["Verify "+name]
    bpy.context.window.scene=sc
    rig=next(o for o in sc.objects if o.type=="ARMATURE")
    meshes=[o for o in sc.objects if o.type=="MESH" and o.name.startswith(name+" ")]
    body=next(o for o in meshes if " Body" in o.name)
    tee=next(o for o in meshes if " Training Tee" in o.name)
    pants=next(o for o in meshes if " Joggers" in o.name)
    ad=rig.animation_data
    def reset():
        ad.action=None
        for track in ad.nla_tracks: track.mute=True
        for bone in rig.pose.bones: bone.matrix_basis=Matrix.Identity(4)
        for obj in meshes:
            if obj.data.shape_keys:
                for k in list(obj.data.shape_keys.key_blocks)[1:]:k.value=0
        sc.frame_set(1)
    reset()
    desc=inspect_glb(ROOT/"mobile"/("HIW_"+name+".glb"))
    assert len(meshes)==len(desc["meshes"])==9
    all_points=np.concatenate([points(o) for o in meshes])
    assert np.isfinite(all_points).all()
    dim=all_points.max(axis=0)-all_points.min(axis=0)
    desc["a_pose_dimensions_m_xyz"]=[round(float(v),5) for v in dim]
    assert abs(dim[2]-HEIGHT[name])<.001
    maxerr=0
    maxinf=0
    degenerate=0
    for obj in meshes:
        assert any(m.type=="ARMATURE" and m.object==rig for m in obj.modifiers)
        obj.data.calc_loop_triangles()
        degenerate+=sum(t.area<1e-12 for t in obj.data.loop_triangles)
        for v in obj.data.vertices:
            weights=[g.weight for g in v.groups if g.weight>0]
            maxinf=max(maxinf,len(weights))
            maxerr=max(maxerr,abs(sum(weights)-1))
    assert maxinf<=4 and maxerr<.001
    desc["validation"]={"reimported":True,"max_joint_influences":maxinf,
        "max_weight_sum_error":round(maxerr,8),"zero_area_triangles":degenerate,
        "roundtrip_meshes":len(meshes),"action_checks":{},"morph_checks":{}}
    report=desc["validation"]
    report["body_garment_intersecting_triangle_pairs_rest"]={
        "shirt":intersections(body,tee),"joggers":intersections(body,pants)}
    report["body_garment_intersecting_pairs_at_max_morph"]={}
    neutral={o.name:points(o) for o in meshes}
    for label in desc["morph_targets"]:
        reset()
        keyed=[]
        for obj in meshes:
            sk=obj.data.shape_keys
            if sk and label in sk.key_blocks:
                sk.key_blocks[label].value=1
                keyed.append(obj)
        sc.frame_set(1)
        magnitude=max(float(np.linalg.norm(points(o)-neutral[o.name],axis=1).max()) for o in keyed)
        assert magnitude>.00001 and np.isfinite(magnitude),(name,label,magnitude)
        report["morph_checks"][label]={"meshes_moved_or_keyed":len(keyed),"max_displacement_m":round(magnitude,6)}
        if label in ("Body_Weight","Muscle_Mass","Waist_Size","Shoulder_Width","Arm_Size","Leg_Size","Chest_Size"):
            report["body_garment_intersecting_pairs_at_max_morph"][label]={
                "shirt":intersections(body,tee),"joggers":intersections(body,pants)}
    reset()
    for track in ad.nla_tracks:
        strip=track.strips[0]
        ad.action=strip.action
        if strip.action_slot: ad.action_slot=strip.action_slot
        start,end=strip.action.frame_range
        samples=[]
        overlaps=[]
        for f in np.linspace(start,end,7):
            sc.frame_set(int(f),subframe=float(f-int(f)))
            samples.append(points(body))
            overlaps.append(intersections(body,tee)+intersections(body,pants))
        move=max(float(np.linalg.norm(s-samples[0],axis=1).max()) for s in samples)
        seam=float(np.linalg.norm(samples[-1]-samples[0],axis=1).max())
        assert move>.0001 and np.isfinite(samples).all() and seam<.002,(track.name,move,seam)
        report["action_checks"][track.name]={"max_surface_motion_m":round(move,5),"loop_endpoint_error_m":round(seam,6),
            "max_body_garment_intersecting_pairs_over_7_frames":max(overlaps)}
    reset()
    walking=ad.nla_tracks["Walking"].strips[0]
    ad.action=walking.action
    if walking.action_slot: ad.action_slot=walking.action_slot
    for obj in meshes:
        sk=obj.data.shape_keys
        if sk:
            for label in report["body_garment_intersecting_pairs_at_max_morph"]:
                if label in sk.key_blocks: sk.key_blocks[label].value=.35
    comfort=[]
    for f in np.linspace(*walking.action.frame_range,7):
        sc.frame_set(int(f),subframe=float(f-int(f)))
        comfort.append(intersections(body,tee)+intersections(body,pants))
    report["walking_all_body_sliders_at_0_35_max_intersecting_pairs"]=max(comfort)
    reset()
    for o in meshes:
        for mat in o.data.materials:
            for node in mat.node_tree.nodes:
                if node.type=="TEX_IMAGE":
                    assert node.image and min(node.image.size)>0 and node.image.packed_file,(o.name,node.name)
    frame_view(HEIGHT[name]*.50,2.6,(.12,-1,.03),True)
    capture("phase_06_"+name.lower()+"_reimport.png")
    return desc

