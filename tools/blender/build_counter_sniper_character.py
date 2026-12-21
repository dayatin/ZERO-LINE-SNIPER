"""Zero Line — Anatomically Realistic Hostile Counter-Sniper Specialist (chr_counter_sniper_v1) Builder.

Builds art-source/characters/chr_counter_sniper_v1.blend (8,500–12,500 tris LOD0):
  - Canonical 27-bone SkeletonProfileHumanoid rig & ARKit facial shape keys
  - Sculpted anatomical head, orbits, nose, lips, ears, 3D sclera/iris/pupil eyes & brows
  - Contoured thermal-baffled sniper hood & asymmetric shoulder/back scrim cape panels
  - Layered combat fatigues, forearm DOPE ballistic sleeve, low-profile sniper chest rig,
    long-action mag pouches, rangefinder case, rolled shooting mat, kneepads & treaded boots.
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
    parser = argparse.ArgumentParser(description="Build Hostile Counter-Sniper Specialist character.")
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


def add_thermal_sniper_hood(lod: int, mat_cloak: bpy.types.Material) -> bpy.types.Object:
    """Contoured thermal-baffled sniper hood framing the sculpted face without clipping."""
    u_seg = 28 if lod == 0 else (16 if lod == 1 else 10)
    v_seg = 16 if lod == 0 else (10 if lod == 1 else 6)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_seg, v_segments=v_seg, radius=1.0)
    to_del = []
    for v in bm.verts:
        # Leave forward facial opening open so eyes/nose/brow remain visible
        if v.co.y > 0.38 and v.co.z > -0.45 and v.co.z < 0.62 and abs(v.co.x) < 0.78:
            to_del.append(v)
        elif v.co.z < -0.58:
            to_del.append(v)
        else:
            # Slightly peaked hood crown and flared neck drape
            crown_peak = 0.014 * max(0.0, v.co.z) * max(0.0, -v.co.y)
            flared_x = 1.0 + 0.14 * max(0.0, -v.co.z)
            v.co = Vector((
                v.co.x * 0.106 * flared_x,
                -0.012 + v.co.y * 0.128,
                1.716 + v.co.z * 0.124 + crown_peak,
            ))
    bmesh.ops.delete(bm, geom=to_del, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    mesh = bpy.data.meshes.new(f"ThermalHood_L{lod}")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"ThermalHood_L{lod}", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat_cloak)
    base_rig.assign_full_weight(obj, "Head")
    return obj


def build_counter_sniper_lod(
    lod: int,
    mats: dict[str, bpy.types.Material],
    skin_mats: dict[str, bpy.types.Material],
) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    b_segs = 2 if lod == 0 else (1 if lod == 1 else 0)

    # Canonical anatomical body + sculpted face
    parts.extend(anat.build_anatomical_torso(lod, mats["fatigue"]))
    parts.extend(anat.build_anatomical_limbs(lod, mats["fatigue"], mats["cargo"], mats["leather"], mats["leather"]))
    parts.extend(anat.build_sculpted_head_and_face(lod, skin_mats, with_hair=False, with_beanie=False))

    # Signature hooded thermal-baffled sniper cloak silhouette
    parts.append(add_thermal_sniper_hood(lod, mats["cloak"]))
    parts.append(add_beveled_gear(f"FaceMaskShroud_L{lod}", (0.0, 0.088, 1.628), (0.118, 0.044, 0.068), (-8.0, 0.0, 0.0), mats["leather"], "Head", 0.006, b_segs))
    parts.append(add_beveled_gear(f"OpticEyewear_L{lod}", (0.0, 0.102, 1.702), (0.126, 0.020, 0.028), (-6.0, 0.0, 0.0), mats["lens"], "Head", 0.004, 1 if lod == 0 else 0))

    # Low-profile chest rig & sniper ballistic gear
    parts.append(add_beveled_gear(f"SniperChestRig_L{lod}", (0.0, 0.128, 1.29), (0.30, 0.048, 0.22), (-4.0, 0.0, 0.0), mats["rig"], "Chest", 0.010, b_segs))
    parts.append(add_beveled_gear(f"ThermalBackCape_L{lod}", (0.0, -0.145, 1.35), (0.36, 0.036, 0.42), (10.0, 0.0, 0.0), mats["cloak"], "UpperChest", 0.010, b_segs))

    if lod <= 1:
        # Draped shoulder scrim & thermal baffle leaves
        cloak_panels = [
            ((-0.185, -0.02, 1.50), (0.16, 0.22, 0.026), (14.0, -24.0, 12.0), "LeftShoulder"),
            ((0.185, -0.02, 1.50), (0.16, 0.22, 0.026), (14.0, 24.0, -12.0), "RightShoulder"),
            ((-0.13, -0.155, 1.44), (0.15, 0.16, 0.022), (18.0, -14.0, 10.0), "UpperChest"),
            ((0.13, -0.155, 1.44), (0.15, 0.16, 0.022), (18.0, 14.0, -10.0), "UpperChest"),
            ((0.0, -0.165, 1.18), (0.28, 0.06, 0.20), (14.0, 0.0, 0.0), "Spine"),
        ]
        for pi, (pp, pd, pr, pb) in enumerate(cloak_panels):
            parts.append(add_beveled_gear(f"ThermalScrim{pi}_L{lod}", pp, pd, pr, mats["ghillie"], pb, 0.007, b_segs))

        # Long-action .338 mag pouches, shoulder straps & rangefinder pouch
        for sx in (-0.11, 0.11):
            parts.append(add_beveled_gear(f"HarnessStrap_{sx}_L{lod}", (sx, 0.0, 1.47), (0.062, 0.21, 0.028), (0.0, 0.0, 0.0), mats["rig"], "UpperChest", 0.006, b_segs))
        for idx, px in enumerate((-0.092, 0.0, 0.092)):
            parts.append(add_beveled_gear(f"LongMagPouch{idx}_L{lod}", (px, 0.166, 1.24), (0.072, 0.044, 0.145), (0.0, 0.0, 0.0), mats["rig"], "Chest", 0.007, b_segs))
            if lod == 0:
                parts.append(add_beveled_gear(f"MagPullTab{idx}", (px, 0.178, 1.32), (0.026, 0.028, 0.020), (0.0, 0.0, 0.0), mats["leather"], "Chest", 0.003, 1))
        parts.append(add_beveled_gear(f"RangefinderCase_L{lod}", (-0.155, 0.11, 1.26), (0.064, 0.068, 0.115), (0.0, 0.0, 14.0), mats["leather"], "Chest", 0.007, b_segs))
        parts.append(add_beveled_gear(f"CommsPack_L{lod}", (0.125, -0.175, 1.31), (0.070, 0.054, 0.150), (0.0, 0.0, 0.0), mats["leather"], "Chest", 0.007, b_segs))
        if lod == 0:
            parts.append(base_rig.make_cyl_limb("CommsWhipAntenna", (0.135, -0.18, 1.38), (0.135, -0.18, 1.61), 0.004, 6, mats["leather"], "Chest"))
            parts.append(add_beveled_gear("ThighUtilityPouchL", (-0.195, 0.012, 0.78), (0.052, 0.098, 0.155), (0.0, 0.0, 4.0), mats["rig"], "LeftUpperLeg", 0.008, 2))
            parts.append(add_beveled_gear("ThighHolsterR", (0.195, 0.012, 0.78), (0.052, 0.095, 0.160), (0.0, 0.0, -4.0), mats["leather"], "RightUpperLeg", 0.008, 2))

        # Rolled shooting mat on lower back & forearm DOPE ballistic card sleeve
        parts.append(base_rig.make_cyl_limb(f"ShootingMatRoll_L{lod}", (-0.17, -0.17, 1.07), (0.17, -0.17, 1.07), 0.046, 12 if lod == 0 else 8, mats["cloak"], "Spine"))
        parts.append(add_beveled_gear(f"ForearmDopeSleeve_L{lod}", (-0.34, 0.0, 1.22), (0.078, 0.066, 0.095), (0.0, 0.0, 0.0), mats["rig"], "LeftLowerArm", 0.006, b_segs))

        # Battle belt & kneepads for prone/kneeling firing
        parts.append(add_beveled_gear(f"SniperBelt_L{lod}", (0.0, 0.0, 1.02), (0.34, 0.24, 0.056), (0.0, 0.0, 0.0), mats["leather"], "Hips", 0.008, b_segs))
        parts.append(add_beveled_gear(f"KneePadL_L{lod}", (-0.105, 0.088, 0.50), (0.082, 0.036, 0.112), (0.0, 0.0, 0.0), mats["leather"], "LeftLowerLeg", 0.008, b_segs))
        parts.append(add_beveled_gear(f"KneePadR_L{lod}", (0.105, 0.088, 0.50), (0.082, 0.036, 0.112), (0.0, 0.0, 0.0), mats["leather"], "RightLowerLeg", 0.008, b_segs))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "fatigue": base_rig.make_pbr_material("MAT_CounterSniper_WolfGrayFatigue", (0.18, 0.20, 0.21), metallic=0.0, roughness=0.82),
        "cargo": base_rig.make_pbr_material("MAT_CounterSniper_CargoSlate", (0.14, 0.16, 0.17), metallic=0.0, roughness=0.84),
        "cloak": base_rig.make_pbr_material("MAT_CounterSniper_ThermalCloakGhillie", (0.20, 0.22, 0.19), metallic=0.06, roughness=0.88),
        "ghillie": base_rig.make_pbr_material("MAT_CounterSniper_GhillieScrim", (0.16, 0.20, 0.15), metallic=0.0, roughness=0.92),
        "rig": base_rig.make_pbr_material("MAT_CounterSniper_RigCharcoal", (0.12, 0.13, 0.14), metallic=0.04, roughness=0.76),
        "leather": base_rig.make_pbr_material("MAT_CounterSniper_LeatherDark", (0.06, 0.065, 0.07), metallic=0.05, roughness=0.64),
        "lens": base_rig.make_pbr_material("MAT_CounterSniper_OpticLens", (0.12, 0.28, 0.32), metallic=0.35, roughness=0.10),
    }
    skin_mats = anat.make_skin_pbr_materials()

    arm_obj = base_rig.create_humanoid_armature()
    anat.join_and_bind_clean_rom(build_counter_sniper_lod(0, mats, skin_mats), "CounterSniper_LOD0", arm_obj)
    anat.join_and_bind_clean_rom(build_counter_sniper_lod(1, mats, skin_mats), "CounterSniper_LOD1", arm_obj)
    anat.join_and_bind_clean_rom(build_counter_sniper_lod(2, mats, skin_mats), "CounterSniper_LOD2", arm_obj)
    anat.join_and_bind_clean_rom(build_counter_sniper_lod(3, mats, skin_mats), "CounterSniper_LOD3", arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
    col = bpy.context.active_object
    col.name = "CounterSniper_COL"
    col.scale = (0.48, 0.32, 1.80)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED COUNTER-SNIPER CHARACTER: {out_path}")


if __name__ == "__main__":
    main()
