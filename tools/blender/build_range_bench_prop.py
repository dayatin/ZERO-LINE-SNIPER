"""Zero Line — Tactical Sniper Shooting Bench & Range Console Generator (prop_range_bench_v1).

Creates an editable shooting bench (1.60 m x 0.90 m x 0.78 m top) with steel leg frame,
composite deck, canvas sandbag rifle rest, and mounted range-control switch box.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate prop_range_bench_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, color: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def add_uvs(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def add_box(name: str, loc: tuple[float, float, float], size: tuple[float, float, float], mat: bpy.types.Material | None = None) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_bench(prefix: str, mat_frame: bpy.types.Material, mat_top: bpy.types.Material, mat_bag: bpy.types.Material, mat_console: bpy.types.Material, detailed: bool) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    # Tabletop (Z = 0.75m center, top at 0.78m): 4 longitudinal weather-treated slats on LOD0
    if detailed:
        for pi in range(4):
            py = -0.33 + pi * 0.22
            parts.append(add_box(f"{prefix}_Plank{pi}", (0.0, py, 0.75), (1.60, 0.20, 0.06), mat_top))
        parts.append(add_box(f"{prefix}_ApronL", (-0.79, 0.0, 0.74), (0.03, 0.90, 0.08), mat_frame))
        parts.append(add_box(f"{prefix}_ApronR", (0.79, 0.0, 0.74), (0.03, 0.90, 0.08), mat_frame))
    else:
        parts.append(add_box(f"{prefix}_Top", (0.0, 0.0, 0.75), (1.60, 0.90, 0.06), mat_top))
    # 4 Steel legs grounded at Z=0.0m with rubber leveling feet
    for i, (lx, ly) in enumerate(((-0.70, -0.36), (0.70, -0.36), (-0.70, 0.36), (0.70, 0.36))):
        parts.append(add_box(f"{prefix}_Leg{i}", (lx, ly, 0.36), (0.06, 0.06, 0.72), mat_frame))
        if detailed:
            parts.append(add_box(f"{prefix}_Foot{i}", (lx, ly, 0.02), (0.095, 0.095, 0.04), mat_frame))
    # Lower cross-stretcher bars
    parts.append(add_box(f"{prefix}_TieF", (0.0, -0.36, 0.18), (1.40, 0.04, 0.04), mat_frame))
    parts.append(add_box(f"{prefix}_TieB", (0.0, 0.36, 0.18), (1.40, 0.04, 0.04), mat_frame))

    # Twin-bolster canvas sandbag shooting rest on forward edge of tabletop
    if detailed:
        for sy, rad in ((-0.24, 0.09), (-0.24, 0.065)):
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=rad, depth=0.30 if rad > 0.07 else 0.16, location=(-0.15, sy, 0.845 if rad > 0.07 else 0.89))
            bag = bpy.context.active_object
            bag.name = f"{prefix}_Sandbag_{rad}"
            bag.rotation_euler = (0.0, math.radians(90.0), 0.0)
            bag.scale = (1.0, 1.32, 0.72)
            bag.data.materials.append(mat_bag)
            parts.append(bag)

    # Sloped range-control floodlight console box + hood bezel on right corner
    parts.append(add_box(f"{prefix}_Console", (0.56, 0.12, 0.88), (0.24, 0.20, 0.20), mat_console))
    if detailed:
        parts.append(add_box(f"{prefix}_ConsoleHood", (0.56, 0.10, 0.99), (0.26, 0.22, 0.03), mat_frame))

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bench = bpy.context.active_object
    bench.name = prefix
    apply_transforms(bench)
    add_uvs(bench)
    return bench


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_frame = make_pbr_material("MAT_Bench_Steel", (0.11, 0.12, 0.13), metallic=0.80, roughness=0.45)
    mat_top = make_pbr_material("MAT_Bench_Composite", (0.22, 0.24, 0.21), metallic=0.05, roughness=0.74)
    mat_bag = make_pbr_material("MAT_Bench_CanvasBag", (0.36, 0.32, 0.24), metallic=0.0, roughness=0.92)
    mat_console = make_pbr_material("MAT_Bench_Console", (0.16, 0.26, 0.18), metallic=0.30, roughness=0.50)

    build_bench("RangeBench_LOD0", mat_frame, mat_top, mat_bag, mat_console, detailed=True)
    build_bench("RangeBench_LOD1", mat_frame, mat_top, mat_bag, mat_console, detailed=False)

    col = add_box("RangeBench_COL", (0.0, 0.0, 0.39), (1.60, 0.90, 0.78))
    apply_transforms(col)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
