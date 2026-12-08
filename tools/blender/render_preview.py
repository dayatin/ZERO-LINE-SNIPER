"""Zero Line — Headless Blender Studio Preview Renderer for Visual QA.

Renders a clean 3/4 studio beauty preview (Cycles CPU with denoising for
reliable integrated-GPU workstation execution) hiding LOD1/LOD2/COL helpers.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Render headless studio preview PNG for Visual QA.")
    parser.add_argument("--out", required=True, help="Output PNG path")
    parser.add_argument("--res", type=int, default=768, help="Square preview resolution")
    parser.add_argument("--samples", type=int, default=24, help="Cycles CPU sample count")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    scene = bpy.context.scene

    # Hide LOD1/LOD2/Collision helpers from hero beauty preview
    visible_meshes: list[bpy.types.Object] = []
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            upper = obj.name.upper()
            if "LOD1" in upper or "LOD2" in upper or "LOD3" in upper or "COL" in upper:
                obj.hide_render = True
            else:
                obj.hide_render = False
                visible_meshes.append(obj)

    # Compute bounding box center and radius for automatic framing
    pts: list[Vector] = []
    for obj in visible_meshes:
        for corner in obj.bound_box:
            pts.append(obj.matrix_world @ Vector(corner))
    if pts:
        min_v = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        max_v = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        center = (min_v + max_v) * 0.5
        radius = max((max_v - min_v).length * 0.5, 0.15)
        floor_z = min(0.0, min_v.z - 0.005)
    else:
        center = Vector((0.0, 0.0, 0.8))
        radius = 1.0
        floor_z = 0.0

    # Neutral studio ground shadow catcher / backdrop plane
    bpy.ops.mesh.primitive_plane_add(size=radius * 12.0, location=(center.x, center.y, floor_z))
    floor = bpy.context.active_object
    floor.name = "_PreviewStudioFloor"
    floor_mat = bpy.data.materials.new("_StudioFloorMat")
    floor_mat.use_nodes = True
    bsdf = floor_mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.14, 0.15, 0.16, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    floor.data.materials.append(floor_mat)

    # 3-point studio lighting
    def add_area_light(name: str, loc: tuple[float, float, float], energy: float, size: float) -> None:
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.size = size
        lo = bpy.data.objects.new(name=name, object_data=ld)
        scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        direction = center - lo.location
        lo.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    e_scale = max(min(radius * radius, 2.5), 0.08)
    add_area_light("_KeyLight", (center.x + radius * 2.4, center.y - radius * 2.2, center.z + radius * 2.0), 320.0 * e_scale, radius * 1.5)
    add_area_light("_FillLight", (center.x - radius * 2.6, center.y - radius * 1.6, center.z + radius * 1.1), 110.0 * e_scale, radius * 2.0)
    add_area_light("_RimLight", (center.x - radius * 0.6, center.y + radius * 2.5, center.z + radius * 1.8), 180.0 * e_scale, radius * 1.2)

    # Neutral world background
    if scene.world is None:
        scene.world = bpy.data.worlds.new("_StudioWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.09, 0.10, 0.12, 1.0)
        bg.inputs["Strength"].default_value = 0.7

    # 3/4 Hero Camera
    cam_data = bpy.data.cameras.new("_PreviewCamera")
    cam_data.lens = 50.0
    cam_obj = bpy.data.objects.new("_PreviewCamera", cam_data)
    scene.collection.objects.link(cam_obj)
    dist = radius * 2.95
    cam_obj.location = Vector((
        center.x + dist * math.cos(math.radians(-58.0)),
        center.y + dist * math.sin(math.radians(-58.0)),
        center.z + radius * 0.42,
    ))
    cam_obj.rotation_euler = (center - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    # Cycles CPU (fast on 14-core Intel Core Ultra 5, zero GPU driver variance)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = args.res
    scene.render.resolution_y = args.res
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    print(f"PREVIEW RENDERED: {out_path}")


if __name__ == "__main__":
    main()
