"""Zero Line — Civilian Technician / Ranger Specialist Variant (chr_civilian_worker_v1) Builder.

Builds art-source/characters/chr_civilian_worker_v1.blend (8,000–11,500 tris LOD0):
  - Canonical 27-bone SkeletonProfileHumanoid rig & ARKit facial shape keys
  - Exposed sculpted human face, eyes, iris, brows, hair wisps, bare articulated hands
  - Insulated Nordic winter work parka (safety-ochre coat), knit beanie, slung field satchel & boots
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
    parser = argparse.ArgumentParser(description="Build Civilian Field Worker character variant.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def build_civilian_lod(
    lod: int,
    mats: dict[str, bpy.types.Material],
    skin_mats: dict[str, bpy.types.Material],
) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    b_segs = 2 if lod == 0 else (1 if lod == 1 else 0)

    # Bare anatomical hands + work boots + winter jacket & denim/canvas trousers
    parts.extend(anat.build_anatomical_torso(lod, mats["parka"], skin_mats["skin"]))
    parts.extend(anat.build_anatomical_limbs(lod, mats["parka"], mats["trousers"], skin_mats["skin"], mats["boots"]))
    parts.extend(anat.build_sculpted_head_and_face(lod, skin_mats, with_hair=False, with_beanie=True, hat_mat=mats["beanie"]))

    # Winter parka hem, smooth collar ring, zippered chest placard & work belt + hip field satchel
    parts.append(op_lib.add_beveled_gear(f"JacketHem_L{lod}", (0.0, 0.002, 0.94), (0.34, 0.23, 0.16), (0.0, 0.0, 0.0), mats["parka"], "Hips", 0.012, 1 if lod <= 1 else 0))
    parts.append(anat.loft_rings(f"StormCollar_L{lod}", [
        (anat.Vector((0.0, 0.0, 1.505)), 0.086, 0.078, 0.0),
        (anat.Vector((0.0, 0.0, 1.552)), 0.082, 0.074, 0.0),
    ], 18 if lod == 0 else 10, mats["parka"], "Neck", smooth=True))
    if lod <= 1:
        parts.append(anat.loft_rings(f"BeanieCuff_L{lod}", [
            (anat.Vector((0.0, 0.002, 1.728)), 0.088, 0.106, -4.0),
            (anat.Vector((0.0, 0.002, 1.760)), 0.086, 0.104, -4.0),
        ], 20 if lod == 0 else 12, mats["beanie"], "Head", smooth=True))
        parts.append(op_lib.add_beveled_gear(f"ZipperPlacket_L{lod}", (0.0, 0.128, 1.24), (0.036, 0.020, 0.46), (-3.0, 0.0, 0.0), mats["boots"], "Chest", 0.005, b_segs))
        parts.append(op_lib.add_beveled_gear(f"ChestSafetyBadge_L{lod}", (-0.08, 0.132, 1.36), (0.075, 0.018, 0.036), (-4.0, 0.0, 0.0), mats["hivis"], "Chest", 0.004, b_segs))
        parts.append(op_lib.add_beveled_gear(f"WorkBelt_L{lod}", (0.0, 0.002, 1.03), (0.33, 0.225, 0.052), (0.0, 0.0, 0.0), mats["boots"], "Hips", 0.008, b_segs))
        parts.append(op_lib.add_beveled_gear(f"ToolPouchL_L{lod}", (-0.18, 0.015, 0.99), (0.056, 0.105, 0.135), (0.0, 0.0, 4.0), mats["satchel"], "Hips", 0.008, b_segs))
        parts.append(op_lib.add_beveled_gear(f"FieldSatchel_L{lod}", (0.192, -0.025, 1.04), (0.082, 0.185, 0.225), (6.0, 0.0, -3.0), mats["satchel"], "Hips", 0.012, b_segs))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "parka": base_rig.make_pbr_material("MAT_Civilian_NordicParka", (0.28, 0.16, 0.09), metallic=0.0, roughness=0.82),
        "trousers": base_rig.make_pbr_material("MAT_Civilian_WorkDenim", (0.14, 0.16, 0.20), metallic=0.0, roughness=0.86),
        "beanie": base_rig.make_pbr_material("MAT_Civilian_FleeceBeanie", (0.12, 0.19, 0.18), metallic=0.0, roughness=0.90),
        "hivis": base_rig.make_pbr_material("MAT_Civilian_HighVisTrim", (0.64, 0.44, 0.10), metallic=0.05, roughness=0.45),
        "satchel": base_rig.make_pbr_material("MAT_Civilian_CanvasSatchel", (0.27, 0.24, 0.18), metallic=0.0, roughness=0.88),
        "boots": base_rig.make_pbr_material("MAT_Civilian_LeatherBoots", (0.14, 0.09, 0.06), metallic=0.05, roughness=0.68),
    }
    skin_mats = anat.make_skin_pbr_materials()

    arm_obj = base_rig.create_humanoid_armature()
    anat.join_and_bind_clean_rom(build_civilian_lod(0, mats, skin_mats), "CivilianWorker_LOD0", arm_obj)
    anat.join_and_bind_clean_rom(build_civilian_lod(1, mats, skin_mats), "CivilianWorker_LOD1", arm_obj)
    anat.join_and_bind_clean_rom(build_civilian_lod(2, mats, skin_mats), "CivilianWorker_LOD2", arm_obj)
    anat.join_and_bind_clean_rom(build_civilian_lod(3, mats, skin_mats), "CivilianWorker_LOD3", arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
    col = bpy.context.active_object
    col.name = "CivilianWorker_COL"
    col.scale = (0.46, 0.30, 1.80)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED CIVILIAN WORKER CHARACTER: {out_path}")


if __name__ == "__main__":
    main()
