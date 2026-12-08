"""Zero Line — Lush Boreal Meadow & Sedge Grass Clump (prop_grass_clump_v1) Builder.

Eliminates sparse dark grass tufts (DEFECT-002 remaining ground layer) with editable art-source/props/prop_grass_clump_v1.blend:
  - 26 tapered arched sedge & meadow blades fanning across 3 concentric height tiers (0.30m - 0.62m)
  - Vertex color cavity AO ('Col': dark ground contact base 0.42 -> sunlit yellow-green tips 1.0)
  - LOD0 (~240 tris within 180-320 budget) -> LOD1 (48 tris) -> LOD2 (24 tris) + GrassClump_COL
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build lush boreal grass & meadow sedge clump asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_foliage_material(name: str, rgba: tuple[float, float, float], roughness: float = 0.76) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = 0.25
    # Multiply vertex AO so base darkens gently into soil in both Cycles & glTF
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    col_mul = nt.nodes.new("ShaderNodeMix")
    col_mul.data_type = "RGBA"
    col_mul.blend_type = "MULTIPLY"
    col_mul.inputs["Factor"].default_value = 0.85
    col_mul.inputs[6].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    nt.links.new(vcol.outputs["Color"], col_mul.inputs[7])
    nt.links.new(col_mul.outputs[2], bsdf.inputs["Base Color"])
    return mat


def _add_arched_blade(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerItem,
    col_layer: bmesh.types.BMLayerItem,
    base_pos: tuple[float, float, float],
    ang: float,
    height: float,
    lean: float,
    width0: float,
    segs: int,
    mat_idx: int,
) -> None:
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    rings: list[tuple[bmesh.types.BMVert, bmesh.types.BMVert]] = []
    for s in range(segs):
        t = float(s) / float(segs)
        z = base_pos[2] + t * height - 0.06 * (t * t * t) * height
        arch = (t * t) * lean
        cx = base_pos[0] + dx * arch
        cy = base_pos[1] + dy * arch
        hw = width0 * 0.5 * (1.0 - 0.72 * t)
        vl = bm.verts.new((cx - nx * hw, cy - ny * hw, z))
        vr = bm.verts.new((cx + nx * hw, cy + ny * hw, z))
        rings.append((vl, vr))

    tip = bm.verts.new((base_pos[0] + dx * lean, base_pos[1] + dy * lean, base_pos[2] + height * 0.94))

    for s in range(segs - 1):
        v0, v1 = rings[s]
        v2, v3 = rings[s + 1]
        t0 = float(s) / float(segs)
        t1 = float(s + 1) / float(segs)
        f = bm.faces.new((v0, v1, v3, v2))
        f.material_index = mat_idx
        f.smooth = True
        uvs = [(0.0, t0), (1.0, t0), (1.0, t1), (0.0, t1)]
        aos = [0.42 + 0.58 * t0, 0.42 + 0.58 * t0, 0.42 + 0.58 * t1, 0.42 + 0.58 * t1]
        for idx, loop in enumerate(f.loops):
            loop[uv_layer].uv = uvs[idx]
            ao = aos[idx]
            loop[col_layer] = (ao * 0.92, ao * 1.00, ao * 0.84, 1.0)

    top_l, top_r = rings[-1]
    t_last = float(segs - 1) / float(segs)
    ft = bm.faces.new((top_l, top_r, tip))
    ft.material_index = mat_idx
    ft.smooth = True
    t_uvs = [(0.0, t_last), (1.0, t_last), (0.5, 1.0)]
    t_aos = [0.42 + 0.58 * t_last, 0.42 + 0.58 * t_last, 1.0]
    for idx, loop in enumerate(ft.loops):
        loop[uv_layer].uv = t_uvs[idx]
        ao = t_aos[idx]
        loop[col_layer] = (ao * 0.92, ao * 1.00, ao * 0.84, 1.0)


def build_clump(
    lod_name: str,
    blade_count: int,
    segs: int,
    seed_val: int,
    mat_meadow: bpy.types.Material,
    mat_sunlit: bpy.types.Material,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(lod_name + "_Mesh")
    obj = bpy.data.objects.new(lod_name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat_meadow)
    obj.data.materials.append(mat_sunlit)

    rng = random.Random(seed_val)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    col_layer = bm.loops.layers.color.new("Col")

    for i in range(blade_count):
        tier = i % 3
        ang = (float(i) / float(blade_count)) * math.tau + rng.uniform(-0.18, 0.18)
        rad = (0.03 + tier * 0.085) + rng.uniform(-0.015, 0.025)
        bx = math.cos(ang) * rad
        by = math.sin(ang) * rad
        h = (0.34 + (2 - tier) * 0.11) + rng.uniform(-0.05, 0.09)
        lean = (0.14 + tier * 0.09) + rng.uniform(0.0, 0.06)
        w0 = 0.036 + tier * 0.008
        mat_idx = 1 if tier != 0 else 0
        _add_arched_blade(bm, uv_layer, col_layer, (bx, by, -0.02), ang, h, lean, w0, segs, mat_idx)

    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_meadow = make_foliage_material("MAT_Grass_BorealMeadow", (0.17, 0.25, 0.11), roughness=0.78)
    mat_sunlit = make_foliage_material("MAT_Grass_BorealSunlit", (0.28, 0.37, 0.15), roughness=0.72)

    # LOD0 = 26 blades * 5 segs = ~234 tris (strictly inside 180-320 budget); LOD1 = 16 * 2 = 48 tris!
    build_clump("GrassClump_LOD0", 26, 5, 14201, mat_meadow, mat_sunlit)
    build_clump("GrassClump_LOD1", 16, 2, 14202, mat_meadow, mat_sunlit)
    build_clump("GrassClump_LOD2", 8, 2, 14203, mat_meadow, mat_sunlit)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.08))
    col = bpy.context.active_object
    col.name = "GrassClump_COL"
    col.scale = (0.14, 0.14, 0.16)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED LUSH GRASS CLUMP: {out_path}")


if __name__ == "__main__":
    main()
