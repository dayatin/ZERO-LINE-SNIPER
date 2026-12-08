"""Zero Line — Undergrowth Botanical & Forest-Floor Micro-Debris Kit Builder.

Creates 3 editable Blender 4.5.10 LTS sources under art-source/props/:
  1. prop_fern_cluster_v1.blend  (Woodland pinnate fern rosettes for damp timber/water shade)
  2. prop_alpine_bush_v1.blend   (Subarctic juniper/heather concealing shrubs for crouch/prone stealth)
  3. prop_ground_debris_v1.blend (Forest-floor twigs, pebbles, pine cones & wildflower sprigs)
Each includes LOD0/LOD1/LOD2 + Smart UVs + Vertex AO ('Col') + minimal _COL proxy.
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
import build_grass_clump_asset as grass_lib  # noqa: E402
import build_boulder_cluster_asset as rock_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build fern, alpine bush & ground debris undergrowth kits.")
    parser.add_argument("--kit", required=True, choices=["fern", "bush", "debris"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _add_pinnate_frond(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerItem,
    col_layer: bmesh.types.BMLayerItem,
    ang: float,
    length: float,
    width: float,
    pitch_up: float,
    segs: int,
    mat_idx: int,
) -> None:
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    rings: list[tuple[bmesh.types.BMVert, bmesh.types.BMVert, bmesh.types.BMVert]] = []
    for s in range(segs + 1):
        t = float(s) / float(segs)
        r_dist = 0.06 + length * t
        z = -0.02 + math.sin(t * math.pi * 0.78) * length * pitch_up - 0.14 * (t * t) * length
        # Undulating pinnate leaf serration along frond margin
        pinna = 0.72 + 0.28 * abs(math.sin(t * math.pi * 5.0))
        hw = width * 0.5 * math.sin(max(0.06, t) * math.pi * 0.92) * pinna
        vc = bm.verts.new((dx * r_dist, dy * r_dist, z + 0.015))
        vl = bm.verts.new((dx * r_dist - nx * hw, dy * r_dist - ny * hw, z))
        vr = bm.verts.new((dx * r_dist + nx * hw, dy * r_dist + ny * hw, z))
        rings.append((vl, vc, vr))

    for s in range(segs):
        l0, c0, r0 = rings[s]
        l1, c1, r1 = rings[s + 1]
        t0 = float(s) / float(segs)
        t1 = float(s + 1) / float(segs)
        ao0 = 0.45 + 0.55 * t0
        ao1 = 0.45 + 0.55 * t1
        for tri in [((l0, c0, c1, l1), [(0.0, t0), (0.5, t0), (0.5, t1), (0.0, t1)]),
                    ((c0, r0, r1, c1), [(0.5, t0), (1.0, t0), (1.0, t1), (0.5, t1)])]:
            f = bm.faces.new(tri[0])
            f.material_index = mat_idx
            f.smooth = True
            for idx, loop in enumerate(f.loops):
                loop[uv_layer].uv = tri[1][idx]
                ao = ao0 if idx < 2 else ao1
                loop[col_layer] = (ao * 0.90, ao * 1.00, ao * 0.82, 1.0)


def build_fern_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_frond = grass_lib.make_foliage_material("MAT_Fern_WoodlandLush", (0.14, 0.28, 0.09), roughness=0.72)
    mat_heart = grass_lib.make_foliage_material("MAT_Fern_CrownYoung", (0.24, 0.38, 0.12), roughness=0.68)

    for lod, count, segs in [(0, 11, 5), (1, 7, 3), (2, 4, 2)]:
        mesh = bpy.data.meshes.new(f"FernCluster_LOD{lod}_Mesh")
        obj = bpy.data.objects.new(f"FernCluster_LOD{lod}", mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.data.materials.append(mat_frond)
        obj.data.materials.append(mat_heart)
        rng = random.Random(14210 + lod)
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        for i in range(count):
            inner = (i % 3 == 0)
            ang = (float(i) / float(count)) * math.tau + rng.uniform(-0.16, 0.16)
            length = (0.55 if inner else 0.85) + rng.uniform(-0.08, 0.12)
            width = 0.24 if inner else 0.30
            pitch = 0.72 if inner else 0.44
            _add_pinnate_frond(bm, uv_layer, col_layer, ang, length, width, pitch, segs, 1 if inner else 0)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()

    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.18, depth=0.22, location=(0.0, 0.0, 0.11))
    col = bpy.context.active_object
    col.name = "FernCluster_COL"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED FERN CLUSTER: {out_path}")


def _apply_neutral_height_ao(bm: bmesh.types.BMesh, col_layer: bmesh.types.BMLayerItem, max_z: float) -> None:
    """Replace shader-channel Col with greyscale botanical cavity AO so RGB base colors stay true."""
    inv_z = 1.0 / max(max_z, 0.05)
    for f in bm.faces:
        for loop in f.loops:
            t = max(0.0, min(1.0, loop.vert.co.z * inv_z))
            ao = 0.52 + 0.48 * t
            loop[col_layer] = (ao, ao, ao, 1.0)


def _add_wildflower_head(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerItem,
    col_layer: bmesh.types.BMLayerItem,
    center: Vector,
    radius: float,
    mat_idx: int,
) -> None:
    """Create a sculpted 5-petal cupped arctic buttercup blossom head."""
    v_center = bm.verts.new(center - Vector((0.0, 0.0, radius * 0.14)))
    petals = 5
    for p in range(petals):
        a0 = (float(p) / float(petals)) * math.tau
        a1 = (float(p + 0.42) / float(petals)) * math.tau
        a2 = (float(p + 0.84) / float(petals)) * math.tau
        v1 = bm.verts.new(center + Vector((math.cos(a0) * radius * 0.85, math.sin(a0) * radius * 0.85, radius * 0.22)))
        v2 = bm.verts.new(center + Vector((math.cos(a1) * radius, math.sin(a1) * radius, radius * 0.28)))
        v3 = bm.verts.new(center + Vector((math.cos(a2) * radius * 0.85, math.sin(a2) * radius * 0.85, radius * 0.22)))
        f = bm.faces.new((v_center, v1, v2, v3))
        f.material_index = mat_idx
        f.smooth = True
        for idx, uv in enumerate([(0.5, 0.0), (0.0, 0.6), (0.5, 1.0), (1.0, 0.6)]):
            f.loops[idx][uv_layer].uv = uv
            ao = 0.72 if idx == 0 else 1.0
            f.loops[idx][col_layer] = (ao, ao, ao, 1.0)


def build_bush_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    repo_root = Path(__file__).resolve().parents[2]
    leaf_card = repo_root / "assets" / "textures" / "materials" / "mat_foliage_needles" / "mat_birch_leaf_card_albedo.png"
    mat_stem = grass_lib.make_foliage_material("MAT_Bush_WoodStem", (0.24, 0.17, 0.12), roughness=0.90)
    mat_juniper = tree_lib.make_alpha_foliage_material("MAT_Bush_HeatherFoliage", (0.16, 0.28, 0.11), leaf_card, roughness=0.76)
    mat_bloom = grass_lib.make_foliage_material("MAT_Bush_HeatherBloom", (0.48, 0.26, 0.52), roughness=0.68)

    for lod, stem_n, spray_per_stem in [(0, 9, 4), (1, 6, 2), (2, 4, 1)]:
        rng = random.Random(14220 + lod)
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        for s_idx in range(stem_n):
            ang = (float(s_idx) / float(stem_n)) * math.tau + rng.uniform(-0.22, 0.22)
            dx, dy = math.cos(ang), math.sin(ang)
            reach = rng.uniform(0.42, 0.76)
            h_top = rng.uniform(0.62, 1.00)
            pts = [
                (Vector((dx * 0.04, dy * 0.04, -0.04)), 0.042),
                (Vector((dx * reach * 0.45, dy * reach * 0.45, h_top * 0.48)), 0.028),
                (Vector((dx * reach, dy * reach, h_top)), 0.011),
            ]
            tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, pts, 5 if lod == 0 else 4, 0, 1.2)
            for k in range(spray_per_stem):
                t = 0.35 + 0.62 * (k / float(max(spray_per_stem - 1, 1)))
                anc = pts[0][0].lerp(pts[2][0], t)
                f_dir = Vector((dx * 0.72 + rng.uniform(-0.35, 0.35), dy * 0.72 + rng.uniform(-0.35, 0.35), rng.uniform(0.28, 0.75))).normalized()
                tree_lib.add_bent_foliage_fan(
                    bm, uv_layer, col_layer, anc, f_dir, Vector((0.0, 0.0, 1.0)),
                    rng.uniform(0.44, 0.66), rng.uniform(0.44, 0.64), 1, 1.2,
                    camber_drop=0.14, include_cross_plane=(lod == 0),
                )
        _apply_neutral_height_ao(bm, col_layer, 1.0)
        if lod == 0:
            for s_idx in range(0, stem_n, 2):
                ang = (float(s_idx) / float(stem_n)) * math.tau
                _add_wildflower_head(bm, uv_layer, col_layer, Vector((math.cos(ang) * 0.54, math.sin(ang) * 0.54, 0.86)), 0.075, 2)

        mesh = bpy.data.meshes.new(f"AlpineBush_LOD{lod}_Mesh")
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"AlpineBush_LOD{lod}", mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.data.materials.append(mat_stem)
        obj.data.materials.append(mat_juniper)
        if lod == 0:
            obj.data.materials.append(mat_bloom)

    # Small root-collar collider only so sniper crouches/prones cleanly inside lush outer bush canopy
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.20, depth=0.38, location=(0.0, 0.0, 0.19))
    col = bpy.context.active_object
    col.name = "AlpineBush_COL"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED ALPINE BUSH: {out_path}")


def build_debris_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_pebble = rock_lib.make_rock_preview_material("MAT_Debris_GranitePebble", (0.28, 0.27, 0.26), roughness=0.88, scale=5.0)
    mat_twig = grass_lib.make_foliage_material("MAT_Debris_DeadWood", (0.24, 0.17, 0.11), roughness=0.92)
    mat_stem = grass_lib.make_foliage_material("MAT_Debris_FlowerStem", (0.16, 0.30, 0.10), roughness=0.74)
    mat_bloom = grass_lib.make_foliage_material("MAT_Debris_Wildflower", (0.86, 0.68, 0.12), roughness=0.58)

    for lod in (0, 1, 2):
        sub = 2 if lod == 0 else 1
        parts: list[bpy.types.Object] = [
            rock_lib.sculpt_rock_chunk(
                f"PebbleA_L{lod}", (-0.42, 0.25, 0.022), (0.13, 0.10, 0.062), sub, 14301, mat_pebble, strata_strength=0.12, cleave_count=6
            ),
            rock_lib.sculpt_rock_chunk(
                f"PebbleB_L{lod}", (0.35, -0.30, 0.018), (0.10, 0.085, 0.050), sub, 14302, mat_pebble, strata_strength=0.12, cleave_count=5
            ),
            rock_lib.sculpt_rock_chunk(
                f"PebbleC_L{lod}", (0.12, 0.42, 0.016), (0.085, 0.075, 0.044), 1, 14303, mat_pebble, strata_strength=0.10, cleave_count=4
            ),
            rock_lib.sculpt_rock_chunk(
                f"PineConeA_L{lod}", (-0.12, -0.18, 0.024), (0.052, 0.092, 0.042), sub, 14304, mat_twig, rot_deg=(6.0, 4.0, 32.0), strata_strength=0.16, cleave_count=4
            ),
        ]
        # Dead twigs (mat 0) + green wildflower stems (mat 1) + 5-petal buttercup blooms (mat 2)
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        tree_lib.add_tapered_tube_to_bmesh(
            bm, uv_layer, col_layer,
            [(Vector((-0.55, -0.10, 0.012)), 0.024), (Vector((0.0, 0.05, 0.022)), 0.018), (Vector((0.48, -0.06, 0.012)), 0.011)],
            5 if lod == 0 else 4, 0, 1.0,
        )
        if lod <= 1:
            tree_lib.add_tapered_tube_to_bmesh(
                bm, uv_layer, col_layer,
                [(Vector((0.05, 0.04, 0.018)), 0.017), (Vector((0.26, 0.28, 0.036)), 0.008)],
                4, 0, 1.0,
            )
        flower_locs = [(-0.24, 0.34, 0.21), (0.38, 0.16, 0.18), (-0.08, -0.44, 0.23)] if lod == 0 else [(-0.24, 0.34, 0.20)]
        for fx, fy, fh in flower_locs:
            stem_pts = [(Vector((fx, fy, -0.02)), 0.009), (Vector((fx + 0.02, fy - 0.01, fh)), 0.005)]
            tree_lib.add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, stem_pts, 4, 1, 1.0)
        _apply_neutral_height_ao(bm, col_layer, 0.24)
        for fx, fy, fh in flower_locs:
            _add_wildflower_head(bm, uv_layer, col_layer, Vector((fx + 0.02, fy - 0.01, fh)), 0.072, 2)

        twig_mesh = bpy.data.meshes.new(f"TwigFlowers_L{lod}_Mesh")
        bm.normal_update()
        bm.to_mesh(twig_mesh)
        bm.free()
        twig_obj = bpy.data.objects.new(f"TwigFlowers_L{lod}", twig_mesh)
        bpy.context.scene.collection.objects.link(twig_obj)
        twig_obj.data.materials.append(mat_twig)
        twig_obj.data.materials.append(mat_stem)
        twig_obj.data.materials.append(mat_bloom)
        parts.append(twig_obj)

        rock_lib.join_and_uv(parts, f"GroundDebris_LOD{lod}")

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.04))
    col = bpy.context.active_object
    col.name = "GroundDebris_COL"
    col.scale = (0.45, 0.45, 0.08)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED GROUND DEBRIS: {out_path}")


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    if args.kit == "fern":
        build_fern_kit(out_path)
    elif args.kit == "bush":
        build_bush_kit(out_path)
    elif args.kit == "debris":
        build_debris_kit(out_path)


if __name__ == "__main__":
    main()
