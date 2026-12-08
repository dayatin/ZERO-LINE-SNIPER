"""Zero Line — Walkable Alpine Rock Cave Overhang / Sniper Hideout (env_cave_overhang_v1) Builder.

Creates editable art-source/environments/env_cave_overhang_v1.blend (~7.8m x 6.8m x 4.6m):
  - Natural rock shelter & cave grotto with clear ~3.8m wide x ~2.55m tall open mouth (-Y facing camera)
  - Cantilevered rock overhang brow, vaulted interior stone ribs, rugged side walls, mossy roof cap
  - Enforced walkable chamber clearance (|X| <= 1.65, Y in [-2.6, +0.95] keeps ceiling Z >= 2.48m)
  - Non-overlapping multi-part convex *_COL walls/roof leaving the interior cave chamber walkable
  - Decimate LOD0 (5,100 tris, within 3,500-6,000 budget) -> LOD1 -> LOD2 -> LOD3
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_boulder_cluster_asset as rock_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build walkable sculpted cave overhang asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def carve_walkable_chamber(obj: bpy.types.Object) -> None:
    """Ensure the vaulted walkable cave corridor (X in [-1.65, 1.65], Y in [-3.0, 0.85]) has clear headroom >= 2.40m."""
    for v in obj.data.vertices:
        p = v.co
        # Smooth arch profile across X inside the open cave corridor (-Y mouth entering toward +Y rear)
        if p.y < 0.95 and abs(p.x) < 1.90:
            arch_factor = max(0.0, 1.0 - (p.x / 1.90) ** 2)
            min_z = 2.35 + 0.45 * arch_factor
            # Roof / ceiling overhang rocks lift gracefully into a vaulted arch
            if p.z > 1.75:
                if p.z < min_z:
                    v.co = Vector((p.x, p.y, min_z))
            else:
                # Rear wall chunks near y ~ 0.68..0.95 retreat behind Y = 0.96; side walls push laterally
                if p.y > 0.55 and abs(p.x) < 1.65:
                    v.co = Vector((p.x, 0.98, p.z))
                elif abs(p.x) < 1.78:
                    sign_x = 1.0 if p.x >= 0.0 else -1.0
                    v.co = Vector((sign_x * 1.82, p.y, p.z))


def build_cave_hero(
    mat_interior: bpy.types.Material,
    mat_arch: bpy.types.Material,
    mat_moss: bpy.types.Material,
) -> bpy.types.Object:
    # Mouth faces -Y (open along Y in [-2.8, +0.85]); Rear wall closes off Y >= +0.98
    parts = [
        # Left cave flank wall (X <= -2.0)
        rock_lib.sculpt_rock_chunk(
            "CaveWallLeftBase_Hero", (-2.85, 0.25, 1.35), (1.35, 3.05, 1.65), 4, 601, mat_arch, rot_deg=(-3.0, 9.0, -7.0), strata_strength=0.22, cleave_count=8
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveWallLeftRib_Hero", (-2.58, -1.35, 2.38), (1.22, 1.80, 1.32), 3, 607, mat_interior, rot_deg=(6.0, 14.0, 8.0), strata_strength=0.20, cleave_count=7
        ),
        # Right cave flank wall (X >= +2.0)
        rock_lib.sculpt_rock_chunk(
            "CaveWallRightBase_Hero", (2.85, 0.25, 1.35), (1.35, 3.05, 1.65), 4, 613, mat_arch, rot_deg=(4.0, -9.0, 9.0), strata_strength=0.22, cleave_count=8
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveWallRightRib_Hero", (2.55, -1.30, 2.38), (1.22, 1.80, 1.32), 3, 619, mat_interior, rot_deg=(-5.0, -13.0, -11.0), strata_strength=0.20, cleave_count=7
        ),
        # Rear curving dark basalt grotto back wall (+Y = +2.25..+2.50, light-tight)
        rock_lib.sculpt_rock_chunk(
            "CaveRearWallL_Hero", (-1.75, 2.25, 1.60), (2.25, 1.25, 1.85), 4, 625, mat_interior, rot_deg=(-8.0, 4.0, 10.0), strata_strength=0.25, cleave_count=9
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveRearCenterSpine_Hero", (0.0, 2.50, 1.82), (2.55, 1.22, 2.15), 4, 628, mat_interior, rot_deg=(-6.0, 0.0, -2.0), strata_strength=0.26, cleave_count=9
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveRearWallR_Hero", (1.75, 2.25, 1.60), (2.25, 1.25, 1.85), 4, 631, mat_interior, rot_deg=(-7.0, -5.0, -12.0), strata_strength=0.25, cleave_count=9
        ),
        # Vaulted mountain cleft ceiling & cantilevered sniper overhang brow (-Y)
        rock_lib.sculpt_rock_chunk(
            "CaveCeilingRear_Hero", (-0.35, 1.20, 3.72), (3.45, 2.25, 1.10), 4, 637, mat_interior, rot_deg=(-6.0, -5.0, -4.0), strata_strength=0.26, cleave_count=9, flatten_bottom=False
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveBrowOverhang_Hero", (0.20, -1.05, 3.85), (3.55, 2.05, 1.05), 4, 643, mat_arch, rot_deg=(5.0, 6.0, 5.0), strata_strength=0.28, cleave_count=10, flatten_bottom=False
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveTopCap_Hero", (-0.15, 0.05, 4.62), (3.05, 2.45, 0.98), 4, 649, mat_arch, rot_deg=(-4.0, -4.0, -8.0), strata_strength=0.24, cleave_count=9
        ),
        # Exterior mossy heather roof apron & entrance flanking talus rocks
        rock_lib.sculpt_rock_chunk(
            "CaveRoofMossA_Hero", (0.05, -0.10, 5.18), (1.92, 1.42, 0.18), 3, 655, mat_moss, rot_deg=(3.0, 2.0, -5.0), strata_strength=0.05, cleave_count=3
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveMouthStoneL_Hero", (-2.68, -2.55, 0.42), (0.95, 0.82, 0.56), 3, 661, mat_arch, rot_deg=(-4.0, 8.0, -19.0), strata_strength=0.14, cleave_count=5
        ),
        rock_lib.sculpt_rock_chunk(
            "CaveMouthStoneR_Hero", (2.70, -2.50, 0.38), (0.90, 0.78, 0.52), 3, 667, mat_arch, rot_deg=(5.0, -7.0, 24.0), strata_strength=0.14, cleave_count=5
        ),
    ]
    joined = rock_lib.join_and_uv(parts, "CaveOverhang_LOD0")
    carve_walkable_chamber(joined)
    rock_lib.bake_geology_vertex_ao(joined)
    return joined


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_interior = rock_lib.make_rock_preview_material(
        "MAT_Cave_InteriorRock", (0.14, 0.15, 0.17), roughness=0.90, scale=2.2, bump_strength=0.54
    )
    mat_arch = rock_lib.make_rock_preview_material(
        "MAT_Cave_GraniteArch", (0.25, 0.25, 0.24), roughness=0.86, scale=2.5, bump_strength=0.48
    )
    mat_moss = rock_lib.make_rock_preview_material(
        "MAT_Cave_MossCap", (0.14, 0.22, 0.13), roughness=0.94, scale=5.0, bump_strength=0.30
    )

    hero = build_cave_hero(mat_interior, mat_arch, mat_moss)
    rock_lib.build_lod_chain_from_hero(hero, "CaveOverhang", lod_targets=(5100, 2050, 760, 250))

    # Verify interior corridor clearance programmatically
    lod0 = bpy.data.objects["CaveOverhang_LOD0"]
    blocking = [v.co for v in lod0.data.vertices if -1.45 <= v.co.x <= 1.45 and -2.4 <= v.co.y <= 0.65 and v.co.z < 2.25]
    if blocking:
        raise RuntimeError(f"Walkable cave chamber blocked by {len(blocking)} vertices below Z=2.25m!")

    # Multi-part non-blocking *_COL proxies: keep interior X in [-1.65, +1.65], Y in [-2.8, +0.85], Z < 2.45 completely walkable!
    rock_lib.create_sculpted_col_hull("CaveLeftWall_COL", (-2.90, -0.35, 1.55), (1.12, 2.65, 1.65))
    rock_lib.create_sculpted_col_hull("CaveRightWall_COL", (2.90, -0.35, 1.55), (1.12, 2.65, 1.65))
    rock_lib.create_sculpted_col_hull("CaveRearWall_COL", (0.0, 2.25, 1.65), (2.75, 1.05, 1.75))
    rock_lib.create_sculpted_col_hull("CaveRoofBrow_COL", (0.0, 0.05, 3.78), (3.45, 2.85, 0.92))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WALKABLE CAVE OVERHANG: {out_path}")


if __name__ == "__main__":
    main()
