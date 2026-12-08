"""Zero Line — Regional Nordic Cabin & Alpine Substation Architecture Kit Builder.

Creates 2 editable Blender 4.5.10 LTS sources under art-source/environments/:
  1. env_nordic_cabin_v1.blend (Walkable hunter/ranger timber cabin with stone plinth,
     front veranda porch steps, pitched gable roof, stone chimney, sniper overlook windows,
     and furnished interior: table, chairs, bunk frame, cast-iron stove)
  2. env_industrial_substation_v1.blend (Weathered radar/hydro concrete & plaster utility
     substation with louvered steel doors, ceramic transformer bushings, conduits & roof tray)
Each includes LOD0 / LOD1 / LOD2 + Smart UVs + non-blocking multi-part _COL proxies.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_field_outpost_asset as arch_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build regional Nordic cabin & industrial substation.")
    parser.add_argument("--kind", required=True, choices=["cabin", "substation"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _cabin_wall_specs() -> list[tuple[str, tuple[float, float, float], tuple[float, float, float], str]]:
    """Return cabin structural shells leaving +Y front doorway & 3 window bays open."""
    return [
        ("Floor", (0.0, 0.0, 0.14), (6.2, 5.2, 0.24), "timber"),
        # Back wall (-Y = -2.42): wide alpine overlook window opening
        ("BackSill", (0.0, -2.42, 0.68), (5.8, 0.28, 0.84), "timber"),
        ("BackHead", (0.0, -2.42, 2.48), (5.8, 0.28, 0.62), "timber"),
        ("BackPierL", (-2.05, -2.42, 1.64), (1.7, 0.28, 1.08), "timber"),
        ("BackPierR", (2.05, -2.42, 1.64), (1.7, 0.28, 1.08), "timber"),
        # Front wall (+Y = +2.42): clear 1.35m doorway centered at X = -0.80
        ("FrontL", (-2.25, 2.42, 1.50), (1.45, 0.28, 2.50), "timber"),
        ("FrontR", (1.45, 2.42, 1.50), (3.10, 0.28, 2.50), "timber"),
        ("FrontLintel", (-0.80, 2.42, 2.52), (1.45, 0.28, 0.48), "timber"),
        # Left & Right walls with sniper side window openings
        ("LeftSill", (-2.95, 0.0, 0.68), (0.28, 4.6, 0.84), "timber"),
        ("LeftHead", (-2.95, 0.0, 2.48), (0.28, 4.6, 0.62), "timber"),
        ("LeftPierF", (-2.95, 1.65, 1.64), (0.28, 1.3, 1.08), "timber"),
        ("LeftPierB", (-2.95, -1.65, 1.64), (0.28, 1.3, 1.08), "timber"),
        ("RightSill", (2.95, 0.0, 0.68), (0.28, 4.6, 0.84), "timber"),
        ("RightHead", (2.95, 0.0, 2.48), (0.28, 4.6, 0.62), "timber"),
        ("RightPierF", (2.95, 1.65, 1.64), (0.28, 1.3, 1.08), "timber"),
        ("RightPierB", (2.95, -1.65, 1.64), (0.28, 1.3, 1.08), "timber"),
    ]


def _add_gable_triangle(name: str, y_center: float, thickness: float, half_w: float, z_base: float, z_apex: float, mat: bpy.types.Material) -> bpy.types.Object:
    import bmesh
    bm = bmesh.new()
    ht = thickness * 0.5
    f0 = bm.verts.new((-half_w, y_center - ht, z_base))
    f1 = bm.verts.new((half_w, y_center - ht, z_base))
    f2 = bm.verts.new((0.0, y_center - ht, z_apex))
    b0 = bm.verts.new((-half_w, y_center + ht, z_base))
    b1 = bm.verts.new((half_w, y_center + ht, z_base))
    b2 = bm.verts.new((0.0, y_center + ht, z_apex))
    bm.faces.new((f0, f1, f2))
    bm.faces.new((b1, b0, b2))
    bm.faces.new((f0, f2, b2, b0))
    bm.faces.new((f2, f1, b1, b2))
    bm.faces.new((f1, f0, b0, b1))
    bm.normal_update()
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_cabin_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_timber = arch_lib.make_pbr_material("MAT_Cabin_AgedTimber", (0.25, 0.16, 0.095), 0.0, 0.82)
    mat_trim = arch_lib.make_pbr_material("MAT_Cabin_PineTrim", (0.34, 0.25, 0.16), 0.0, 0.78)
    mat_stone = arch_lib.make_pbr_material("MAT_Cabin_GraniteStone", (0.25, 0.25, 0.24), 0.0, 0.90)
    mat_roof = arch_lib.make_pbr_material("MAT_Cabin_RoofSlate", (0.14, 0.15, 0.17), 0.18, 0.68)
    mat_iron = arch_lib.make_pbr_material("MAT_Cabin_CastIron", (0.09, 0.09, 0.10), 0.75, 0.48)
    mats = {"timber": mat_timber, "trim": mat_trim, "stone": mat_stone, "roof": mat_roof, "iron": mat_iron}

    specs = _cabin_wall_specs()
    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = []
        if lod <= 1:
            parts.extend([arch_lib.add_box(f"{t}_L{lod}", loc, dims, mats[m]) for t, loc, dims, m in specs])
            parts.append(arch_lib.add_box(f"StonePlinth_L{lod}", (0.0, 0.0, -0.02), (6.45, 5.45, 0.34), mat_stone))
            parts.append(arch_lib.add_box(f"VerandaDeck_L{lod}", (-0.80, 3.12, 0.12), (2.75, 1.25, 0.24), mat_timber))
            parts.append(arch_lib.add_box(f"VerandaStep_L{lod}", (-0.80, 3.88, 0.05), (2.00, 0.42, 0.12), mat_stone))
            # Tightly joined dual-slope saddle roof + solid triangular gable ends (zero eave gaps!)
            parts.append(arch_lib.add_box(f"RoofSlopeL_L{lod}", (-1.62, 0.06, 3.38), (3.85, 6.20, 0.16), mat_roof, (0.0, -27.5, 0.0)))
            parts.append(arch_lib.add_box(f"RoofSlopeR_L{lod}", (1.62, 0.06, 3.38), (3.85, 6.20, 0.16), mat_roof, (0.0, 27.5, 0.0)))
            parts.append(arch_lib.add_box(f"RidgeCap_L{lod}", (0.0, 0.06, 4.22), (0.28, 6.28, 0.16), mat_iron))
            parts.append(_add_gable_triangle(f"GableTriF_L{lod}", 2.42, 0.28, 3.08, 2.70, 4.20, mat_timber))
            parts.append(_add_gable_triangle(f"GableTriB_L{lod}", -2.42, 0.28, 3.08, 2.70, 4.20, mat_timber))
            parts.append(arch_lib.add_box(f"StoneChimney_L{lod}", (1.85, -1.25, 2.75), (0.68, 0.68, 4.45), mat_stone))
            parts.append(arch_lib.add_box(f"ChimneyCap_L{lod}", (1.85, -1.25, 5.00), (0.82, 0.82, 0.10), mat_stone))
            if lod == 0:
                for px in (-2.10, 0.50):
                    parts.append(arch_lib.add_box(f"VerandaPost_{px}", (px, 3.60, 1.48), (0.14, 0.14, 2.52), mat_trim))
                parts.append(arch_lib.add_box("VerandaRoof", (-0.80, 3.12, 2.76), (2.95, 1.35, 0.10), mat_roof, (-12.0, 0.0, 0.0)))
                parts.append(arch_lib.add_box("BackWindowSill", (0.0, -2.52, 1.09), (2.60, 0.36, 0.07), mat_trim))
                parts.append(arch_lib.add_box("BackWindowHead", (0.0, -2.46, 2.18), (2.60, 0.30, 0.07), mat_trim))
                parts.append(arch_lib.add_box("BackWindowStile", (0.0, -2.42, 1.64), (0.06, 0.12, 1.08), mat_trim))
                parts.append(arch_lib.add_box("ShutterL", (-1.45, -2.56, 1.64), (0.42, 0.06, 1.04), mat_trim))
                parts.append(arch_lib.add_box("ShutterR", (1.45, -2.56, 1.64), (0.42, 0.06, 1.04), mat_trim))
                # Furnished cabin interior: dining table + stools + cast-iron wood stove + sleeping cot
                parts.append(arch_lib.add_box("CabinTableTop", (-0.10, -0.45, 0.94), (1.35, 0.85, 0.06), mat_trim))
                parts.append(arch_lib.add_box("CabinTableLegA", (-0.65, -0.45, 0.59), (0.08, 0.70, 0.68), mat_trim))
                parts.append(arch_lib.add_box("CabinTableLegB", (0.45, -0.45, 0.59), (0.08, 0.70, 0.68), mat_trim))
                parts.append(arch_lib.add_box("CabinStoolA", (-0.10, -1.05, 0.48), (0.42, 0.42, 0.48), mat_trim))
                parts.append(arch_lib.add_box("WoodStoveBody", (1.85, -1.25, 0.66), (0.62, 0.62, 0.78), mat_iron))
                parts.append(arch_lib.add_cyl("StoveFlue", (1.85, -1.25, 1.95), 0.11, 1.90, 8, mat_iron))
                parts.append(arch_lib.add_box("RangerCot", (2.10, 1.15, 0.52), (0.95, 1.95, 0.48), mat_trim))
        else:
            parts.append(arch_lib.add_box("CabinBody_L2", (0.0, 0.0, 1.44), (6.2, 5.2, 2.75), mat_timber))
            parts.append(arch_lib.add_box("CabinRoofL_L2", (-1.62, 0.06, 3.38), (3.85, 6.20, 0.16), mat_roof, (0.0, -27.5, 0.0)))
            parts.append(arch_lib.add_box("CabinRoofR_L2", (1.62, 0.06, 3.38), (3.85, 6.20, 0.16), mat_roof, (0.0, 27.5, 0.0)))
        arch_lib.join_parts(parts, f"NordicCabin_LOD{lod}", uv=True)

    for t, loc, dims, _m in specs:
        arch_lib.add_box(f"Cabin_{t}_COL", loc, dims, None)
    arch_lib.add_box("Cabin_Veranda_COL", (-0.80, 3.12, 0.12), (2.75, 1.25, 0.24), None)
    arch_lib.add_box("Cabin_RoofL_COL", (-1.62, 0.06, 3.38), (3.85, 6.20, 0.16), None, (0.0, -27.5, 0.0))
    arch_lib.add_box("Cabin_RoofR_COL", (1.62, 0.06, 3.38), (3.85, 6.20, 0.16), None, (0.0, 27.5, 0.0))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED NORDIC CABIN: {out_path}")


def build_substation_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_plaster = arch_lib.make_pbr_material("MAT_Substation_WeatheredPlaster", (0.35, 0.35, 0.32), 0.0, 0.86)
    mat_conc = arch_lib.make_pbr_material("MAT_Substation_CastConcrete", (0.28, 0.29, 0.28), 0.0, 0.90)
    mat_steel = arch_lib.make_pbr_material("MAT_Substation_CorrugatedSteel", (0.16, 0.18, 0.19), 0.65, 0.48)
    mat_ceramic = arch_lib.make_pbr_material("MAT_Substation_InsulatorBrown", (0.30, 0.15, 0.08), 0.05, 0.24)
    mat_warn = arch_lib.make_pbr_material("MAT_Substation_HazardYellow", (0.58, 0.44, 0.08), 0.10, 0.52)

    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = [
            arch_lib.add_box(f"Plinth_L{lod}", (0.0, 0.0, 0.12), (4.9, 3.9, 0.24), mat_conc),
            arch_lib.add_box(f"Shell_L{lod}", (0.0, 0.0, 1.58), (4.3, 3.2, 2.72), mat_plaster),
            arch_lib.add_box(f"RoofParapet_L{lod}", (0.0, 0.0, 2.90), (4.42, 3.32, 0.20), mat_steel),
            arch_lib.add_box(f"Roof_L{lod}", (0.0, 0.0, 3.04), (4.95, 3.85, 0.14), mat_steel, (-3.0, 0.0, 0.0)),
        ]
        if lod <= 1:
            parts.append(arch_lib.add_box(f"DoorBay_L{lod}", (0.0, 1.62, 1.24), (1.65, 0.08, 2.05), mat_steel))
            parts.append(arch_lib.add_box(f"SwitchCabinet_L{lod}", (2.42, 0.0, 1.10), (0.56, 2.10, 1.85), mat_steel))
            for k in (-0.65, 0.0, 0.65):
                parts.append(arch_lib.add_cyl(f"Bushing_{k}_L{lod}", (2.42, k, 2.28), 0.08, 0.54, 12, mat_ceramic))
                if lod == 0:
                    parts.append(arch_lib.add_cyl(f"BushingShedA_{k}", (2.42, k, 2.16), 0.12, 0.04, 12, mat_ceramic))
                    parts.append(arch_lib.add_cyl(f"BushingShedB_{k}", (2.42, k, 2.34), 0.12, 0.04, 12, mat_ceramic))
            if lod == 0:
                parts.append(arch_lib.add_box("HazardBand", (0.0, 1.66, 2.28), (1.72, 0.05, 0.12), mat_warn))
                parts.append(arch_lib.add_box("LouverVentF", (-1.35, 1.62, 1.85), (0.85, 0.06, 0.72), mat_steel))
                parts.append(arch_lib.add_box("LouverVentB", (0.85, -1.62, 1.85), (1.10, 0.06, 0.72), mat_steel))
                parts.append(arch_lib.add_cyl("ConduitPipeA", (-1.45, -1.64, 1.50), 0.045, 2.65, 10, mat_steel))
                parts.append(arch_lib.add_cyl("ConduitPipeB", (-1.28, -1.64, 1.50), 0.045, 2.65, 10, mat_steel))
                parts.append(arch_lib.add_box("MeterBoxB", (-1.36, -1.64, 1.35), (0.54, 0.18, 0.68), mat_steel))
                parts.append(arch_lib.add_box("RoofCableTray", (-1.10, -0.40, 3.20), (1.80, 0.44, 0.18), mat_steel))
        arch_lib.join_parts(parts, f"IndustrialSubstation_LOD{lod}", uv=True)

    arch_lib.add_box("Substation_Body_COL", (0.0, 0.0, 1.54), (4.65, 3.65, 3.08), None)
    arch_lib.add_box("Substation_Switch_COL", (2.42, 0.0, 1.15), (0.62, 2.20, 2.10), None)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED INDUSTRIAL SUBSTATION: {out_path}")


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    if args.kind == "cabin":
        build_cabin_kit(out_path)
    else:
        build_substation_kit(out_path)


if __name__ == "__main__":
    main()
