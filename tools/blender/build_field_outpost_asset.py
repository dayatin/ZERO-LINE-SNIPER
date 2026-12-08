"""Zero Line — Enterable Tactical Field Outpost Interior (env_field_outpost_v1) Builder.

Creates editable art-source/environments/env_field_outpost_v1.blend (6.0m x 5.0m x 3.2m):
  - Enterable concrete bunker interior with clear 1.4m doorway (+Y) and 3 open sniper window bays
  - Interior steel desk + tactical comms console
  - Non-overlapping multi-part _COL collision walls leaving doorway/window openings navigable
  - Calibrated ACES concrete/steel PBR materials & Smart UV unwrap across LOD0/LOD1/LOD2
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build enterable field outpost interior asset.")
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


def add_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], mat: bpy.types.Material | None = None) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def join_parts(parts: list[bpy.types.Object], final_name: str, uv: bool = True) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if uv:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def wall_specs() -> list[tuple[str, tuple[float, float, float], tuple[float, float, float], str]]:
    """Return structural wall/slab specs: (tag, loc, dims, mat_key). Leaves +Y doorway and 3 windows clear."""
    return [
        ("Floor", (0.0, 0.0, 0.08), (6.0, 5.0, 0.16), "concrete"),
        ("Roof", (0.0, 0.0, 3.10), (6.4, 5.4, 0.24), "concrete"),
        # Back wall (-Y = -2.35): low sill, lintel header, left & right piers framing center 2.4m window
        ("BackSill", (0.0, -2.35, 0.58), (5.6, 0.30, 0.84), "concrete"),
        ("BackHead", (0.0, -2.35, 2.55), (5.6, 0.30, 0.86), "concrete"),
        ("BackPierL", (-2.05, -2.35, 1.56), (1.5, 0.30, 1.12), "concrete"),
        ("BackPierR", (2.05, -2.35, 1.56), (1.5, 0.30, 1.12), "concrete"),
        # Front wall (+Y = +2.35): center doorway (X in -0.70..+0.70, Z < 2.35) clear!
        ("FrontL", (-1.85, 2.35, 1.56), (2.3, 0.30, 2.84), "concrete"),
        ("FrontR", (1.85, 2.35, 1.56), (2.3, 0.30, 2.84), "concrete"),
        ("FrontLintel", (0.0, 2.35, 2.68), (1.4, 0.30, 0.60), "steel"),
        # Left wall (-X = -2.85): window aperture in middle (Y in -1.0..+1.0, Z in 1.0..2.1)
        ("LeftSill", (-2.85, 0.0, 0.58), (0.30, 4.4, 0.84), "concrete"),
        ("LeftHead", (-2.85, 0.0, 2.55), (0.30, 4.4, 0.86), "concrete"),
        ("LeftPierF", (-2.85, 1.60, 1.56), (0.30, 1.2, 1.12), "concrete"),
        ("LeftPierB", (-2.85, -1.60, 1.56), (0.30, 1.2, 1.12), "concrete"),
        # Right wall (+X = +2.85): window aperture in middle
        ("RightSill", (2.85, 0.0, 0.58), (0.30, 4.4, 0.84), "concrete"),
        ("RightHead", (2.85, 0.0, 2.55), (0.30, 4.4, 0.86), "concrete"),
        ("RightPierF", (2.85, 1.60, 1.56), (0.30, 1.2, 1.12), "concrete"),
        ("RightPierB", (2.85, -1.60, 1.56), (0.30, 1.2, 1.12), "concrete"),
    ]


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_conc = make_pbr_material("MAT_Outpost_CastConcrete", (0.34, 0.35, 0.33), 0.0, 0.88)
    mat_steel = make_pbr_material("MAT_Outpost_ReinforcedSteel", (0.14, 0.16, 0.17), 0.72, 0.48)
    mat_console = make_pbr_material("MAT_Outpost_CommsConsole", (0.09, 0.11, 0.12), 0.35, 0.55)
    mat_screen = make_pbr_material("MAT_Outpost_RadarScreen", (0.12, 0.42, 0.28), 0.05, 0.20)
    mats = {"concrete": mat_conc, "steel": mat_steel}

    specs = wall_specs()

    # LOD0 + Interior Props + Steel Window Frames
    lod0_parts = [add_box(f"{t}_L0", loc, dims, mats[m]) for t, loc, dims, m in specs]
    # Interior table & comms gear cleanly seated on Floor (Z = 0.16 top face)
    lod0_parts.append(add_box("InteriorDeskTop_L0", (-1.35, -1.65, 0.92), (1.8, 0.75, 0.06), mat_steel))
    lod0_parts.append(add_box("InteriorDeskLegL_L0", (-2.15, -1.65, 0.54), (0.08, 0.65, 0.76), mat_steel))
    lod0_parts.append(add_box("InteriorDeskLegR_L0", (-0.55, -1.65, 0.54), (0.08, 0.65, 0.76), mat_steel))
    lod0_parts.append(add_box("CommsTerminal_L0", (-1.35, -1.70, 1.15), (0.75, 0.35, 0.40), mat_console))
    lod0_parts.append(add_box("CommsScreen_L0", (-1.35, -1.52, 1.18), (0.58, 0.03, 0.26), mat_screen))
    join_parts(lod0_parts, "FieldOutpost_LOD0", uv=True)

    # LOD1 (structural shell only)
    lod1_parts = [add_box(f"{t}_L1", loc, dims, mats[m]) for t, loc, dims, m in specs]
    join_parts(lod1_parts, "FieldOutpost_LOD1", uv=True)

    # LOD2 (exterior bunker silhouette)
    lod2_parts = [add_box("OutpostBox_L2", (0.0, 0.0, 1.56), (6.0, 5.0, 3.12), mat_conc)]
    join_parts(lod2_parts, "FieldOutpost_LOD2", uv=True)

    # Multi-part _COL proxies leaving doorway (+Y) and window apertures genuinely open!
    for t, loc, dims, _m in specs:
        add_box(f"Outpost_{t}_COL", loc, dims, None)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED FIELD OUTPOST: {out_path}")


if __name__ == "__main__":
    main()
