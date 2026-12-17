"""Measure oral closure on the source lip rings after Blender's GLB round trip."""
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import numpy as np
import bpy


def check_faces(name):
    original=bpy.data.scenes["HIW "+name]
    sc=bpy.data.scenes["Verify "+name]
    bpy.context.window.scene=original
    master=original.objects[name+" MPFB Base"]
    source=original.objects[name+" Body"]
    master.hide_viewport=False
    try:
        bpy.context.view_layer.update()
        data=master.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        ids=np.empty(len(data.vertices),np.int32)
        data.attributes["hiw_source_vertex"].data.foreach_get("value",ids)
        rings=lip_rings(master,ids)
        basis=relative_coords(source.data.shape_keys.reference_key)
        matrix=np.array(source.matrix_world)
        source_points=basis@matrix[:3,:3].T+matrix[:3,3]
    finally:
        master.hide_viewport=True
    bpy.context.window.scene=sc
    body=next(o for o in sc.objects if o.name.startswith(name+" Body"))
    teeth=next(o for o in sc.objects if o.name.startswith(name+" Teeth"))
    imported=points(body)
    tree=KDTree(len(imported))
    for i,p in enumerate(imported): tree.insert(Vector(p),i)
    tree.balance()
    mapped=[]
    for row in rings:
        selected=[tree.find(Vector(source_points[i])) for i in row]
        assert max(item[2] for item in selected)<.0001
        mapped.append([item[1] for item in selected])
    mesh_objects=[o for o in sc.objects if o.type=="MESH" and o.data.shape_keys]
    results={}
    assert "Mouth_Open" not in body.data.shape_keys.key_blocks
    for label in PRESETS:
        for o in mesh_objects:
            for key in list(o.data.shape_keys.key_blocks)[1:]:
                key.value=float(key.name==label)
        sc.frame_set(1)
        p=points(body)
        upper,lower=[p[i] for i in mapped]
        x=np.sort(np.unique(np.r_[upper[:,0],lower[:,0]]))
        gap=np.interp(x,upper[:,0],upper[:,2])-np.interp(x,lower[:,0],lower[:,2])
        jaw_gap_mm=float(max(0,np.max(gap))*1000)
        skin_tree=BVHTree.FromPolygons(p.tolist(),[f.vertices[:] for f in body.data.polygons])
        tooth_tree=BVHTree.FromPolygons(points(teeth).tolist(),[f.vertices[:] for f in teeth.data.polygons])
        shown=0
        for x0 in np.linspace(x.min()-.002,x.max()+.002,81):
            center=np.interp(x0,lower[:,0],lower[:,2])
            for z0 in np.linspace(center-.009,center+.009,19):
                origin=(float(x0),-1,float(z0))
                surface=skin_tree.ray_cast(origin,(0,1,0))[3]
                enamel=tooth_tree.ray_cast(origin,(0,1,0))[3]
                if enamel is not None and (surface is None or enamel<surface-.00001): shown+=1
        results[label]={"max_positive_lip_gap_mm":round(jaw_gap_mm,3),"visible_teeth_rays":shown,"mouth_region_rays":1539}
        assert not shown and jaw_gap_mm<.8,(name,label,results[label])
    for o in mesh_objects:
        for key in list(o.data.shape_keys.key_blocks)[1:]:key.value=0
    sc.frame_set(1)
    return results

