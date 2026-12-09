"""Zero Line — Hero S-90 Whisper Integrally Suppressed Rifle Generator (wpn_s90_whisper_v1).

Integrally suppressed .300/7.62 subsonic tactical carbine with thermal mirage shroud,
Nordic composite chassis, folding compact stock, 1-8x24 coated LPVO optic & bipod.
Articulated components (matching WeaponViewmodelRig conventions):
  - S90_Body_LOD0, S90_Optic_LOD0, S90_Bolt_LOD0, S90_Magazine_LOD0, S90_Bipod_LOD0, S90_Body_LOD1
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_mr762_talon_weapon as wpn_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate hero wpn_s90_whisper_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_chassis = wpn_lib.make_pbr_material("MAT_S90_CompositeSlate", (0.11, 0.125, 0.14), metallic=0.18, roughness=0.68)
    mat_shroud = wpn_lib.make_pbr_material("MAT_S90_ThermalWrap", (0.16, 0.15, 0.125), metallic=0.05, roughness=0.84)
    mat_steel = wpn_lib.make_pbr_material("MAT_S90_NitrideSteel", (0.075, 0.085, 0.095), metallic=0.88, roughness=0.34)
    mat_optic = wpn_lib.make_pbr_material("MAT_S90_OpticMatte", (0.065, 0.070, 0.078), metallic=0.78, roughness=0.36)
    mat_lens = wpn_lib.make_pbr_material("MAT_S90_CoatedLens", (0.025, 0.032, 0.038), metallic=0.35, roughness=0.06)
    mat_accent = wpn_lib.make_pbr_material("MAT_S90_BronzeHardware", (0.42, 0.31, 0.15), metallic=0.85, roughness=0.32)

    # 1. Integrally Suppressed Receiver, Thermal-Wrapped Shroud, Grip & Folding Stock (S90_Body_LOD0)
    body_parts: list[bpy.types.Object] = []
    body_parts.append(wpn_lib.add_beveled_box("S90_UpperRec", (0.0, 0.0, 0.017), (0.042, 0.22, 0.046), mat_steel, bevel_m=0.004, bevel_segs=2))
    body_parts.extend(wpn_lib.add_picatinny_rail("S90_TopRail", -0.095, 0.26, 0.043, 18, mat_steel))
    body_parts.append(wpn_lib.add_beveled_box("S90_LowerRec", (0.0, 0.01, -0.022), (0.040, 0.23, 0.034), mat_chassis, bevel_m=0.004, bevel_segs=2))
    body_parts.append(wpn_lib.add_beveled_box("S90_TriggerGuard", (0.0, -0.052, -0.052), (0.014, 0.052, 0.028), mat_chassis, bevel_m=0.003, bevel_segs=2))
    body_parts.append(wpn_lib.add_beveled_box("S90_TriggerShoe", (0.0, -0.052, -0.049), (0.005, 0.008, 0.022), mat_accent, (-14.0, 0.0, 0.0), 0.001, 1))
    body_parts.append(wpn_lib.add_beveled_box("S90_PistolGrip", (0.0, -0.092, -0.066), (0.032, 0.044, 0.098), mat_chassis, (-18.0, 0.0, 0.0), 0.006, 2))

    # Signature Integral Suppressor Barrel + Baffled Shroud + Thermal Mirage Ribbed Wrap
    body_parts.append(wpn_lib.add_beveled_box("S90_ForendRail", (0.0, 0.21, 0.002), (0.046, 0.24, 0.040), mat_chassis, bevel_m=0.006, bevel_segs=2))
    body_parts.append(wpn_lib.add_fluted_cylinder_y("S90_IntegralCan", (0.0, 0.365, 0.020), 0.0255, 0.495, 28, 0.0012, mat_steel, flutes=12))
    body_parts.append(wpn_lib.add_fluted_cylinder_y("S90_ThermalCover", (0.0, 0.39, 0.020), 0.0275, 0.24, 24, 0.0025, mat_shroud, flutes=10))
    body_parts.append(wpn_lib.add_cyl_y("S90_BaffleCap", (0.0, 0.614, 0.020), 0.024, 0.012, 22, mat_accent))

    # Compact Tubular Folding Stock + Adjustable Cheek Pad
    body_parts.append(wpn_lib.add_beveled_box("S90_FoldHinge", (0.0, -0.125, -0.004), (0.038, 0.026, 0.042), mat_accent, bevel_m=0.003, bevel_segs=2))
    body_parts.append(wpn_lib.add_cyl_y("S90_StockTubeTop", (0.0, -0.24, 0.010), 0.012, 0.23, 16, mat_steel))
    body_parts.append(wpn_lib.add_cyl_between("S90_StockBrace", (0.0, -0.135, -0.030), (0.0, -0.345, -0.068), 0.009, 12, mat_steel))
    body_parts.append(wpn_lib.add_beveled_box("S90_CheekPad", (0.0, -0.24, 0.024), (0.034, 0.13, 0.018), mat_shroud, bevel_m=0.005, bevel_segs=2))
    body_parts.append(wpn_lib.add_beveled_box("S90_Buttpad", (0.0, -0.356, -0.022), (0.036, 0.026, 0.118), mat_chassis, bevel_m=0.005, bevel_segs=2))
    wpn_lib.join_parts(body_parts, "S90_Body_LOD0", (0.0, 0.0, 0.0))

    # 2. Compact 1-8x24 LPVO Tactical Optic + Knurled Low-Profile Turrets (S90_Optic_LOD0)
    optic_parts: list[bpy.types.Object] = [
        wpn_lib.add_cyl_y("S90_OpticTube", (0.0, 0.02, 0.084), 0.0165, 0.215, 24, mat_optic),
        wpn_lib.add_cyl_y("S90_ObjBell", (0.0, 0.125, 0.084), 0.021, 0.065, 24, mat_optic),
        wpn_lib.add_cyl_y("S90_OcularBell", (0.0, -0.085, 0.084), 0.0215, 0.065, 24, mat_optic),
        wpn_lib.add_cyl_y("Optic_FrontLens", (0.0, 0.155, 0.084), 0.018, 0.004, 20, mat_lens),
        wpn_lib.add_cyl_y("Optic_RearLens", (0.0, -0.115, 0.084), 0.018, 0.004, 20, mat_lens),
        wpn_lib.add_fluted_cylinder_y("S90_ThrowRing", (0.0, -0.056, 0.084), 0.0225, 0.018, 24, 0.0018, mat_optic, flutes=14),
        wpn_lib.add_cyl_between("S90_ThrowLever", (-0.016, -0.056, 0.098), (-0.032, -0.056, 0.114), 0.0032, 8, mat_accent),
    ]
    optic_parts.extend(wpn_lib.add_knurled_turret("S90_TurretEl", (0.0, 0.02, 0.109), 0.0145, 0.020, 14, mat_optic, mat_accent, (0.0, 0.0, 0.0)))
    optic_parts.extend(wpn_lib.add_knurled_turret("S90_TurretWind", (0.024, 0.02, 0.084), 0.0135, 0.018, 14, mat_optic, mat_accent, (0.0, 90.0, 0.0)))
    for ry, rn in ((0.068, "F"), (-0.032, "R")):
        optic_parts.append(wpn_lib.add_beveled_box(f"S90_RingBase_{rn}", (0.0, ry, 0.062), (0.036, 0.024, 0.034), mat_steel, bevel_m=0.002, bevel_segs=2))
        optic_parts.append(wpn_lib.add_cyl_y(f"S90_RingCap_{rn}", (0.0, ry, 0.084), 0.0215, 0.024, 20, mat_steel))
    wpn_lib.join_parts(optic_parts, "S90_Optic_LOD0", (0.0, 0.0, 0.0))

    # 3. Articulated Charging / Bolt Handle (S90_Bolt_LOD0)
    bolt_parts = [
        wpn_lib.add_cyl_y("S90_Carrier", (0.0, 0.0, 0.020), 0.0105, 0.14, 16, mat_steel),
        wpn_lib.add_cyl_between("S90_HandleStem", (0.010, -0.035, 0.020), (0.044, -0.044, 0.012), 0.0052, 10, mat_steel),
        wpn_lib.add_beveled_box("S90_HandlePaddle", (0.046, -0.046, 0.012), (0.014, 0.020, 0.014), mat_accent, bevel_m=0.003, bevel_segs=2),
    ]
    wpn_lib.join_parts(bolt_parts, "S90_Bolt_LOD0", (0.0, -0.035, 0.020))

    # 4. 10-Round Curved Polymer/Steel Subsonic Magazine (S90_Magazine_LOD0)
    mag_parts = [
        wpn_lib.add_beveled_box("S90_MagUpper", (0.0, 0.035, -0.068), (0.024, 0.072, 0.072), mat_chassis, (-7.0, 0.0, 0.0), 0.003, 2),
        wpn_lib.add_beveled_box("S90_MagLower", (0.0, 0.028, -0.114), (0.026, 0.074, 0.034), mat_shroud, (-14.0, 0.0, 0.0), 0.003, 2),
    ]
    wpn_lib.join_parts(mag_parts, "S90_Magazine_LOD0", (0.0, 0.035, -0.038))

    # 5. Folding Sub-Compact Bipod (S90_Bipod_LOD0)
    bipod_parts = [
        wpn_lib.add_beveled_box("S90_BipodYoke", (0.0, 0.30, -0.018), (0.048, 0.038, 0.020), mat_steel, bevel_m=0.002, bevel_segs=2),
        wpn_lib.add_cyl_between("S90_BipodLegL", (-0.020, 0.30, -0.024), (-0.088, 0.31, -0.175), 0.0075, 10, mat_steel),
        wpn_lib.add_cyl_between("S90_BipodLegR", (0.020, 0.30, -0.024), (0.088, 0.31, -0.175), 0.0075, 10, mat_steel),
        wpn_lib.add_beveled_box("S90_BipodFootL", (-0.090, 0.31, -0.180), (0.026, 0.030, 0.016), mat_chassis, bevel_m=0.003, bevel_segs=2),
        wpn_lib.add_beveled_box("S90_BipodFootR", (0.090, 0.31, -0.180), (0.026, 0.030, 0.016), mat_chassis, bevel_m=0.003, bevel_segs=2),
    ]
    wpn_lib.join_parts(bipod_parts, "S90_Bipod_LOD0", (0.0, 0.30, -0.018))

    # 6. Simplified LOD1 fallback mesh
    lod1_parts = [
        wpn_lib.add_box("S90_LOD1_Rec", (0.0, 0.01, 0.008), (0.042, 0.48, 0.048), mat_chassis),
        wpn_lib.add_cyl_y("S90_LOD1_Can", (0.0, 0.365, 0.020), 0.026, 0.495, 10, mat_steel),
        wpn_lib.add_cyl_y("S90_LOD1_Opt", (0.0, 0.02, 0.084), 0.020, 0.24, 10, mat_optic),
    ]
    wpn_lib.join_parts(lod1_parts, "S90_Body_LOD1", (0.0, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED HERO S-90 WHISPER: {out_path}")


if __name__ == "__main__":
    main()
