"""Zero Line — Silver Birch Tree (prop_birch_tree_v1) Builder.

Creates editable art-source/props/prop_birch_tree_v1.blend (~8.4m tall):
  - Tapered multi-forked silver-white papery birch trunk with 4 flared root buttresses
  - Ascending fine upper boughs & twigs adorned with alpha-tested ovate birch leaf sprays
  - Vertex color wind weights ('Col') + LOD0 (2,400-3,800 tris) -> LOD1 -> LOD2 -> LOD3 impostor + BirchTrunk_COL
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pine_tree_asset as tree_lib  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build Zero Line silver birch tree asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_birch_lod(lod: int, mat_bark: bpy.types.Material, mat_leaves: bpy.types.Material) -> bpy.types.Object:
    if lod == 3:
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        for ang_deg in (0.0, 60.0, 120.0):
            ang = math.radians(ang_deg)
            fwd = Vector((math.cos(ang), math.sin(ang), 0.0))
            w = 2.35
            v0 = bm.verts.new(-fwd * w + Vector((0.0, 0.0, 2.2)))
            v1 = bm.verts.new(fwd * w + Vector((0.0, 0.0, 2.2)))
            v2 = bm.verts.new(fwd * 1.45 + Vector((0.0, 0.0, 8.4)))
            v3 = bm.verts.new(-fwd * 1.45 + Vector((0.0, 0.0, 8.4)))
            f = bm.faces.new((v0, v1, v2, v3))
            f.material_index = 1
            for idx, uv in enumerate([(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]):
                f.loops[idx][uv_layer].uv = uv
                f.loops[idx][col_layer] = (1.0 if idx >= 2 else 0.3, 0.85 if idx >= 2 else 0.2, 0.95, 1.0)
        mesh = bpy.data.meshes.new(f"BirchTree_LOD{lod}_Mesh")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"BirchTree_LOD{lod}", mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat_bark)
        obj.data.materials.append(mat_leaves)
        return obj

    rng = random.Random(14002)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    col_layer = bm.loops.layers.color.new("Col")
    tree_h = 8.4

    # 1. Slender silver birch trunk with graceful twin fork around Z=3.8m
    trunk_sides = 10 if lod == 0 else (7 if lod == 1 else 5)
    trunk_pts = [
        (Vector((0.0, 0.0, -0.16)), 0.25),
        (Vector((0.04, -0.02, 0.45)), 0.18),
        (Vector((0.08, 0.03, 2.10)), 0.145),
        (Vector((0.02, 0.06, 3.85)), 0.115),
        (Vector((-0.16, 0.12, 5.65)), 0.075),
        (Vector((-0.24, 0.16, 7.35)), 0.042),
        (Vector((-0.20, 0.18, 8.35)), 0.018),
    ]
    tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, trunk_pts, trunk_sides, 0, tree_h, root_flute=0.10)

    # Flared birch roots at soil collar
    if lod <= 1:
        for r_idx in range(4):
            ang = r_idx * (math.tau / 4.0) + 0.42
            dx, dy = math.cos(ang), math.sin(ang)
            r_pts = [
                (Vector((dx * 0.11, dy * 0.11, 0.34)), 0.09),
                (Vector((dx * 0.36, dy * 0.36, 0.09)), 0.06),
                (Vector((dx * 0.68, dy * 0.68, -0.14)), 0.025),
            ]
            tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, r_pts, 4, 0, tree_h)

    # Secondary fork leader climbing right-front
    fork_pts = [
        (Vector((0.03, 0.06, 3.70)), 0.085),
        (Vector((0.46, -0.22, 5.15)), 0.060),
        (Vector((0.82, -0.38, 6.70)), 0.036),
        (Vector((0.92, -0.42, 7.85)), 0.015),
    ]
    tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, fork_pts, 6 if lod == 0 else 4, 0, tree_h)

    # 2. Ascending slender birch branches & rich sunlit ovate leaf spray canopies (~2,550 tris LOD0)
    branch_specs = [
        (Vector((0.05, 0.04, 2.85)), Vector((-1.45, -0.85, 4.15)), 0.044),
        (Vector((0.02, 0.05, 3.25)), Vector((1.55, 0.72, 4.65)), 0.042),
        (Vector((-0.04, 0.06, 3.95)), Vector((0.35, 1.48, 5.25)), 0.038),
        (Vector((-0.08, 0.08, 4.55)), Vector((-1.65, 0.95, 6.05)), 0.036),
        (Vector((0.46, -0.22, 4.85)), Vector((1.75, -1.15, 6.30)), 0.036),
        (Vector((-0.14, 0.11, 5.35)), Vector((-0.65, -1.70, 6.85)), 0.032),
        (Vector((0.68, -0.32, 5.85)), Vector((1.45, 0.65, 7.35)), 0.030),
        (Vector((-0.16, 0.13, 6.05)), Vector((0.45, 1.55, 7.55)), 0.028),
        (Vector((-0.20, 0.15, 6.45)), Vector((-1.35, 0.35, 7.80)), 0.026),
        (Vector((0.82, -0.38, 6.65)), Vector((0.25, -1.45, 7.95)), 0.025),
        (Vector((-0.22, 0.16, 7.20)), Vector((0.55, 1.15, 8.35)), 0.022),
    ]
    b_sides = 6 if lod == 0 else 4
    cards_per_branch = 8 if lod == 0 else (4 if lod == 1 else 2)

    for p_start, p_end, b_rad in branch_specs:
        mid = p_start.lerp(p_end, 0.5) + Vector((0.0, 0.0, 0.22))
        tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, [(p_start, b_rad), (mid, b_rad * 0.65), (p_end, 0.012)], b_sides, 0, tree_h)
        b_dir = (p_end - p_start).normalized()
        side_v = Vector((-b_dir.y, b_dir.x, 0.0)).normalized()
        for k in range(cards_per_branch):
            t = 0.30 + 0.68 * (k / float(max(cards_per_branch - 1, 1)))
            anchor = p_start.lerp(p_end, t)
            s_sign = 0.0 if k == cards_per_branch - 1 else (-1.0 if k % 2 == 0 else 1.0)
            f_dir = (b_dir * 0.72 + side_v * (s_sign * 0.66) + Vector((0.0, 0.0, rng.uniform(0.05, 0.32)))).normalized()
            tree_lib.add_bent_foliage_fan(
                bm, uv_layer, col_layer, anchor, f_dir, Vector((0.0, 0.0, 1.0)),
                rng.uniform(0.95, 1.32), rng.uniform(0.88, 1.18), 1, tree_h,
                camber_drop=0.10, include_cross_plane=(lod == 0),
            )

    # Crown terminal leaf fans on both twin leaders
    for tip_anchor in (Vector((-0.20, 0.17, 7.95)), Vector((0.88, -0.40, 7.60))):
        for k in range(4 if lod <= 1 else 2):
            ang = k * (math.tau / 4.0) + rng.uniform(-0.2, 0.2)
            f_dir = Vector((math.cos(ang) * 0.55, math.sin(ang) * 0.55, 0.82)).normalized()
            tree_lib.add_bent_foliage_fan(
                bm, uv_layer, col_layer, tip_anchor, f_dir, Vector((1.0, 0.0, 0.0)),
                1.05, 0.92, 1, tree_h, camber_drop=0.06, include_cross_plane=(lod <= 1),
            )

    mesh = bpy.data.meshes.new(f"BirchTree_LOD{lod}_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"BirchTree_LOD{lod}", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_bark)
    obj.data.materials.append(mat_leaves)
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    bark_tex = ROOT / "assets/textures/materials/mat_conifer_bark/mat_birch_bark_albedo.png"
    leaf_card = ROOT / "assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png"
    mat_bark = tree_lib.make_bark_material("MAT_Birch_PaperBark", (0.72, 0.70, 0.67), roughness=0.84, image_path=bark_tex)
    mat_leaves = tree_lib.make_alpha_foliage_material("MAT_Birch_LeafFoliage", (0.28, 0.42, 0.18), leaf_card, roughness=0.72)

    for lod in (0, 1, 2, 3):
        build_birch_lod(lod, mat_bark, mat_leaves)

    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.22, depth=5.0, location=(0.0, 0.0, 2.45))
    col = bpy.context.active_object
    col.name = "BirchTrunk_COL"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED SILVER BIRCH TREE: {out_path}")


if __name__ == "__main__":
    main()
