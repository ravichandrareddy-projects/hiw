"""Fit CC0 MakeHuman assets and build portable glTF PBR materials."""
from pathlib import Path
import os
import tempfile
import bpy
import numpy as np
from bl_ext.blender_org.mpfb.services import HumanService

PACK = Path(os.environ.get("HIW_MH_ASSETS", str(Path(tempfile.gettempdir()) / "hiw-mh-system")))
PARTS = {
    "Eyes": ("eyes", "low-poly"),
    "Brows": ("eyebrows", ("eyebrow001", "eyebrow006")),
    "Lashes": ("eyelashes", "eyelashes01"),
    "Hair": ("hair", ("short01", "ponytail01")),
    "Kit": ("clothes", ("male_casualsuit06", "female_casualsuit01")),
    "Trainers": ("clothes", "shoes05"),
    "Teeth": ("teeth", "teeth_base"),
}
TYPES = dict(Eyes="Eyes", Brows="Eyebrows", Lashes="Eyelashes", Hair="Hair",
             Kit="Clothes", Trainers="Clothes", Teeth="Teeth")


def prepare_texture(path, limit, tint=None, normal=False):
    code = path.stem + (" HIW" if tint else "") + (" Normal" if normal else "") + str(limit)
    if code in bpy.data.images:
        return bpy.data.images[code]
    im = bpy.data.images.load(str(path), check_existing=False)
    im.name = code
    if normal:
        im.colorspace_settings.name = "Non-Color"
    w,h = im.size[:]
    if max(w,h)>limit:
        scale = limit / max(w,h)
        im.scale(max(1,round(w*scale)),max(1,round(h*scale)))
    if tint:
        pixels = np.empty(len(im.pixels),dtype=np.float32)
        im.pixels.foreach_get(pixels)
        pixels.reshape(-1,4)[:,:3] *= np.asarray(tint)
        im.pixels.foreach_set(pixels)
        im.update()
    im.pack()
    return im


def pbr(obj, label, texture=None, tint=None, normal=None, roughness=.63, alpha=False,
        factor=(1,1,1), limit=1024):
    material=bpy.data.materials.new(label)
    material.use_nodes=True
    obj.data.materials.clear()
    obj.data.materials.append(material)
    tree=material.node_tree
    bs=next(n for n in tree.nodes if n.type=="BSDF_PRINCIPLED")
    bs.inputs["Roughness"].default_value=roughness
    bs.inputs["Base Color"].default_value=(*factor,1)
    if texture:
        node=tree.nodes.new("ShaderNodeTexImage")
        node.image=prepare_texture(texture,limit,tint)
        tree.links.new(node.outputs["Color"],bs.inputs["Base Color"])
        if alpha:
            tree.links.new(node.outputs["Alpha"],bs.inputs["Alpha"])
            material.surface_render_method="DITHERED"
            material.use_transparency_overlap=False
    if normal and normal.exists():
        node=tree.nodes.new("ShaderNodeTexImage")
        node.image=prepare_texture(normal,1024,normal=True)
        nm=tree.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value=.55
        tree.links.new(node.outputs["Color"],nm.inputs["Color"])
        tree.links.new(nm.outputs["Normal"],bs.inputs["Normal"])
    return material,bs


def skin(name):
    b=bpy.data.objects[name+" MPFB Base"]
    gender="male" if name=="Adam" else "female"
    texture=next((PACK/"skins"/("young_asian_"+gender)).glob("*.png"))
    pbr(b,name+" Skin",texture,limit=2048,roughness=.53)


def fabric(obj, folder, name, height):
    mat,bs=pbr(obj,name+" Performance Knit",normal=next(folder.glob("*_normal.png")),roughness=.76)
    # Color is stored in glTF COLOR_0. A side panel and twin sleeve bands follow the fitted mesh.
    layer=obj.data.color_attributes.new(name="Team Colors",type="BYTE_COLOR",domain="POINT")
    coords=np.array([v.co[:] for v in obj.data.vertices])
    z=coords[:,2]/height
    x=np.abs(coords[:,0])/height
    swatch=np.tile([.012,.016,.020,1],(len(z),1))
    upper=z>.56
    swatch[upper]=[.038,.048,.052,1]
    side_panel=upper & (x>.084) & (x<.105) & (z>.596) & (z<.766)
    sleeve=upper & (x>.149) & (x<.167) & (z>.66)
    swatch[side_panel|sleeve]=[.008,.31,.15,1]
    layer.data.foreach_set("color",swatch.astype(np.float32).ravel())
    node=mat.node_tree.nodes.new("ShaderNodeVertexColor")
    node.layer_name=layer.name
    mat.node_tree.links.new(node.outputs["Color"],bs.inputs["Base Color"])


def fit(name, labels):
    scene=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=scene
    b=bpy.data.objects[name+" MPFB Base"]
    for label in labels:
        if scene.objects.get(name+" "+label):
            continue
        category,asset=PARTS[label]
        if isinstance(asset,tuple):
            asset=asset[0 if name=="Adam" else 1]
        folder=PACK/category/asset
        fitted=HumanService.add_mhclo_asset(str(folder/(asset+".mhclo")),b,asset_type=TYPES[label],
            material_type="NONE",subdiv_levels=0)
        fitted.name=name+" "+label
        fitted["asset_folder"]=str(folder)
        fitted["asset_id"]=asset
        if label=="Kit":
            fabric(fitted,folder,name,b.dimensions.z)
        elif label=="Eyes":
            pbr(fitted,name+" Brown Iris",PACK/"eyes/materials/brown_eye.png",roughness=.26)
        elif label=="Teeth":
            textures=list(folder.glob("*diffuse*png"))
            pbr(fitted,name+" Dental",textures[0] if textures else None,factor=(.77,.67,.55),roughness=.37)
        else:
            textures=list(folder.glob("*diffuse*png")) or list(folder.glob("*.png"))
            pbr(fitted,name+" "+label,textures[0],tint=(.19,.19,.20) if label=="Hair" else None,
                roughness=.51 if label=="Hair" else .65,alpha=label in ("Hair","Brows","Lashes"))
        print(fitted.name,len(fitted.data.vertices),fitted.parent.name if fitted.parent else None)

