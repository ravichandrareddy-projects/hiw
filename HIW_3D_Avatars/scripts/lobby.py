"""HIW lobby character authoring. Run in Blender on appended, local V2 copies."""
from pathlib import Path
from math import sin, cos, pi, exp, radians
import runpy

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
motion = runpy.run_path(str(ROOT/"scripts/v2_motion.py"))
character = runpy.run_path(str(ROOT/"scripts/v2_character.py"))
actor = motion["actor"]
coords = character["coordinates"]
shape = character["shape"]
shader = character["shader"]

LENGTHS = {
    "Idle_Neutral": 192, "Idle_Breathing": 224, "Idle_WeightShift_Left": 156,
    "Idle_WeightShift_Right": 164, "Idle_Look_Left": 124, "Idle_Look_Right": 136,
    "Idle_Look_Around": 204, "Idle_Head_Tilt": 112, "Idle_Hand_Adjustment": 116,
    "Idle_Finger_Movement": 100, "Idle_Wrist_Adjustment": 128, "Idle_Shoulder_Relax": 124,
    "Idle_Neck_Stretch": 180, "Idle_Relaxed": 216, "Reaction_Food": 64,
    "Reaction_Water": 68, "Reaction_Celebration": 84,
}


def beat(t, center, width):
    x=max(0.,1-abs(t-center)/width)
    return x*x*(3-2*x)


def direction(label,t):
    turn=beat(t,.47,.31)
    if label=="Idle_Look_Left": return 15*turn
    if label=="Idle_Look_Right": return -14*turn
    if label=="Idle_Look_Around": return 12*beat(t,.29,.22)-16*beat(t,.70,.23)
    return 1.2*sin(2*pi*t)


def cue(label,u,duration,phase):
    angle=2*pi*u
    inhale=sin(angle*max(1,round(duration/106))+phase+.13*sin(angle))
    pulse=beat(u,.48,.36)
    adjust=beat(u,.46,.28)
    shift=.35*sin(angle)
    pitch=tilt=shoulder=wrist=arm=curl=0.
    if label=="Idle_Breathing": inhale*=1.65
    if label.startswith("Idle_WeightShift"): shift=(1 if label.endswith("Left") else -1)*1.12*pulse
    if label=="Idle_Look_Around": pitch=-3*beat(u,.53,.2)
    if label=="Idle_Head_Tilt": tilt,pitch=6*pulse,2*adjust
    if label=="Idle_Hand_Adjustment": arm,wrist,curl=.84*adjust,11*pulse,.7*adjust
    if label=="Idle_Finger_Movement": curl=1.45*beat(u,.39,.20)+.85*beat(u,.68,.18)
    if label=="Idle_Wrist_Adjustment": wrist,arm=-17*adjust,.32*pulse
    if label=="Idle_Shoulder_Relax": shoulder=-3.1*beat(u,.29,.22)+1.7*beat(u,.65,.34)
    if label=="Idle_Neck_Stretch": tilt,pitch=8*beat(u,.32,.25)-7*beat(u,.72,.22),3*adjust
    if label=="Idle_Relaxed": shift,shoulder,tilt=.66*sin(angle),1.25*pulse,-2*adjust
    if label=="Reaction_Food": pitch,tilt=6*beat(u,.38,.23)-1.25*beat(u,.7,.2),2*pulse
    if label=="Reaction_Water": pitch,shoulder=-5*adjust,1.4*beat(u,.7,.24)
    if label=="Reaction_Celebration": arm,curl,shoulder,pitch=1.6*adjust,2.9*pulse,-3*adjust,-4*pulse
    return inhale,shift,direction(label,u),pitch,tilt,shoulder,wrist,arm,curl


def animate(scene,name):
    rig=actor(scene,"Skeleton")
    ad=rig.animation_data
    for tr in ad.nla_tracks: tr.mute=True
    long=name=="Eve"
    hair=rig.pose.bones["hair_follow"]
    rest=hair.bone.matrix_local.to_quaternion()
    for label,duration in LENGTHS.items():
        act=bpy.data.actions.new(name+" / "+label)
        ad.action=act
        for f in range(0,duration+1,4):
            u=f/duration
            stage=cue(label,u,duration,.18 if long else -.08)
            motion["posture"](rig,name,"Idle_Settle",1+f,duration,.145,stage)
            # Head acceleration leads the ends of the hair. The return arc trails the turn.
            lag=direction(label,max(0.,u-5/duration))-stage[2]
            sway=sin(2*pi*u)*.65+.27*sin(6*pi*u)+lag*1.08-stage[4]*.32
            swing=motion["rotation"](.85*stage[0]-.25*stage[3],sway*(1.2 if long else .6),-.3*lag)
            motion["key_rotation"](hair,rest.inverted()@swing@rest,1+f)
        ad.action=None
        tr=ad.nla_tracks.new()
        tr.name=label
        tr.strips.new(label,1,act).name=label
        tr.mute=label!="Idle_Look_Around"
    scene.frame_end=LENGTHS["Idle_Look_Around"]+1
    scene.frame_set(1)


def new_texture(node,label,factors):
    source=node.image
    w,h=source.size
    rgba=np.empty((h,w,4),np.float32)
    source.pixels.foreach_get(rgba.ravel())
    rgba[:,:,:3]*=factors
    image=bpy.data.images.new(label,width=w,height=h,alpha=source.channels==4)
    image.pixels.foreach_set(np.clip(rgba,0,1).ravel())
    image.update()
    image.pack()
    node.image=image


def groom(scene,name):
    long=name=="Eve"
    hair=actor(scene,"Hair")
    material=shader(hair)
    new_texture(material.inputs["Base Color"].links[0].from_node,name+" Ink black",
                (.36,.39,.46) if long else (.65,.69,.77))
    material.inputs["Roughness"].default_value=.59
    # Replace dense individual ribbons by tapered locks sampled from the fitted guides.
    guides=actor(scene,"Crown strands")
    shells=character["SURFACES"]["components"](guides.data)
    vertices=[]
    faces=[]
    colors=[]
    sources=[]
    for i,group in enumerate(shells[::6]):
        pairs=np.array(sorted(group)).reshape(-1,2)
        previous=None
        for j,(a,b) in enumerate(pairs[::2]):
            t=j/(len(pairs[::2])-1)
            left,right=[guides.data.vertices[int(v)].co for v in (a,b)]
            center=(left+right)*.5
            normal=guides.data.vertices[int(a)].normal
            offset=(right-left).normalized()*(.00007+.0013*(1-t)**.62)
            k=len(vertices)
            for sign in (-1,1):
                vertices.append(tuple(center+sign*offset+normal*(.00025+.00035*sin(t*pi))))
                sources.append(int(a))
                tone=(.013+.004*(i%4))*(.65 if sign==-1 else 1.)
                colors.append((tone*.79,tone*.68,tone*.63,1.))
            if previous is not None: faces.append((previous,previous+1,k+1,k))
            previous=k
    mesh=bpy.data.meshes.new(name+" Flyaways")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    cards=guides.copy()
    cards.data=mesh
    cards.name=name+" Hair cards"
    cards["HIW part"]="Hair cards"
    scene.collection.objects.link(cards)
    for group in guides.vertex_groups:
        cards.vertex_groups.new(name=group.name)
    for idx,v in enumerate(sources):
        for g in guides.data.vertices[v].groups:
            if g.weight>0: cards.vertex_groups[g.group].add([idx],g.weight,"REPLACE")
    color=mesh.color_attributes.new(name="Strand pigment",type="FLOAT_COLOR",domain="POINT")
    color.data.foreach_set("color",np.array(colors,np.float32).ravel())
    mesh.materials.append(guides.active_material.copy())
    uv=mesh.uv_layers.new(name="Ribbon")
    for face in mesh.polygons:
        face.use_smooth=True
        for loop,coord in zip(face.loop_indices,((0,0),(1,0),(1,1),(0,1))):
            uv.data[loop].uv=coord
    for o in (guides,actor(scene,"Teeth")):
        o["HIW runtime"]=False
        o.hide_render=True
        o.hide_viewport=True
    for o in (hair,cards):
        p=coords(o.data.vertices)
        x,y,z=p.T
        h=p[:,2].max()
        if not o.data.shape_keys: o.shape_key_add(name="Basis")
        tuft=np.clip((z-h+.067)/.060,0,1)*np.clip((.045-y)/.10,0,1)
        if long:
            tail=np.clip((1.491-z)/.257,0,1)**1.55*np.clip((y-.017)/.036,0,1)
            flow=.043*tail+.001*tuft
            style=np.column_stack((.13*x*tail,.012*tail,.060*tail))
        else:
            flow=.0042*tuft
            style=np.column_stack((.009*tuft,.002*tuft,.009*tuft))
        swing=np.column_stack((flow,.12*flow,np.zeros(len(p))))
        shape(o,"Sway_Left",p+swing)
        shape(o,"Sway_Right",p-swing)
        shape(o,"Hair_Style",p+style)


def finish(scene,name):
    bpy.context.window.scene=scene
    for obj in scene.objects:
        if obj.get("HIW runtime") and obj.type=="MESH":
            for poly in obj.data.polygons: poly.use_smooth=True
    body=actor(scene,"Body")
    skin=shader(body)
    new_texture(skin.inputs["Base Color"].links[0].from_node,name+" Chestnut",(.78,.69,.61))
    skin.inputs["Normal"].links[0].from_node.inputs["Strength"].default_value=.68
    for part in ("Brows","Lashes"):
        obj=actor(scene,part)
        node=shader(obj).inputs["Base Color"].links[0].from_node
        new_texture(node,name+" "+part+" pigment",(.43,.37,.33))
    # Apply the jaw and cheek refinement to every expression and blink in the same space.
    keys=body.data.shape_keys.key_blocks
    points=coords(keys[0].data)
    x,y,z=points.T
    eyes=coords(actor(scene,"Eyes").data.vertices)
    v=(z-eyes[:,2].mean())/(.92 if name=="Eve" else 1.)
    front=np.clip((eyes[:,1].min()+.075-y)/.036,0,1)
    jaw=np.exp(-((abs(x)-.044)/.022)**2-((v+.089)/.024)**2)*front
    cheek=np.exp(-((abs(x)-.043)/.022)**2-((v+.033)/.018)**2)*front
    delta=np.column_stack((np.sign(x)*jaw*(.0032 if name=="Adam" else -.0022),-.0019*cheek,.0009*jaw))
    for key in keys:
        p=coords(key.data)+delta
        if key.name in ("Smile","Happy","Acknowledge"):
            amount=.48 if key.name=="Acknowledge" else 1.
            p[:,2]+=.0028*cheek*amount
            p[:,1]-=.0014*cheek*amount
        key.data.foreach_set("co",p.astype(np.float32).ravel())
    body.data.vertices.foreach_set("co",(points+delta).astype(np.float32).ravel())
    iris=shader(actor(scene,"Eyes"))
    iris.inputs["Specular IOR Level"].default_value=.19
    iris.inputs["Roughness"].default_value=.24
    groom(scene,name)
    # A fitted and a loose cut use the same weights, UVs and shoulder seams.
    for part in ("Training Tee","Joggers"):
        obj=actor(scene,part)
        p=coords(obj.data.vertices)
        normals=np.array([v.normal[:] for v in obj.data.vertices])
        lo,hi=p[:,2].min(),p[:,2].max()
        t=(p[:,2]-lo)/(hi-lo)
        ease=.012*np.sin(pi*t)**2
        if part=="Training Tee":
            ease*=np.clip((.20-abs(p[:,0]))/.05,0,1)
            obj.data.materials[0]=obj.active_material.copy()
        shape(obj,"Relaxed_Fit",p+normals*ease[:,None])
    animate(scene,name)
    scene["HIW Lobby"]=True
    folder=ROOT/"lobby"
    for sub in ("source","mobile","previews"): (folder/sub).mkdir(parents=True,exist_ok=True)
    path=ROOT.parent/"build/hiw-lobby-backup"/(name+"-authored.blend")
    bpy.data.libraries.write(str(path),{scene},compress=True,fake_user=True)
    print(name, path.stat().st_size, len(actor(scene,"Skeleton").animation_data.nla_tracks))
