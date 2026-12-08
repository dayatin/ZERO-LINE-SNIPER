"""Zero Line — Tactical Early-Warning Radar Dish (env_radar_dish_v1) Builder.

Creates editable art-source/environments/env_radar_dish_v1.blend (~3.2m tall):
  - Heavy steel tripod pedestal, rotating turret yoke, parabolic reflector dish, feed horn
  - Separate RadarTurret_LOD0 & RadarDish_LOD0 nodes for rotation/damage destruction states
  - LOD1 silhouette + RadarDish_COL collision mesh
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build Zero Line radar dish objective asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, loc: tuple[float, float, float], radius: float, depth: float, verts: int, rot_deg: tuple[float, float, float], mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def join_and_uv(parts: list[bpy.types.Object], final_name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_frame = make_pbr_material("MAT_Radar_SteelFrame", (0.16, 0.18, 0.17), 0.72, 0.46)
    mat_dish = make_pbr_material("MAT_Radar_CompositeDish", (0.48, 0.49, 0.47), 0.12, 0.62)
    mat_beacon = make_pbr_material("MAT_Radar_BeaconAmber", (0.85, 0.32, 0.08), 0.05, 0.25)

    # 1. Fixed Base Plinth + Yoke Support (RadarBase_LOD0)
    base_parts = [
        add_box("BasePlinth", (0.0, 0.0, 0.12), (1.8, 1.8, 0.24), mat_frame),
        add_cyl("CenterMast", (0.0, 0.0, 0.72), 0.28, 1.0, 14, (0.0, 0.0, 0.0), mat_frame),
        add_box("TurretYoke", (0.0, 0.0, 1.38), (0.72, 0.56, 0.42), mat_frame),
    ]
    join_and_uv(base_parts, "RadarBase_LOD0")

    # 2. Tilted Parabolic Reflector Dish + Feed Horn + Struts (RadarDish_LOD0)
    dish_parts = [
        add_cyl("DishBackplate", (0.0, 0.0, 2.15), 1.05, 0.16, 20, (-58.0, 0.0, 0.0), mat_dish),
        add_cyl("DishOuterRim", (0.0, 0.12, 2.22), 1.18, 0.10, 20, (-58.0, 0.0, 0.0), mat_frame),
        add_cyl("FeedBoom", (0.0, 0.48, 2.45), 0.055, 0.92, 10, (-58.0, 0.0, 0.0), mat_frame),
        add_box("FeedHornCap", (0.0, 0.88, 2.70), (0.18, 0.18, 0.18), mat_beacon),
    ]
    join_and_uv(dish_parts, "RadarDish_LOD0")

    # 3. LOD1
    lod1_parts = [
        add_cyl("RadarLOD1_Mast", (0.0, 0.0, 0.75), 0.35, 1.5, 8, (0.0, 0.0, 0.0), mat_frame),
        add_cyl("RadarLOD1_Dish", (0.0, 0.0, 2.15), 1.12, 0.18, 10, (-58.0, 0.0, 0.0), mat_dish),
    ]
    join_and_uv(lod1_parts, "RadarDish_LOD1")

    # 4. Collision Hull
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.15, 1.45))
    col = bpy.context.active_object
    col.name = "RadarDish_COL"
    col.scale = (2.2, 2.0, 2.9)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED RADAR DISH ASSET: {out_path}")


if __name__ == "__main__":
    main()
