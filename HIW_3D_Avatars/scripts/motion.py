"""Author in-place 24 fps clips on the MPFB game rig. Rotations are rest-frame aware."""
from math import sin, cos, pi, radians
import bpy
from mathutils import Vector, Euler, Quaternion, Matrix

LENGTHS={"Idle":96,"Breathing":108,"Walking":28,"Jogging":19,"Stretching":116,
         "High_Energy":44,"Low_Energy":88,"Recovery":112,"Celebration":68,"Relaxed":100}


def rot(x=0,y=0,z=0):
    return Euler(tuple(radians(v) for v in (x,y,z)),"XYZ").to_quaternion()


def write_pose(rig,clip,phase,frame):
    angle=2*pi*phase
    wave=sin(angle)
    pulse=.5-.5*cos(angle)
    walk=clip in ("Walking","Jogging")
    run=clip=="Jogging"
    quiet=clip in ("Recovery","Low_Energy","Relaxed")
    strong=clip=="High_Energy"
    cheer=clip=="Celebration"
    stretch=clip=="Stretching"
    breath=sin(angle-pi/2)
    bones=rig.data.bones
    pose=rig.pose.bones
    absolute={}
    keys=[]
    def set_world(key,delta):
        p=pose[key]
        parent=p.parent
        while parent and parent.name not in absolute:
            parent=parent.parent
        inherited=absolute[parent.name] if parent else Quaternion()
        rest=bones[key].matrix_local.to_quaternion()
        local=rest.inverted()@inherited.inverted()@delta@rest
        if local.w<0: local.negate()
        p.rotation_mode="QUATERNION"
        p.rotation_quaternion=local
        absolute[key]=delta
        keys.append(p)
    def aim(key,direction):
        v=bones[key].tail_local-bones[key].head_local
        return v.normalized().rotation_difference(Vector(direction).normalized())
    twist=(4.5 if walk else 1.5 if strong else .7)*wave
    lean=7 if run else 2 if walk else 5 if clip in ("Low_Energy","Recovery") else 0
    set_world("pelvis",rot(0,(2 if walk else .7)*wave,twist))
    set_world("spine_01",rot(lean*.45+breath*.5,0,twist*.3))
    set_world("spine_02",rot(lean*.72+breath*.85,(2*pulse if stretch else .6*wave),-twist*.3))
    set_world("spine_03",rot(lean+breath*(1.5 if clip=="Breathing" else .75),
                              4*pulse if stretch else .6*wave,-twist*.8))
    set_world("neck_01",rot(lean*.6+.5*breath,2*pulse if stretch else 0,-twist*.4))
    set_world("head",rot((5 if quiet else 0)+breath*.6, .7*wave,1.8*wave if not walk else -twist*.3))
    feet=[]
    for side,sign in (("l",1),("r",-1)):
        stride=sign*cos(angle)
        swing=max(0,sign*sin(angle))
        knee=(8 if not run else 16)+(34 if not run else 58)*swing**1.5 if walk else 4+(10*pulse if strong or cheer else 2*breath if quiet else 0)
        thigh=(-(25 if not run else 37)*stride-(6 if run else 1)) if walk else -knee*.47
        adduct=(5 if walk else 2)*sign
        upper=rot(thigh,adduct,0)
        lower=rot(thigh+knee,adduct,0)
        ankle=rot((-6*stride+12*swing) if walk else 0,0,0)
        for key,q in (("thigh",upper),("calf",lower),("foot",ankle),("ball",ankle)):
            set_world(key+"_"+side,q)
        thighbone=bones["thigh_"+side]
        calf=bones["calf_"+side]
        foot=bones["foot_"+side]
        ball=bones["ball_"+side]
        hip=bones["pelvis"].head_local+absolute["pelvis"]@(thighbone.head_local-bones["pelvis"].head_local)
        anklepos=hip+upper@(calf.head_local-thighbone.head_local)+lower@(foot.head_local-calf.head_local)
        toe=anklepos+ankle@(ball.tail_local-foot.head_local)
        feet.extend([anklepos.z-foot.head_local.z,toe.z-ball.tail_local.z])
        reach=(.40+(.12 if run else 0))*stride if walk else .07*wave*sign
        raise_arm=(1.3*pulse if cheer else 1.16*pulse if stretch and side=="l" else 0)
        clav=rot(.3*breath, -sign*(6*raise_arm+(.8 if quiet else 0)), -2*reach)
        chest=absolute["spine_03"]
        set_world("clavicle_"+side,chest@clav)
        clavicle=pose["clavicle_"+side]
        glide=(.027 if "Adam" in rig.name else .028)*(1-.15*min(1,raise_arm))
        clavicle.location=bones[clavicle.name].matrix_local.to_quaternion().inverted()@Vector((sign*glide,0,0))
        clavicle.keyframe_insert("location",frame=frame,group=clavicle.name)
        angle_arm=.33+raise_arm*1.70
        upperdir=(sign*sin(angle_arm),reach-.06,-cos(angle_arm))
        foreangle=angle_arm+.05+(.19*pulse if stretch else 0)
        foredir=(sign*sin(foreangle),reach-(.9 if run else .33 if walk else .12)-(.75*pulse if strong else 0),
                 -cos(foreangle)+.65*raise_arm)
        upperarm=chest@aim("upperarm_"+side,upperdir)
        forearm=chest@aim("lowerarm_"+side,foredir)
        set_world("upperarm_"+side,upperarm)
        set_world("lowerarm_"+side,forearm)
        set_world("hand_"+side,forearm@rot(2*wave,sign*2,0))
    p=pose["pelvis"]
    travel=Vector(((.019 if walk else .007)*wave,0,-min(feet)))
    if run: travel.z+=.033*(sin(angle)**2)
    if cheer: travel.z+=.026*pulse**2
    p.location=bones["pelvis"].matrix_local.to_quaternion().inverted()@travel
    p.keyframe_insert("location",frame=frame,group=p.name)
    for p in keys:
        p.keyframe_insert("rotation_quaternion",frame=frame,group=p.name)


def rest(rig):
    ad=rig.animation_data
    if ad:
        ad.action=None
        for track in ad.nla_tracks: track.mute=True
    for p in rig.pose.bones: p.matrix_basis=Matrix.Identity(4)
    bpy.context.scene.frame_set(1)


def author(name,clips):
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    rig=bpy.data.objects[name+" Skeleton"]
    ad=rig.animation_data_create()
    for clip in clips:
        if ad.nla_tracks.get(clip):
            continue
        rest(rig)
        action=bpy.data.actions.new(name+" / "+clip)
        ad.action=action
        length=LENGTHS[clip]
        steps=20 if clip in ("Walking","Jogging") else 16
        frames=sorted(set(round(length*i/steps) for i in range(steps+1)))
        for f in frames: write_pose(rig,clip,f/length,1+f)
        ad.action=None
        track=ad.nla_tracks.new()
        track.name=clip
        strip=track.strips.new(clip,1,action)
        strip.name=clip
        track.mute=True
    rest(rig)


def show_action(name,clip,frame):
    bpy.context.window.scene=bpy.data.scenes["HIW "+name]
    rig=bpy.data.objects[name+" Skeleton"]
    rest(rig)
    rig.animation_data.action=bpy.data.actions[name+" / "+clip]
    bpy.context.scene.frame_set(frame)
    bpy.context.view_layer.update()

