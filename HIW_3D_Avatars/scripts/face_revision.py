"""Author light warm-brown skin and closed-lip facial expressions on the HIW hm08 characters."""
from pathlib import Path
import bpy
import bmesh
import numpy as np

PRESETS = ("Neutral", "Smile", "Serious", "Frustrated")
UNITS = {
    "Smile": {"mouth-corner-puller": .43, "eye-left-slit": .18, "eye-right-slit": .18},
    "Happy": {"mouth-corner-puller": .52, "eye-left-slit": .30, "eye-right-slit": .30},
    "Serious": {"eyebrows-left-down": .39, "eyebrows-right-down": .39,
                "eye-left-slit": .18, "eye-right-slit": .18, "mouth-compression": .15},
    "Frustrated": {"eyebrows-left-down": .89, "eyebrows-right-down": .78,
                   "eye-left-slit": .37, "eye-right-slit": .32, "mouth-compression": .44,
                   "nose-left-elevation": .16, "nose-right-elevation": .13},
}


def row_from_center(bm, index, sign):
    vertex=bm.verts[index]
    edges=[e for e in vertex.link_edges if sign*e.other_vert(vertex).co.x>.0002]
    step=max(edges,key=lambda e: sign*e.other_vert(vertex).co.x)
    row=[index]
    for _ in range(20):
        vertex=step.other_vert(vertex)
        row.append(vertex.index)
        opposite=[e for e in vertex.link_edges if e!=step and set(e.link_faces).isdisjoint(step.link_faces)]
        if len(opposite)!=1: break
        step=opposite[0]
        if sign*(step.other_vert(vertex).co.x-vertex.co.x)<=.0001: break
    return row


def lip_rings(master, ids):
    # Opposed edges of the oral opening on hm08. The upper lip has a denser edge loop.
    lookup={int(src):i for i,src in enumerate(ids)}
    bm=bmesh.new()
    bm.from_mesh(master.data)
    bm.verts.ensure_lookup_table()
    try:
        rings=[]
        for center in (474,493):
            left=row_from_center(bm,center,-1)
            right=row_from_center(bm,center,1)
            rings.append(np.array([lookup[i] for i in left[:0:-1]+right]))
        return rings
    finally:
        bm.free()


def relative_coords(key):
    p=np.empty((len(key.data),3),np.float32)
    key.data.foreach_get("co",p.ravel())
    return p


def seal(points, rings, edges):
    # Shape both lip margins into contact, with a three-ring falloff along each lip.
    up,lo=rings
    positions=points.copy()
    def sample(row,x):
        poly=points[row]
        return np.column_stack([np.interp(x,poly[:,0],poly[:,j]) for j in (1,2)])
    average=.5*(points[lo,1:]+sample(up,points[lo,0]))
    lower=average.copy()
    upper=np.column_stack([np.interp(points[up,0],points[lo,0],average[:,c]) for c in (0,1)])
    # Minimal overlap along the front-facing silhouette prevents teeth from glinting through the seam.
    upper[:,1]-=.00025
    lower[:,1]+=.00025
    move=np.zeros_like(points)
    weight=np.zeros(len(points))
    for row,dest in ((up,upper),(lo,lower)):
        wave={int(i):delta for i,delta in zip(row,dest-points[row,1:])}
        seen=set(up)|set(lo)
        for strength in (1,.70,.40,.17):
            following={}
            for i,delta in wave.items():
                move[i,1:]+=strength*delta
                weight[i]+=1
                for j in edges[i]:
                    if j not in seen: following.setdefault(j,[]).append(delta)
            seen.update(following)
            wave={i:np.mean(d,axis=0) for i,d in following.items()}
    positions+=move/np.maximum(1,weight[:,None])
    return positions


def sculpt_delta(label, p, mouth, eye_z, width):
    x,y,z=p.T
    radius=width
    # Localized to the front surface, so the same field can also be sampled on eyebrows and lashes.
    front=np.clip((mouth[1]+.058-y)/.035,0,1)
    corner=np.exp(-((np.abs(x)-radius*.90)/(.50*radius))**2-((z-mouth[2])/(.55*radius))**2)*front
    cheek=np.exp(-((np.abs(x)-radius*1.29)/(.76*radius))**2-((z-mouth[2]-radius*.53)/(.78*radius))**2)*front
    brow=np.exp(-((np.abs(x)-radius*.65)/(.68*radius))**2-((z-eye_z-.010)/.014)**2)*front
    out=np.zeros_like(p)
    if label in ("Smile","Happy"):
        gain=1. if label=="Smile" else 1.25
        out[:,2]=gain*(.0038*corner+.0018*cheek)
        out[:,0]=gain*np.sign(x)*.0015*corner
        out[:,1]=-gain*.00095*cheek
    else:
        gain=.48 if label=="Serious" else 1.0
        out[:,0]=-np.sign(x)*gain*.0031*brow
        out[:,2]=-gain*.0032*brow-gain*.0026*corner
    return out


def update_geometry(name):
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    master=scene.objects[name+" MPFB Base"]
    body=scene.objects[name+" Body"]
    if body.get("HIW closed-lip revision"): return
    master.hide_viewport=False
    try:
        bpy.context.view_layer.update()
        ev=master.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        ids=np.empty(len(ev.vertices),np.int32)
        ev.attributes["hiw_source_vertex"].data.foreach_get("value",ids)
        assert len(ids)==len(body.data.vertices)
        rings=lip_rings(master,ids)
    finally:
        master.hide_viewport=True
    edges=[[] for _ in ids]
    for edge in body.data.edges:
        a,b=edge.vertices
        edges[a].append(b)
        edges[b].append(a)
    basis=relative_coords(body.data.shape_keys.key_blocks[0])
    mouth=basis[np.flatnonzero(ids==474)[0]]
    width=basis[rings[0],0].max()
    eyes=scene.objects[name+" Eyes"]
    eye_z=float(coords(eyes)[:,2].mean())
    count=len(master.data.vertices)
    for obj in (body,scene.objects[name+" Brows"],scene.objects[name+" Lashes"],scene.objects[name+" Teeth"]):
        sk=obj.data.shape_keys
        if sk and "Mouth_Open" in sk.key_blocks:
            obj.shape_key_remove(sk.key_blocks["Mouth_Open"])
        if obj.name.endswith(" Teeth"): continue
        base=relative_coords(sk.key_blocks[0])
        if obj!=body:
            folder=Path(obj["asset_folder"])
            source,weights=attachments(folder/(obj["asset_id"]+".mhclo"),len(base))
        old={key.name:relative_coords(key) for key in sk.key_blocks}
        for label,units in UNITS.items():
            target=np.zeros((count,3),np.float32)
            for unit,gain in units.items():
                for shape in ("african","asian","caucasian"):
                    target+=displacement("expression/units/"+shape+"/"+unit,count)*(gain/3)
            delta=target[ids] if obj==body else (target[source]*weights[:,:,None]).sum(axis=1)
            delta+=sculpt_delta(label,base,mouth,eye_z,width)
            if np.abs(delta).max()<.000025: continue
            if label not in sk.key_blocks: obj.shape_key_add(name=label,from_mix=False)
            old[label]=base+delta
        for key in sk.key_blocks:
            p=old[key.name]
            if obj==body: p=seal(p,rings,edges)
            key.data.foreach_set("co",p.astype(np.float32).ravel())
            if key==sk.key_blocks[0]:
                obj.data.vertices.foreach_set("co",p.astype(np.float32).ravel())
            else: key.value=0
        obj.data.update()
    body["HIW closed-lip revision"]=1
    scene.frame_set(1)


def update_skin(name):
    gender="male" if name=="Adam" else "female"
    folder=PACK/"skins"/("young_asian_"+gender)
    original=next(folder.glob("*.png"))
    mat=bpy.data.objects[name+" Body"].active_material
    bs=next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    albedo=bs.inputs["Base Color"].links[0].from_node
    im=bpy.data.images.get(name+" Warm Tan Albedo")
    if im is None or not im.get("HIW portrait albedo"):
        previous=im
        im=bpy.data.images.load(str(original),check_existing=False)
        if previous: previous.name=name+" Earlier Skin Grade"
        im.name=name+" Warm Tan Albedo"
        if max(im.size)>2048: im.scale(2048,2048)
        a=np.empty((im.size[1],im.size[0],4),np.float32)
        im.pixels.foreach_get(a.ravel())
        rgb=a[:,:,:3]
        # Retain lip, ear, cheek and nail pigmentation across the atlas.
        rgb[:]=np.clip(np.maximum(rgb,0)**1.01*[.89,.79,.70],0,1)
        im.pixels.foreach_set(a.ravel())
        im.update()
        im.pack()
        albedo.image=im
        if name=="Adam":
            master=bpy.data.objects[name+" MPFB Base"]
            master.hide_viewport=False
            bpy.context.view_layer.update()
            try: beard(name,1.7853)
            finally: master.hide_viewport=True
        im["HIW portrait albedo"]=True
    albedo.image=im
    bs.inputs["Roughness"].default_value=.53
    bs.inputs["Specular IOR Level"].default_value=.32
    # The brown iris has its own glossy surface and produces a catchlight under the portrait key.
    iris=bpy.data.objects[name+" Eyes"].active_material
    eye_bs=next(n for n in iris.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    eye_bs.inputs["Roughness"].default_value=.19
    detail=bpy.data.images.get(name+" Skin Detail")
    if detail is None:
        rgba=np.empty((im.size[1],im.size[0],4),np.float32)
        im.pixels.foreach_get(rgba.ravel())
        lum=rgba[:,:,:3].mean(axis=2).reshape(1024,2,1024,2).mean(axis=(1,3))
        low=sum(np.roll(lum,offset,axis) for axis in (0,1) for offset in (-3,3))*.25
        micro=np.clip((lum-low)/(lum+.08),-.18,.18)
        dx=np.roll(micro,-1,1)-np.roll(micro,1,1)
        dy=np.roll(micro,-1,0)-np.roll(micro,1,0)
        tangent=np.stack((-1.5*dx,-1.5*dy,np.ones_like(micro)),axis=2)
        tangent/=np.linalg.norm(tangent,axis=2)[:,:,None]
        pixels=np.ones((1024,1024,4),np.float32)
        pixels[:,:,:3]=.5+.5*tangent
        detail=bpy.data.images.new(name+" Skin Detail",1024,1024,alpha=False)
        detail.colorspace_settings.name="Non-Color"
        detail.pixels.foreach_set(pixels.ravel())
        detail.update()
        detail.pack()
        node=mat.node_tree.nodes.new("ShaderNodeTexImage")
        node.image=detail
        normal=mat.node_tree.nodes.new("ShaderNodeNormalMap")
        normal.inputs["Strength"].default_value=.32
        mat.node_tree.links.new(node.outputs["Color"],normal.inputs["Color"])
        mat.node_tree.links.new(normal.outputs["Normal"],bs.inputs["Normal"])


def finish_portrait(name):
    scene=bpy.data.scenes["HIW "+name]
    if scene.get("HIW portrait finish"): return
    for obj in scene.objects:
        if not obj.get("HIW runtime") or obj.type!="MESH" or not obj.data.shape_keys: continue
        keys=obj.data.shape_keys.key_blocks
        base=relative_coords(keys[0])
        for label,strength in (("Smile",.66),("Happy",.80)):
            if label in keys:
                p=base+strength*(relative_coords(keys[label])-base)
                keys[label].data.foreach_set("co",p.astype(np.float32).ravel())
    # Thicken each brow about its curved centerline to retain tapered tails and make the frown legible.
    brow=scene.objects[name+" Brows"]
    keys=brow.data.shape_keys.key_blocks
    base=relative_coords(keys[0])
    offset=np.zeros_like(base)
    for v,(x,y,z) in enumerate(base):
        section=(np.abs(base[:,0]-x)<.004)
        center=.5*(base[section,2].min()+base[section,2].max())
        offset[v,2]=(z-center)*(.47 if name=="Eve" else .24)
    for key in keys:
        key.data.foreach_set("co",(relative_coords(key)+offset).astype(np.float32).ravel())
    brow.data.vertices.foreach_set("co",(base+offset).astype(np.float32).ravel())
    brow.data.update()
    scene["HIW portrait finish"]=1


def revise_face(name):
    update_geometry(name)
    update_skin(name)
    finish_portrait(name)

