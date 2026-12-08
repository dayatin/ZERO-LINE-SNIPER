"""Zero Line — Riverbank & Tarn Shoreline Scree Cluster (env_riverbank_scree_v1) Builder.

Creates editable art-source/environments/env_riverbank_scree_v1.blend (~5.4m x 3.2m x 0.95m):
  - Wet dark slate ledge stones, water-rounded shoreline cobbles, and mossy bank talus
  - Natural irregular shoreline tapering so rocks nest half-submerged along alpine tarns/streams
  - Decimate LOD0 (3,900 tris, within 3,500-6,000 budget) -> LOD1 -> LOD2 -> LOD3 + *_COL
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
    parser = argparse.ArgumentParser(description="Build sculpted riverbank & shoreline scree asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_riverbank_hero(
    mat_wet_slate: bpy.types.Material,
    mat_cobble: bpy.types.Material,
    mat_moss: bpy.types.Material,
) -> bpy.types.Object:
    parts = [
        # Half-submerged wet dark slate bank shelves
        rock_lib.sculpt_rock_chunk(
            "BankWetShelfA_Hero", (-1.15, 0.25, 0.22), (1.35, 0.92, 0.42), 3, 701, mat_wet_slate, rot_deg=(4.0, -5.0, 12.0), strata_strength=0.14, cleave_count=5
        ),
        rock_lib.sculpt_rock_chunk(
            "BankWetShelfB_Hero", (1.25, -0.15, 0.18), (1.25, 0.85, 0.36), 3, 709, mat_wet_slate, rot_deg=(-3.0, 6.0, -18.0), strata_strength=0.14, cleave_count=5
        ),
        # Upper dry/damp granite cobbles transitioning up the shoreline
        rock_lib.sculpt_rock_chunk(
            "BankAnchorRock_Hero", (0.05, -0.35, 0.42), (1.05, 0.86, 0.56), 4, 717, mat_cobble, rot_deg=(6.0, 2.0, 26.0), strata_strength=0.18, cleave_count=8
        ),
        rock_lib.sculpt_rock_chunk(
            "BankCobbleA_Hero", (-1.95, -0.45, 0.19), (0.68, 0.56, 0.34), 3, 725, mat_cobble, rot_deg=(3.0, -4.0, 44.0), strata_strength=0.11, cleave_count=4
        ),
        rock_lib.sculpt_rock_chunk(
            "BankCobbleB_Hero", (2.15, 0.42, 0.15), (0.64, 0.52, 0.30), 3, 733, mat_wet_slate, rot_deg=(-4.0, 5.0, -52.0), strata_strength=0.10, cleave_count=4
        ),
        rock_lib.sculpt_rock_chunk(
            "BankCobbleC_Hero", (-0.42, 0.95, 0.12), (0.58, 0.44, 0.24), 3, 741, mat_wet_slate, rot_deg=(2.0, 3.0, 15.0), strata_strength=0.09, cleave_count=4
        ),
        rock_lib.sculpt_rock_chunk(
            "BankCobbleD_Hero", (0.72, 0.82, 0.14), (0.52, 0.46, 0.25), 3, 749, mat_cobble, rot_deg=(-2.0, -6.0, -37.0), strata_strength=0.09, cleave_count=4
        ),
        # Scattered scree pebbles
        rock_lib.sculpt_rock_chunk(
            "ScreePebbleA_Hero", (-1.52, 0.92, 0.08), (0.36, 0.28, 0.16), 2, 757, mat_wet_slate, rot_deg=(0.0, 0.0, 22.0), strata_strength=0.07, cleave_count=3
        ),
        rock_lib.sculpt_rock_chunk(
            "ScreePebbleB_Hero", (1.68, -0.82, 0.10), (0.38, 0.30, 0.18), 2, 765, mat_cobble, rot_deg=(0.0, 0.0, -41.0), strata_strength=0.07, cleave_count=3
        ),
        # Mossy bank cap seated tightly into upper anchor stone
        rock_lib.sculpt_rock_chunk(
            "BankMossCrust_Hero", (0.05, -0.35, 0.77), (0.56, 0.44, 0.11), 3, 773, mat_moss, rot_deg=(5.0, 1.0, 22.0), strata_strength=0.04, cleave_count=3
        ),
    ]
    return rock_lib.join_and_uv(parts, "RiverbankScree_LOD0")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_wet_slate = rock_lib.make_rock_preview_material(
        "MAT_Bank_WetSlate", (0.14, 0.14, 0.13), roughness=0.58, scale=3.8, bump_strength=0.65
    )
    mat_cobble = rock_lib.make_rock_preview_material(
        "MAT_Bank_GraniteCobble", (0.24, 0.24, 0.23), roughness=0.84, scale=3.4, bump_strength=0.42
    )
    mat_moss = rock_lib.make_rock_preview_material(
        "MAT_Bank_ForestMoss", (0.14, 0.22, 0.13), roughness=0.92, scale=5.2, bump_strength=0.30
    )

    hero = build_riverbank_hero(mat_wet_slate, mat_cobble, mat_moss)
    rock_lib.build_lod_chain_from_hero(hero, "RiverbankScree", lod_targets=(3900, 1450, 520, 175))

    rock_lib.create_sculpted_col_hull("RiverbankScreeMain_COL", (0.0, 0.0, 0.26), (2.45, 1.25, 0.52))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED RIVERBANK SCREE: {out_path}")


if __name__ == "__main__":
    main()
