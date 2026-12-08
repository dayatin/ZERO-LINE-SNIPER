"""Zero Line — Hostile Patrol Rifleman (chr_enemy_rifleman_v1) Blender Builder.

Builds editable art-source/characters/chr_enemy_rifleman_v1.blend sharing the
canonical 27-bone SkeletonProfileHumanoid armature from build_humanoid_rig_spec.py,
featuring a distinct long-range silhouette: wolf-gray patrol parka, khaki trousers,
charcoal chest rig, field rucksack, steel patrol helmet, and tactical goggles.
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
    parser = argparse.ArgumentParser(description="Build Zero Line Patrol Rifleman character.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_rifleman_lod(
    lod: int,
    mat_parka: bpy.types.Material,
    mat_cargo: bpy.types.Material,
    mat_rig: bpy.types.Material,
    mat_helmet: bpy.types.Material,
    mat_pack: bpy.types.Material,
    mat_goggle: bpy.types.Material,
) -> list[bpy.types.Object]:
    seg = 16 if lod == 0 else (10 if lod == 1 else 6)
    parts: list[bpy.types.Object] = []

    # Torso & Pelvis
    parts.append(base_rig.make_box_part(f"Pelvis_L{lod}", (0.0, 0.0, 0.96), (0.31, 0.21, 0.18), mat_cargo, "Hips"))
    parts.append(base_rig.make_box_part(f"ParkaWaist_L{lod}", (0.0, 0.0, 1.13), (0.30, 0.21, 0.19), mat_parka, "Spine"))
    parts.append(base_rig.make_box_part(f"ChestRig_L{lod}", (0.0, 0.0, 1.32), (0.34, 0.23, 0.24), mat_rig, "Chest"))
    parts.append(base_rig.make_box_part(f"Shoulders_L{lod}", (0.0, 0.0, 1.44), (0.40, 0.21, 0.14), mat_parka, "UpperChest"))

    # Neck + Gaiter + Ribbed Patrol Helmet + Goggles
    parts.append(base_rig.make_cyl_limb(f"NeckGaiter_L{lod}", (0.0, 0.0, 1.50), (0.0, 0.0, 1.61), 0.060, seg, mat_rig, "Neck"))
    parts.append(base_rig.make_cyl_limb(f"Head_L{lod}", (0.0, 0.0, 1.60), (0.0, 0.0, 1.77), 0.088, seg, mat_rig, "Head"))
    parts.append(base_rig.make_box_part(f"PatrolHelmet_L{lod}", (0.0, -0.005, 1.735), (0.205, 0.235, 0.120), mat_helmet, "Head"))
    parts.append(base_rig.make_box_part(f"Goggles_L{lod}", (0.0, 0.088, 1.68), (0.145, 0.038, 0.044), mat_goggle, "Head"))

    # Distinctive Enemy Patrol Silhouette Extras: Rucksack + Asymmetric Rig Pouches + Shoulder Pad
    if lod <= 1:
        parts.append(base_rig.make_box_part(f"PatrolRucksack_L{lod}", (0.0, -0.19, 1.31), (0.26, 0.16, 0.34), mat_pack, "Chest"))
        parts.append(base_rig.make_box_part(f"BedrollTop_L{lod}", (0.0, -0.19, 1.50), (0.27, 0.11, 0.09), mat_cargo, "Chest"))
        parts.append(base_rig.make_box_part(f"RifleMagPouchL_L{lod}", (-0.095, 0.132, 1.28), (0.09, 0.04, 0.13), mat_pack, "Chest"))
        parts.append(base_rig.make_box_part(f"UtilityPouchR_L{lod}", (0.085, 0.132, 1.26), (0.11, 0.05, 0.11), mat_pack, "Chest"))
        parts.append(base_rig.make_box_part(f"BeltAmmo_L{lod}", (0.0, 0.0, 1.03), (0.33, 0.23, 0.055), mat_rig, "Hips"))

    # Arms & Gloves
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(base_rig.make_cyl_limb(f"{side}Shoulder_L{lod}", (sgn * 0.16, 0.0, 1.44), (sgn * 0.23, 0.0, 1.44), 0.068, seg, mat_parka, f"{side}Shoulder"))
        parts.append(base_rig.make_cyl_limb(f"{side}UpperArm_L{lod}", (sgn * 0.20, 0.0, 1.44), (sgn * 0.46, 0.0, 1.44), 0.055, seg, mat_parka, f"{side}UpperArm"))
        parts.append(base_rig.make_cyl_limb(f"{side}LowerArm_L{lod}", (sgn * 0.46, 0.0, 1.44), (sgn * 0.71, 0.0, 1.44), 0.047, seg, mat_parka, f"{side}LowerArm"))
        parts.append(base_rig.make_box_part(f"{side}Glove_L{lod}", (sgn * 0.77, 0.0, 1.44), (0.11, 0.075, 0.045), mat_rig, f"{side}Hand"))

    # Khaki Cargo Legs & Patrol Boots
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(base_rig.make_cyl_limb(f"{side}Thigh_L{lod}", (sgn * 0.105, 0.0, 0.90), (sgn * 0.105, 0.0, 0.50), 0.083, seg, mat_cargo, f"{side}UpperLeg"))
        parts.append(base_rig.make_cyl_limb(f"{side}Shin_L{lod}", (sgn * 0.105, 0.0, 0.49), (sgn * 0.105, 0.0, 0.08), 0.065, seg, mat_cargo, f"{side}LowerLeg"))
        parts.append(base_rig.make_box_part(f"{side}Boot_L{lod}", (sgn * 0.105, 0.05, 0.042), (0.108, 0.235, 0.084), mat_rig, f"{side}Foot"))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_parka = base_rig.make_pbr_material("MAT_Enemy_WolfGray", (0.23, 0.24, 0.25), metallic=0.0, roughness=0.80)
    mat_cargo = base_rig.make_pbr_material("MAT_Enemy_CargoKhaki", (0.29, 0.26, 0.20), metallic=0.0, roughness=0.84)
    mat_rig = base_rig.make_pbr_material("MAT_Enemy_RigCharcoal", (0.09, 0.095, 0.10), metallic=0.05, roughness=0.72)
    mat_helmet = base_rig.make_pbr_material("MAT_Enemy_SteelHelmet", (0.17, 0.19, 0.18), metallic=0.35, roughness=0.52)
    mat_pack = base_rig.make_pbr_material("MAT_Enemy_PackOliveDrab", (0.21, 0.22, 0.16), metallic=0.0, roughness=0.85)
    mat_goggle = base_rig.make_pbr_material("MAT_Enemy_GoggleTint", (0.12, 0.18, 0.24), metallic=0.25, roughness=0.14)

    arm_obj = base_rig.create_humanoid_armature()
    base_rig.join_and_bind(build_rifleman_lod(0, mat_parka, mat_cargo, mat_rig, mat_helmet, mat_pack, mat_goggle), "EnemyRifleman_LOD0", arm_obj)
    base_rig.join_and_bind(build_rifleman_lod(1, mat_parka, mat_cargo, mat_rig, mat_helmet, mat_pack, mat_goggle), "EnemyRifleman_LOD1", arm_obj)
    base_rig.join_and_bind(build_rifleman_lod(2, mat_parka, mat_cargo, mat_rig, mat_helmet, mat_pack, mat_goggle), "EnemyRifleman_LOD2", arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
    col = bpy.context.active_object
    col.name = "EnemyRifleman_COL"
    col.scale = (0.48, 0.34, 1.80)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED ENEMY RIFLEMAN CHARACTER: {out_path}")


if __name__ == "__main__":
    main()
