"""Zero Line — Regional Roads, Bridge, Utility Pole, Sign & Drainage Kit Builder.

Creates 4 editable Blender 4.5.10 LTS sources:
  1. art-source/environments/env_concrete_bridge_v1.blend (10m concrete span, abutments, Jersey rails)
  2. art-source/props/prop_utility_pole_v1.blend           (8.2m creosote pole, cross-arm, 3 ceramic insulators)
  3. art-source/props/prop_road_sign_v1.blend              (galvanized post, amber warning diamond & route plate)
  4. art-source/props/prop_culvert_drain_v1.blend          (concrete wing headwall & corrugated steel culvert pipe)
Each exports LOD0/LOD1(/LOD2) + Smart UVs + non-blocking _COL collision proxies.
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
    parser = argparse.ArgumentParser(description="Build regional road infrastructure Blender assets.")
    parser.add_argument("--kind", required=True, choices=["bridge", "pole", "sign", "culvert"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_bridge_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_conc = arch_lib.make_pbr_material("MAT_Bridge_CastConcrete", (0.31, 0.32, 0.30), 0.0, 0.90)
    mat_asphalt = arch_lib.make_pbr_material("MAT_Bridge_WeatheredAsphalt", (0.12, 0.125, 0.13), 0.0, 0.88)
    mat_steel = arch_lib.make_pbr_material("MAT_Bridge_GalvanizedSteel", (0.22, 0.24, 0.26), 0.65, 0.48)

    for lod in (0, 1, 2):
        parts = [
            arch_lib.add_box(f"DeckSlab_L{lod}", (0.0, 0.0, -0.14), (4.80, 10.0, 0.28), mat_conc),
            arch_lib.add_box(f"RoadDeck_L{lod}", (0.0, 0.0, 0.015), (4.10, 10.02, 0.03), mat_asphalt),
            arch_lib.add_box(f"AbutmentS_L{lod}", (0.0, 4.85, -0.78), (5.20, 0.95, 1.56), mat_conc),
            arch_lib.add_box(f"AbutmentN_L{lod}", (0.0, -4.85, -0.78), (5.20, 0.95, 1.56), mat_conc),
            arch_lib.add_box(f"CurbL_L{lod}", (-2.24, 0.0, 0.36), (0.32, 10.0, 0.72), mat_conc),
            arch_lib.add_box(f"CurbR_L{lod}", (2.24, 0.0, 0.36), (0.32, 10.0, 0.72), mat_conc),
        ]
        if lod <= 1:
            # Structural longitudinal I-beam stringers underneath span + steel safety top rails
            for gx in (-1.65, 0.0, 1.65):
                parts.append(arch_lib.add_box(f"Girder_{gx}_L{lod}", (gx, 0.0, -0.52), (0.34, 9.6, 0.48), mat_conc))
            for sx in (-2.24, 2.24):
                parts.append(arch_lib.add_box(f"TopRail_{sx}_L{lod}", (sx, 0.0, 0.96), (0.08, 10.0, 0.07), mat_steel))
                if lod == 0:
                    for py in (-4.4, -2.2, 0.0, 2.2, 4.4):
                        parts.append(arch_lib.add_box(f"RailPost_{sx}_{py}", (sx, py, 0.80), (0.08, 0.08, 0.32), mat_steel))
                    parts.append(arch_lib.add_box(f"WingWallL_{sx}", (sx * 1.16, 5.25, -0.45), (0.28, 1.25, 1.25), mat_conc, (0.0, 0.0, 14.0 if sx < 0 else -14.0)))
                    parts.append(arch_lib.add_box(f"WingWallN_{sx}", (sx * 1.16, -5.25, -0.45), (0.28, 1.25, 1.25), mat_conc, (0.0, 0.0, -14.0 if sx < 0 else 14.0)))
        arch_lib.join_parts(parts, f"ConcreteBridge_LOD{lod}", uv=True)

    arch_lib.add_box("Bridge_Deck_COL", (0.0, 0.0, -0.14), (4.80, 10.0, 0.32), None)
    arch_lib.add_box("Bridge_RailL_COL", (-2.24, 0.0, 0.50), (0.34, 10.0, 1.00), None)
    arch_lib.add_box("Bridge_RailR_COL", (2.24, 0.0, 0.50), (0.34, 10.0, 1.00), None)
    arch_lib.add_box("Bridge_AbutS_COL", (0.0, 4.85, -0.82), (5.20, 0.95, 1.56), None)
    arch_lib.add_box("Bridge_AbutN_COL", (0.0, -4.85, -0.82), (5.20, 0.95, 1.56), None)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED BRIDGE: {out_path}")


def build_pole_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_wood = arch_lib.make_pbr_material("MAT_Pole_CreosoteTimber", (0.20, 0.14, 0.09), 0.0, 0.86)
    mat_steel = arch_lib.make_pbr_material("MAT_Pole_GalvanizedSteel", (0.24, 0.26, 0.27), 0.72, 0.46)
    mat_ceramic = arch_lib.make_pbr_material("MAT_Pole_CeramicInsulator", (0.28, 0.14, 0.08), 0.05, 0.24)

    for lod in (0, 1, 2):
        segs = 10 if lod == 0 else (7 if lod == 1 else 5)
        parts = [
            arch_lib.add_cyl(f"TimberShaft_L{lod}", (0.0, 0.0, 3.70), 0.135, 8.20, segs, mat_wood),
            arch_lib.add_box(f"CrossArm_L{lod}", (0.0, 0.0, 7.26), (2.10, 0.12, 0.12), mat_wood),
        ]
        if lod <= 1:
            parts.append(arch_lib.add_box(f"BraceL_L{lod}", (-0.42, 0.08, 6.96), (0.85, 0.03, 0.04), mat_steel, (0.0, -34.0, 0.0)))
            parts.append(arch_lib.add_box(f"BraceR_L{lod}", (0.42, 0.08, 6.96), (0.85, 0.03, 0.04), mat_steel, (0.0, 34.0, 0.0)))
            for ix in (-0.86, 0.36, 0.86):
                parts.append(arch_lib.add_cyl(f"PinInsulator_{ix}_L{lod}", (ix, 0.0, 7.42), 0.055, 0.22, 8, mat_ceramic))
                if lod == 0:
                    parts.append(arch_lib.add_cyl(f"InsulatorShed_{ix}", (ix, 0.0, 7.46), 0.082, 0.03, 10, mat_ceramic))
            if lod == 0:
                # Galvanized pole-step bolts & metal base rain collar
                parts.append(arch_lib.add_cyl("MetalBaseBand", (0.0, 0.0, 0.22), 0.15, 0.18, 10, mat_steel))
                parts.append(arch_lib.add_cyl("PoleCapCone", (0.0, 0.0, 7.82), 0.12, 0.08, 10, mat_steel))
        arch_lib.join_parts(parts, f"UtilityPole_LOD{lod}", uv=True)

    arch_lib.add_cyl("UtilityPole_COL", (0.0, 0.0, 3.70), 0.16, 8.20, 6, mat_wood)
    bpy.context.active_object.data.materials.clear()

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED UTILITY POLE: {out_path}")


def build_sign_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_steel = arch_lib.make_pbr_material("MAT_Sign_GalvanizedSteel", (0.25, 0.27, 0.28), 0.72, 0.45)
    mat_conc = arch_lib.make_pbr_material("MAT_Sign_ConcreteFooting", (0.30, 0.31, 0.29), 0.0, 0.90)
    mat_amber = arch_lib.make_pbr_material("MAT_Sign_WarningAmber", (0.68, 0.48, 0.06), 0.10, 0.42)
    mat_navy = arch_lib.make_pbr_material("MAT_Sign_RouteBlue", (0.08, 0.18, 0.32), 0.08, 0.46)

    for lod in (0, 1, 2):
        parts = [
            arch_lib.add_cyl(f"Footing_L{lod}", (0.0, 0.0, 0.04), 0.14, 0.32, 8, mat_conc),
            arch_lib.add_box(f"Post_L{lod}", (0.0, 0.0, 1.25), (0.065, 0.065, 2.50), mat_steel),
            arch_lib.add_box(f"DiamondPlate_L{lod}", (0.0, -0.055, 2.02), (0.56, 0.025, 0.56), mat_amber, (0.0, 45.0, 0.0)),
        ]
        if lod <= 1:
            parts.append(arch_lib.add_box(f"RouteBanner_L{lod}", (0.0, -0.055, 1.38), (0.64, 0.025, 0.26), mat_navy))
            if lod == 0:
                parts.append(arch_lib.add_box("ChevronBorder", (0.0, -0.069, 2.02), (0.44, 0.012, 0.44), mat_steel, (0.0, 45.0, 0.0)))
        arch_lib.join_parts(parts, f"RoadSign_LOD{lod}", uv=True)

    arch_lib.add_box("RoadSign_COL", (0.0, 0.0, 1.25), (0.14, 0.14, 2.50), None)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED ROAD SIGN: {out_path}")


def build_culvert_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_conc = arch_lib.make_pbr_material("MAT_Culvert_CastConcrete", (0.29, 0.30, 0.29), 0.0, 0.90)
    mat_pipe = arch_lib.make_pbr_material("MAT_Culvert_CorrugatedSteel", (0.19, 0.21, 0.22), 0.65, 0.52)

    for lod in (0, 1):
        segs = 14 if lod == 0 else 8
        parts = [
            arch_lib.add_box(f"Headwall_L{lod}", (0.0, 0.0, 0.52), (2.20, 0.34, 1.24), mat_conc),
            arch_lib.add_box(f"RiprapApron_L{lod}", (0.0, 0.68, 0.04), (2.20, 1.10, 0.12), mat_conc),
            arch_lib.add_box(f"WingL_L{lod}", (-1.08, 0.36, 0.46), (0.26, 0.95, 1.04), mat_conc, (0.0, 0.0, -18.0)),
            arch_lib.add_box(f"WingR_L{lod}", (1.08, 0.36, 0.46), (0.26, 0.95, 1.04), mat_conc, (0.0, 0.0, 18.0)),
            arch_lib.add_cyl(f"SteelPipe_L{lod}", (0.0, -1.65, 0.48), 0.38, 3.70, segs, mat_pipe, (90.0, 0.0, 0.0)),
        ]
        if lod == 0:
            for y_rib in (-0.30, -0.75, -1.20, -1.65, -2.10):
                parts.append(arch_lib.add_cyl(f"PipeRib_{y_rib}", (0.0, y_rib, 0.48), 0.405, 0.08, segs, mat_pipe, (90.0, 0.0, 0.0)))
        arch_lib.join_parts(parts, f"CulvertDrain_LOD{lod}", uv=True)

    arch_lib.add_box("CulvertDrain_COL", (0.0, -0.60, 0.50), (2.20, 2.20, 1.15), None)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED CULVERT: {out_path}")


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    if args.kind == "bridge":
        build_bridge_kit(out_path)
    elif args.kind == "pole":
        build_pole_kit(out_path)
    elif args.kind == "sign":
        build_sign_kit(out_path)
    else:
        build_culvert_kit(out_path)


if __name__ == "__main__":
    main()
