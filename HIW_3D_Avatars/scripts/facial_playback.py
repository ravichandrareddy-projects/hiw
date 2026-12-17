"""Author two looping facial performances on the Blender meshes and in an exported GLB."""
import json
import struct
from pathlib import Path


FACE_CLIPS = ("Blink", "Smile_Blink")
FPS = 24
LAST = 120  # zero-based samples, including the loop endpoint


def envelopes(name, clip):
    first = 26 if name == "Adam" else 38
    second = (102 if name == "Adam" else 110) if clip == "Blink" else 79
    lids = [(0, 0)]
    for peak in (first, second):
        lids.extend([(peak-3, 0), (peak-1, .79), (peak, 1), (peak+1, 1),
                     (peak+3, .44), (peak+6, 0)])
    lids.append((LAST, 0))
    result = {"Eyes_Closed": lids}
    if clip == "Smile_Blink":
        start, strength = (30, .94) if name == "Adam" else (35, .90)
        result["Smile"] = [(0, 0), (start, 0), (start+12, strength*.50),
                           (start+28, strength), (83, strength), (109, 0), (LAST, 0)]
    return result


def value_at(curve, frame):
    for (a, left), (b, right) in zip(curve, curve[1:]):
        if frame <= b:
            t = (frame-a)/(b-a)
            return left+(right-left)*t*t*(3-2*t)
    return curve[-1][1]


def samples(curves):
    frames = {0, LAST}
    for curve in curves.values():
        for (a, left), (b, right) in zip(curve, curve[1:]):
            frames.update((a, b))
            if left != right:
                frames.update(range(a+1, b))
    return sorted(frames)


def install_face_tracks(objects, name):
    import bpy
    for obj in objects:
        if obj.type != "MESH" or not obj.data.shape_keys:
            continue
        keys = obj.data.shape_keys
        if not any(k in keys.key_blocks for k in ("Eyes_Closed", "Smile")):
            continue
        ad = keys.animation_data_create()
        for clip in FACE_CLIPS:
            curves = {k: v for k, v in envelopes(name, clip).items() if k in keys.key_blocks}
            if not curves or ad.nla_tracks.get(clip):
                continue
            action = bpy.data.actions.new(obj.name+" "+clip)
            slot = action.slots.new("KEY", keys.name)
            strip = action.layers.new(clip).strips.new(type="KEYFRAME")
            bag = strip.channelbags.new(slot)
            for label, curve in curves.items():
                fc = bag.fcurves.new(keys.key_blocks[label].path_from_id("value"), index=0)
                frames = samples({label: curve})
                fc.keyframe_points.add(len(frames))
                for point, f in zip(fc.keyframe_points, frames):
                    point.co = (1+f, value_at(curve, f))
                    point.interpolation = "LINEAR"
                fc.update()
            track = ad.nla_tracks.new()
            track.name = clip
            nla = track.strips.new(clip, 1, action)
            nla.action_slot = slot
            nla.extrapolation = "NOTHING"
            track.mute = clip != "Smile_Blink"


def add_glb_face_clips(path, name):
    """Append core glTF weights channels while retaining the original geometry and rig clips."""
    path = Path(path)
    raw = path.read_bytes()
    json_len = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+json_len])
    binary_start = 28+json_len
    data = bytearray(raw[binary_start:binary_start+doc["buffers"][0]["byteLength"]])
    existing = {anim["name"] for anim in doc["animations"]}
    if set(FACE_CLIPS) <= existing:
        return

    def floats(values, timing=False):
        data.extend(b"\0"*(-len(data) % 4))
        packed = struct.pack("<%sf" % len(values), *values)
        view = len(doc["bufferViews"])
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(packed)})
        data.extend(packed)
        accessor = {"bufferView": view, "componentType": 5126, "count": len(values), "type": "SCALAR"}
        if timing:
            accessor.update(min=[min(values)], max=[max(values)])
        doc["accessors"].append(accessor)
        return len(doc["accessors"])-1

    for clip in FACE_CLIPS:
        if clip in existing:
            continue
        curves = envelopes(name, clip)
        frames = samples(curves)
        time = floats([f/FPS for f in frames], timing=True)
        animation = {"name": clip, "samplers": [], "channels": []}
        for node_id, node in enumerate(doc["nodes"]):
            if "mesh" not in node:
                continue
            mesh = doc["meshes"][node["mesh"]]
            targets = mesh.get("extras", {}).get("targetNames", [])
            if not curves.keys() & set(targets):
                continue
            defaults = node.get("weights", mesh.get("weights", [0]*len(targets)))
            weights = [value_at(curves[k], f) if k in curves else defaults[i]
                       for f in frames for i, k in enumerate(targets)]
            sampler = len(animation["samplers"])
            animation["samplers"].append({"input": time, "output": floats(weights), "interpolation": "LINEAR"})
            animation["channels"].append({"sampler": sampler, "target": {"node": node_id, "path": "weights"}})
        assert animation["channels"], (name, clip)
        doc["animations"].append(animation)
    doc["buffers"][0]["byteLength"] = len(data)
    data.extend(b"\0"*(-len(data) % 4))
    metadata = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    metadata += b" "*(-len(metadata) % 4)
    header = struct.pack("<4sII", b"glTF", 2, 28+len(metadata)+len(data))
    staged = path.with_suffix(".face.tmp")
    staged.write_bytes(header+struct.pack("<I4s", len(metadata), b"JSON")+metadata+
                       struct.pack("<I4s", len(data), b"BIN\0")+data)
    staged.replace(path)


def save_face_source(path, name):
    import bpy
    path = Path(path)
    scene = bpy.context.scene
    assert scene.name == "HIW "+name and scene.get("HIW portrait finish"), scene.name
    install_face_tracks([o for o in scene.objects if o.get("HIW runtime")], name)
    scene.frame_end = LAST+1
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version = 0
    staged = path.with_suffix(".face.blend")
    bpy.ops.wm.save_as_mainfile(filepath=str(staged), compress=True)
    staged.replace(path)
