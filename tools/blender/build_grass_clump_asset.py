"""Zero Line — Boreal Grass & Sedge Clump (prop_grass_clump_v1) Blender Builder.

Creates editable art-source/props/prop_grass_clump_v1.blend:
  - 9 tapered curved sedge blades fanning outward from ground origin (Z=0)
  - LOD0 / LOD1 variants with Smart UV unwrap & calibrated boreal foliage PBR
  - Minimal _COL proxy satisfying asset validation without blocking movement
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build boreal grass clump asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def build_clump(lod_name: str, blade_count: int, segs: int, mat_base: bpy.types.Material, mat_tip: bpy.types.Material) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(lod_name + "_Mesh")
    obj = bpy.data.objects.new(lod_name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat_base)
    obj.data.materials.append(mat_tip)

    bm = bmesh.new()
    for i in range(blade_count):
        ang = (float(i) / float(blade_count)) * 2.0 * math.pi + (i % 3) * 0.25
        rad_base = 0.04 + (i % 3) * 0.04
        height = 0.48 + (i % 4) * 0.10
        lean = 0.14 + (i % 3) * 0.07
        w0 = 0.042
        nx = -math.sin(ang)
        ny = math.cos(ang)
        dx = math.cos(ang)
        dy = math.sin(ang)

        rings = []
        for s in range(segs + 1):
            t = float(s) / float(segs)
            z = t * height
            arch = (t * t) * lean
            cx = dx * (rad_base + arch)
            cy = dy * (rad_base + arch)
            half_w = w0 * (1.0 - t * 0.88)
            v_l = bm.verts.new((cx - nx * half_w, cy - ny * half_w, z))
            v_r = bm.verts.new((cx + nx * half_w, cy + ny * half_w, z))
            rings.append((v_l, v_r))

        for s in range(segs):
            v0, v1 = rings[s]
            v2, v3 = rings[s + 1]
            face = bm.faces.new((v0, v1, v3, v2))
            face.material_index = 1 if s >= segs // 2 else 0

    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_base = make_pbr_material("MAT_Grass_BorealBase", (0.09, 0.16, 0.07), roughness=0.84)
    mat_tip = make_pbr_material("MAT_Grass_BorealSunlit", (0.17, 0.24, 0.10), roughness=0.78)

    build_clump("GrassClump_LOD0", 9, 3, mat_base, mat_tip)
    build_clump("GrassClump_LOD1", 5, 2, mat_base, mat_tip)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.08))
    col = bpy.context.active_object
    col.name = "GrassClump_COL"
    col.scale = (0.14, 0.14, 0.16)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED GRASS CLUMP: {out_path}")


if __name__ == "__main__":
    main()
