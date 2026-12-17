"""A compatible native facial layer per expression, with irregular blinks and binocular gaze."""
from pathlib import Path
import json
import math
import random
import runpy
import struct

ROOT = Path(__file__).resolve().parents[1]
LEGACY = runpy.run_path(str(ROOT/"scripts/facial_playback.py"))
PERFORMANCES = ("Attentive","Neutral","Smile","Serious","Frustrated","Tired","Happy","Relaxed")
GESTURES = ("Idle_Smile","Idle_Blink","Idle_Double_Blink")
FPS = 24


def performance(person, state):
    if state in GESTURES:
        peaks = (12,20) if state=="Idle_Double_Blink" else (16,)
        lids=[(0,0.)]
        for peak in peaks:
            lids.extend([(peak-3,0.),(peak,1.),(peak+1,1.),(peak+5,0.)])
        end=84 if state=="Idle_Smile" else 36
        curves={"Eyes_Closed":lids+[(end,0.)]}
        if state=="Idle_Smile": curves["Smile"]=[(0,0.),(27,.69),(45,.85),(end,0.)]
        return curves,end
    index = PERFORMANCES.index(state)
    rng = random.Random(461+index*31+(770 if person=="Eve" else 0))
    last = 24*(27+index%4)
    lids = [(0,0.)]
    peak = rng.randrange(41,83)
    while peak < last-9:
        lids.extend([(peak-3,0.),(peak-1,.83),(peak,1.),(peak+1,1.),(peak+3,.41),(peak+6,0.)])
        peak += rng.choice([59,78,92,105,119,132])+rng.randrange(-8,8)
    lids.append((last,0.))
    curves = {"Eyes_Closed": lids}
    def cue(label,a,b,c,d,weight):
        curves.setdefault(label,[(0,0.)]).extend([(a,0.),(b,weight),(c,weight),(d,0.)])
    for i,(a,b) in enumerate(((.18,.32),(.46,.56),(.70,.84))):
        f,end = int(a*last)+rng.randrange(-6,6),int(b*last)
        direction = "Look_Right" if i==1 else "Look_Left"
        cue(direction,f,f+3,end,end+4,rng.uniform(.34,.73))
        cue("Look_Up" if i!=1 else "Look_Down", f+1,f+4,end,end+4,rng.uniform(.12,.34))
    if state=="Attentive":
        cue("Acknowledge",93,105,120,144,.59)
        cue("Smile",366,394,416,451,.60)
        cue("Surprise",513,523,530,547,.27)
        cue("Squint",221,231,244,259,.31)
    elif state!="Neutral":
        strength = {"Smile":.9,"Serious":.87,"Frustrated":.88,"Tired":.48,"Happy":.65,"Relaxed":.62}[state]
        curves[state] = [(0,0.),(16,strength*.78),(67,strength),(177,strength*.76),
                         (301,strength*.94),(419,strength*.68),(last-32,strength*.8),(last,0.)]
    for k,c in curves.items():
        if c[-1][0]!=last: c.append((last,0.))
    return curves,last


def sampled(curves,last):
    values = {}
    for label,curve in curves.items():
        row = []
        for f in range(last+1):
            value = LEGACY["value_at"](curve,f)
            if label != "Eyes_Closed":
                value *= 1-LEGACY["value_at"](curves["Eyes_Closed"],f)
            row.append(value)
        # Keep flat spans cheap while retaining every frame of each eyelid closure.
        indices = [0]+[i for i in range(1,last) if abs(row[i]-(row[i-1]+row[i+1])/2)>1.e-7]+[last]
        values[label] = (row,indices)
    return values


def install(scene,name,states=PERFORMANCES):
    import bpy
    for obj in scene.objects:
        if not obj.get("HIW runtime") or obj.type!="MESH" or not obj.data.shape_keys: continue
        keys = obj.data.shape_keys
        if not any(k in keys.key_blocks for k in ("Eyes_Closed","Look_Left","Smile","Brow_Raise")): continue
        ad = keys.animation_data_create()
        ad.action = None
        for track in ad.nla_tracks: track.mute = True
        for state in states:
            curves,last = performance(name,state)
            common = curves.keys() & keys.key_blocks.keys()
            if not common: continue
            label = state if state in GESTURES else "Face_"+state
            action = bpy.data.actions.new(name+" "+obj["HIW part"]+" / "+label)
            slot = action.slots.new("KEY",keys.name)
            bag = action.layers.new(label).strips.new(type="KEYFRAME").channelbags.new(slot)
            samples = sampled(curves,last)
            for k in sorted(common):
                row,indices = samples[k]
                fc = bag.fcurves.new(keys.key_blocks[k].path_from_id("value"),index=0)
                fc.keyframe_points.add(len(indices))
                for point,i in zip(fc.keyframe_points,indices):
                    point.co = (1+i,row[i])
                    point.interpolation = "LINEAR"
                fc.update()
            tr = ad.nla_tracks.new()
            tr.name = label
            strip = tr.strips.new(label,1,action)
            strip.action_slot = slot
            strip.extrapolation = "NOTHING"
            tr.mute = state!="Attentive"
        if ad.nla_tracks.get("Face_Attentive"):
            ad.nla_tracks["Face_Attentive"].mute=False
    scene.frame_set(1)


def append_exports(path,name,states=PERFORMANCES):
    """Write independent weights-only tracks. Filament can layer these over skeletal clips."""
    LEGACY["add_glb_face_clips"](path,name)
    raw = path.read_bytes()
    size = struct.unpack_from("<I",raw,12)[0]
    doc = json.loads(raw[20:20+size])
    data = bytearray(raw[28+size:28+size+doc["buffers"][0]["byteLength"]])
    def append(values,time=False):
        packed = struct.pack("<%df"%len(values),*values)
        data.extend(bytes(-len(data)%4))
        view = {"buffer":0,"byteOffset":len(data),"byteLength":len(packed)}
        data.extend(packed)
        a = {"bufferView":len(doc["bufferViews"]),"componentType":5126,"type":"SCALAR","count":len(values)}
        if time: a.update(min=[values[0]],max=[values[-1]])
        doc["bufferViews"].append(view)
        doc["accessors"].append(a)
        return len(doc["accessors"])-1
    for state in states:
        curves,last = performance(name,state)
        values = sampled(curves,last)
        anim = {"name":state if state in GESTURES else "Face_"+state,"channels":[],"samplers":[]}
        for i,node in enumerate(doc["nodes"]):
            if "mesh" not in node: continue
            mesh = doc["meshes"][node["mesh"]]
            targets = mesh.get("extras",{}).get("targetNames",[])
            use = values.keys() & set(targets)
            if not use: continue
            frames = sorted(set().union(*(values[k][1] for k in use)))
            sampler = len(anim["samplers"])
            anim["samplers"].append({"input":append([f/FPS for f in frames],True),
                "output":append([values[k][0][f] if k in use else 0. for f in frames for k in targets]),
                "interpolation":"LINEAR"})
            anim["channels"].append({"sampler":sampler,"target":{"node":i,"path":"weights"}})
        assert anim["channels"]
        doc["animations"].append(anim)
    doc["buffers"][0]["byteLength"] = len(data)
    data.extend(bytes(-len(data)%4))
    meta = json.dumps(doc,separators=(",",":")).encode()
    meta += b" "*(-len(meta)%4)
    path.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(data),len(meta),b"JSON")+meta+
                     struct.pack("<I4s",len(data),b"BIN\0")+data)
