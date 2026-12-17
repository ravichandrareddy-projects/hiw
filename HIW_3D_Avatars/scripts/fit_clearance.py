"""Maintain physical clearance at collar and sleeve openings across supported shape keys."""
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector


def key_points(key):
    a=np.empty((len(key.data),3),np.float32)
    key.data.foreach_get("co",a.ravel())
    return a


def fit_surface(garment,triangles,surface,margin):
    p=garment.copy()
    for pass_index in range(3):
        updates=np.zeros_like(p)
        norms=np.zeros(len(p))
        def consider(indices,pt):
            near,normal,_,distance=surface.find_nearest(Vector(pt))
            signed=(Vector(pt)-near).dot(normal)
            if signed>=margin or distance>.025: return
            push=np.asarray(normal)*min(margin-signed,.017)
            for idx in indices:
                if np.linalg.norm(push)>norms[idx]:
                    norms[idx]=np.linalg.norm(push)
                    updates[idx]=push
        for i,pt in enumerate(p):
            consider((i,),pt)
        for tri in triangles:
            consider(tri,p[tri].mean(axis=0))
        p+=updates
        if np.max(norms)<.0001: break
    return p


def clearance(name):
    sc=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=sc
    master=bpy.data.objects[name+" MPFB Base"]
    tee=bpy.data.objects[name+" Training Tee"]
    rig=master.parent
    rest(rig)
    dg=bpy.context.evaluated_depsgraph_get()
    master.hide_viewport=False
    masks=[m for m in master.modifiers if m.name.startswith("Delete.")]
    for m in masks:m.show_viewport=False
    try:
        bpy.context.view_layer.update()
        e=master.evaluated_get(dg).data
        ids=np.empty(len(e.vertices),np.int32)
        e.attributes["hiw_source_vertex"].data.foreach_get("value",ids)
        pos=np.empty((len(e.vertices),3),np.float32)
        e.vertices.foreach_get("co",pos.ravel())
        topology=[list(f.vertices) for f in e.polygons]
        morphs=dict(combinations(master))
        tee.data.calc_loop_triangles()
        triangles=np.array([t.vertices[:] for t in tee.data.loop_triangles])
        keys=tee.data.shape_keys.key_blocks
        original={k.name:key_points(k) for k in keys}
        for key in keys:
            mapped=pos if key==keys[0] else pos+morphs[key.name][ids]
            surface=BVHTree.FromPolygons(mapped.tolist(),topology)
            fitted=fit_surface(original[key.name],triangles,surface,.0045)
            key.data.foreach_set("co",fitted.astype(np.float32).ravel())
            if key==keys[0]:
                tee.data.vertices.foreach_set("co",fitted.astype(np.float32).ravel())
            else:
                key.value=0
        tee.data.update()
    finally:
        for m in masks:m.show_viewport=True
        master.hide_viewport=True
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    b=bpy.data.objects[name+" Body"]
    pairs=BVHTree.FromObject(b,dg).overlap(BVHTree.FromObject(tee,dg))
    print(name,"rest shirt overlap pairs after fitting",len(pairs))

