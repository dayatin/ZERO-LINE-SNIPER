"""Zero Line — Photorealistic Hostile Patrol Rifleman (chr_enemy_rifleman_v1) Builder.

Builds art-source/characters/chr_enemy_rifleman_v1.blend (8,500–12,500 tris LOD0):
  - Canonical 27-bone SkeletonProfileHumanoid rig & ARKit facial shape keys
  - Exposed sculpted human face, eyes, iris, brows, nose, jaw & ears framed by a dome
    patrol helmet with raised goggles, wool neck gaiter & weathered Nordic patrol parka
  - Asymmetric chest pouches, patrol rucksack + bedroll strap assembly, kneepads & boots
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as base_rig  # noqa: E402
import build_humanoid_anatomy_kit as anat  # noqa: E402
import build_operator_sniper_character as op_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build photorealistic Patrol Rifleman character.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_rifleman_lod(
    lod: int,
    mats: dict[str, bpy.types.Material],
    skin_mats: dict[str, bpy.types.Material],
) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    b_segs = 2 if lod == 0 else (1 if lod == 1 else 0)

    parts.extend(anat.build_anatomical_torso(lod, mats["parka"], mats["rig"]))
    parts.extend(anat.build_anatomical_limbs(lod, mats["parka"], mats["cargo"], mats["rig"], mats["rig"]))
    parts.extend(anat.build_sculpted_head_and_face(lod, skin_mats, with_hair=True, with_beanie=False))

    parts.append(op_lib.add_curved_helmet_dome(lod, mats["helmet"], high_cut=False))
    parts.append(op_lib.add_beveled_gear(f"HelmetGoggles_L{lod}", (0.0, 0.104, 1.768), (0.138, 0.032, 0.038), (-14.0, 0.0, 0.0), mats["goggle"], "Head", 0.004, 1 if lod <= 1 else 0))

    parts.append(op_lib.add_beveled_gear(f"ParkaSkirt_L{lod}", (0.0, 0.0, 0.94), (0.35, 0.25, 0.16), (0.0, 0.0, 0.0), mats["parka"], "Hips", 0.014, b_segs))
    parts.append(op_lib.add_beveled_gear(f"ChestRig_L{lod}", (0.0, 0.125, 1.32), (0.29, 0.052, 0.25), (-4.0, 0.0, 0.0), mats["rig"], "Chest", 0.010, b_segs))
    if lod <= 1:
        for sx in (-0.11, 0.11):
            parts.append(op_lib.add_beveled_gear(f"RigStrap_{sx}_L{lod}", (sx, 0.0, 1.48), (0.06, 0.21, 0.03), (0.0, 0.0, 0.0), mats["rig"], "UpperChest", 0.005, b_segs))
            parts.append(op_lib.add_beveled_gear(f"KneePad_{sx}_L{lod}", (sx * 0.96, 0.068, 0.50), (0.092, 0.042, 0.118), (0.0, 0.0, 0.0), mats["rig"], "LeftLowerLeg" if sx < 0 else "RightLowerLeg", 0.008, b_segs))
        parts.append(op_lib.add_beveled_gear(f"PatrolRucksack_L{lod}", (0.0, -0.195, 1.31), (0.27, 0.16, 0.34), (4.0, 0.0, 0.0), mats["pack"], "Chest", 0.018, b_segs))
        parts.append(base_rig.make_cyl_limb(f"BedrollTop_L{lod}", (-0.145, -0.195, 1.515), (0.145, -0.195, 1.515), 0.054, 14 if lod == 0 else 8, mats["cargo"], "Chest"))
        parts.append(op_lib.add_beveled_gear(f"RifleMagPouchL_L{lod}", (-0.095, 0.162, 1.27), (0.090, 0.042, 0.135), (0.0, 0.0, 0.0), mats["pack"], "Chest", 0.007, b_segs))
        parts.append(op_lib.add_beveled_gear(f"UtilityPouchR_L{lod}", (0.088, 0.162, 1.26), (0.110, 0.048, 0.115), (0.0, 0.0, 0.0), mats["pack"], "Chest", 0.007, b_segs))
        parts.append(op_lib.add_beveled_gear(f"BeltAmmo_L{lod}", (0.0, 0.0, 1.03), (0.34, 0.24, 0.056), (0.0, 0.0, 0.0), mats["rig"], "Hips", 0.008, b_segs))
        if lod == 0:
            parts.append(anat.loft_rings("StormCollar", [
                (anat.Vector((0.0, 0.0, 1.505)), 0.088, 0.080, 0.0),
                (anat.Vector((0.0, 0.0, 1.555)), 0.084, 0.076, 0.0),
            ], 18, mats["pack"], "Neck", smooth=True))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "parka": base_rig.make_pbr_material("MAT_Enemy_WolfGray", (0.23, 0.24, 0.25), metallic=0.0, roughness=0.80),
        "cargo": base_rig.make_pbr_material("MAT_Enemy_CargoKhaki", (0.29, 0.26, 0.20), metallic=0.0, roughness=0.84),
        "rig": base_rig.make_pbr_material("MAT_Enemy_RigCharcoal", (0.09, 0.095, 0.10), metallic=0.05, roughness=0.72),
        "helmet": base_rig.make_pbr_material("MAT_Enemy_SteelHelmet", (0.17, 0.19, 0.18), metallic=0.35, roughness=0.52),
        "pack": base_rig.make_pbr_material("MAT_Enemy_PackOliveDrab", (0.21, 0.22, 0.16), metallic=0.0, roughness=0.85),
        "goggle": base_rig.make_pbr_material("MAT_Enemy_GoggleTint", (0.14, 0.20, 0.26), metallic=0.25, roughness=0.14),
    }
    skin_mats = anat.make_skin_pbr_materials()

    arm_obj = base_rig.create_humanoid_armature()
    anat.join_and_bind_clean_rom(build_rifleman_lod(0, mats, skin_mats), "EnemyRifleman_LOD0", arm_obj)
    anat.join_and_bind_clean_rom(build_rifleman_lod(1, mats, skin_mats), "EnemyRifleman_LOD1", arm_obj)
    anat.join_and_bind_clean_rom(build_rifleman_lod(2, mats, skin_mats), "EnemyRifleman_LOD2", arm_obj)
    anat.join_and_bind_clean_rom(build_rifleman_lod(3, mats, skin_mats), "EnemyRifleman_LOD3", arm_obj)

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
