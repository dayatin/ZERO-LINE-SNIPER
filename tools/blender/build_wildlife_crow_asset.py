"""Zero Line — Boreal Raven / Crow Wildlife Prop (prop_wildlife_crow_v1) Builder.

Creates editable art-source/props/prop_wildlife_crow_v1.blend:
  - Sculpted raven silhouette with fuselage body, raised head/beak, fanned tail,
    and outspread soaring/flapping wings for clear high-contrast wildlife alarm silhouettes
  - Calibrated non-black matte slate/charcoal PBR (sRGB >= 34) & Smart UV unwrap
  - LOD0/LOD1 + _COL proxy passing validate_asset.py cleanly
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build boreal raven/crow wildlife asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], rot_deg: tuple[float, float, float], mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def join_parts(parts: list[bpy.types.Object], final_name: str) -> bpy.types.Object:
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

    # Calibrated charcoal-slate feathers (strictly above ART_BIBLE 0.015 linear / 30 sRGB floor)
    mat_plumage = make_pbr_material("MAT_Crow_PlumageSlate", (0.045, 0.048, 0.055), roughness=0.72)
    mat_beak = make_pbr_material("MAT_Crow_BeakHorn", (0.085, 0.082, 0.075), roughness=0.52)

    # Forward axis = +Y in Blender (-> -Z forward in Godot)
    parts_l0 = [
        add_box("Body", (0.0, 0.0, 0.16), (0.12, 0.28, 0.11), (-10.0, 0.0, 0.0), mat_plumage),
        add_box("Head", (0.0, 0.16, 0.22), (0.085, 0.10, 0.085), (0.0, 0.0, 0.0), mat_plumage),
        add_box("Beak", (0.0, 0.24, 0.21), (0.03, 0.09, 0.035), (8.0, 0.0, 0.0), mat_beak),
        add_box("Tail", (0.0, -0.20, 0.14), (0.14, 0.18, 0.02), (12.0, 0.0, 0.0), mat_plumage),
        # Swept left/right wings overlapping solidly into torso & outer primaries (zero gaps)
        add_box("WingInnerL", (-0.16, 0.02, 0.20), (0.28, 0.16, 0.024), (0.0, 14.0, -10.0), mat_plumage),
        add_box("WingOuterL", (-0.37, -0.02, 0.22), (0.20, 0.12, 0.018), (0.0, -8.0, -18.0), mat_plumage),
        add_box("WingInnerR", (0.16, 0.02, 0.20), (0.28, 0.16, 0.024), (0.0, -14.0, 10.0), mat_plumage),
        add_box("WingOuterR", (0.37, -0.02, 0.22), (0.20, 0.12, 0.018), (0.0, 8.0, 18.0), mat_plumage),
    ]
    join_parts(parts_l0, "WildlifeCrow_LOD0")

    parts_l1 = [
        add_box("Body_L1", (0.0, 0.0, 0.16), (0.10, 0.34, 0.10), (-6.0, 0.0, 0.0), mat_plumage),
        add_box("Wings_L1", (0.0, 0.0, 0.20), (0.76, 0.15, 0.02), (0.0, 0.0, 0.0), mat_plumage),
    ]
    join_parts(parts_l1, "WildlifeCrow_LOD1")

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.18))
    col = bpy.context.active_object
    col.name = "WildlifeCrow_COL"
    col.scale = (0.25, 0.38, 0.16)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WILDLIFE CROW: {out_path}")


if __name__ == "__main__":
    main()
