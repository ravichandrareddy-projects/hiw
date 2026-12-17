"""Rebuild both avatars in an empty output folder from a live Blender session with MPFB enabled."""
import os
from pathlib import Path

SCRIPTS=Path(__file__).resolve().parent
for module in ("character","wardrobe","textiles","morphs","motion","package_character","fit_clearance","seam_finish","face_revision"):
    path=SCRIPTS/(module+".py")
    exec(compile(path.read_text(encoding="utf-8-sig"),str(path),"exec"),globals())


def build(output_folder):
    global ROOT
    ROOT=Path(output_folder).resolve()
    if not PACK.is_dir():
        raise FileNotFoundError("Set HIW_MH_ASSETS to the extracted MakeHuman CC0 system pack.")
    if any(bpy.data.scenes.get("HIW "+n) for n in PROFILES):
        raise RuntimeError("Start in a fresh Blender session to avoid character name collisions.")
    if any((ROOT/"source"/("HIW_"+n+".blend")).exists() or (ROOT/"mobile"/("HIW_"+n+".glb")).exists() for n in PROFILES):
        raise FileExistsError("Choose an empty HIW_AVATAR_OUTPUT directory for a new build.")
    for folder in ("source","mobile","previews"):
        (ROOT/folder).mkdir(parents=True,exist_ok=True)
    for name in PROFILES:
        create_base(name)
        scene=bpy.context.window.scene
        body=bpy.data.objects[name+" MPFB Base"]
        height=body.dimensions.z
        rig=HumanService.add_builtin_rig(body,"game_engine")
        rig.name=name+" Skeleton"
        skin(name)
        fit(name,list(PARTS))
        kit_texture(name,height)
        build_shapes(name)
        author(name,["Idle","Breathing","Walking"])
        finish_materials(name)
        clearance(name)
        ease_seams(name)
        sleeve_morph_ease(name)
        author(name,LENGTHS)
        revise_face(name)
        export_character(name)


if __name__=="__main__":
    output=os.environ.get("HIW_AVATAR_OUTPUT")
    if not output:
        raise RuntimeError("Set HIW_AVATAR_OUTPUT to the destination folder.")
    build(output)

