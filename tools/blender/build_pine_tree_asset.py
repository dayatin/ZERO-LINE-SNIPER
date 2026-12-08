"""Zero Line — Boreal Conifer Pine Tree (prop_pine_tree_v1) Builder.

Creates editable art-source/props/prop_pine_tree_v1.blend (~9.2m tall):
  - Tapered grooved conifer trunk (sunk -0.15m at base for clean slope planting)
  - 4 layered boreal needle bough tiers (LOD0 / LOD1 / LOD2)
  - PineTrunk_COL tight cylindrical trunk collision (leaves upper boughs passable for bullets/optics)
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build Zero Line boreal pine tree asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_cone(name: str, z_center: float, r1: float, r2: float, height: float, verts: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=height, location=(0.0, 0.0, z_center))
    obj = bpy.context.active_object
    obj.name = name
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


def build_pine_lod(lod: int, mat_bark: bpy.types.Material, mat_needles: bpy.types.Material, mat_top: bpy.types.Material) -> bpy.types.Object:
    verts = 12 if lod == 0 else (8 if lod == 1 else 6)
    parts = [
        add_cone(f"Trunk_L{lod}", 4.3, 0.28, 0.06, 8.8, verts, mat_bark),
        add_cone(f"BoughLow_L{lod}", 3.4, 2.25, 0.35, 2.6, verts, mat_needles),
        add_cone(f"BoughMid_L{lod}", 5.0, 1.85, 0.25, 2.5, verts, mat_needles),
        add_cone(f"BoughHigh_L{lod}", 6.5, 1.40, 0.15, 2.3, verts, mat_top),
        add_cone(f"BoughCrown_L{lod}", 8.0, 0.90, 0.02, 2.2, verts, mat_top),
    ]
    return join_and_uv(parts, f"PineTree_LOD{lod}")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_bark = make_pbr_material("MAT_Pine_BarkDark", (0.14, 0.10, 0.07), roughness=0.92)
    mat_needles = make_pbr_material("MAT_Pine_BorealDeep", (0.07, 0.14, 0.08), roughness=0.88)
    mat_top = make_pbr_material("MAT_Pine_FoliageSunlit", (0.10, 0.18, 0.10), roughness=0.86)

    build_pine_lod(0, mat_bark, mat_needles, mat_top)
    build_pine_lod(1, mat_bark, mat_needles, mat_top)
    build_pine_lod(2, mat_bark, mat_needles, mat_top)

    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.28, depth=4.5, location=(0.0, 0.0, 2.25))
    col = bpy.context.active_object
    col.name = "PineTrunk_COL"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED PINE TREE: {out_path}")


if __name__ == "__main__":
    main()
