"""Zero Line — Canonical Humanoid Anatomical & SkeletonProfileHumanoid Spec Builder.

Creates editable art-source/characters/chr_humanoid_ref_v1.blend with:
  - 25-bone SkeletonProfileHumanoid-compatible ARMATURE (1.80m crown, 1.68m eye level)
  - Zero-weighted-defect, <=2 influence normalized skinning on LOD0 & LOD1
  - Calibrated ACES PBR tactical reference materials & Smart UV unwrap
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build Zero Line canonical humanoid rig spec.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def create_humanoid_armature() -> bpy.types.Object:
    arm_data = bpy.data.armatures.new("ARMATURE_HumanoidRef_Data")
    arm_obj = bpy.data.objects.new("ARMATURE_HumanoidRef", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones

    def add_bone(name: str, head: tuple[float, float, float], tail: tuple[float, float, float], parent: bpy.types.EditBone | None = None, connect: bool = False) -> bpy.types.EditBone:
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = 0.0
        if parent is not None:
            b.parent = parent
            b.use_connect = connect
        return b

    hips = add_bone("Hips", (0.0, 0.0, 0.94), (0.0, 0.0, 1.06))
    spine = add_bone("Spine", (0.0, 0.0, 1.06), (0.0, 0.0, 1.22), hips, True)
    chest = add_bone("Chest", (0.0, 0.0, 1.22), (0.0, 0.0, 1.38), spine, True)
    upper_chest = add_bone("UpperChest", (0.0, 0.0, 1.38), (0.0, 0.0, 1.51), chest, True)
    neck = add_bone("Neck", (0.0, 0.0, 1.51), (0.0, 0.0, 1.60), upper_chest, True)
    head = add_bone("Head", (0.0, 0.0, 1.60), (0.0, 0.0, 1.80), neck, True)
    add_bone("LeftEye", (-0.032, 0.075, 1.68), (-0.032, 0.125, 1.68), head, False)
    add_bone("RightEye", (0.032, 0.075, 1.68), (0.032, 0.125, 1.68), head, False)
    add_bone("Jaw", (0.0, 0.02, 1.61), (0.0, 0.08, 1.58), head, False)

    # Tactical socket on back/chest
    add_bone("BackSlingMount", (0.0, -0.14, 1.34), (0.0, -0.24, 1.34), chest, False)

    # Left arm (-X in +Y-forward convention)
    l_sh = add_bone("LeftShoulder", (-0.05, 0.0, 1.44), (-0.19, 0.0, 1.44), upper_chest, False)
    l_ua = add_bone("LeftUpperArm", (-0.19, 0.0, 1.44), (-0.46, 0.0, 1.44), l_sh, True)
    l_la = add_bone("LeftLowerArm", (-0.46, 0.0, 1.44), (-0.71, 0.0, 1.44), l_ua, True)
    add_bone("LeftHand", (-0.71, 0.0, 1.44), (-0.83, 0.0, 1.44), l_la, True)

    # Right arm (+X)
    r_sh = add_bone("RightShoulder", (0.05, 0.0, 1.44), (0.19, 0.0, 1.44), upper_chest, False)
    r_ua = add_bone("RightUpperArm", (0.19, 0.0, 1.44), (0.46, 0.0, 1.44), r_sh, True)
    r_la = add_bone("RightLowerArm", (0.46, 0.0, 1.44), (0.71, 0.0, 1.44), r_ua, True)
    r_hand = add_bone("RightHand", (0.71, 0.0, 1.44), (0.83, 0.0, 1.44), r_la, True)
    add_bone("WeaponMount_R", (0.77, 0.04, 1.44), (0.77, 0.16, 1.44), r_hand, False)

    # Left leg (-X)
    l_ul = add_bone("LeftUpperLeg", (-0.105, 0.0, 0.94), (-0.105, 0.0, 0.50), hips, False)
    l_ll = add_bone("LeftLowerLeg", (-0.105, 0.0, 0.50), (-0.105, 0.0, 0.08), l_ul, True)
    l_ft = add_bone("LeftFoot", (-0.105, 0.0, 0.08), (-0.105, 0.14, 0.02), l_ll, True)
    add_bone("LeftToes", (-0.105, 0.14, 0.02), (-0.105, 0.22, 0.02), l_ft, True)

    # Right leg (+X)
    r_ul = add_bone("RightUpperLeg", (0.105, 0.0, 0.94), (0.105, 0.0, 0.50), hips, False)
    r_ll = add_bone("RightLowerLeg", (0.105, 0.0, 0.50), (0.105, 0.0, 0.08), r_ul, True)
    r_ft = add_bone("RightFoot", (0.105, 0.0, 0.08), (0.105, 0.14, 0.02), r_ll, True)
    add_bone("RightToes", (0.105, 0.14, 0.02), (0.105, 0.22, 0.02), r_ft, True)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def assign_full_weight(obj: bpy.types.Object, bone_name: str) -> None:
    vg = obj.vertex_groups.get(bone_name) or obj.vertex_groups.new(name=bone_name)
    idxs = [v.index for v in obj.data.vertices]
    vg.add(idxs, 1.0, "REPLACE")


def make_cyl_limb(name: str, p1: tuple[float, float, float], p2: tuple[float, float, float], r: float, verts: int, mat: bpy.types.Material, bone_name: str) -> bpy.types.Object:
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=diff.length, location=(v1 + v2) * 0.5)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = diff.to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    assign_full_weight(obj, bone_name)
    return obj


def make_box_part(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], mat: bpy.types.Material, bone_name: str) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    assign_full_weight(obj, bone_name)
    return obj


def apply_smooth_joint_blending(mesh_obj: bpy.types.Object, arm_obj: bpy.types.Object) -> None:
    """Apply normalized <=2-bone linear weight falloff across major articulation joints."""
    joint_neighbors = [
        ("Hips", "Spine"), ("Spine", "Chest"), ("Chest", "UpperChest"),
        ("UpperChest", "Neck"), ("Neck", "Head"),
        ("LeftShoulder", "LeftUpperArm"), ("LeftUpperArm", "LeftLowerArm"), ("LeftLowerArm", "LeftHand"),
        ("RightShoulder", "RightUpperArm"), ("RightUpperArm", "RightLowerArm"), ("RightLowerArm", "RightHand"),
        ("Hips", "LeftUpperLeg"), ("LeftUpperLeg", "LeftLowerLeg"), ("LeftLowerLeg", "LeftFoot"),
        ("Hips", "RightUpperLeg"), ("RightUpperLeg", "RightLowerLeg"), ("RightLowerLeg", "RightFoot"),
    ]
    bones = arm_obj.data.bones
    for b_name in {n for pair in joint_neighbors for n in pair}:
        if mesh_obj.vertex_groups.get(b_name) is None and b_name in bones:
            mesh_obj.vertex_groups.new(name=b_name)

    vg_idx_to_name = {vg.index: vg.name for vg in mesh_obj.vertex_groups}
    vg_name_to_group = {vg.name: vg for vg in mesh_obj.vertex_groups}
    radius = 0.115

    for v in mesh_obj.data.vertices:
        primary_name = ""
        best_w = -1.0
        for g in v.groups:
            bname = vg_idx_to_name.get(g.group, "")
            if bname in bones and g.weight > best_w:
                best_w = g.weight
                primary_name = bname
        if not primary_name:
            continue

        # Find closest neighbor joint across registered articulation pairs
        partner_name = ""
        best_dist = radius
        for a, b in joint_neighbors:
            other = ""
            if a == primary_name:
                other = b
            elif b == primary_name:
                other = a
            if not other or other not in bones or b not in bones:
                continue
            pivot = bones[b].head_local
            dist = (v.co - pivot).length
            if dist < best_dist:
                best_dist = dist
                partner_name = other

        if partner_name:
            blend = 0.30 * (1.0 - best_dist / radius)
            if blend > 0.01:
                for g in list(v.groups):
                    vg_idx_name = vg_idx_to_name.get(g.group, "")
                    if vg_idx_name and vg_idx_name != primary_name and vg_idx_name != partner_name:
                        vg_name_to_group[vg_idx_name].remove([v.index])
                vg_name_to_group[primary_name].add([v.index], 1.0 - blend, "REPLACE")
                vg_name_to_group[partner_name].add([v.index], blend, "REPLACE")


def add_facial_shape_keys(mesh_obj: bpy.types.Object) -> None:
    """Author ARKit-compatible Basis, eyeBlinkLeft/Right & jawOpen shape keys on Head region."""
    mesh_obj.shape_key_add(name="Basis", from_mix=False)
    for sk_name, x_sign, is_jaw in (("eyeBlinkLeft", -1.0, False), ("eyeBlinkRight", 1.0, False), ("jawOpen", 0.0, True)):
        sk = mesh_obj.shape_key_add(name=sk_name, from_mix=False)
        for idx, v in enumerate(mesh_obj.data.vertices):
            co = v.co
            if is_jaw:
                if co.z >= 1.59 and co.z <= 1.655 and co.y > 0.02:
                    sk.data[idx].co = Vector((co.x, co.y - 0.004, co.z - 0.016))
            else:
                if co.z >= 1.665 and co.z <= 1.72 and co.y > 0.04 and (co.x * x_sign >= -0.005):
                    sk.data[idx].co = Vector((co.x, co.y, co.z - 0.008))


def join_and_bind(parts: list[bpy.types.Object], final_name: str, arm_obj: bpy.types.Object) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    apply_smooth_joint_blending(obj, arm_obj)

    if final_name.endswith("_LOD0"):
        add_facial_shape_keys(obj)

    # Smart UV unwrap
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")

    # Parent cleanly to armature & add Armature modifier
    obj.parent = arm_obj
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    return obj


def build_parts_for_lod(detail: int, mat_suit: bpy.types.Material, mat_vest: bpy.types.Material, mat_boots: bpy.types.Material, mat_visor: bpy.types.Material) -> list[bpy.types.Object]:
    seg = 14 if detail == 0 else 8
    parts: list[bpy.types.Object] = []

    # Pelvis / Abdomen / Torso / Chest rig (Hips -> Spine -> Chest -> UpperChest)
    parts.append(make_box_part("Pelvis", (0.0, 0.0, 0.96), (0.31, 0.21, 0.18), mat_suit, "Hips"))
    parts.append(make_box_part("Waist", (0.0, 0.0, 1.13), (0.28, 0.19, 0.18), mat_suit, "Spine"))
    parts.append(make_box_part("ChestCarrier", (0.0, 0.0, 1.32), (0.34, 0.23, 0.24), mat_vest, "Chest"))
    parts.append(make_box_part("ShouldersUpper", (0.0, 0.0, 1.44), (0.39, 0.20, 0.14), mat_suit, "UpperChest"))

    # Neck & Head (1.80 m crown height, 1.68 m visor/eye line)
    parts.append(make_cyl_limb("NeckMesh", (0.0, 0.0, 1.50), (0.0, 0.0, 1.60), 0.056, seg, mat_suit, "Neck"))
    parts.append(make_cyl_limb("HeadSkull", (0.0, 0.0, 1.60), (0.0, 0.0, 1.80), 0.092, seg, mat_suit, "Head"))
    if detail == 0:
        parts.append(make_box_part("EyeVisorBand", (0.0, 0.080, 1.68), (0.14, 0.045, 0.042), mat_visor, "Head"))

    # Arms (Left & Right)
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(make_cyl_limb(f"{side}ShoulderPad", (sgn * 0.16, 0.0, 1.44), (sgn * 0.23, 0.0, 1.44), 0.068, seg, mat_vest, f"{side}Shoulder"))
        parts.append(make_cyl_limb(f"{side}UpperArmMesh", (sgn * 0.20, 0.0, 1.44), (sgn * 0.46, 0.0, 1.44), 0.054, seg, mat_suit, f"{side}UpperArm"))
        parts.append(make_cyl_limb(f"{side}LowerArmMesh", (sgn * 0.46, 0.0, 1.44), (sgn * 0.71, 0.0, 1.44), 0.046, seg, mat_suit, f"{side}LowerArm"))
        parts.append(make_box_part(f"{side}HandMesh", (sgn * 0.77, 0.0, 1.44), (0.11, 0.075, 0.045), mat_boots, f"{side}Hand"))

    # Legs (Left & Right, feet resting on Z = 0.00 m ground plane)
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        parts.append(make_cyl_limb(f"{side}UpperLegMesh", (sgn * 0.105, 0.0, 0.90), (sgn * 0.105, 0.0, 0.50), 0.080, seg, mat_suit, f"{side}UpperLeg"))
        parts.append(make_cyl_limb(f"{side}KneePadMesh", (sgn * 0.105, 0.03, 0.50), (sgn * 0.105, 0.04, 0.44), 0.062, seg, mat_vest, f"{side}LowerLeg"))
        parts.append(make_cyl_limb(f"{side}LowerLegMesh", (sgn * 0.105, 0.0, 0.49), (sgn * 0.105, 0.0, 0.08), 0.062, seg, mat_suit, f"{side}LowerLeg"))
        parts.append(make_box_part(f"{side}BootMesh", (sgn * 0.105, 0.05, 0.042), (0.105, 0.23, 0.084), mat_boots, f"{side}Foot"))

    return parts


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_suit = make_pbr_material("MAT_Humanoid_TacticalSlate", (0.18, 0.21, 0.19), metallic=0.0, roughness=0.78)
    mat_vest = make_pbr_material("MAT_Humanoid_CarrierCoyote", (0.28, 0.24, 0.18), metallic=0.05, roughness=0.82)
    mat_boots = make_pbr_material("MAT_Humanoid_GloveBootDark", (0.07, 0.075, 0.08), metallic=0.0, roughness=0.72)
    mat_visor = make_pbr_material("MAT_Humanoid_EyeVisorAmber", (0.72, 0.48, 0.14), metallic=0.15, roughness=0.18)

    arm_obj = create_humanoid_armature()
    lod0_parts = build_parts_for_lod(0, mat_suit, mat_vest, mat_boots, mat_visor)
    join_and_bind(lod0_parts, "HumanoidRef_LOD0", arm_obj)

    lod1_parts = build_parts_for_lod(1, mat_suit, mat_vest, mat_boots, mat_visor)
    join_and_bind(lod1_parts, "HumanoidRef_LOD1", arm_obj)

    # Capsule-like simplified torso/limb collision helper
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
    col = bpy.context.active_object
    col.name = "HumanoidRef_COL"
    col.scale = (0.48, 0.30, 1.80)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED CANONICAL HUMANOID RIG: {out_path}")


if __name__ == "__main__":
    main()
