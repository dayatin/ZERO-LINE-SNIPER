"""Zero Line — Allied Tactical Sniper Operator (chr_operator_sniper_v1) Blender Builder.

Builds editable art-source/characters/chr_operator_sniper_v1.blend sharing the
canonical 27-bone SkeletonProfileHumanoid armature from build_humanoid_rig_spec.py,
adding tactical plate carrier pouches, thigh holster, comms headset, NVG-mounted
helmet, ghillie shoulder mantle, LOD0/LOD1/LOD2 meshes, and COL capsule proxy.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as base_rig  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build Zero Line Tactical Sniper Operator character.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def add_angled_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], rot_deg: tuple[float, float, float], mat: bpy.types.Material, bone_name: str) -> bpy.types.Object:
    import math
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    base_rig.assign_full_weight(obj, bone_name)
    return obj


def build_operator_lod(
    lod: int,
    mat_fatigue: bpy.types.Material,
    mat_rig: bpy.types.Material,
    mat_leather: bpy.types.Material,
    mat_helmet: bpy.types.Material,
    mat_ghillie: bpy.types.Material,
    mat_amber: bpy.types.Material,
) -> list[bpy.types.Object]:
    seg = 16 if lod == 0 else (10 if lod == 1 else 6)
    parts: list[bpy.types.Object] = []

    # Base anatomical core silhouette (fatigue jacket, combat trousers, boots, gloves)
    parts.append(base_rig.make_box_part(f"Pelvis_L{lod}", (0.0, 0.0, 0.96), (0.31, 0.21, 0.18), mat_fatigue, "Hips"))
    parts.append(base_rig.make_box_part(f"Waist_L{lod}", (0.0, 0.0, 1.13), (0.28, 0.19, 0.18), mat_fatigue, "Spine"))
    parts.append(base_rig.make_box_part(f"ChestVest_L{lod}", (0.0, 0.0, 1.32), (0.34, 0.24, 0.25), mat_rig, "Chest"))
    parts.append(base_rig.make_box_part(f"UpperTorso_L{lod}", (0.0, 0.0, 1.44), (0.39, 0.21, 0.14), mat_fatigue, "UpperChest"))

    # Neck + Head + High-Cut Ballistic Helmet + Comms Headset + Amber Eyepro
    parts.append(base_rig.make_cyl_limb(f"Neck_L{lod}", (0.0, 0.0, 1.50), (0.0, 0.0, 1.60), 0.056, seg, mat_fatigue, "Neck"))
    parts.append(base_rig.make_cyl_limb(f"Head_L{lod}", (0.0, 0.0, 1.60), (0.0, 0.0, 1.77), 0.088, seg, mat_leather, "Head"))
    parts.append(base_rig.make_box_part(f"HelmetShell_L{lod}", (0.0, -0.008, 1.735), (0.198, 0.225, 0.118), mat_helmet, "Head"))
    parts.append(base_rig.make_box_part(f"Eyepro_L{lod}", (0.0, 0.085, 1.68), (0.14, 0.04, 0.04), mat_amber, "Head"))

    # Hero-only Tactical Details (pouches, ghillie drape, NVG mount, radio, holster)
    if lod <= 1:
        # 3 front rifle mag pouches on plate carrier
        for idx, px in enumerate((-0.09, 0.0, 0.09)):
            parts.append(base_rig.make_box_part(f"MagPouch{idx}_L{lod}", (px, 0.138, 1.27), (0.072, 0.042, 0.125), mat_rig, "Chest"))
        # Shoulder ghillie leaf/scrim mantle draping over UpperChest & shoulders
        parts.append(add_angled_box(f"GhillieMantleC_L{lod}", (0.0, -0.04, 1.48), (0.43, 0.24, 0.075), (8.0, 0.0, 0.0), mat_ghillie, "UpperChest"))
        parts.append(add_angled_box(f"GhillieHoodRear_L{lod}", (0.0, -0.092, 1.62), (0.19, 0.065, 0.15), (-22.0, 0.0, 0.0), mat_ghillie, "Neck"))
        # NVG Shroud on helmet front & tactical headset earcups
        parts.append(base_rig.make_box_part(f"HelmetNVG_L{lod}", (0.0, 0.115, 1.77), (0.048, 0.036, 0.052), mat_leather, "Head"))
        parts.append(base_rig.make_box_part(f"HeadsetEarL_L{lod}", (-0.102, 0.0, 1.67), (0.035, 0.065, 0.075), mat_leather, "Head"))
        parts.append(base_rig.make_box_part(f"HeadsetEarR_L{lod}", (0.102, 0.0, 1.67), (0.035, 0.065, 0.075), mat_leather, "Head"))
        # Battle belt + drop-leg holster + shoulder radio
        parts.append(base_rig.make_box_part(f"BattleBelt_L{lod}", (0.0, 0.0, 1.03), (0.33, 0.23, 0.06), mat_leather, "Hips"))
        parts.append(base_rig.make_box_part(f"ThighHolster_L{lod}", (0.195, 0.02, 0.78), (0.055, 0.09, 0.16), mat_leather, "RightUpperLeg"))
        parts.append(base_rig.make_box_part(f"RadioPack_L{lod}", (-0.12, -0.145, 1.34), (0.065, 0.05, 0.14), mat_leather, "Chest"))

    # Arms & Hands
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(base_rig.make_cyl_limb(f"{side}Shoulder_L{lod}", (sgn * 0.16, 0.0, 1.44), (sgn * 0.23, 0.0, 1.44), 0.070, seg, mat_ghillie if lod <= 1 else mat_fatigue, f"{side}Shoulder"))
        parts.append(base_rig.make_cyl_limb(f"{side}UpperArm_L{lod}", (sgn * 0.20, 0.0, 1.44), (sgn * 0.46, 0.0, 1.44), 0.055, seg, mat_fatigue, f"{side}UpperArm"))
        parts.append(base_rig.make_cyl_limb(f"{side}LowerArm_L{lod}", (sgn * 0.46, 0.0, 1.44), (sgn * 0.71, 0.0, 1.44), 0.047, seg, mat_fatigue, f"{side}LowerArm"))
        parts.append(base_rig.make_box_part(f"{side}Glove_L{lod}", (sgn * 0.77, 0.0, 1.44), (0.11, 0.075, 0.045), mat_leather, f"{side}Hand"))

    # Legs & Boots
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(base_rig.make_cyl_limb(f"{side}Thigh_L{lod}", (sgn * 0.105, 0.0, 0.90), (sgn * 0.105, 0.0, 0.50), 0.082, seg, mat_fatigue, f"{side}UpperLeg"))
        if lod <= 1:
            parts.append(base_rig.make_box_part(f"{side}Kneepad_L{lod}", (sgn * 0.105, 0.075, 0.49), (0.095, 0.045, 0.115), mat_leather, f"{side}LowerLeg"))
        parts.append(base_rig.make_cyl_limb(f"{side}Shin_L{lod}", (sgn * 0.105, 0.0, 0.49), (sgn * 0.105, 0.0, 0.08), 0.064, seg, mat_fatigue, f"{side}LowerLeg"))
        parts.append(base_rig.make_box_part(f"{side}Boot_L{lod}", (sgn * 0.105, 0.05, 0.042), (0.108, 0.235, 0.084), mat_leather, f"{side}Foot"))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_fatigue = base_rig.make_pbr_material("MAT_Operator_BorealFatigue", (0.13, 0.18, 0.14), metallic=0.0, roughness=0.82)
    mat_rig = base_rig.make_pbr_material("MAT_Operator_RigRanger", (0.19, 0.21, 0.16), metallic=0.05, roughness=0.78)
    mat_leather = base_rig.make_pbr_material("MAT_Operator_LeatherDark", (0.07, 0.075, 0.08), metallic=0.05, roughness=0.68)
    mat_helmet = base_rig.make_pbr_material("MAT_Operator_HelmetOD", (0.16, 0.19, 0.15), metallic=0.12, roughness=0.58)
    mat_ghillie = base_rig.make_pbr_material("MAT_Operator_GhillieMoss", (0.15, 0.22, 0.13), metallic=0.0, roughness=0.92)
    mat_amber = base_rig.make_pbr_material("MAT_Operator_OpticAmber", (0.72, 0.46, 0.12), metallic=0.20, roughness=0.14)

    arm_obj = base_rig.create_humanoid_armature()
    base_rig.join_and_bind(build_operator_lod(0, mat_fatigue, mat_rig, mat_leather, mat_helmet, mat_ghillie, mat_amber), "OperatorSniper_LOD0", arm_obj)
    base_rig.join_and_bind(build_operator_lod(1, mat_fatigue, mat_rig, mat_leather, mat_helmet, mat_ghillie, mat_amber), "OperatorSniper_LOD1", arm_obj)
    base_rig.join_and_bind(build_operator_lod(2, mat_fatigue, mat_rig, mat_leather, mat_helmet, mat_ghillie, mat_amber), "OperatorSniper_LOD2", arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
    col = bpy.context.active_object
    col.name = "OperatorSniper_COL"
    col.scale = (0.48, 0.30, 1.80)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED OPERATOR SNIPER CHARACTER: {out_path}")


if __name__ == "__main__":
    main()
