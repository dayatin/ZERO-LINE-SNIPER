"""Zero Line — Range Wind-Flag Asset Generator (prop_wind_flag_v1).

Generates editable art-source/props/prop_wind_flag_v1.blend (3.60 m mast):
  - Anchored galvanized steel flagpole with base plate, guy-collar & finial cap (WindFlag_Pole_LOD0)
  - Separate articulated rippled orange hi-vis nylon wind pennant pivoted at Z = 3.35 m
    so ProvingGroundLevel / WindField3D rotates WindFlag_Pennant_LOD0 live in gameplay
  - WindFlag_Pole_LOD1 + WindFlag_COL
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_field_outpost_asset as arch_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build tactical range wind-flag Blender asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_rippled_pennant(name: str, pivot_z: float, mat: bpy.types.Material, length_m: float = 1.50, segs_x: int = 8) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = (0.0, 0.0, pivot_z)
    obj.data.materials.append(mat)

    bm = bmesh.new()
    verts_top = []
    verts_bot = []
    for i in range(segs_x + 1):
        t = float(i) / float(segs_x)
        px = 0.04 + t * length_m
        half_h = (0.24 * (1.0 - 0.62 * t))
        # Subtle sinusoidal wind flutter ripple in Y
        py = math.sin(t * math.pi * 2.5) * 0.045 * t
        v_top = bm.verts.new((px, py, half_h))
        v_bot = bm.verts.new((px, py, -half_h))
        verts_top.append(v_top)
        verts_bot.append(v_bot)

    for i in range(segs_x):
        bm.faces.new((verts_bot[i], verts_bot[i + 1], verts_top[i + 1], verts_top[i]))

    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()

    # Give pennant realistic sewn thickness via Solidify modifier applied cleanly
    sol = obj.modifiers.new(name="PennantCloth", type="SOLIDIFY")
    sol.thickness = 0.012
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier="PennantCloth")

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def build_wind_flag(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_steel = arch_lib.make_pbr_material("MAT_Flag_GalvanizedPole", (0.28, 0.30, 0.32), 0.80, 0.38)
    mat_base = arch_lib.make_pbr_material("MAT_Flag_AnchorBase", (0.16, 0.17, 0.18), 0.72, 0.55)
    mat_nylon = arch_lib.make_pbr_material("MAT_Flag_HiVisOrange", (0.76, 0.24, 0.06), 0.02, 0.68)

    # 1. LOD0 Articulated Pole & Separately Swiveled Pennant
    pole_parts = [
        arch_lib.add_box("BaseFlange_L0", (0.0, 0.0, 0.03), (0.34, 0.34, 0.06), mat_base),
        arch_lib.add_cyl("MastLower_L0", (0.0, 0.0, 1.80), 0.038, 3.60, 12, mat_steel),
        arch_lib.add_cyl("SwivelCollar_L0", (0.0, 0.0, 3.35), 0.050, 0.12, 12, mat_base),
        arch_lib.add_cyl("FinialCap_L0", (0.0, 0.0, 3.63), 0.048, 0.06, 12, mat_base),
    ]
    arch_lib.join_parts(pole_parts, "WindFlag_Pole_LOD0", uv=True)

    # Pennant stays a distinct child/sibling object named WindFlag_Pennant_LOD0 for real-time yaw/flutter
    build_rippled_pennant("WindFlag_Pennant_LOD0", 3.35, mat_nylon, 1.50, 8)

    # 2. Simplified LOD1 pole for distant clusters
    lod1_parts = [
        arch_lib.add_cyl("Mast_L1", (0.0, 0.0, 1.80), 0.040, 3.60, 6, mat_steel),
        arch_lib.add_box("Pennant_L1", (0.75, 0.0, 3.35), (1.40, 0.02, 0.38), mat_nylon),
    ]
    arch_lib.join_parts(lod1_parts, "WindFlag_Pole_LOD1", uv=True)

    # 3. Pole Collision Cylinder/Box
    col = arch_lib.add_box("WindFlag_COL", (0.0, 0.0, 1.80), (0.14, 0.14, 3.60), None)
    bpy.ops.object.select_all(action="DESELECT")
    col.select_set(True)
    bpy.context.view_layer.objects.active = col
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


if __name__ == "__main__":
    args = parse_args()
    build_wind_flag(Path(args.out).resolve())
