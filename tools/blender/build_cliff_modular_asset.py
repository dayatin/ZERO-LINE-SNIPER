"""Zero Line — Modular Biome Stratified Cliff Retaining Block (env_cliff_modular_v1) Builder.

Creates editable art-source/environments/env_cliff_modular_v1.blend (~8.0m x 4.5m x 5.2m)
with stepped sniper-vantage strata ledges, weathered rock overhangs, LOD0/LOD1/LOD2,
and CliffModular_COL collision proxy for slope/perch placement.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_boulder_cluster_asset as rock_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build modular stratified cliff kit asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_strata_slab(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], subdiv: int, seed_val: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if subdiv > 0:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.subdivide(number_cuts=subdiv)
        bpy.ops.object.mode_set(mode="OBJECT")
    for v in obj.data.vertices:
        # Faceted stratified cliff crags along X/Y while preserving flat walkable ledge tops
        jit_xy = 0.16 * math.sin(v.co.x * 1.3 + v.co.z * 2.1 + seed_val)
        v.co = Vector((v.co.x + jit_xy, v.co.y + jit_xy * 0.85, v.co.z))
    obj.data.materials.append(mat)
    return obj


def build_cliff(lod: int, mat_cliff: bpy.types.Material, mat_ledge: bpy.types.Material) -> bpy.types.Object:
    subdiv = 3 if lod == 0 else (2 if lod == 1 else 1)
    parts = [
        make_strata_slab(f"CliffBase_L{lod}", (0.0, 0.0, 1.10), (7.8, 4.4, 2.2), subdiv, 11, mat_cliff),
        make_strata_slab(f"CliffMidStrata_L{lod}", (0.2, -0.35, 2.85), (6.8, 3.5, 1.7), subdiv, 22, mat_ledge),
        make_strata_slab(f"CliffTopOutcrop_L{lod}", (-0.3, -0.65, 4.35), (5.6, 2.8, 1.5), subdiv, 33, mat_cliff),
        make_strata_slab(f"CliffButtressL_L{lod}", (-2.8, 0.55, 1.65), (2.2, 2.6, 3.3), max(subdiv - 1, 0), 44, mat_ledge),
        make_strata_slab(f"CliffButtressR_L{lod}", (2.9, 0.45, 1.45), (2.0, 2.4, 2.9), max(subdiv - 1, 0), 55, mat_cliff),
    ]
    return rock_lib.join_and_uv(parts, f"CliffModular_LOD{lod}")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_cliff = rock_lib.make_pbr_material("MAT_Cliff_BasaltDark", (0.18, 0.19, 0.21), roughness=0.88)
    mat_ledge = rock_lib.make_pbr_material("MAT_Cliff_GraniteStrata", (0.27, 0.26, 0.24), roughness=0.84)

    build_cliff(0, mat_cliff, mat_ledge)
    build_cliff(1, mat_cliff, mat_ledge)
    build_cliff(2, mat_cliff, mat_ledge)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.1, 2.5))
    col = bpy.context.active_object
    col.name = "CliffModular_COL"
    col.scale = (7.8, 4.4, 5.0)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED MODULAR CLIFF: {out_path}")


if __name__ == "__main__":
    main()
