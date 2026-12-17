"""Upgrade a local copy of an HIW character inside the running Blender session."""
from pathlib import Path
from math import radians
import runpy
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
PACK = Path(tempfile.gettempdir()) / "hiw-mh-system"
SURFACES = runpy.run_path(str(ROOT / "scripts" / "textiles.py"))


def coordinates(points):
    result = np.empty((len(points), 3), np.float32)
    points.foreach_get("co", result.ravel())
    return result


def shape(obj, name, points):
    key = obj.shape_key_add(name=name, from_mix=False)
    key.data.foreach_set("co", points.astype(np.float32).ravel())
    return key


def shader(obj):
    return next(n for n in obj.active_material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def painted_image(name, rgba, data=False):
    h, w = rgba.shape[:2]
    im = bpy.data.images.new(name, width=w, height=h, alpha=False)
    if data:
        im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.update()
    im.pack()
    return im


def fit_eyes(scene, name, old, master):
    from bl_ext.blender_org.mpfb.services import HumanService
    eye = scene.objects.get(name + " V2 Ocular Surface")
    if eye is None:
        master.hide_viewport = False
        try:
            eye = HumanService.add_mhclo_asset(str(PACK / "eyes/high-poly/high-poly.mhclo"),
                master, asset_type="Eyes", material_type="NONE", subdiv_levels=0)
        finally:
            master.hide_viewport = True
    eye.name = name + " V2 Ocular Surface"
    eye.parent = old.parent
    eye.matrix_parent_inverse = old.matrix_parent_inverse.copy()
    eye.matrix_basis = old.matrix_basis.copy()
    eye.data.materials.clear()
    eye.data.materials.append(old.active_material.copy())
    iris = shader(eye)
    iris.inputs["Roughness"].default_value = .22
    iris.inputs["Coat Weight"].default_value = .20
    image_node = iris.inputs["Base Color"].links[0].from_node
    image_node.image = bpy.data.images.load(str(PACK / "eyes/materials/brownlight_eye.png"), check_existing=False)
    image_node.image.pack()
    cornea = bpy.data.materials.new(name + " Tear film")
    cornea.use_nodes = True
    bs = next(n for n in cornea.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = (.84, .88, .90, 1)
    bs.inputs["Roughness"].default_value = .085
    bs.inputs["Alpha"].default_value = .035
    cornea.surface_render_method = "BLENDED"
    cornea.use_backface_culling = True
    eye.data.materials.append(cornea)
    shells = SURFACES["components"](eye.data)
    assert sorted(map(len, shells)) == [256, 256, 276, 276]
    film = set(i for shell in shells if len(shell) == 256 for i in shell)
    for poly in eye.data.polygons:
        poly.use_smooth = True
        poly.material_index = int(poly.vertices[0] in film)
    base = coordinates(eye.data.vertices)
    base[:, 1] += .0019   # Seat both optical surfaces inside the established eyelid envelope.
    eye.data.vertices.foreach_set("co", base.ravel())
    eye.shape_key_add(name="Basis")
    old_base = coordinates(old.data.vertices)
    if old.data.shape_keys:
        for k in list(old.data.shape_keys.key_blocks)[1:]:
            delta = coordinates(k.data) - old_base
            shifted = base.copy()
            for sign in (-1, 1):
                shifted[sign*base[:, 0] > 0] += delta[sign*old_base[:, 0] > 0].mean(0)
            shape(eye, k.name, shifted)
    for label, axis, degrees in (("Look_Left", "Z", 10), ("Look_Right", "Z", -10),
                                ("Look_Up", "X", -6), ("Look_Down", "X", 6)):
        posed = base.copy()
        for sign in (-1, 1):
            mask = sign*base[:, 0] > 0
            pts = base[mask]
            # Spherical pivot fitted to the sclera, avoiding the raised corneal cap.
            sclera = base[next(s for s in shells if len(s) == 276 and sign*base[s[0],0] > 0)]
            system = np.column_stack((2*sclera, np.ones(len(sclera))))
            pivot = np.linalg.lstsq(system, (sclera**2).sum(1), rcond=None)[0][:3]
            posed[mask] = (pts-pivot) @ np.array(Matrix.Rotation(radians(degrees), 3, axis)).T + pivot
        shape(eye, label, posed)
    eye["HIW runtime"] = True
    eye["HIW part"] = "Eyes"
    bpy.data.objects.remove(old, do_unlink=True)
    return eye, base


def portraits(name, parts, eyes):
    body = parts["Body"]
    eye_z = float(np.mean(eyes[:,2]))
    eye_y = float(np.min(eyes[:,1]))
    factor = 1.0 if name == "Adam" else .92

    def zones(points):
        x,y,z = points.T
        x, y, z = x/factor, (y-eye_y)/factor, (z-eye_z)/factor
        front = np.clip((.066-y)/.028, 0, 1)
        def field(cx, cz, sx, sz):
            return np.exp(-((abs(x)-cx)/sx)**2-((z-cz)/sz)**2)*front
        return x, field(.044,-.034,.028,.022), field(.002,-.017,.012,.033), field(.023,-.067,.022,.012), field(.051,-.083,.024,.027), field(.074,-.022,.014,.037)

    for part in ("Body", "Brows", "Lashes"):
        obj = parts[part]
        keys = obj.data.shape_keys.key_blocks
        p = coordinates(keys[0].data)
        x, cheek, nose, lip, jaw, _ = zones(p)
        side = np.tanh(x/.017)
        delta = np.column_stack((.0013*cheek*side-.0007*jaw*side+.00055*nose,
                 -.0024*cheek-.0016*nose+.0013*jaw, .0013*cheek*side+.00058*side*lip))*factor
        for key in keys:
            key.data.foreach_set("co", (coordinates(key.data)+delta).astype(np.float32).ravel())
        p += delta
        obj.data.vertices.foreach_set("co", p.ravel())
        for label, strengths in (("Surprise", {"Brow_Raise": .77, "Relaxed": -.09}),
                                 ("Acknowledge", {"Smile": .40, "Brow_Raise": .29}),
                                 ("Squint", {"Relaxed": .65, "Eyes_Closed": .12})):
            change = sum((coordinates(keys[k].data)-p)*w for k,w in strengths.items() if k in keys)
            if np.max(np.abs(change)) > .000015:
                shape(obj, label, p+change)
        obj.data.update()
    bs = shader(body)
    tree = body.active_material.node_tree
    node = bs.inputs["Base Color"].links[0].from_node
    original = node.image
    w,h = original.size
    rgb = np.empty((h,w,4), np.float32)
    original.pixels.foreach_get(rgb.ravel())
    size = 1024
    tints = np.ones((size,size,3), np.float32)
    rough = np.full((size,size), .57, np.float32)
    allowed = coordinates(body.data.vertices)[:,2] > eye_z-.18
    for yy,xx,pts,_ in SURFACES["uv_fragments"](body.data, size, allowed):
        _,cheek,nose,lip,jaw,ear = zones(pts)
        blush = .075*cheek + .048*nose + .085*ear
        tints[yy,xx] = np.stack((1+blush+.015*lip, 1-.50*blush-.018*lip, 1-.43*blush-.03*lip), axis=1)
        rough[yy,xx] = .56-.115*nose-.095*lip+.042*cheek+.035*jaw
    assert w == h == 2048
    rgb[:,:,:3] *= tints.repeat(2,0).repeat(2,1)
    node.image = painted_image(name+" V2 complexion", np.clip(rgb,0,1))
    rough_rgb = np.ones((size,size,4), np.float32)
    luma = rgb[:,:,:3].mean(2).reshape(size,2,size,2).mean((1,3))
    detail = luma - .25*sum(np.roll(luma,s,a) for a in (0,1) for s in (-2,2))
    rough_rgb[:,:,:3] = np.clip(rough-.22*detail, .37, .69)[:,:,None]
    texture = tree.nodes.new("ShaderNodeTexImage")
    texture.image = painted_image(name+" Skin roughness", rough_rgb, data=True)
    tree.links.new(texture.outputs["Color"], bs.inputs["Roughness"])
    normal = bs.inputs["Normal"].links[0].from_node
    normal.inputs["Strength"].default_value = .55
    bs.inputs["Subsurface Weight"].default_value = .045
    bs.inputs["Subsurface Scale"].default_value = .0018
    hair = parts["Hair"]
    material = shader(hair)
    tex = material.inputs["Base Color"].links[0].from_node
    # Restore the full strand atlas from the licensed source and retain its fine alpha edges.
    full = bpy.data.images.load(str(next(Path(hair["asset_folder"]).glob("*diffuse.png"))), check_existing=False)
    w,h = full.size
    pixels = np.empty((h,w,4), np.float32)
    full.pixels.foreach_get(pixels.ravel())
    pixels[:,:,:3] *= (.37,.28,.24) if name == "Adam" else (.43,.30,.24)
    full.pixels.foreach_set(pixels.ravel())
    full.update()
    full.pack()
    tex.image = full
    material.inputs["Roughness"].default_value = .48
    material.inputs["Specular IOR Level"].default_value = .27
    for poly in hair.data.polygons:
        poly.use_smooth = True
    # Fill Eve's very fine eyebrow arches while retaining the tapered card silhouette.
    brow = parts["Brows"]
    keys = brow.data.shape_keys.key_blocks
    base = coordinates(keys[0].data)
    offset = np.zeros_like(base)
    for i,(x,y,z) in enumerate(base):
        near = abs(base[:,0]-x) < .0034
        center = (base[near,2].min()+base[near,2].max())*.5
        offset[i,2] = (z-center)*(.55 if name=="Eve" else .18)
    for k in keys:
        k.data.foreach_set("co", (coordinates(k.data)+offset).ravel())
    brow.data.vertices.foreach_set("co", (base+offset).ravel())


def author(name):
    scene = bpy.data.scenes["HIW "+name+" V2"]
    bpy.context.window.scene = scene
    parts = {o.name.split(".")[0].removeprefix(name+" "): o for o in scene.objects if o.get("HIW runtime")}
    master = next(o for o in scene.objects if "MPFB Base" in o.name)
    for part, obj in parts.items():
        obj["HIW part"] = part
    eye, points = fit_eyes(scene,name,parts["Eyes"],master)
    parts["Eyes"] = eye
    portraits(name, parts, points)
    scene["HIW V2 portrait"] = 2
    scene.frame_set(1)
    return scene, parts
