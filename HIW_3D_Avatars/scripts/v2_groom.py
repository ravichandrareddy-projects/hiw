"""Surface-following crown groom and final close-up material calibration."""
from math import pi, sin, cos
from pathlib import Path
import random
import runpy
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

HERE=Path(__file__).resolve().parent
CHAR=runpy.run_path(str(HERE/"v2_character.py"))
MOVE=runpy.run_path(str(HERE/"v2_motion.py"))


def groom(scene,name,hair,eyes):
    rng=random.Random(337 if name=="Adam" else 781)
    base=CHAR["coordinates"](hair.data.vertices)
    surface=BVHTree.FromPolygons(base.tolist(),[p.vertices[:] for p in hair.data.polygons])
    near=KDTree(len(base))
    for i,p in enumerate(base): near.insert(p,i)
    near.balance()
    zeye=CHAR["coordinates"](eyes.data.vertices)[:,2].mean()
    center=Vector((0.,-.042 if name=="Adam" else -.030,zeye+.022))
    verts,faces,colors,anchors=[],[],[],[]
    for bunch in range(122):
        side=rng.choice((-1,1))
        phi=rng.uniform(-.62,1.86)
        theta=rng.uniform(.11,.58)
        reach=rng.uniform(.58,1.03)
        sweep=rng.uniform(.32,1.04) if name=="Adam" else rng.uniform(.67,1.55)
        for strand in range(rng.randint(2,5)):
            tint=rng.uniform(.36,.97)
            color=(.067*tint,.031*tint,.015*tint,1) if name=="Eve" else (.048*tint,.026*tint,.016*tint,1)
            phi0=phi+rng.uniform(-.024,.024)
            theta0=theta+rng.uniform(-.022,.022)
            strand_width=rng.uniform(.00016,.00034)
            samples=[]
            for k in range(15):
                t=k/14
                angle=side*(phi0+sweep*t+.10*sin(pi*t))
                polar=theta0+reach*t
                ray=Vector((.085*sin(polar)*sin(angle),-.11*sin(polar)*cos(angle),.115*cos(polar))).normalized()
                hit,norm,idx,_=surface.ray_cast(center+ray*.4,-ray,.40)
                if hit is None or (hit-center).dot(ray)<.045: break
                if norm.dot(ray)<0: norm.negate()
                if samples and (hit-samples[-1][0]).length>.020: break
                samples.append((hit,norm))
            if len(samples)<5: continue
            start=len(verts)
            for k,(p,norm) in enumerate(samples):
                t=k/(len(samples)-1)
                direction=(samples[min(k+1,len(samples)-1)][0]-samples[max(0,k-1)][0]).normalized()
                perp=direction.cross(norm).normalized()
                half=strand_width*(.10+.90*sin(pi*t)**.62)
                loc=p+norm*(.00038+.00048*sin(pi*t))
                idx=near.find(p)[1]
                for side_edge in (-1,1):
                    verts.append(tuple(loc+side_edge*half*perp))
                    colors.append(color)
                    anchors.append(idx)
                a=start+2*k
                if k: faces.append((a-2,a-1,a+1,a))
    mesh=bpy.data.meshes.new(name+" Crown strands")
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name+" Crown strands",mesh)
    scene.collection.objects.link(obj)
    obj.parent=hair.parent
    obj.matrix_parent_inverse=hair.matrix_parent_inverse.copy()
    obj.matrix_basis=hair.matrix_basis.copy()
    obj["HIW runtime"]=True
    obj["HIW part"]="Crown strands"
    for g in hair.vertex_groups: obj.vertex_groups.new(name=g.name)
    for i,anchor in enumerate(anchors):
        for g in hair.data.vertices[anchor].groups:
            if g.weight>.00001: obj.vertex_groups[g.group].add([i],g.weight,"REPLACE")
    mod=obj.modifiers.new("Groom skin","ARMATURE")
    mod.object=hair.parent
    if hair.data.shape_keys:
        obj.shape_key_add(name="Basis")
        for key in list(hair.data.shape_keys.key_blocks)[1:]:
            delta=CHAR["coordinates"](key.data)-base
            CHAR["shape"](obj,key.name,np.array(verts)+delta[anchors])
    layer=mesh.color_attributes.new(name="Strand pigment",type="FLOAT_COLOR",domain="POINT")
    layer.data.foreach_set("color",np.array(colors,np.float32).ravel())
    mat=bpy.data.materials.new(name+" Fine hair")
    mat.use_nodes=True
    obj.data.materials.append(mat)
    bs=CHAR["shader"](obj)
    color_node=mat.node_tree.nodes.new("ShaderNodeVertexColor")
    color_node.layer_name=layer.name
    mat.node_tree.links.new(color_node.outputs["Color"],bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value=.70
    bs.inputs["Specular IOR Level"].default_value=.13
    uv=mesh.uv_layers.new(name="Groom UV")
    for poly in mesh.polygons:
        for i,coord in zip(poly.loop_indices,((0,0),(1,0),(1,1),(0,1))): uv.data[i].uv=coord
    for poly in mesh.polygons: poly.use_smooth=True


def calibrate(scene,name):
    bpy.context.window.scene=scene
    hair=MOVE["actor"](scene,"Hair")
    eyes=MOVE["actor"](scene,"Eyes")
    iris=CHAR["shader"](eyes)
    iris.inputs["Coat Weight"].default_value=0
    iris.inputs["Specular IOR Level"].default_value=.055
    iris.inputs["Roughness"].default_value=.42
    image=bpy.data.images.load(str(CHAR["PACK"]/"eyes/materials/brown_eye.png"),check_existing=False)
    image.pack()
    iris.inputs["Base Color"].links[0].from_node.image=image
    tear=next(n for n in eyes.data.materials[1].node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    tear.inputs["Base Color"].default_value=(.11,.09,.08,1.)
    tear.inputs["Alpha"].default_value=.006
    tear.inputs["Roughness"].default_value=.13
    mat=CHAR["shader"](hair)
    mat.inputs["Roughness"].default_value=.68
    mat.inputs["Specular IOR Level"].default_value=.105
    groom(scene,name,hair,eyes)
    # Add pigment and soft contact colour in the tear trough, ala, lip seam and cheek fold.
    body=MOVE["actor"](scene,"Body")
    bs=CHAR["shader"](body)
    tex=bs.inputs["Base Color"].links[0].from_node
    im=tex.image
    pixels=np.empty((2048,2048,4),np.float32)
    im.pixels.foreach_get(pixels.ravel())
    eyes_xyz=CHAR["coordinates"](eyes.data.vertices)
    z0=eyes_xyz[:,2].mean()
    front_y=eyes_xyz[:,1].min()
    scale=1. if name=="Adam" else .92
    mask=CHAR["coordinates"](body.data.vertices)[:,2]>z0-.145
    paint=np.ones((1024,1024,3),np.float32)
    for yy,xx,p,_ in CHAR["SURFACES"]["uv_fragments"](body.data,1024,mask):
        x=np.abs(p[:,0])/scale
        z=(p[:,2]-z0)/scale
        front=np.clip((front_y+.053-p[:,1])/.028,0,1)
        def spot(cx,cz,sx,sz):
            return np.exp(-((x-cx)/sx)**2-((z-cz)/sz)**2)*front
        orbit=spot(.030,-.008,.019,.007)
        canthus=spot(.015,-.001,.006,.004)
        nostril=spot(.010,-.050,.007,.0037)
        lips=spot(.009,-.074,.022,.007)
        fold=spot(.019-.28*(z+.050),-.058,.0045,.014)
        shade=1-.10*orbit-.09*canthus-.23*nostril-.06*fold
        paint[yy,xx]=shade[:,None]*np.stack((1+.08*lips,1-.11*lips-.018*orbit,1-.092*lips),axis=1)
    pixels[:,:,:3]*=paint.repeat(2,0).repeat(2,1)
    tex.image=CHAR["painted_image"](name+" Portrait color",np.clip(pixels,0,1))
    scene["HIW V2 groom"]=True
