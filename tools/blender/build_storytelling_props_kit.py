"""Zero Line — Environmental Storytelling Props Kit Generator.

Generates 4 editable Blender 4.5.10 LTS sources under art-source/props/:
  1. prop_supply_crates_v1.blend  (palletized Nordic military/civilian supply crates + metal straps)
  2. prop_fuel_drum_v1.blend      (ribbed 200L steel drum with rolled chimes, bungs & hazard band)
  3. prop_sandbag_wall_v1.blend   (3-course staggered stitched sandbag fortification segment)
  4. prop_ammo_case_v1.blend      (stamped steel NATO hinged ammo tin + latches + handles)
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
    parser = argparse.ArgumentParser(description="Build storytelling props Blender assets.")
    parser.add_argument("--kind", required=True, choices=["crates", "drum", "sandbag", "ammo"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def add_bevel_obj(obj: bpy.types.Object, offset: float, segs: int) -> None:
    apply_transforms(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=offset, segments=segs, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def build_crates(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_pine = arch_lib.make_pbr_material("MAT_Prop_CrateTimber", (0.34, 0.24, 0.13), 0.0, 0.84)
    mat_olive = arch_lib.make_pbr_material("MAT_Prop_OliveCrate", (0.17, 0.21, 0.14), 0.05, 0.72)
    mat_steel = arch_lib.make_pbr_material("MAT_Prop_StrapSteel", (0.18, 0.19, 0.20), 0.76, 0.44)

    for lod in (0, 1):
        parts: list[bpy.types.Object] = []
        # Euro timber pallet base (1.20 x 0.90 x 0.14m)
        for rx in (-0.46, 0.0, 0.46):
            parts.append(arch_lib.add_box(f"PalletRunner_{rx}_L{lod}", (rx, 0.0, 0.055), (0.11, 0.88, 0.11), mat_pine))
        for si in range(4):
            parts.append(arch_lib.add_box(f"PalletDeck_{si}_L{lod}", (0.0, -0.34 + si * 0.225, 0.125), (1.18, 0.16, 0.03), mat_pine))

        # Main lower olive ordnance crate (1.02 x 0.74 x 0.52m)
        c1 = arch_lib.add_box(f"LowerCrate_L{lod}", (-0.04, 0.0, 0.40), (1.02, 0.74, 0.52), mat_olive)
        if lod == 0:
            add_bevel_obj(c1, 0.015, 1)
        parts.append(c1)

        # Secondary rotated upper wooden crate (0.64 x 0.52 x 0.36m)
        c2 = arch_lib.add_box(f"UpperCrate_L{lod}", (0.10, -0.02, 0.84), (0.64, 0.52, 0.36), mat_pine, (0.0, 0.0, 11.0))
        if lod == 0:
            add_bevel_obj(c2, 0.014, 1)
        parts.append(c2)

        if lod == 0:
            # Corner steel reinforcing straps & side carrying battens
            for bx in (-0.38, 0.30):
                parts.append(arch_lib.add_box(f"LowerStrap_{bx}", (bx, 0.0, 0.40), (0.045, 0.76, 0.54), mat_steel))
            parts.append(arch_lib.add_box("UpperLatch", (0.10, -0.275, 0.88), (0.16, 0.04, 0.09), mat_steel, (0.0, 0.0, 11.0)))

        arch_lib.join_parts(parts, f"SupplyCrates_LOD{lod}", uv=True)

    col = arch_lib.add_box("SupplyCrates_COL", (0.0, 0.0, 0.51), (1.20, 0.90, 1.02), None)
    apply_transforms(col)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_drum(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_red = arch_lib.make_pbr_material("MAT_Prop_DrumPaint", (0.36, 0.11, 0.08), 0.25, 0.62)
    mat_band = arch_lib.make_pbr_material("MAT_Prop_DrumHazard", (0.58, 0.42, 0.10), 0.10, 0.58)
    mat_steel = arch_lib.make_pbr_material("MAT_Prop_DrumSteel", (0.20, 0.21, 0.22), 0.78, 0.42)

    for lod in (0, 1):
        segs = 18 if lod == 0 else 10
        parts: list[bpy.types.Object] = []
        bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=0.295, depth=0.90, location=(0.0, 0.0, 0.45))
        body = bpy.context.active_object
        body.data.materials.append(mat_red)
        parts.append(body)

        # Rolling chimes + center stencil band + top/bottom rims
        for rz, rad, m in ((0.03, 0.31, mat_steel), (0.30, 0.312, mat_red), (0.45, 0.302, mat_band), (0.60, 0.312, mat_red), (0.87, 0.31, mat_steel)):
            h = 0.20 if abs(rz - 0.45) < 0.02 else 0.045
            bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=rad, depth=h, location=(0.0, 0.0, rz))
            r_obj = bpy.context.active_object
            r_obj.data.materials.append(m)
            parts.append(r_obj)

        if lod == 0:
            for bx, rad in ((-0.12, 0.042), (0.14, 0.025)):
                bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=rad, depth=0.04, location=(bx, 0.04, 0.91))
                b_obj = bpy.context.active_object
                b_obj.data.materials.append(mat_steel)
                parts.append(b_obj)

        arch_lib.join_parts(parts, f"FuelDrum_LOD{lod}", uv=True)

    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.31, depth=0.92, location=(0.0, 0.0, 0.46))
    col = bpy.context.active_object
    col.name = "FuelDrum_COL"
    apply_transforms(col)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_sandbag(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_burlap = arch_lib.make_pbr_material("MAT_Prop_SandbagBurlap", (0.36, 0.31, 0.22), 0.0, 0.94)
    mat_dark = arch_lib.make_pbr_material("MAT_Prop_SandbagDark", (0.28, 0.24, 0.17), 0.0, 0.95)

    for lod in (0, 1):
        parts: list[bpy.types.Object] = []
        rows = [
            (0.115, (-0.72, -0.24, 0.24, 0.72), 0.0),
            (0.295, (-0.64, -0.22, 0.22, 0.64), 2.5),
            (0.475, (-0.68, -0.22, 0.24, 0.68), -2.0),
        ]
        idx = 0
        for rz, xs, yaw_base in rows:
            for j, bx in enumerate(xs):
                mat = mat_burlap if (idx + j) % 2 == 0 else mat_dark
                bag = arch_lib.add_box(f"Bag_{idx}_{j}_L{lod}", (bx, (0.025 if j % 2 else -0.025), rz), (0.48, 0.42, 0.20), mat, (0.0, 0.0, yaw_base + (2.5 if j % 2 else -2.5)))
                add_bevel_obj(bag, 0.032, 2 if lod == 0 else 1)
                parts.append(bag)
            idx += 1

        if lod == 0:
            # Ground timber mud-sill base & top parapet stabilization plank
            parts.append(arch_lib.add_box("SandbagSill", (0.0, 0.0, 0.015), (2.06, 0.48, 0.03), mat_dark))

        arch_lib.join_parts(parts, f"SandbagWall_LOD{lod}", uv=True)

    col = arch_lib.add_box("SandbagWall_COL", (0.0, 0.0, 0.31), (2.06, 0.48, 0.62), None)
    apply_transforms(col)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_ammo(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_od = arch_lib.make_pbr_material("MAT_Prop_AmmoSteel", (0.14, 0.18, 0.12), 0.45, 0.52)
    mat_latch = arch_lib.make_pbr_material("MAT_Prop_AmmoBrass", (0.48, 0.38, 0.14), 0.78, 0.38)

    for lod in (0, 1):
        parts: list[bpy.types.Object] = []
        tub = arch_lib.add_box(f"AmmoTub_L{lod}", (0.0, 0.0, 0.12), (0.34, 0.18, 0.22), mat_od)
        lid = arch_lib.add_box(f"AmmoLid_L{lod}", (0.0, 0.0, 0.245), (0.355, 0.195, 0.045), mat_od)
        if lod == 0:
            add_bevel_obj(tub, 0.008, 1)
            add_bevel_obj(lid, 0.008, 1)
            parts.append(arch_lib.add_box("AmmoHandle", (0.0, 0.0, 0.28), (0.14, 0.04, 0.03), mat_od))
            parts.append(arch_lib.add_box("AmmoLatch", (0.185, 0.0, 0.21), (0.025, 0.06, 0.08), mat_latch))
            parts.append(arch_lib.add_box("AmmoStencil", (0.0, -0.095, 0.14), (0.16, 0.008, 0.04), mat_latch))
        parts.extend([tub, lid])
        arch_lib.join_parts(parts, f"AmmoCase_LOD{lod}", uv=True)

    col = arch_lib.add_box("AmmoCase_COL", (0.0, 0.0, 0.14), (0.36, 0.20, 0.28), None)
    apply_transforms(col)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    if args.kind == "crates":
        build_crates(out_path)
    elif args.kind == "drum":
        build_drum(out_path)
    elif args.kind == "sandbag":
        build_sandbag(out_path)
    elif args.kind == "ammo":
        build_ammo(out_path)
    print(f"SAVED PROP KIT ({args.kind}): {out_path}")


if __name__ == "__main__":
    main()
