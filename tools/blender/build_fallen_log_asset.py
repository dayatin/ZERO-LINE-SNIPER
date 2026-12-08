"""Zero Line — Moss-Draped Boreal Windfall / Fallen Log Cover (prop_fallen_log_v1) Builder.

Creates editable art-source/props/prop_fallen_log_v1.blend (~5.4m long x 0.9m high crouch cover):
  - Downed conifer timber resting naturally across uneven ground with 4 gnarled root spurs
  - Jagged broken splinter crown shards + lopped branch stubs + upper moss cushion ridge
  - LOD0 (~2,000 tris) -> LOD1 -> LOD2 -> LOD3 + FallenLog_COL hull
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pine_tree_asset as tree_lib  # noqa: E402
import build_boulder_cluster_asset as rock_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build moss-covered windfall fallen log asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_fallen_log_lod(lod: int, mat_bark: bpy.types.Material, mat_wood: bpy.types.Material, mat_moss: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    col_layer = bm.loops.layers.color.new("Col")

    sides = 14 if lod == 0 else (10 if lod == 1 else (7 if lod == 2 else 5))
    # Main downed horizontal timber tapering gently into natural jagged fracture at crown end
    log_pts = [
        (Vector((-2.45, 0.02, 0.30)), 0.34),
        (Vector((-1.55, 0.05, 0.28)), 0.30),
        (Vector((-0.35, -0.02, 0.25)), 0.27),
        (Vector((0.95, -0.04, 0.23)), 0.24),
        (Vector((2.15, 0.01, 0.21)), 0.20),
        (Vector((2.65, 0.03, 0.20)), 0.11),
    ]
    tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, log_pts, sides, 0, 2.0, root_flute=0.12)

    # Wide radially-flared gnarled root spurs anchoring uprooted end cleanly
    if lod <= 2:
        root_specs = [
            (Vector((-2.35, 0.14, 0.42)), Vector((-2.62, 0.62, 0.85)), Vector((-2.72, 0.88, 0.96))),
            (Vector((-2.38, -0.14, 0.38)), Vector((-2.64, -0.68, 0.72)), Vector((-2.78, -0.95, 0.58))),
            (Vector((-2.40, 0.08, 0.16)), Vector((-2.68, 0.38, -0.04)), Vector((-2.82, 0.52, -0.14))),
            (Vector((-2.40, -0.10, 0.18)), Vector((-2.70, -0.42, -0.02)), Vector((-2.85, -0.58, -0.12))),
        ]
        for p0, p1, p2 in root_specs:
            tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, [(p0, 0.14), (p1, 0.075), (p2, 0.022)], max(5, sides // 2), 0, 2.0)

    # Tapered heartwood break shards & lopped branch stubs
    if lod <= 1:
        for s_idx, (sp_off, rad_s) in enumerate([
            (Vector((0.0, 0.04, 0.05)), 0.048),
            (Vector((0.04, -0.04, -0.03)), 0.042),
            (Vector((0.02, 0.01, 0.01)), 0.038),
        ]):
            p0 = Vector((2.50, 0.03, 0.20)) + sp_off
            p1 = p0 + Vector((0.26 + 0.06 * s_idx, sp_off.y * 0.4, sp_off.z * 0.5))
            tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, [(p0, rad_s), (p1, 0.008)], 5, 1, 2.0)

        # Two broken branch stubs
        tree_lib.add_tapered_tube_to_bmesh(
            bm, uv_layer, col_layer,
            [(Vector((-0.65, 0.12, 0.42)), 0.08), (Vector((-0.45, 0.36, 0.68)), 0.045)],
            5, 0, 2.0,
        )
        tree_lib.add_tapered_tube_to_bmesh(
            bm, uv_layer, col_layer,
            [(Vector((0.85, -0.10, 0.38)), 0.07), (Vector((1.05, -0.32, 0.60)), 0.04)],
            5, 0, 2.0,
        )

    mesh = bpy.data.meshes.new(f"FallenLog_LOD{lod}_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"FallenLog_LOD{lod}", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_bark)
    obj.data.materials.append(mat_wood)
    obj.data.materials.append(mat_moss)

    # Sculpted upper moss patches hugging bark crest cleanly on LOD0/LOD1
    if lod <= 1:
        sub = 3 if lod == 0 else 2
        m1 = rock_lib.sculpt_rock_chunk(
            f"LogMossA_L{lod}", (-0.85, 0.02, 0.50), (1.05, 0.24, 0.085), sub, 1411, mat_moss, strata_strength=0.04, cleave_count=3
        )
        m2 = rock_lib.sculpt_rock_chunk(
            f"LogMossB_L{lod}", (0.72, -0.02, 0.43), (0.85, 0.21, 0.075), sub, 1412, mat_moss, strata_strength=0.04, cleave_count=3
        )
        # Re-assign moss material index = 2 cleanly on joined log
        obj = rock_lib.join_and_uv([obj, m1, m2], f"FallenLog_LOD{lod}")

    # Zero-rotation static prop -> white vertex tint
    if "Col" in obj.data.color_attributes:
        col_attr = obj.data.color_attributes["Col"]
        for d in col_attr.data:
            d.color = (1.0, 1.0, 1.0, 1.0)
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_bark = tree_lib.make_bark_material("MAT_Log_PineBark", (0.14, 0.10, 0.07), roughness=0.92)
    mat_wood = tree_lib.make_bark_material("MAT_Log_Heartwood", (0.42, 0.31, 0.18), roughness=0.86)
    mat_moss = tree_lib.make_bark_material("MAT_Log_ForestMoss", (0.14, 0.23, 0.12), roughness=0.94)

    for lod in (0, 1, 2, 3):
        build_fallen_log_lod(lod, mat_bark, mat_wood, mat_moss)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-0.10, 0.0, 0.28))
    col = bpy.context.active_object
    col.name = "FallenLog_COL"
    col.scale = (5.4, 0.72, 0.58)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED FALLEN LOG: {out_path}")


if __name__ == "__main__":
    main()
