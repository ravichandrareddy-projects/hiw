"""Build a MakeHuman character in its own Blender scene. Call from Blender MCP."""
from pathlib import Path
import bpy
from mathutils import Vector
from bl_ext.blender_org.mpfb.services import HumanService, TargetService

ROOT = Path(__file__).resolve().parents[1]
PROFILES = {
    "Adam": dict(gender=1.0, height=0.55, muscle=0.63, weight=0.49, proportions=0.55),
    "Eve": dict(gender=0.0, height=0.47, muscle=0.57, weight=0.48, proportions=0.54),
}
HEIGHT = {"Adam": 1.78, "Eve": 1.65}


def frame_view(z, distance, direction=(0, -1, 0), textured=False):
    window = bpy.context.window
    area = next(a for a in window.screen.areas if a.type == "VIEW_3D")
    space = area.spaces.active
    space.show_region_ui = False
    space.overlay.show_overlays = False
    space.region_3d.view_rotation = Vector(direction).to_track_quat("Z", "Y")
    space.region_3d.view_location = (0, 0, z)
    space.region_3d.view_distance = distance
    space.region_3d.view_perspective = "ORTHO"
    space.shading.type = "MATERIAL" if textured else "SOLID"
    if textured:
        space.shading.studio_light = "studio.exr"
        space.shading.studiolight_intensity = 1.1
        space.shading.use_scene_lights = False
        space.shading.use_scene_world = False
    area.tag_redraw()
    space.region_3d.update()


def capture(filename):
    area = next(a for a in bpy.context.window.screen.areas if a.type == "VIEW_3D")
    area.spaces.active.region_3d.update()
    result = bpy.types.blendermcp_server.get_viewport_screenshot(
        max_size=1100, filepath=str(ROOT / "previews" / filename), format="png")
    if "error" in result:
        raise RuntimeError(result["error"])


def create_base(name):
    scene = bpy.data.scenes.new("HIW " + name)
    bpy.context.window.scene = scene
    settings = TargetService.get_default_macro_info_dict()
    settings.update(PROFILES[name])
    settings["age"] = 0.5
    body = HumanService.create_human(macro_detail_dict=settings)
    body.name = name + " MPFB Base"
    scene["hiw_character"] = name
    scene["design_age_years"] = 25
    body["HIW editable master"] = True
    bpy.context.view_layer.update()
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    h = evaluated.dimensions.z
    frame_view(h * 0.83, 0.95, (0.14, -1, 0.015))
    print(name, "base", len(body.data.vertices), "vertices including helpers", round(h, 4), "m")
