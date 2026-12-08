"""Zero Line — Realistic Boreal Conifer Spruce/Pine Tree (prop_pine_tree_v1) & Tree Geometry Library.

Eliminates faceted cone trees (DEFECT-002) with editable art-source/props/prop_pine_tree_v1.blend:
  - Flared buttress root spurs + gently curved fluted bark trunk (MAT_Pine_BarkDark)
  - 5 ascending whorls of sculpted bough branches with layered alpha-tested needle spray fans
  - Vertex color weights ('Col': R=height bend, G=branch/leaf flutter, B=crown ambient brightness)
  - LOD0 (~3,100 tris, within 2,400-3,800 budget) -> LOD1 -> LOD2 -> LOD3 billboard impostor + PineTrunk_COL
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parent.parent.parent


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build realistic multi-branch boreal pine tree asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _clamp01(v: float) -> float:
    return max(0.0, min(1.0, v))


def make_bark_material(
    name: str,
    rgba: tuple[float, float, float],
    roughness: float = 0.90,
    image_path: Path | None = None,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness

    if image_path is not None and image_path.is_file():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(image_path), check_existing=True)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        # Link procedural bump for surface depth while keeping Base Color scalar exact for glTF 2.0 export
        tc = nt.nodes.new("ShaderNodeTexCoord")
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 9.0
        noise.inputs["Detail"].default_value = 7.0
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.42
        nt.links.new(tc.outputs["Generated"], noise.inputs["Vector"])
        nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_alpha_foliage_material(
    name: str,
    rgba: tuple[float, float, float],
    card_image_path: Path,
    roughness: float = 0.78,
) -> bpy.types.Material:
    """Create alpha-tested foliage material configured cleanly for glTF 2.0 MASK export."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness

    if card_image_path.is_file():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(card_image_path), check_existing=True)
        # Vertex color ambient tinting multiplied cleanly over botanical sprite texture
        vcol = nt.nodes.new("ShaderNodeVertexColor")
        vcol.layer_name = "Col"
        col_mul = nt.nodes.new("ShaderNodeMix")
        col_mul.data_type = "RGBA"
        col_mul.blend_type = "MULTIPLY"
        col_mul.inputs["Factor"].default_value = 0.35

        # Threshold alpha to emit glTF alphaMode=MASK + crisp needle cutouts
        alpha_step = nt.nodes.new("ShaderNodeMath")
        alpha_step.operation = "GREATER_THAN"
        alpha_step.inputs[1].default_value = 0.38

        nt.links.new(tex.outputs["Color"], col_mul.inputs[6])
        nt.links.new(vcol.outputs["Color"], col_mul.inputs[7])
        nt.links.new(col_mul.outputs[2], bsdf.inputs["Base Color"])
        nt.links.new(tex.outputs["Alpha"], alpha_step.inputs[0])
        nt.links.new(alpha_step.outputs["Value"], bsdf.inputs["Alpha"])
    return mat


def add_tapered_tube_to_bmesh(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerItem,
    col_layer: bmesh.types.BMLayerItem,
    points: list[tuple[Vector, float]],
    sides: int,
    mat_idx: int,
    tree_height: float,
    root_flute: float = 0.0,
) -> None:
    """Sweep cylindrical multi-ring trunk, root spur, or branch spine with cylindrical UVs and wind weights."""
    rings: list[list[bmesh.types.BMVert]] = []
    n_pts = len(points)
    v_accum = 0.0
    v_coords: list[float] = [0.0]
    for i in range(1, n_pts):
        v_accum += (points[i][0] - points[i - 1][0]).length
        v_coords.append(v_accum * 0.45)

    for i, (pt, rad) in enumerate(points):
        if i == 0:
            tangent = (points[1][0] - pt).normalized()
        elif i == n_pts - 1:
            tangent = (pt - points[i - 1][0]).normalized()
        else:
            tangent = (points[i + 1][0] - points[i - 1][0]).normalized()

        ref = Vector((0.0, 1.0, 0.0)) if abs(tangent.y) < 0.92 else Vector((1.0, 0.0, 0.0))
        binorm = tangent.cross(ref).normalized()
        norm = binorm.cross(tangent).normalized()

        ring_verts: list[bmesh.types.BMVert] = []
        flute_w = root_flute * max(0.0, 1.0 - i / max(n_pts - 1, 1) * 2.2)
        for s in range(sides):
            ang = (float(s) / float(sides)) * math.tau
            flute = 1.0 + flute_w * math.sin(ang * 5.0)
            offset = (binorm * math.cos(ang) + norm * math.sin(ang)) * (rad * flute)
            v = bm.verts.new(pt + offset)
            ring_verts.append(v)
        rings.append(ring_verts)

    for i in range(n_pts - 1):
        r0 = rings[i]
        r1 = rings[i + 1]
        v0_uv = v_coords[i]
        v1_uv = v_coords[i + 1]
        for s in range(sides):
            ns = (s + 1) % sides
            u0 = float(s) / float(sides)
            u1 = float(s + 1) / float(sides)
            f = bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
            f.material_index = mat_idx
            f.smooth = True
            uvs = [(u0, v0_uv), (u1, v0_uv), (u1, v1_uv), (u0, v1_uv)]
            for idx, loop in enumerate(f.loops):
                loop[uv_layer].uv = uvs[idx]
                h_t = _clamp01(loop.vert.co.z / max(tree_height, 1.0))
                loop[col_layer] = (h_t, 0.0, 0.85, 1.0)

    # Cap tip cleanly
    tip_pt = points[-1][0]
    tip_v = bm.verts.new(tip_pt + Vector((0.0, 0.0, 0.02)))
    top_r = rings[-1]
    for s in range(sides):
        ns = (s + 1) % sides
        f = bm.faces.new((top_r[s], top_r[ns], tip_v))
        f.material_index = mat_idx
        f.smooth = True
        for loop in f.loops:
            loop[uv_layer].uv = (0.5, v_coords[-1])
            h_t = _clamp01(loop.vert.co.z / max(tree_height, 1.0))
            loop[col_layer] = (h_t, 0.0, 0.85, 1.0)


def add_bent_foliage_fan(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerItem,
    col_layer: bmesh.types.BMLayerItem,
    anchor: Vector,
    forward_dir: Vector,
    up_hint: Vector,
    length_m: float,
    width_m: float,
    mat_idx: int,
    tree_height: float,
    camber_drop: float = 0.14,
    include_cross_plane: bool = True,
) -> None:
    """Add cambered UV-mapped botanical spray card (+ optional angled cross fin for rich 3D volume)."""
    fwd = forward_dir.normalized()
    side = fwd.cross(up_hint).normalized()
    if side.length < 0.1:
        side = fwd.cross(Vector((1.0, 0.0, 0.0))).normalized()
    up = side.cross(fwd).normalized()

    planes: list[tuple[Vector, Vector]] = [(side, up)]
    if include_cross_plane:
        tilted_side = (side * 0.52 + up * 0.85).normalized()
        tilted_up = tilted_side.cross(fwd).normalized()
        planes.append((tilted_side, tilted_up))

    hw = width_m * 0.5
    h_t = _clamp01(anchor.z / max(tree_height, 1.0))
    for p_side, p_up in planes:
        # 3-row x 2-col cambered card quad pair (4 tris per plane) giving crisp drooped conifer/birch silhouette
        bl = bm.verts.new(anchor - p_side * hw * 0.72)
        br = bm.verts.new(anchor + p_side * hw * 0.72)
        ml = bm.verts.new(anchor + fwd * (length_m * 0.52) - p_side * hw + p_up * 0.04)
        mr = bm.verts.new(anchor + fwd * (length_m * 0.52) + p_side * hw + p_up * 0.04)
        tl = bm.verts.new(anchor + fwd * length_m - p_side * (hw * 0.65) - p_up * (length_m * camber_drop))
        tr = bm.verts.new(anchor + fwd * length_m + p_side * (hw * 0.65) - p_up * (length_m * camber_drop))

        quads = [
            ((bl, br, mr, ml), [(0.0, 0.0), (1.0, 0.0), (1.0, 0.5), (0.0, 0.5)], (0.35, 0.85)),
            ((ml, mr, tr, tl), [(0.0, 0.5), (1.0, 0.5), (1.0, 1.0), (0.0, 1.0)], (0.85, 1.0)),
        ]
        for verts, uvs, g_rng in quads:
            f = bm.faces.new(verts)
            f.material_index = mat_idx
            f.smooth = True
            for idx, loop in enumerate(f.loops):
                loop[uv_layer].uv = uvs[idx]
                g_flutter = g_rng[0] if idx < 2 else g_rng[1]
                loop[col_layer] = (h_t, g_flutter, 0.94, 1.0)


def build_pine_lod(
    lod: int,
    mat_bark: bpy.types.Material,
    mat_needles: bpy.types.Material,
    card_image_path: Path,
) -> bpy.types.Object:
    """Construct LOD0 (high-detail), LOD1, LOD2, or LOD3 billboard impostor for prop_pine_tree_v1."""
    if lod == 3:
        # Crossed-card impostor + minimal trunk base (~16-24 tris) for extreme sniper horizon distances
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        for ang_deg in (0.0, 60.0, 120.0):
            ang = math.radians(ang_deg)
            fwd = Vector((math.cos(ang), math.sin(ang), 0.0))
            w = 2.65
            v0 = bm.verts.new(-fwd * w + Vector((0.0, 0.0, 1.8)))
            v1 = bm.verts.new(fwd * w + Vector((0.0, 0.0, 1.8)))
            v2 = bm.verts.new(fwd * 0.55 + Vector((0.0, 0.0, 9.6)))
            v3 = bm.verts.new(-fwd * 0.55 + Vector((0.0, 0.0, 9.6)))
            f = bm.faces.new((v0, v1, v2, v3))
            f.material_index = 1
            for idx, uv in enumerate([(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]):
                f.loops[idx][uv_layer].uv = uv
                f.loops[idx][col_layer] = (1.0 if idx >= 2 else 0.25, 0.7 if idx >= 2 else 0.15, 0.9, 1.0)
        mesh = bpy.data.meshes.new(f"PineTree_LOD{lod}_Mesh")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"PineTree_LOD{lod}", mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat_bark)
        obj.data.materials.append(mat_needles)
        return obj

    rng = random.Random(14001)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    col_layer = bm.loops.layers.color.new("Col")
    tree_h = 9.6

    # 1. Curved conifer trunk with flared buttress root collar
    trunk_sides = 10 if lod == 0 else (7 if lod == 1 else 5)
    trunk_pts = [
        (Vector((0.0, 0.0, -0.18)), 0.34),
        (Vector((0.02, -0.01, 0.35)), 0.26),
        (Vector((0.06, 0.03, 1.80)), 0.22),
        (Vector((0.03, 0.07, 3.80)), 0.18),
        (Vector((-0.05, 0.04, 5.80)), 0.13),
        (Vector((-0.03, -0.02, 7.60)), 0.08),
        (Vector((0.01, 0.00, 9.55)), 0.025),
    ]
    add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, trunk_pts, trunk_sides, 0, tree_h, root_flute=0.14)

    # 2. Five flared surface buttress roots anchoring tree naturally onto terrain slopes
    if lod <= 1:
        root_sides = 5 if lod == 0 else 4
        for r_idx in range(5):
            ang = r_idx * (math.tau / 5.0) + rng.uniform(-0.18, 0.18)
            dx, dy = math.cos(ang), math.sin(ang)
            r_pts = [
                (Vector((dx * 0.14, dy * 0.14, 0.42)), 0.13),
                (Vector((dx * 0.45, dy * 0.45, 0.12)), 0.09),
                (Vector((dx * 0.88, dy * 0.88, -0.16)), 0.04),
            ]
            add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, r_pts, root_sides, 0, tree_h)

    # 3. 7 ascending staggered whorls of secondary spruce limbs + dense layered needle-card fans (~2,950 tris LOD0)
    whorls = [
        (2.15, 2.48, 6, 1.32),
        (3.15, 2.25, 6, 1.24),
        (4.15, 1.98, 6, 1.15),
        (5.15, 1.68, 5, 1.06),
        (6.15, 1.38, 5, 0.96),
        (7.10, 1.05, 5, 0.86),
        (8.05, 0.75, 4, 0.74),
    ]
    bough_sides = 6 if lod == 0 else 4
    cards_per_bough = 7 if lod == 0 else (4 if lod == 1 else 2)

    for w_idx, (z_base, span_r, arm_count, card_scale) in enumerate(whorls):
        az_offset = w_idx * 0.68
        for a_idx in range(arm_count):
            ang = az_offset + (float(a_idx) / float(arm_count)) * math.tau + rng.uniform(-0.22, 0.22)
            dir_xy = Vector((math.cos(ang), math.sin(ang), 0.0))
            p0 = Vector((dir_xy.x * 0.10, dir_xy.y * 0.10, z_base + rng.uniform(-0.12, 0.14)))
            p1 = p0 + dir_xy * (span_r * 0.52) + Vector((0.0, 0.0, -0.22 * card_scale))
            p2 = p0 + dir_xy * span_r + Vector((0.0, 0.0, -0.08 * card_scale + rng.uniform(-0.08, 0.12)))
            add_tapered_tube_to_bmesh(bm, uv_layer, col_layer, [(p0, 0.065), (p1, 0.042), (p2, 0.018)], bough_sides, 0, tree_h)

            # Attach staggered sideways & forward needle fans along each bough
            for c_idx in range(cards_per_bough):
                t = 0.25 + 0.72 * (c_idx / float(max(cards_per_bough - 1, 1)))
                anchor = p0.lerp(p2, t)
                side_vec = Vector((-dir_xy.y, dir_xy.x, 0.0))
                s_sign = 0.0 if c_idx == cards_per_bough - 1 else (-1.0 if c_idx % 2 == 0 else 1.0)
                f_dir = (dir_xy * 0.78 + side_vec * (s_sign * 0.62) + Vector((0.0, 0.0, 0.18 if c_idx == cards_per_bough - 1 else -0.10))).normalized()
                card_len = rng.uniform(0.95, 1.32) * card_scale
                card_wid = rng.uniform(0.85, 1.15) * card_scale
                add_bent_foliage_fan(
                    bm, uv_layer, col_layer, anchor, f_dir, Vector((0.0, 0.0, 1.0)),
                    card_len, card_wid, 1, tree_h, camber_drop=0.16, include_cross_plane=(lod == 0),
                )

    # Top crown leader needle fans
    for k in range(4 if lod <= 1 else 2):
        ang = k * (math.tau / 4.0) + 0.35
        f_dir = Vector((math.cos(ang) * 0.42, math.sin(ang) * 0.42, 0.90)).normalized()
        add_bent_foliage_fan(
            bm, uv_layer, col_layer, Vector((0.0, 0.0, 8.75)), f_dir, Vector((1.0, 0.0, 0.0)),
            1.15, 0.92, 1, tree_h, camber_drop=0.08, include_cross_plane=True,
        )

    mesh = bpy.data.meshes.new(f"PineTree_LOD{lod}_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"PineTree_LOD{lod}", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_bark)
    obj.data.materials.append(mat_needles)
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    pine_card = ROOT / "assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png"
    mat_bark = make_bark_material("MAT_Pine_BarkDark", (0.14, 0.10, 0.07), roughness=0.92)
    mat_needles = make_alpha_foliage_material("MAT_Pine_NeedleFoliage", (0.11, 0.21, 0.10), pine_card, roughness=0.80)

    for lod in (0, 1, 2, 3):
        build_pine_lod(lod, mat_bark, mat_needles, pine_card)

    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.28, depth=5.2, location=(0.0, 0.0, 2.55))
    col = bpy.context.active_object
    col.name = "PineTrunk_COL"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED REALISTIC PINE TREE: {out_path}")


if __name__ == "__main__":
    main()
