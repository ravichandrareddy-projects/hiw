"""Paint HIW training apparel in UV space and tailor the two shoe/sock meshes."""
import bpy
import numpy as np
from mathutils import Vector

def components(mesh):
    parent=list(range(len(mesh.vertices)))
    def root(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]]
            i=parent[i]
        return i
    for edge in mesh.edges:
        a,b=edge.vertices
        parent[root(a)]=root(b)
    groups={}
    for i in range(len(parent)):
        groups.setdefault(root(i),[]).append(i)
    return sorted(groups.values(),key=len,reverse=True)

def uv_fragments(mesh, size, allowed):
    uv=mesh.uv_layers.active.data
    mesh.calc_loop_triangles()
    coords=np.array([v.co[:] for v in mesh.vertices])
    for tri in mesh.loop_triangles:
        a,b,c=tri.vertices
        if not allowed[a]:
            continue
        pixels=np.array([uv[i].uv[:] for i in tri.loops])*size-.5
        (x0,y0),(x1,y1),(x2,y2)=pixels
        left,bottom=np.maximum(0,np.floor(pixels.min(axis=0)).astype(int))
        right,top=np.minimum(size-1,np.ceil(pixels.max(axis=0)).astype(int))
        det=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(det)<1e-6 or left>right or bottom>top:
            continue
        yy,xx=np.mgrid[bottom:top+1,left:right+1]
        u=((y1-y2)*(xx-x2)+(x2-x1)*(yy-y2))/det
        v=((y2-y0)*(xx-x2)+(x0-x2)*(yy-y2))/det
        w=1-u-v
        ok=(u>=-1e-6)&(v>=-1e-6)&(w>=-1e-6)
        if not ok.any():
            continue
        pos=u[ok,None]*coords[a]+v[ok,None]*coords[b]+w[ok,None]*coords[c]
        yield yy[ok],xx[ok],pos,a


def kit_texture(name,height):
    obj=bpy.data.objects[name+" Kit"]
    mesh=obj.data
    size=1024
    colors=np.ones((size,size,4),dtype=np.float32)
    colors[:,:,:3]=[.012,.016,.021]
    valid=np.zeros((size,size),bool)
    parts=components(mesh)
    shirt=np.zeros(len(mesh.vertices),bool)
    shirt[parts[0]]=True
    slate=np.array([.039,.050,.055])
    jade=np.array([.009,.25,.132])
    pale=np.array([.39,.76,.60])
    bones=bpy.data.objects[name+" Skeleton"].data.bones
    width=bones["upperarm_l"].head_local.x
    for yy,xx,coords,a in uv_fragments(mesh,size,np.ones_like(shirt)):
        x,y,z=(coords/height).T
        side=np.abs(coords[:,0])/width
        if shirt[a]:
            shade=np.tile(slate,(len(z),1))
            edge=.92+.12*np.clip((.78-z)/.23,0,1)
            panel=(side>edge)&(z<.778)&(z>.54)
            shade[panel]=[.018,.067,.057]
            piping=(np.abs(side-edge)<.012)&(z>.547)&(z<.756)
            sleeve=(side>1.39)&(z>.650)
            shade[piping|sleeve]=jade
            # Three small embroidered bars over the left chest.
            markx=(x-.057)+.53*(z-.78)
            mark=(y<-.02)&(abs(z-.778)<.005)&(markx>-.012)&(markx<.012)&(np.mod(markx+.012,.008)<.004)
            shade[mark]=pale
        else:
            shade=np.tile([.013,.017,.023],(len(z),1))
            stripe=(side>.89)&(z>.23)&(z<.48)
            shade[stripe]*=1.18
            shade[z<.066]*=.71
        weave=1+.025*np.sin(xx*2.9+yy*.75)+.018*np.cos(yy*2.7-xx*.40)
        colors[yy,xx,:3]=shade*weave[:,None]
        valid[yy,xx]=True
    for _ in range(6):
        for axis in (0,1):
            for delta in (-1,1):
                neighbor=np.roll(valid,delta,axis)
                fill=neighbor & ~valid
                colors[fill]=np.roll(colors,delta,axis)[fill]
                valid[fill]=True
    im=bpy.data.images.new(name+" Kit Albedo",width=size,height=size,alpha=False)
    im.pixels.foreach_set(colors.ravel())
    im.update()
    im.pack()
    mat=obj.active_material
    tree=mat.node_tree
    for node in list(tree.nodes):
        if node.type=="VERTEX_COLOR":
            tree.nodes.remove(node)
    for attr in list(mesh.color_attributes):
        mesh.color_attributes.remove(attr)
    bs=next(n for n in tree.nodes if n.type=="BSDF_PRINCIPLED")
    tex=tree.nodes.new("ShaderNodeTexImage")
    tex.image=im
    tree.links.new(tex.outputs["Color"],bs.inputs["Base Color"])
    # Shorten the socks inside the cuff, using only their separate connected shells.
    shoes=bpy.data.objects[name+" Trainers"].data
    for shell in components(shoes)[2:]:
        zmin=min(shoes.vertices[i].co.z for i in shell)
        for i in shell:
            v=shoes.vertices[i]
            v.co.z=zmin+(v.co.z-zmin)*.42
    shoes.update()


def beard(name,height):
    body=bpy.data.objects[name+" MPFB Base"]
    mesh=body.data
    tex=next(n.image for n in body.active_material.node_tree.nodes if n.type=="TEX_IMAGE")
    size=tex.size[0]
    pixels=np.empty(len(tex.pixels),np.float32)
    tex.pixels.foreach_get(pixels)
    pixels=pixels.reshape(size,size,4)
    # Read the shaped surface to locate the jaw and upper lip in the painted skin UV.
    dg=bpy.context.evaluated_depsgraph_get()
    visible=body.evaluated_get(dg).data
    allowed=np.array([v.co.z>height*.846 for v in visible.vertices])
    for yy,xx,coords,a in uv_fragments(visible,size,allowed):
        x,y,z=(coords/height).T
        chin=np.clip((.891+.29*np.abs(x)-z)/.015,0,1)*np.clip((z-.85)/.014,0,1)
        moustache=np.exp(-((z-.905)/.004)**2-(x/.014)**4)*.65
        mouth=np.exp(-((z-.8955)/.0075)**2-(x/.018)**4)
        band=np.maximum(chin,moustache)*(1-mouth)*np.clip((-y-.037)/.028,0,1)
        noise=np.mod(np.sin(xx*12.9898+yy*78.233)*43758.5453,1)
        density=band*(.05+.21*np.clip((noise-.58)/.34,0,1))
        pixels[yy,xx,:3]*=(1-density[:,None])
    tex.pixels.foreach_set(pixels.ravel())
    tex.update()
    tex.pack()

