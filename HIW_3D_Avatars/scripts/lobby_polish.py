"""Original ponytail, a softer rest face and connected stance for the HIW lobby."""
from math import sin,cos,pi,sqrt
from pathlib import Path
import runpy
import bpy
import numpy as np
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[1]
L=runpy.run_path(str(ROOT/'scripts/lobby.py'))
M=L['motion']
actor=L['actor']
coords=L['coords']
shape=L['shape']
TAU=2*pi

def smooth(x):
    x=np.clip(x,0.,1.)
    return x*x*(3-2*x)

def rest_face(scene):
    # Move the resting corners and malar region together. Keep lip contact and
    # preserve the existing extremes for smiles and intentional frowns.
    for part in ('Body','Brows'):
        o=actor(scene,part)
        keys=o.data.shape_keys.key_blocks
        p=coords(keys[0].data)
        x,y,z=p.T
        lift=coords(keys['Brow_Raise'].data)-p
        arch=(.23+.27*np.exp(-((abs(x)-.029)/.012)**2))[:,None]*lift
        smile=np.zeros_like(p)
        if part=='Body':
            smile=.49*(coords(keys['Smile'].data)-p)
            cheek=np.exp(-((abs(x)-.042)/.021)**2-((z-1.435)/.018)**2)*smooth((-y-.063)/.04)
            chin=np.exp(-((abs(x)-.035)/.023)**2-((z-1.397)/.024)**2)*smooth((-y-.041)/.045)
            arch[:,0]-=.0024*np.sign(x)*chin
            arch[:,1]-=.0015*cheek
            arch[:,2]+=.0012*cheek+.0016*chin
        for k in keys:
            f={'Smile':.19,'Happy':.03,'Serious':0.,'Frustrated':0.,'Tired':.42,'Acknowledge':.63}.get(k.name,1.)
            k.data.foreach_set('co',(coords(k.data)+arch+f*smile).astype('f').ravel())
        o.data.vertices.foreach_set('co',coords(keys[0].data).ravel())
        o.data.update()


def fittings(s,name):
    tee=actor(s,'Training Tee')
    if name=='Eve':
        keys=tee.data.shape_keys.key_blocks
        boundary=set()
        for face in tee.data.polygons:boundary.symmetric_difference_update(face.edge_keys)
        p=coords(keys[0].data)
        indices=[i for i in {i for e in boundary for i in e} if p[i,2]>1.25 and abs(p[i,0])<.12]
        for k in keys:
            a=coords(k.data)
            for i in indices:
                t=float(smooth((p[i,1]+.053)/.048))
                a[i,0]*=1-.22*t
                a[i,1]-=.007*t
                a[i,2]-=.014*t
            k.data.foreach_set('co',a.ravel())
        tee.data.vertices.foreach_set('co',coords(keys[0].data).ravel())
        tee.data.update()
    # No calf influence on the heel or sole. Blend only along the ankle cuff.
    for part in ('Trainers','Joggers','Training Tee'):
        o=actor(s,part)
        for v in o.data.vertices:
            x,y,z=v.co
            side='l' if x>0 else 'r'
            if part=='Trainers':
                goal={'foot_'+side:1.}
                blend=1.-float(smooth((z-.087)/.050))
            elif part=='Joggers' and z<.655:
                knee=M['actor'](s,'Skeleton').data.bones['calf_'+side].head_local.z
                thigh=float(smooth((z-knee+.105)/.21))
                goal={'thigh_'+side:thigh,'calf_'+side:1.-thigh}
                blend=1.-float(smooth((z-.55)/.105))
            else:
                # Blend both sides of the waist seam onto the same pelvic belt.
                pelvis=actor(s,'Skeleton').data.bones['pelvis'].head_local.z
                z0=pelvis+.045
                blend=1-float(smooth((abs(z-z0)-.025)/.085))
                spine=.31+.18*np.clip((z-z0)/.065,-1.,1.)
                goal={'pelvis':1-spine,'spine_01':spine}
            if blend<=0:continue
            weights={o.vertex_groups[group.group].name:group.weight*(1-blend) for group in v.groups}
            for g,w in goal.items():weights[g]=weights.get(g,0)+blend*w
            for g,w in weights.items():
                group=o.vertex_groups.get(g)
                if not group:group=o.vertex_groups.new(name=g)
                if w<.0001:group.remove([v.index])
                else:group.add([v.index],float(w),'REPLACE')

def step(rig,u,run):
    # One continuous in-place stride. Constant stance travel, smooth return,
    # opposite arm swing and pelvis rotation, all evaluated on the same phase.
    t=u*TAU
    phase=.395 if run else .575
    stride=.372 if run else .354
    swing=cos(t-pi*(phase-.5))
    weight=cos(t-pi*phase)
    shift=(.021 if run else .033)*weight
    roll=1.34*weight
    twist=(-6.5 if run else -4.6)*swing
    z=(-.035 if run else -.020)+(-.026 if run else .014)*cos(2*t-TAU*phase)
    q=M['rotation'](0,roll,twist)
    bones=rig.data.bones
    pivot=bones['pelvis'].head_local
    gait={'twist':twist,'elbow':.88 if run else .39}
    for side,sign in [('l',1),('r',-1)]:
        v=(u+(0 if sign>0 else .5))%1.
        a,b,c=[bones[g+'_'+side].head_local for g in ('thigh','calf','foot')]
        if v<=phase:
            travel=stride*(v/phase-.5)
            height=pitch=0.
        else:
            w=(v-phase)/(1-phase)
            travel=stride*(.5-w+sin(TAU*w)/(TAU*phase))
            height=(.185 if run else .081)*sin(pi*w)**2*(1+.27*cos(pi*w))
            pitch=(33 if run else 18)*sin(pi*w)**2*(1+1.45*cos(pi*w))
        target=Vector((sign*(.077+.018*height),c.y+travel,c.z+height))
        start=pivot+Vector((shift,0,0))+q@(a-pivot)
        d=target-start
        reach=(b-a).length+(c-b).length-.003
        z=min(z,sqrt(max(0.,reach**2-d.x**2-d.y**2))+d.z)
        gait[side]=dict(foot=target,arm=sign*(.68 if run else .39)*swing,angle=M['rotation'](pitch))
    gait['body']=(Vector((shift,0,z)),q,6 if run else 2,0.,weight)
    return gait

def animate(s,name,clearance=.12):
    rig=actor(s,'Skeleton')
    ad=rig.animation_data
    ad.action=None
    for tr in ad.nla_tracks:tr.mute=True
    for p in rig.pose.bones:p.matrix_basis=Matrix.Identity(4)
    hair=rig.pose.bones['hair_follow']
    rest=hair.bone.matrix_local.to_quaternion()
    for label,duration in {**L['LENGTHS'],'Walking':28,'Jogging':20}.items():
        tr=ad.nla_tracks[label]
        tr.strips.remove(tr.strips[0])
        ad.action=bpy.data.actions.new(name+' linked '+label)
        walking=label in ('Walking','Jogging')
        for f in range(0,duration+1,1 if walking else 4):
            u=f/duration
            cue=list(L['cue'](label,u,duration,.18 if name=='Eve' else -.08))
            cue[1]=.9*cue[1]+.014*cue[2]
            gait=step(rig,u,label=='Jogging') if walking else None
            M['posture'](rig,name,'Idle_Settle',1+f,duration,clearance,cue,True,gait)
            lag=L['direction'](label,(u-5/duration)%1)-cue[2]
            sway=1.08*sin(2*pi*u)+.32*sin(6*pi*u)+lag*1.25-cue[4]*.5-1.9*cue[1]
            nod=1.3*cue[0]-.42*cue[3]
            if walking:sway,nod=4*sin(TAU*u-.9),5*sin(2*TAU*u-.6)
            swing=M['rotation'](nod,sway*(1.25 if name=='Eve' else .6),-.35*lag)
            M['key_rotation'](hair,rest.inverted()@swing@rest,1+f)
        action=ad.action
        ad.action=None
        tr.strips.new(label,1,action).name=label
    ad.nla_tracks['Idle_Look_Around'].mute=False
    s.frame_end=205
    s.frame_set(1)

def save(s,name):
    path=ROOT.parent/'build/hiw-lobby-backup'/(name+'-linked.blend')
    bpy.data.libraries.write(str(path),{s},compress=True,fake_user=True)
    print(name,path.stat().st_size)

def athletic_fit(s):
    # Preserve every fitted shape key, including wardrobe ease. Use the
    # undeformed knee and ankle centres so the pole stays inside the garment.
    for part in ['Joggers','Training Tee','Trainers']:
        obj=actor(s,part)
        keys=obj.data.shape_keys.key_blocks if obj.data.shape_keys else []
        p=coords(obj.data.vertices)
        x,y,z=p.T
        ax=abs(x)
        d=np.zeros_like(p)
        if part=='Joggers':
            center=np.interp(z,[.075,.16,.25,.34,.42,.48,.55,.64,.72],[.166,.162,.157,.153,.136,.124,.116,.100,.091])
            inset=np.interp(z,[.07,.14,.24,.34,.4,.48,.54,.62,.71],[.002,.004,.008,.011,.005,-.004,-.005,-.003,0])
            trim=np.interp(z,[.075,.15,.26,.35,.45,.55,.65,.73],[.06,.10,.17,.19,.145,.17,.185,.10])
            leg=1-smooth((z-.620)/.145)
            d[:,0]=-np.sign(x)*(trim*(ax-center)+inset)*leg
            d[:,1]=-(y+.048)*leg*(trim*.84)
            d[:,0]-=.081*x*(1-leg)
            d[:,1]-=(y+.025)*(.11*(1-leg))
        if part=='Trainers':
            d[:,0]=-.095*(x-np.sign(x)*.169)
            d[:,1]=-.063*(y+.030)
        if part=='Training Tee':
            trunk=1-smooth((ax-.124)/.052)
            front=smooth((-y-.055)/.071)
            waist=np.exp(-((z-1.015)/.103)**2)
            d[:,0]-=x*(.081*(1-smooth((z-.892)/.17))+.066*waist*trunk)
            d[:,1]-=(y+.025)*(.11*(1-smooth((z-.904)/.122))+.083*waist*trunk)
            # Shape the sports top over the chest and ease the seam under it.
            bust=np.exp(-((ax-.070)/.055)**2-((z-1.164)/.054)**2)
            d[:,1]+=front*trunk*(.006*np.exp(-((z-1.096)/.037)**2)-.012*bust)
            d[:,2]+=front*trunk*.010*np.exp(-((z-1.15)/.065)**2)
            edges={}
            for e in obj.data.edges:
                a,b=e.vertices
                edges.setdefault(a,[]).append(b);edges.setdefault(b,[]).append(a)
            for _ in range(3):
                q=p+d
                for i,ids in edges.items():
                    if 1.078<z[i]<1.264 and front[i]>.02:
                        d[i]+=.27*front[i]*trunk[i]*(q[ids].mean(0)-q[i])
        for k in keys:
            k.data.foreach_set('co',(coords(k.data)+d).astype('f').ravel())
        obj.data.vertices.foreach_set('co',(p+d).astype('f').ravel())
        obj.data.update()

def revise_eve():
    """Rebuild on a new local copy, leaving the earlier lobby scene alone."""
    path=ROOT.parent/'build/hiw-lobby-backup/Eve-authored.blend'
    with bpy.data.libraries.load(str(path),link=False) as (_,dst):
        dst.scenes=['HIW Eve Lobby']
    s=dst.scenes[0]
    bpy.context.window.scene=s
    s.name='HIW Eve Motion'
    rest_face(s)
    fittings(s,'Eve')
    athletic_fit(s)
    animate(s,'Eve',.093)
    clean_lines(s)
    refine_face(s)
    s['HIW hairstyle']='Original ponytail'
    save(s,'Eve')
    return s

def clean_lines(s):
    rig=actor(s,'Skeleton')
    for tr in rig.animation_data.nla_tracks:tr.mute=tr.name!='Idle_Neutral'
    s.frame_set(1)
    bpy.context.view_layer.update()
    for part in ['Joggers','Training Tee']:
        o=actor(s,part)
        keys=o.data.shape_keys.key_blocks
        rest=coords(keys[0].data)
        p=coords(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.vertices)
        x,y,z=p.T
        d=np.zeros_like(p)
        # Fit in the actual standing pose. Undo skinning for each displacement,
        # so every wardrobe shape and every action gets the same correction.
        mats={g.index:np.array((rig.pose.bones[g.name].matrix@rig.data.bones[g.name].matrix_local.inverted()).to_3x3()) for g in o.vertex_groups if g.name in rig.data.bones}
        if part=='Joggers':
            levels=[.07,.15,.23,.30,.355,.405,.45,.50,.56,.62,.69,.745]
            cx=np.interp(z,levels,[.095,.095,.095,.095,.095,.095,.095,.095,.095,.095,.092,.087])
            cy=np.interp(z,levels,[-.025,-.026,-.026,-.027,-.030,-.037,-.043,-.045,-.046,-.046,-.040,-.031])
            cy+=np.sign(x)*.006*(1-smooth(z/.5))
            rx=np.interp(z,levels,[.034,.036,.039,.042,.044,.046,.049,.053,.059,.067,.076,.082])
            ry=np.interp(z,levels,[.041,.042,.046,.050,.052,.054,.056,.060,.067,.074,.084,.096])
            angle=np.arctan2((y-cy)/ry,(abs(x)-cx)/rx)
            fade=1-smooth((z-.645)/.103)
            d[:,0]=fade*(np.sign(x)*(cx+rx*np.cos(angle))-x)
            d[:,1]=fade*(cy+ry*np.sin(angle)-y)
            # Soft matte technical knit without the old folded denim normal map.
            mat=bpy.data.materials.new('Eve | Smooth charcoal track pants')
            mat.use_nodes=True
            o.data.materials[0]=mat
            bs=L['shader'](o)
            bs.inputs['Roughness'].default_value=.83
            bs.inputs['Specular IOR Level'].default_value=.17
            tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
            tex.location=(-395,145)
            tex.image=im=bpy.data.images.new('Eve | Charcoal interlock',width=1024,height=1024,alpha=False)
            v,u=np.indices((1024,1024))
            grey=32+1.4*np.cos(pi*(u+v))+1.2*np.sin(pi*.5*v)
            pixels=np.ones((1024,1024,4),'f')
            pixels[:,:,:3]=grey[:,:,None]*np.array([.89,.97,1.09])/255.
            im.pixels.foreach_set(pixels.ravel());im.update();im.pack()
            mat.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        else:
            ax=abs(x)
            front=smooth((-y-.06)/.054)*(1-smooth((ax-.090)/.060))
            height=smooth((z-1.028)/.078)*(1-smooth((z-1.22)/.071))
            # One smooth sports-top curve over the rib cage, rounded over each side.
            target=-.128+.030*(ax/.128)**2-.035*np.exp(-((z-1.164)/.073)**2)
            target-=.018*np.exp(-((ax-.075)/.054)**2-((z-1.168)/.062)**2)
            d[:,1]=.83*(target-y)*height*front
            d[:,0]-=x*.036*np.exp(-((z-1.035)/.099)**2)*(1-smooth((ax-.13)/.044))
            for node in o.active_material.node_tree.nodes:
                if node.type=='NORMAL_MAP':node.inputs['Strength'].default_value=.16
        for i,pt in enumerate(o.data.vertices):
            if not np.any(d[i]):continue
            mat=sum(mats[g.group]*g.weight for g in pt.groups if g.group in mats)
            d[i]=np.linalg.solve(mat,d[i])
        for k in keys:k.data.foreach_set('co',(coords(k.data)+d).astype('f').ravel())
        o.data.vertices.foreach_set('co',(rest+d).astype('f').ravel())
        o.data.update()
    # Define the brow and lash fringe without disturbing the blink cage.
    for part in ('Brows','Lashes'):
        bs=L['shader'](actor(s,part))
        tex=bs.inputs['Base Color'].links[0].from_node
        src=tex.image
        w,h=src.size
        rgba=np.empty(w*h*4,'f')
        src.pixels.foreach_get(rgba)
        a=rgba.reshape(-1,4)
        a[:,:3]*=.62
        a[:,3]=np.minimum(1,a[:,3]**.74*1.26)
        im=bpy.data.images.new('Eve | Defined '+part,width=w,height=h,alpha=True)
        im.pixels.foreach_set(rgba);im.update();im.pack()
        for node in actor(s,part).active_material.node_tree.nodes:
            if node.type=='TEX_IMAGE' and node.image==src:node.image=im
    for tr in rig.animation_data.nla_tracks:tr.mute=tr.name!='Idle_Look_Around'
    s.frame_set(1)

def refine_face(s):
    # Carry the same transformation through the entire blink, gaze and
    # expression cage so eyelids and lashes stay together.
    for part in ('Body','Lashes','Eyes','Brows'):
        obj=actor(s,part)
        keys=obj.data.shape_keys.key_blocks
        base=coords(keys[0].data)
        x,y,z=base.T
        a=abs(x)
        sign=np.sign(x)
        front=smooth((-y-.04)/.046)
        eye=smooth((.031-abs(z-1.475))/.014)*smooth((.035-abs(a-.030))/.014)*front
        if part in ('Eyes','Lashes'):eye=np.ones(len(a))
        delta=np.zeros_like(base)
        delta[:,0]=sign*(a-.029)*.10*eye
        delta[:,2]=(z-1.475)*.125*eye
        if part=='Body':
            jaw=np.exp(-((z-1.411)/.036)**2)*front*smooth((a-.020)/.032)
            delta[:,0]-=.0056*sign*jaw
            delta[:,2]+=.0044*front*np.exp(-((z-1.383)/.020)**2)
            muzzle=np.exp(-((z-1.414)/.018)**2-(x/.035)**4)*front
            delta[:,1]+=.0028*muzzle
            delta[:,0]-=x*.061*muzzle
            delta[:,2]-=(z-1.414)*.115*muzzle
            nose=np.exp(-((z-1.441)/.016)**2-(x/.017)**2)*smooth((-y-.115)/.02)
            delta[:,0]-=x*.173*nose
            delta[:,1]+=.0032*nose
            delta[:,2]+=.0016*nose
            cheek=np.exp(-((a-.043)/.019)**2-((z-1.443)/.026)**2)*front
            delta[:,1]-=.002*cheek
        if part=='Brows':
            delta[:,2]=.0042*np.exp(-((a-.016)/.009)**2)-.0039*np.exp(-((a-.031)/.012)**2)+.003*np.exp(-((a-.049)/.009)**2)
            delta[:,1]=-.0015
            delta[:,0]=sign*.0013
        for k in keys:k.data.foreach_set('co',(coords(k.data)+delta).astype('f').ravel())
        obj.data.vertices.foreach_set('co',(base+delta).astype('f').ravel())
        obj.data.update()
        if part=='Body':
            # Vertex pigment multiplies the full original 2K skin atlas.
            lip=np.exp(-((z-1.414)/.0077)**4-(x/.022)**4)*smooth((-y-.121)/.008)
            liner=np.exp(-((z-1.481)/.0048)**2-((a-.032)/.018)**4)*front
            c=np.ones((len(x),4),'f')
            c[:,0]-=.12*lip+.46*liner
            c[:,1]-=.51*lip+.072*cheek+.54*liner
            c[:,2]-=.38*lip+.052*cheek+.51*liner
            attr=obj.data.color_attributes.new(name='Skin pigment',type='FLOAT_COLOR',domain='POINT')
            attr.data.foreach_set('color',c.ravel())
            tree=obj.active_material.node_tree
            bs=L['shader'](obj)
            color=bs.inputs['Base Color']
            src=color.links[0].from_socket
            vert=tree.nodes.new('ShaderNodeVertexColor')
            vert.layer_name=attr.name
            mix=tree.nodes.new('ShaderNodeMixRGB')
            mix.blend_type='MULTIPLY'
            mix.inputs[0].default_value=1
            tree.links.new(src,mix.inputs[1]);tree.links.new(vert.outputs[0],mix.inputs[2]);tree.links.new(mix.outputs[0],color)
            vert.location=(-580,510);mix.location=(-220,330)
        if part=='Eyes':
            bs=L['shader'](obj)
            bs.inputs['Roughness'].default_value=.20
            bs.inputs['Specular IOR Level'].default_value=.32

if __name__=='__main__':
    revise_eve()
