"""Zero Line — Sculpted Modular Stratified Cliff Massif (env_cliff_modular_v1) Builder.

Replaces boxy stepped prisms (DEFECT-004) with editable art-source/environments/env_cliff_modular_v1.blend:
  - Cleaved Voronoi granite/basalt cliff mass (~8.8m x 5.2m x 5.8m) with tilted strata ledges
  - Undercut vertical fissures, weathered talus buttresses, and alpine moss shelves
  - Calibrated ACES Cycles rock shaders + vertex AO + Smart UV unwrap
  - Exact Decimate LOD0 (4,600 tris, within 3,500-6,000 budget) -> LOD1 -> LOD2 -> LOD3
  - Multi-part convex _COL rock hulls matching walkable cliff perches & vertical flanks
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_boulder_cluster_asset as rock_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build sculpted modular stratified cliff kit asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_cliff_hero(
    mat_basalt: bpy.types.Material,
    mat_granite: bpy.types.Material,
    mat_moss: bpy.types.Material,
) -> bpy.types.Object:
    parts = [
        # Lower columnar & sheared basalt crag tiers
        rock_lib.sculpt_rock_chunk(
            "CliffLowerCore_Hero", (-0.65, 0.15, 1.35), (3.45, 2.35, 1.75), 4, 11, mat_basalt, rot_deg=(4.0, -5.0, 8.0), strata_strength=0.28, cleave_count=10
        ),
        rock_lib.sculpt_rock_chunk(
            "CliffLowerRight_Hero", (2.35, -0.10, 1.15), (2.45, 2.05, 1.55), 4, 17, mat_granite, rot_deg=(-5.0, 7.0, -14.0), strata_strength=0.26, cleave_count=10
        ),
        # Mid-wall fractured granite overhang & vantage strata shelf
        rock_lib.sculpt_rock_chunk(
            "CliffMidStrataL_Hero", (-1.15, -0.42, 2.95), (2.75, 1.90, 1.55), 4, 23, mat_granite, rot_deg=(6.0, -4.0, 11.0), strata_strength=0.30, cleave_count=10
        ),
        rock_lib.sculpt_rock_chunk(
            "CliffMidStrataR_Hero", (1.65, -0.48, 2.75), (2.35, 1.75, 1.45), 4, 29, mat_basalt, rot_deg=(-4.0, 6.0, -9.0), strata_strength=0.28, cleave_count=9
        ),
        # Upper weathered spire/ridge crest
        rock_lib.sculpt_rock_chunk(
            "CliffCrestMain_Hero", (-0.25, -0.78, 4.45), (2.65, 1.60, 1.42), 4, 37, mat_granite, rot_deg=(5.0, -3.0, -6.0), strata_strength=0.26, cleave_count=10
        ),
        # Steep side buttresses & lower talus anchors
        rock_lib.sculpt_rock_chunk(
            "CliffButtressL_Hero", (-3.35, 0.52, 1.15), (1.45, 1.65, 1.75), 3, 43, mat_basalt, rot_deg=(11.0, 8.0, 24.0), strata_strength=0.22, cleave_count=8
        ),
        rock_lib.sculpt_rock_chunk(
            "CliffButtressR_Hero", (3.55, 0.42, 0.95), (1.35, 1.55, 1.55), 3, 51, mat_granite, rot_deg=(-9.0, -11.0, -28.0), strata_strength=0.22, cleave_count=8
        ),
        rock_lib.sculpt_rock_chunk(
            "CliffTalusApron_Hero", (0.35, 1.85, 0.35), (2.65, 1.05, 0.58), 3, 59, mat_basalt, rot_deg=(3.0, 0.0, 5.0), strata_strength=0.16, cleave_count=7
        ),
        # Natural broad moss/heather cap nestled seamlessly along ridge shelf (no tiny ear bumps)
        rock_lib.sculpt_rock_chunk(
            "CliffMossShelfA_Hero", (-0.25, -0.68, 5.42), (1.45, 0.82, 0.14), 3, 67, mat_moss, rot_deg=(4.0, -2.0, 6.0), strata_strength=0.05, cleave_count=3
        ),
        rock_lib.sculpt_rock_chunk(
            "CliffMossShelfB_Hero", (-1.45, -0.25, 3.92), (0.98, 0.65, 0.12), 3, 73, mat_moss, rot_deg=(-3.0, 4.0, -12.0), strata_strength=0.05, cleave_count=3
        ),
    ]
    return rock_lib.join_and_uv(parts, "CliffModular_LOD0")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_basalt = rock_lib.make_rock_preview_material(
        "MAT_Cliff_BasaltDark", (0.18, 0.19, 0.21), roughness=0.88, scale=2.1, bump_strength=0.52
    )
    mat_granite = rock_lib.make_rock_preview_material(
        "MAT_Cliff_GraniteStrata", (0.27, 0.26, 0.24), roughness=0.84, scale=2.6, bump_strength=0.48
    )
    mat_moss = rock_lib.make_rock_preview_material(
        "MAT_Cliff_AlpineMoss", (0.14, 0.22, 0.13), roughness=0.93, scale=4.8, bump_strength=0.30
    )

    hero = build_cliff_hero(mat_basalt, mat_granite, mat_moss)
    rock_lib.build_lod_chain_from_hero(hero, "CliffModular", lod_targets=(4800, 1950, 740, 240))

    # Multi-part convex hull collision matching base massif, upper crest & flank buttresses
    rock_lib.create_sculpted_col_hull("CliffLowerMass_COL", (0.45, 0.05, 1.30), (4.10, 2.20, 1.55))
    rock_lib.create_sculpted_col_hull("CliffUpperCrest_COL", (-0.15, -0.58, 3.65), (3.15, 1.72, 1.75))
    rock_lib.create_sculpted_col_hull("CliffButtressL_COL", (-3.20, 0.50, 1.25), (1.42, 1.55, 1.65))
    rock_lib.create_sculpted_col_hull("CliffButtressR_COL", (3.35, 0.42, 1.05), (1.35, 1.48, 1.48))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED SCULPTED CLIFF: {out_path}")


if __name__ == "__main__":
    main()
