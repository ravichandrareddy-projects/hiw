"""Standing performances, planted-foot IK, hand articulation and secondary hair motion."""
from math import cos, sin, pi, radians, sqrt
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

IDLES = {"Idle_Settle": 432, "Idle_Observe": 528, "Idle_Unwind": 480}


def rotation(x=0, y=0, z=0):
    return Euler(tuple(map(radians, (x, y, z))), "XYZ").to_quaternion()


def actor(scene, part):
    return next(o for o in scene.objects if o.get("HIW part") == part)


def key_rotation(pose, delta, frame):
    if delta.w < 0:
        delta.negate()
    pose.rotation_mode = "QUATERNION"
    pose.rotation_quaternion = delta
    pose.keyframe_insert("rotation_quaternion", frame=frame, group=pose.name)


def hair_joint(rig, hair, name):
    bpy.ops.object.select_all(action="DESELECT")
    rig.hide_set(False)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    joint = bones.new("hair_follow")
    joint.parent = bones["head"]
    pts = np.array([v.co[:] for v in hair.data.vertices])
    z = pts[:,2].max()
    long = name == "Eve"
    joint.head = (0, pts[:,1].max()-(.046 if long else .065), z-(.105 if long else .056))
    joint.tail = joint.head + Vector((0,.022,-(.125 if long else .041)))
    bpy.ops.object.mode_set(mode="OBJECT")
    group = hair.vertex_groups.new(name="hair_follow")
    for vertex in hair.data.vertices:
        x,y,h = vertex.co
        if long:
            weight = np.clip((z-h-.094)/.13,0,1)*np.clip((y-.008)/.064,0,1)
        else:
            weight = .33*np.clip((h-z+.055)/.042,0,1)*np.clip((-y+.02)/.08,0,1)
        if weight <= .0001:
            continue
        # The moving strands originally followed the head. Transfer part of that weight.
        head = hair.vertex_groups.get("head")
        original = next((g.weight for g in vertex.groups if g.group==head.index),0.)
        if original:
            group.add([vertex.index], float(weight*original), "REPLACE")
            head.add([vertex.index], float((1-weight)*original), "REPLACE")


def palm(rig, side):
    bones = rig.data.bones
    wrist = bones["hand_"+side].head_local
    tips = [bones[f+"_01_"+side].head_local for f in ("index","middle","ring","pinky")]
    length = (tips[1]-wrist).normalized()
    normal = (tips[-1]-tips[0]).cross(length).normalized()
    if normal.x*(1 if side=="l" else -1)>0:
        normal.negate()
    return normal


def fingers(rig, side, phase, frame, gesture=0):
    normal = palm(rig,side)
    for index, digit in enumerate(("thumb","index","middle","ring","pinky")):
        for joint, gain in enumerate((1,.83,.53), 1):
            p = rig.pose.bones[f"{digit}_{joint:02d}_{side}"]
            b = p.bone
            rest = b.matrix_local.to_quaternion()
            axis = (b.tail_local-b.head_local).normalized().cross(normal)
            if axis.length < .05: continue
            angle = (4,11,16,20,24)[index] + 1.8*sin(phase+.56*index) + gesture*(2+index)
            q = Quaternion(axis.normalized(),radians(angle*gain))
            key_rotation(p,rest.inverted()@q@rest,frame)


def posture(rig, name, clip, frame, duration, clearance=0., cue=None, connected=False, gait=None):
    u = (frame-1)/duration
    t = 2*pi*u
    phase = .47 if name=="Eve" else 0.
    variant = list(IDLES).index(clip)
    breath = sin((4+variant%2)*t+phase+.23*sin(t))
    shift = sin(t+phase+.27*variant)
    # Each look starts from forward, settles briefly on a point, then disengages.
    pulse = lambda center,width: max(0.,1-abs((u-center)/width))**2*(3-2*max(0.,1-abs((u-center)/width)))
    look = pulse(.31,.103)-.82*pulse(.72,.133)
    gesture = pulse(.55,.12)
    lean = (0, .65, 1.8)[variant]
    amplitude = (4.6,9.5,5.2)[variant]
    pitch=tilt=shoulder=wrist=adjust=curl=0.
    if cue is not None:
        breath,shift,look,pitch,tilt,shoulder,wrist,adjust,curl=cue
        lean,amplitude,gesture=0.,1.,0.
    bones = rig.data.bones
    rotations = {}
    def apply(label,q):
        p = rig.pose.bones[label]
        parent = p.parent
        while parent and parent.name not in rotations:
            parent = parent.parent
        inherited = rotations[parent.name] if parent else Quaternion()
        rest = p.bone.matrix_local.to_quaternion()
        key_rotation(p,rest.inverted()@inherited.inverted()@q@rest,frame)
        rotations[label] = q
    def aim(label,direction):
        b = bones[label]
        return (b.tail_local-b.head_local).normalized().rotation_difference(direction.normalized())
    hip = Vector((.010*shift, .0016*cos(2*t), -.009+.0012*breath))
    pelvis = rotation(.35*breath,1.6*shift,.95*shift)
    if connected:
        hip=Vector((.029*shift,.004*cos(2*t),-.0065-.0025*shift**2+.001*breath))
        pelvis=rotation(.24*breath,1.95*shift,2.9*shift+.16*look)
    def planted(sign,rest):
        if name=="Eve":return Vector((sign*.095,rest.y+.006*sign,rest.z))
        return Vector((sign*.136,rest.y+.018*sign,rest.z))
    if connected and name=="Eve" and not gait:
        # Keep a soft knee by solving pelvic height for the longer supporting leg.
        pelvis=rotation(.24*breath,-1.1*shift,2.9*shift+.16*look)
        hip=Vector((.023*shift,.002*cos(2*t),0))
        pivot=bones["pelvis"].head_local
        height=.03
        for side,sign in (("l",1),("r",-1)):
            a,b,c=[bones[k+"_"+side].head_local for k in ("thigh","calf","foot")]
            reach=(b-a).length+(c-b).length-.00125+.0004*breath
            d=planted(sign,c)-(pivot+hip+pelvis@(a-pivot))
            height=min(height,d.z+sqrt(max(0.,reach**2-d.x**2-d.y**2)))
        hip.z=height
    if gait:
        hip,pelvis,lean,look,shift=gait['body']
    apply("pelvis",pelvis)
    p = rig.pose.bones["pelvis"]
    p.location = p.bone.matrix_local.to_quaternion().inverted()@hip
    p.keyframe_insert("location",frame=frame,group=p.name)
    for label,k in (("spine_01",.3),("spine_02",.7),("spine_03",1.)):
        twist=k*look*(.16 if cue else 2.1)
        if connected: twist=(1-k)*2.9*shift-k*1.9*shift+.30*k*look
        if gait: twist=(1-2*k)*gait['twist']
        apply(label,rotation(k*(lean+.98*breath),(.6-1.8*k)*shift,twist))
    apply("neck_01",rotation(lean+.48*breath+.48*pitch,-.85*shift+(tilt*.5 if cue else look*.85),amplitude*.46*look))
    apply("head",rotation(lean+.38*breath+1.8*gesture+pitch,-.6*shift+(tilt if cue else look*2.25),amplitude*look))
    for side,sign in (("l",1),("r",-1)):
        thigh, calf, foot = [bones[k+"_"+side] for k in ("thigh","calf","foot")]
        pivot = bones["pelvis"].head_local
        start = pivot+hip+pelvis@(thigh.head_local-pivot)
        end = foot.head_local
        if connected: end=planted(sign,end)
        if gait: end=gait[side]['foot']
        axis = (end-start).normalized()
        l1,l2 = (calf.head_local-thigh.head_local).length,(foot.head_local-calf.head_local).length
        d = (end-start).length
        along = min(l1,(l1*l1-l2*l2+d*d)/(2*d))
        pole = Vector((sign*.08,-1.,0))
        if connected: pole=Vector((sign*.12,-1.,0))
        bend = (pole-axis*axis.dot(pole)).normalized()
        knee = start+axis*along+bend*sqrt(max(0.,l1*l1-along*along))
        apply(thigh.name,aim(thigh.name,knee-start))
        apply(calf.name,aim(calf.name,end-knee))
        shoe=gait[side]['angle'] if gait else Quaternion()
        apply(foot.name,shoe)
        apply("ball_"+side,shoe)
        chest = rotations["spine_03"]
        apply("clavicle_"+side,chest@rotation(.3*breath,sign*(2.1+.45*breath+shoulder),look*(.04 if cue else .6)))
        clav = rig.pose.bones["clavicle_"+side]
        clav.location = Vector((0,0,0))
        clav.keyframe_insert("location",frame=frame,group=clav.name)
        sweep = sign*.02*shift
        upper = Vector((sign*(.225+.30*clearance+sweep),.085+.022*breath,-1))
        lift=adjust if side=="r" else 0.
        lower = Vector((sign*(.090+clearance+sweep+.04*lift),-.22-.55*clearance-.055*gesture-.028*shift-.42*lift,-1))
        if gait:
            swing=gait[side]['arm']
            upper=Vector((sign*.24,.09+swing,-1))
            lower=Vector((sign*.19,swing-gait['elbow'],-1))
        apply("upperarm_"+side, chest@aim("upperarm_"+side,upper))
        fore = chest@aim("lowerarm_"+side,lower)
        apply("lowerarm_"+side, fore)
        # Twist the wrist about the forearm so the palm faces the outer thigh.
        axis = (chest@lower).normalized()
        inward = Vector((-sign,.08,0))
        normal = fore@palm(rig,side)
        n = (normal-axis*axis.dot(normal)).normalized()
        g = (inward-axis*axis.dot(inward)).normalized()
        from math import atan2
        twist = atan2(axis.dot(n.cross(g)),n.dot(g))
        apply("hand_"+side,Quaternion(axis,.66*twist+radians(1.8*sin(2*t+sign)+(wrist if side=="r" else 0)))@fore)
        fingers(rig,side,2*t+sign*.8,frame,gesture+curl if side=="r" else .2*gesture)
    hair = rig.pose.bones["hair_follow"]
    lag = cos(t)*.12 + (pulse(.325,.104)-pulse(.737,.13))
    key_rotation(hair, rotation(.8*breath,lag*(3.5 if name=="Eve" else .75),-2*lag), frame)


def author(scene,name):
    bpy.context.window.scene = scene
    rig = actor(scene,"Skeleton")
    hair_joint(rig,actor(scene,"Hair"),name)
    ad = rig.animation_data
    for track in ad.nla_tracks:
        track.mute = True
    # The same finger rig and hair joint participate in the original lifestyle motions.
    for tr in list(ad.nla_tracks):
        act = tr.strips[0].action
        ad.action = act
        end = act.frame_range.y
        for i in range(9):
            f = round(1+(end-1)*i/8)
            t = 2*pi*i/8
            for side in ("l","r"): fingers(rig,side,t,f)
            gain = 2.8 if tr.name in ("Walking","Jogging","Celebration") else 1.2
            key_rotation(rig.pose.bones["hair_follow"],rotation(gain*sin(t),gain*.5*cos(t)),f)
        ad.action = None
    for clip,duration in IDLES.items():
        for p in rig.pose.bones: p.matrix_basis = Matrix.Identity(4)
        action = bpy.data.actions.new(name+" / "+clip)
        ad.action = action
        for f in range(1,duration+2,8):
            posture(rig,name,clip,f,duration)
        ad.action = None
        track = ad.nla_tracks.new()
        track.name = clip
        strip = track.strips.new(clip,1,action)
        strip.name = clip
        track.mute = True
    for p in rig.pose.bones: p.matrix_basis = Matrix.Identity(4)
    ad.nla_tracks["Idle_Settle"].mute = False
    scene.frame_end = 1+IDLES["Idle_Settle"]
    scene.frame_set(1)


def fit_hands(scene,name):
    """Find the smallest wrist-path adjustment that clears this avatar's fitted trousers."""
    import runpy
    from mathutils.bvhtree import BVHTree
    points=runpy.run_path(str(Path(__file__).with_name("validate.py")))["points"]
    body=actor(scene,"Body")
    pants=actor(scene,"Joggers")
    rig=actor(scene,"Skeleton")
    ad=rig.animation_data
    hands={v.index for v in body.data.vertices if any(g.weight>.35 and
        body.vertex_groups[g.group].name.startswith(("hand_","index_","middle_","thumb_","ring_","pinky_"))
        for g in v.groups)}
    hand_faces=[p.vertices[:] for p in body.data.polygons if all(i in hands for i in p.vertices)]
    pants_faces=[p.vertices[:] for p in pants.data.polygons]
    for tr in ad.nla_tracks: tr.mute=True
    for clip,duration in IDLES.items():
        ad.action=ad.nla_tracks[clip].strips[0].action
        for amount in (0.,.10,.16,.22,.28,.34,.40):
            if amount:
                for f in range(1,duration+2,8): posture(rig,name,clip,f,duration,amount)
            for f in range(1,duration+2,4):
                scene.frame_set(f)
                h=BVHTree.FromPolygons(points(body).tolist(),hand_faces)
                p=BVHTree.FromPolygons(points(pants).tolist(),pants_faces)
                if h.overlap(p): break
            else:
                print(name,clip,"hand clearance correction",amount,flush=True)
                break
        else:
            raise ValueError((name,clip,"hand clearance"))
        ad.action=None
    ad.nla_tracks["Idle_Settle"].mute=False
    scene.frame_set(1)
