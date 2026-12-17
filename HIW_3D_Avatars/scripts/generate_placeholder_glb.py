"""Generate lightweight male/female placeholder GLBs for HIW Living Avatar.

These are TEST mannequins (procedural low-poly humanoids, <100 KB) used to
prove the 3D pipeline end-to-end. Replace assets/avatars/male.glb and
assets/avatars/female.glb with the user's final MakeHuman/Blender exports
(same filenames) - the app picks them up automatically. The final models
should include named animations (Idle/Walk/Run/Stretch/Rest...) and
blendshape=morph targets; the Dart viewer maps lifestyle states to those
names when present and gracefully falls back when they are absent.
"""
import json, math, struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "avatars"
OUT.mkdir(parents=True, exist_ok=True)

def hexcol(h):
    return [((h >> 16) & 255) / 255, ((h >> 8) & 255) / 255, (h & 255) / 255, 1.0]

class Builder:
    def __init__(self):
        self.bin = bytearray()
        self.views = []; self.accessors = []; self.meshes = []
        self.nodes = []; self.materials = []
    def mat(self, name, color, rough=0.65):
        self.materials.append({"name": name, "pbrMetallicRoughness":
            {"baseColorFactor": hexcol(color), "metallicFactor": 0.0,
             "roughnessFactor": rough}})
        return len(self.materials) - 1
    def _add(self, data, target):
        while len(self.bin) % 4: self.bin.append(0)
        off = len(self.bin); self.bin += data
        self.views.append({"buffer": 0, "byteOffset": off, "byteLength": len(data), "target": target})
        return len(self.views) - 1
    def prim(self, pos, nor, idx, material):
        def acc(vals, fmt, atype, target, comp):
            data = struct.pack("<" + fmt * len(vals), *vals)
            v = self._add(data, target)
            a = {"bufferView": v, "componentType": comp, "count": len(vals) // (3 if fmt == "f" else 1), "type": atype}
            self.accessors.append(a); return len(self.accessors) - 1
        pa = acc(pos, "f", "VEC3", 34962, 5126)
        # min/max required for POSITION
        xs, ys, zs = pos[0::3], pos[1::3], pos[2::3]
        self.accessors[pa].update({"min": [min(xs), min(ys), min(zs)], "max": [max(xs), max(ys), max(zs)]})
        na = acc(nor, "f", "VEC3", 34962, 5126)
        data = struct.pack("<" + "H" * len(idx), *idx)
        v = self._add(data, 34963)
        self.accessors.append({"bufferView": v, "componentType": 5123, "count": len(idx), "type": "SCALAR"})
        ia = len(self.accessors) - 1
        mesh = len(self.meshes)
        self.meshes.append({"primitives": [{"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia, "material": material}]})
        return mesh
    def node(self, name, mesh, t=(0,0,0), r=None, sc=(1,1,1)):
        n = {"name": name, "mesh": mesh, "translation": list(t), "scale": list(sc)}
        if r: n["rotation"] = list(r)
        self.nodes.append(n); return len(self.nodes) - 1
    def save(self, path):
        gltf = {"asset": {"version": "2.0", "generator": "HIW placeholder generator"},
                "scene": 0, "scenes": [{"nodes": list(range(len(self.nodes)))}],
                "nodes": self.nodes, "meshes": self.meshes, "materials": self.materials,
                "accessors": self.accessors, "bufferViews": self.views,
                "buffers": [{"byteLength": len(self.bin)}]}
        js = json.dumps(gltf, separators=(",", ":")).encode()
        while len(js) % 4: js += b" "
        binb = bytes(self.bin)
        while len(binb) % 4: binb += b"\x00"
        out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binb))
        out += struct.pack("<II", len(js), 0x4E4F534A) + js
        out += struct.pack("<II", len(binb), 0x004E4942) + binb
        Path(path).write_bytes(out)
        print(path, len(out), "bytes")

def sphere(b, r, mat, seg=18, rings=12, y0=0.0, y1=math.pi):
    pos, nor, idx = [], [], []
    for j in range(rings + 1):
        phi = y0 + (y1 - y0) * j / rings
        for i in range(seg + 1):
            th = 2 * math.pi * i / seg
            x, y, z = r*math.sin(phi)*math.cos(th), r*math.cos(phi), r*math.sin(phi)*math.sin(th)
            pos += [x, y, z]; nor += [x/r, y/r, z/r]
    for j in range(rings):
        for i in range(seg):
            a, c = j*(seg+1)+i, (j+1)*(seg+1)+i
            idx += [a, c, a+1, c, c+1, a+1]
    return b.prim(pos, nor, idx, mat)

def cylinder(b, rt, rb, h, mat, seg=16):
    pos, nor, idx = [], [], []
    for (y, r, ny) in [(h/2, rt, 1), (-h/2, rb, -1)]:
        for i in range(seg + 1):
            th = 2 * math.pi * i / seg
            pos += [r*math.cos(th), y, r*math.sin(th)]; nor += [math.cos(th), 0, math.sin(th)]
    for i in range(seg): idx += [i, i+1, seg+1+i, i+1, seg+2+i, seg+1+i]
    # caps (fans with centre verts)
    base = len(pos)//3
    for (y, r, sgn) in [(h/2, rt, 1), (-h/2, rb, -1)]:
        ci = len(pos)//3; pos += [0, y, 0]; nor += [0, sgn, 0]
        start = len(pos)//3
        for i in range(seg + 1):
            th = 2 * math.pi * i / seg
            pos += [r*math.cos(th), y, r*math.sin(th)]; nor += [0, sgn, 0]
        for i in range(seg):
            idx += [ci, start+i+1, start+i] if sgn > 0 else [ci, start+i, start+i+1]
    return b.prim(pos, nor, idx, mat)

def box(b, w, h, d, mat):
    x, y, z = w/2, h/2, d/2
    faces = [((0,0,1),[(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]),
             ((0,0,-1),[(x,-y,-z),(-x,-y,-z),(-x,y,-z),(x,y,-z)]),
             ((1,0,0),[(x,-y,z),(x,-y,-z),(x,y,-z),(x,y,z)]),
             ((-1,0,0),[(-x,-y,-z),(-x,-y,z),(-x,y,z),(-x,y,-z)]),
             ((0,1,0),[(-x,y,z),(x,y,z),(x,y,-z),(-x,y,-z)]),
             ((0,-1,0),[(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z)])]
    pos, nor, idx = [], [], []
    for n, quad in faces:
        s = len(pos)//3; pos += [c for v in quad for c in v]; nor += list(n)*4
        idx += [s, s+1, s+2, s, s+2, s+3]
    return b.prim(pos, nor, idx, mat)

def quat_z(deg):
    a = math.radians(deg) / 2
    return (0, 0, math.sin(a), math.cos(a))

def build(gender, filename):
    female = gender == "female"
    b = Builder()
    skin = b.mat("Skin", 0xB07A4F if not female else 0xC08A5A)
    hair = b.mat("Hair", 0x2A1D16)
    shirt = b.mat("Shirt", 0x0E9F6E)
    pants = b.mat("Pants", 0x232C33)
    shoe = b.mat("Shoes", 0x141414)
    eye = b.mat("Eyes", 0x1B120A, 0.35)
    s = 0.927 if female else 1.0  # 1.65m vs 1.78m overall
    def N(name, mesh, t, r=None, sc=(1,1,1)):
        b.node(name, mesh, tuple(v*s for v in t), r, sc)
    # legs + shoes
    leg = cylinder(b, 0.078, 0.056, 0.78, pants)
    sh = box(b, 0.095, 0.075, 0.25, shoe)
    for sx in (-1, 1):
        N("LegL" if sx<0 else "LegR", leg, (sx*0.095, 0.48, 0))
        N("Shoe", sh, (sx*0.095, 0.045, 0.035))
    # hips
    hips = sphere(b, 0.155, pants)
    N("Hips", hips, (0, 0.95, 0), sc=(1.12 if female else 1.0, 0.72, 0.82))
    # torso (female: waist taper via two cylinders)
    torso = cylinder(b, 0.175, 0.135, 0.52, shirt)
    N("Torso", torso, (0, 1.30, 0), sc=(0.92 if female else 1.0, 1, 0.78))
    if female:
        chest = sphere(b, 0.16, shirt)
        N("Chest", chest, (0, 1.47, 0.01), sc=(0.98, 0.72, 0.80))
    shoulders = sphere(b, 0.17, shirt)
    N("Shoulders", shoulders, (0, 1.52, 0), sc=(1.28, 0.55, 0.78))
    # arms: sleeve cap + upper + forearm + hand
    sleeve = sphere(b, 0.075, shirt); upper = cylinder(b, 0.052, 0.046, 0.30, skin)
    fore = cylinder(b, 0.044, 0.038, 0.28, skin); hand = sphere(b, 0.052, skin)
    for sx in (-1, 1):
        side = "L" if sx < 0 else "R"
        N("Sleeve"+side, sleeve, (sx*0.24, 1.50, 0))
        N("UpperArm"+side, upper, (sx*0.27, 1.34, 0), quat_z(-sx*10))
        N("Forearm"+side, fore, (sx*0.305, 1.07, 0.005), quat_z(-sx*7))
        N("Hand"+side, hand, (sx*0.325, 0.89, 0.01), sc=(0.8, 1.2, 0.55))
    # neck + head
    neck = cylinder(b, 0.052, 0.058, 0.13, skin); N("Neck", neck, (0, 1.61, 0))
    head = sphere(b, 0.115, skin); N("Head", head, (0, 1.73, 0), sc=(0.92, 1.12, 0.98))
    haircap = sphere(b, 0.124, hair, y1=math.radians(108))
    N("Hair", haircap, (0, 1.742, -0.014), sc=(0.94, 1.14, 1.0))
    if female:
        hairback = cylinder(b, 0.115, 0.085, 0.36, hair)
        N("HairBack", hairback, (0, 1.55, -0.095))
    eyem = sphere(b, 0.014, eye, seg=10, rings=8)
    for sx in (-1, 1):
        N("Eye", eyem, (sx*0.043, 1.745, 0.104))
    b.save(OUT / filename)

build("male", "male.glb")
build("female", "female.glb")
