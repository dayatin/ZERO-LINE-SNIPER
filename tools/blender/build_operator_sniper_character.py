"""Zero Line — Photorealistic Tactical Sniper Operator (chr_operator_sniper_v1) Builder.

Builds art-source/characters/chr_operator_sniper_v1.blend (8,500–12,500 tris LOD0):
  - Canonical 27-bone SkeletonProfileHumanoid rig & ARKit facial shape keys
  - Sculpted anatomical head, orbits, nose, lips, ears, 3D sclera/iris/pupil eyes & brows
  - Layered combat fatigue jacket/trousers, articulated gloved hands, treaded boots
  - High-cut ballistic dome helmet, NVG shroud, comms earcups + boom mic, tinted eyepro,
    beveled plate carrier + mag pouches, ghillie scrim leaves, thigh holster & radio pack.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as base_rig  # noqa: E402
import build_humanoid_anatomy_kit as anat  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build photorealistic Tactical Sniper Operator character.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def add_beveled_gear(
    name: str,
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    rot_deg: tuple[float, float, float],
    mat: bpy.types.Material,
    bone_name: str,
    bevel_off: float = 0.008,
    bevel_segs: int = 2,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel_segs > 0:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_off, segments=bevel_segs, affect="EDGES", clamp_overlap=True)
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(obj.data)
        bm.free()
    obj.data.materials.append(mat)
    base_rig.assign_full_weight(obj, bone_name)
    return obj


def add_curved_helmet_dome(lod: int, mat_helmet: bpy.types.Material, high_cut: bool = True) -> bpy.types.Object:
    u_seg = 28 if lod == 0 else (16 if lod == 1 else 10)
    v_seg = 16 if lod == 0 else (10 if lod == 1 else 6)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_seg, v_segments=v_seg, radius=1.0)
    to_del = []
    for v in bm.verts:
        cutoff = 0.02 if high_cut else -0.18
        if v.co.z < cutoff and (v.co.y > -0.15 or abs(v.co.x) > 0.65):
            to_del.append(v)
        elif v.co.z < -0.35:
            to_del.append(v)
        else:
            v.co = Vector((v.co.x * 0.098, -0.006 + v.co.y * 0.118, 1.722 + v.co.z * 0.114))
    bmesh.ops.delete(bm, geom=to_del, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    mesh = bpy.data.meshes.new(f"HelmetDome_L{lod}")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"HelmetDome_L{lod}", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat_helmet)
    base_rig.assign_full_weight(obj, "Head")
    return obj


def build_operator_lod(
    lod: int,
    mats: dict[str, bpy.types.Material],
    skin_mats: dict[str, bpy.types.Material],
) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    b_segs = 2 if lod == 0 else (1 if lod == 1 else 0)

    parts.extend(anat.build_anatomical_torso(lod, mats["fatigue"]))
    parts.extend(anat.build_anatomical_limbs(lod, mats["fatigue"], mats["fatigue"], mats["leather"], mats["leather"]))
    parts.extend(anat.build_sculpted_head_and_face(lod, skin_mats, with_hair=True, with_beanie=False))

    parts.append(add_curved_helmet_dome(lod, mats["helmet"], high_cut=True))
    parts.append(add_beveled_gear(f"EyeproRim_L{lod}", (0.0, 0.098, 1.758), (0.128, 0.024, 0.030), (-12.0, 0.0, 0.0), mats["amber"], "Head", 0.004, 1 if lod == 0 else 0))

    parts.append(add_beveled_gear(f"PlateCarrierFront_L{lod}", (0.0, 0.125, 1.32), (0.28, 0.055, 0.28), (-4.0, 0.0, 0.0), mats["rig"], "Chest", 0.012, b_segs))
    parts.append(add_beveled_gear(f"PlateCarrierBack_L{lod}", (0.0, -0.125, 1.32), (0.29, 0.055, 0.30), (4.0, 0.0, 0.0), mats["rig"], "Chest", 0.012, b_segs))
    if lod <= 1:
        for sx in (-0.11, 0.11):
            parts.append(add_beveled_gear(f"CarrierStrap_{sx}_L{lod}", (sx, 0.0, 1.48), (0.065, 0.21, 0.032), (0.0, 0.0, 0.0), mats["rig"], "UpperChest", 0.006, b_segs))
        for idx, px in enumerate((-0.088, 0.0, 0.088)):
            parts.append(add_beveled_gear(f"MagPouch{idx}_L{lod}", (px, 0.165, 1.25), (0.070, 0.042, 0.135), (0.0, 0.0, 0.0), mats["rig"], "Chest", 0.008, b_segs))
            if lod == 0:
                parts.append(add_beveled_gear(f"MagPull_{idx}", (px, 0.175, 1.325), (0.028, 0.030, 0.022), (0.0, 0.0, 0.0), mats["leather"], "Chest", 0.003, 1))

        leaf_specs = [
            ((-0.17, -0.06, 1.50), (0.14, 0.16, 0.022), (16.0, -18.0, 14.0), "LeftShoulder"),
            ((0.17, -0.06, 1.50), (0.14, 0.16, 0.022), (16.0, 18.0, -14.0), "RightShoulder"),
            ((0.0, -0.13, 1.51), (0.22, 0.14, 0.024), (24.0, 0.0, 0.0), "UpperChest"),
            ((-0.09, -0.15, 1.42), (0.13, 0.15, 0.020), (14.0, -10.0, 8.0), "UpperChest"),
            ((0.09, -0.15, 1.42), (0.13, 0.15, 0.020), (14.0, 10.0, -8.0), "UpperChest"),
            ((0.0, -0.115, 1.66), (0.17, 0.075, 0.11), (-24.0, 0.0, 0.0), "Head"),
        ]
        for li, (lp, ld, lr, lb) in enumerate(leaf_specs):
            parts.append(add_beveled_gear(f"GhillieLeaf{li}_L{lod}", lp, ld, lr, mats["ghillie"], lb, 0.006, b_segs))

        parts.append(add_beveled_gear(f"HelmetNVG_L{lod}", (0.0, 0.112, 1.775), (0.048, 0.032, 0.050), (-12.0, 0.0, 0.0), mats["leather"], "Head", 0.004, b_segs))
        parts.append(base_rig.make_cyl_limb(f"HeadsetL_L{lod}", (-0.096, 0.0, 1.685), (-0.118, 0.0, 1.685), 0.034, 12 if lod == 0 else 8, mats["leather"], "Head"))
        parts.append(base_rig.make_cyl_limb(f"HeadsetR_L{lod}", (0.096, 0.0, 1.685), (0.118, 0.0, 1.685), 0.034, 12 if lod == 0 else 8, mats["leather"], "Head"))
        if lod == 0:
            parts.append(base_rig.make_cyl_limb("BoomMic", (-0.105, 0.015, 1.665), (-0.036, 0.088, 1.642), 0.005, 6, mats["leather"], "Head"))
        parts.append(add_beveled_gear(f"BattleBelt_L{lod}", (0.0, 0.0, 1.02), (0.34, 0.24, 0.058), (0.0, 0.0, 0.0), mats["leather"], "Hips", 0.008, b_segs))
        parts.append(add_beveled_gear(f"ThighHolster_L{lod}", (0.20, 0.018, 0.78), (0.052, 0.095, 0.165), (0.0, 0.0, -4.0), mats["leather"], "RightUpperLeg", 0.008, b_segs))
        parts.append(add_beveled_gear(f"RadioPack_L{lod}", (-0.11, -0.175, 1.32), (0.072, 0.056, 0.155), (0.0, 0.0, 0.0), mats["leather"], "Chest", 0.007, b_segs))
        if lod == 0:
            parts.append(base_rig.make_cyl_limb("RadioAntenna", (-0.125, -0.18, 1.39), (-0.125, -0.18, 1.62), 0.004, 6, mats["leather"], "Chest"))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "fatigue": base_rig.make_pbr_material("MAT_Operator_BorealFatigue", (0.13, 0.18, 0.14), metallic=0.0, roughness=0.80),
        "rig": base_rig.make_pbr_material("MAT_Operator_RigRanger", (0.19, 0.21, 0.16), metallic=0.05, roughness=0.76),
        "leather": base_rig.make_pbr_material("MAT_Operator_LeatherDark", (0.07, 0.075, 0.08), metallic=0.05, roughness=0.64),
        "helmet": base_rig.make_pbr_material("MAT_Operator_HelmetOD", (0.16, 0.19, 0.15), metallic=0.14, roughness=0.54),
        "ghillie": base_rig.make_pbr_material("MAT_Operator_GhillieMoss", (0.15, 0.22, 0.13), metallic=0.0, roughness=0.90),
        "amber": base_rig.make_pbr_material("MAT_Operator_OpticAmber", (0.68, 0.44, 0.12), metallic=0.22, roughness=0.14),
    }
    skin_mats = anat.make_skin_pbr_materials()

    arm_obj = base_rig.create_humanoid_armature()
    anat.join_and_bind_clean_rom(build_operator_lod(0, mats, skin_mats), "OperatorSniper_LOD0", arm_obj)
    anat.join_and_bind_clean_rom(build_operator_lod(1, mats, skin_mats), "OperatorSniper_LOD1", arm_obj)
    anat.join_and_bind_clean_rom(build_operator_lod(2, mats, skin_mats), "OperatorSniper_LOD2", arm_obj)
    anat.join_and_bind_clean_rom(build_operator_lod(3, mats, skin_mats), "OperatorSniper_LOD3", arm_obj)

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
