"""Zero Line — Arid Canyon Architecture & Sandstone Cliff Kit Generator.

Generates 2 editable Blender 4.5.10 LTS biome assets under art-source/environments/:
  1. env_arid_watchtower_v1.blend (sandstone-plinth arid desert watchtower + burlap sunshade)
  2. env_sandstone_cliff_v1.blend (stratified eroded sandstone monolith outcrop with ledges)
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_field_outpost_asset as arch_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build arid canyon watchtower & sandstone cliff assets.")
    parser.add_argument("--kind", required=True, choices=["watchtower", "cliff"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def apply_tf(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def build_arid_watchtower(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_sandstone = arch_lib.make_pbr_material("MAT_Arid_SandstonePlinth", (0.44, 0.31, 0.20), 0.0, 0.90)
    mat_steel = arch_lib.make_pbr_material("MAT_Arid_WeatheredSteel", (0.24, 0.21, 0.18), 0.72, 0.56)
    mat_burlap = arch_lib.make_pbr_material("MAT_Arid_ShadeCanvas", (0.52, 0.43, 0.29), 0.0, 0.86)
    mat_timber = arch_lib.make_pbr_material("MAT_Arid_BleachedTimber", (0.38, 0.29, 0.19), 0.0, 0.84)

    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = []
        # Corner concrete/sandstone footings + steel vertical legs (2.6m x 2.6m base, 2.4m deck)
        for sx in (-1.15, 1.15):
            for sy in (-1.15, 1.15):
                parts.append(arch_lib.add_box(f"Footing_{sx}_{sy}_L{lod}", (sx, sy, 0.22), (0.48, 0.48, 0.44), mat_sandstone))
                parts.append(arch_lib.add_box(f"Post_{sx}_{sy}_L{lod}", (sx, sy, 2.35), (0.14, 0.14, 4.35), mat_steel))

        # Elevated deck + weathered parapet rails + burlap desert sun-baffle awning roof
        parts.append(arch_lib.add_box(f"DeckFloor_L{lod}", (0.0, 0.0, 2.40), (2.75, 2.75, 0.14), mat_timber))
        parts.append(arch_lib.add_box(f"FrontParapet_L{lod}", (0.0, -1.24, 2.95), (2.50, 0.12, 0.98), mat_burlap))
        parts.append(arch_lib.add_box(f"LeftParapet_L{lod}", (-1.24, 0.0, 2.95), (0.12, 2.50, 0.98), mat_burlap))
        parts.append(arch_lib.add_box(f"RightParapet_L{lod}", (1.24, 0.0, 2.95), (0.12, 2.50, 0.98), mat_burlap))
        parts.append(arch_lib.add_box(f"RearRail_L{lod}", (-0.55, 1.24, 3.25), (1.35, 0.08, 0.08), mat_steel))
        parts.append(arch_lib.add_box(f"SunAwning_L{lod}", (0.0, -0.08, 4.58), (3.15, 3.25, 0.10), mat_burlap, (5.5, 0.0, 0.0)))

        if lod <= 1:
            # Ladder rails + cross braces
            for lx in (0.45, 0.91):
                parts.append(arch_lib.add_box(f"LadderRail_{lx}_L{lod}", (lx, 1.26, 1.28), (0.06, 0.06, 2.56), mat_steel))
            if lod == 0:
                for rz in range(7):
                    parts.append(arch_lib.add_box(f"Rung_{rz}", (0.68, 1.26, 0.30 + rz * 0.32), (0.44, 0.04, 0.04), mat_steel))
                for br_y in (-1.15, 1.15):
                    parts.append(arch_lib.add_box(f"BraceA_{br_y}", (0.0, br_y, 1.25), (2.40, 0.05, 0.05), mat_steel, (0.0, 40.0, 0.0)))
                    parts.append(arch_lib.add_box(f"BraceB_{br_y}", (0.0, br_y, 1.25), (2.40, 0.05, 0.05), mat_steel, (0.0, -40.0, 0.0)))

        arch_lib.join_parts(parts, f"AridWatchtower_LOD{lod}", uv=True)

    # Separate floor & canopy COL boxes (leaving ladder/deck walkable)
    col_parts = [
        arch_lib.add_box("ColDeck", (0.0, 0.0, 2.38), (2.75, 2.75, 0.18), None),
        arch_lib.add_box("ColRoof", (0.0, -0.08, 4.58), (3.15, 3.25, 0.16), None, (5.5, 0.0, 0.0)),
    ]
    for sx in (-1.15, 1.15):
        for sy in (-1.15, 1.15):
            col_parts.append(arch_lib.add_box(f"ColPost_{sx}_{sy}", (sx, sy, 2.25), (0.28, 0.28, 4.50), None))
    arch_lib.join_parts(col_parts, "AridWatchtower_COL", uv=False)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_sandstone_cliff(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_red = arch_lib.make_pbr_material("MAT_Canyon_RedSandstone", (0.46, 0.24, 0.14), 0.0, 0.90)
    mat_ochre = arch_lib.make_pbr_material("MAT_Canyon_OchreStrata", (0.56, 0.36, 0.21), 0.0, 0.86)
    mat_cap = arch_lib.make_pbr_material("MAT_Canyon_PlateauCap", (0.38, 0.26, 0.17), 0.0, 0.92)

    rng = random.Random(20262301)

    for lod in (0, 1, 2):
        # Stratified terraced cliff monolith (~10.5m wide, 6.2m deep, 7.2m tall)
        strata_defs = [
            (0.0, 0.0, 1.15, (10.4, 6.2, 2.3), mat_red, (0.0, 0.0, 3.0)),
            (0.35, -0.25, 3.10, (8.8, 5.1, 2.1), mat_ochre, (0.0, 0.0, -4.0)),
            (-0.20, 0.15, 4.95, (7.4, 4.3, 1.9), mat_red, (0.0, 0.0, 2.5)),
            (0.10, -0.10, 6.50, (6.2, 3.6, 1.4), mat_cap, (0.0, 0.0, -2.0)),
        ]
        parts: list[bpy.types.Object] = []
        sub_levels = 2 if lod == 0 else (1 if lod == 1 else 0)
        for idx, (lx, ly, lz, dims, mat, rot) in enumerate(strata_defs):
            slab = arch_lib.add_box(f"Strata_{idx}_L{lod}", (lx, ly, lz), dims, mat, rot)
            bm = bmesh.new()
            bm.from_mesh(slab.data)
            if sub_levels > 0:
                bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=sub_levels, use_grid_fill=True)
            for v in bm.verts:
                # Subtle organic sandstone shelf erosion while maintaining flat top mesa ledges
                horiz_jit = rng.uniform(-0.28, 0.28) if lod == 0 else rng.uniform(-0.14, 0.14)
                vert_jit = rng.uniform(-0.10, 0.10)
                v.co.x += horiz_jit * (1.0 if abs(v.co.x) > dims[0] * 0.35 else 0.4)
                v.co.y += horiz_jit * (1.0 if abs(v.co.y) > dims[1] * 0.35 else 0.4)
                v.co.z += vert_jit
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(slab.data)
            bm.free()
            parts.append(slab)

        joined = arch_lib.join_parts(parts, f"SandstoneCliff_LOD{lod}", uv=True)
        for poly in joined.data.polygons:
            poly.use_smooth = True

    col = arch_lib.add_box("SandstoneCliff_COL", (0.1, -0.1, 3.55), (9.6, 5.6, 7.1), None)
    apply_tf(col)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


if __name__ == "__main__":
    args = parse_args()
    if args.kind == "watchtower":
        build_arid_watchtower(Path(args.out).resolve())
    else:
        build_sandstone_cliff(Path(args.out).resolve())
