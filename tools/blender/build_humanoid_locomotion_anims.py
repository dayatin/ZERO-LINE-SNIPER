"""Zero Line — Blender 4.5.10 LTS Humanoid Locomotion Animation Library Builder.

Generates editable art-source/characters/chr_humanoid_anims_v1.blend containing
the 27-bone SkeletonProfileHumanoid rig and 13 cyclic NLA animation strips:
  - Idle_Standing
  - Walk_Fwd
  - Sprint_Fwd
  - Crouch_Idle
  - Crouch_Walk
  - Prone_Idle
  - Prone_Crawl
  - Aim_Rifle_Idle
  - Cover_Lean_L
  - Cover_Lean_R
  - Gadget_Deploy
  - Sniper_Brace
  - Injury_Limp_Walk
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as base_rig  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build humanoid locomotion NLA animation library.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def key_pose(
    arm: bpy.types.Object,
    frame: int,
    loc_offsets: dict[str, tuple[float, float, float]] | None = None,
    rot_degs: dict[str, tuple[float, float, float]] | None = None,
) -> None:
    pb = arm.pose.bones
    # Key every core bone cleanly so glTF channels have deterministic rest or posed curves
    tracked = [
        "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
        "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    ]
    for bname in tracked:
        if bname not in pb:
            continue
        b = pb[bname]
        b.rotation_mode = "XYZ"
        if loc_offsets and bname in loc_offsets:
            b.location = Vector(loc_offsets[bname])
        else:
            b.location = Vector((0.0, 0.0, 0.0))
        if rot_degs and bname in rot_degs:
            b.rotation_euler = Euler(tuple(math.radians(a) for a in rot_degs[bname]), "XYZ")
        else:
            b.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        b.keyframe_insert(data_path="location", frame=frame)
        b.keyframe_insert(data_path="rotation_euler", frame=frame)


def build_action(arm: bpy.types.Object, name: str, keyframes: list[tuple[int, dict, dict]]) -> bpy.types.Action:
    act = bpy.data.actions.new(name=name)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    for f, locs, rots in keyframes:
        key_pose(arm, f, locs, rots)
    # Push onto NLA track so glTF exports all 8 clips cleanly by exact name
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    start_f = keyframes[0][0]
    strip = track.strips.new(name=name, start=start_f, action=act)
    strip.name = name
    arm.animation_data.action = None
    return act


def guard_arms() -> dict[str, tuple[float, float, float]]:
    return {
        "LeftUpperArm": (0.0, -40.0, 42.0),
        "LeftLowerArm": (0.0, 0.0, 58.0),
        "RightUpperArm": (0.0, 42.0, -34.0),
        "RightLowerArm": (0.0, 0.0, -64.0),
    }


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30

    mat_suit = base_rig.make_pbr_material("MAT_AnimRef_Suit", (0.18, 0.21, 0.19), metallic=0.0, roughness=0.78)
    mat_vest = base_rig.make_pbr_material("MAT_AnimRef_Vest", (0.28, 0.24, 0.18), metallic=0.05, roughness=0.82)
    mat_boots = base_rig.make_pbr_material("MAT_AnimRef_Boots", (0.07, 0.075, 0.08), metallic=0.0, roughness=0.72)
    mat_visor = base_rig.make_pbr_material("MAT_AnimRef_Visor", (0.72, 0.48, 0.14), metallic=0.15, roughness=0.18)

    arm_obj = base_rig.create_humanoid_armature()
    parts = base_rig.build_parts_for_lod(0, mat_suit, mat_vest, mat_boots, mat_visor)
    base_rig.join_and_bind(parts, "AnimRef_LOD0", arm_obj)

    arms = guard_arms()

    # 1. Idle_Standing (frames 0..48, 1.6s breathing cycle)
    r_idle0 = {**arms, "Chest": (2.0, 0.0, 0.0)}
    r_idle1 = {**arms, "Chest": (4.5, 0.0, 0.0), "Head": (-2.0, 0.0, 0.0)}
    build_action(arm_obj, "Idle_Standing", [(0, {}, r_idle0), (24, {"Hips": (0.0, -0.01, 0.0)}, r_idle1), (48, {}, r_idle0)])

    # 2. Walk_Fwd (frames 0..30, 1.0s alternating stride)
    r_w0 = {**arms, "Spine": (6.0, 0.0, 0.0), "LeftUpperLeg": (-28.0, 0.0, 0.0), "LeftLowerLeg": (24.0, 0.0, 0.0), "RightUpperLeg": (22.0, 0.0, 0.0), "RightLowerLeg": (12.0, 0.0, 0.0)}
    r_w1 = {**arms, "Spine": (7.0, 0.0, 0.0), "LeftUpperLeg": (22.0, 0.0, 0.0), "LeftLowerLeg": (12.0, 0.0, 0.0), "RightUpperLeg": (-28.0, 0.0, 0.0), "RightLowerLeg": (24.0, 0.0, 0.0)}
    build_action(arm_obj, "Walk_Fwd", [(0, {"Hips": (0, -0.02, 0)}, r_w0), (15, {"Hips": (0, -0.02, 0)}, r_w1), (30, {"Hips": (0, -0.02, 0)}, r_w0)])

    # 3. Sprint_Fwd (frames 0..18, 0.6s aggressive forward drive)
    r_s0 = {**arms, "Spine": (18.0, 0.0, 0.0), "Chest": (10.0, 0.0, 0.0), "Head": (-20.0, 0.0, 0.0), "LeftUpperLeg": (-54.0, 0.0, 0.0), "LeftLowerLeg": (70.0, 0.0, 0.0), "RightUpperLeg": (38.0, 0.0, 0.0), "RightLowerLeg": (25.0, 0.0, 0.0)}
    r_s1 = {**arms, "Spine": (18.0, 0.0, 0.0), "Chest": (10.0, 0.0, 0.0), "Head": (-20.0, 0.0, 0.0), "LeftUpperLeg": (38.0, 0.0, 0.0), "LeftLowerLeg": (25.0, 0.0, 0.0), "RightUpperLeg": (-54.0, 0.0, 0.0), "RightLowerLeg": (70.0, 0.0, 0.0)}
    build_action(arm_obj, "Sprint_Fwd", [(0, {"Hips": (0, -0.08, 0)}, r_s0), (9, {"Hips": (0, -0.08, 0)}, r_s1), (18, {"Hips": (0, -0.08, 0)}, r_s0)])

    # 4. Crouch_Idle (frames 0..42, 1.4s dropped Hips -0.34m along local -Y vertical bone axis)
    r_c0 = {**arms, "Spine": (14.0, 0.0, 0.0), "Head": (-14.0, 0.0, 0.0), "LeftUpperLeg": (-52.0, 0.0, 0.0), "LeftLowerLeg": (88.0, 0.0, 0.0), "RightUpperLeg": (-32.0, 0.0, 0.0), "RightLowerLeg": (74.0, 0.0, 0.0)}
    r_c1 = {**r_c0, "Chest": (3.0, 0.0, 0.0)}
    build_action(arm_obj, "Crouch_Idle", [(0, {"Hips": (0, -0.34, 0)}, r_c0), (21, {"Hips": (0, -0.35, 0)}, r_c1), (42, {"Hips": (0, -0.34, 0)}, r_c0)])

    # 5. Crouch_Walk (frames 0..30, 1.0s stealth crouch step)
    r_cw0 = {**arms, "Spine": (18.0, 0.0, 0.0), "Head": (-16.0, 0.0, 0.0), "LeftUpperLeg": (-64.0, 0.0, 0.0), "LeftLowerLeg": (92.0, 0.0, 0.0), "RightUpperLeg": (-26.0, 0.0, 0.0), "RightLowerLeg": (66.0, 0.0, 0.0)}
    r_cw1 = {**arms, "Spine": (18.0, 0.0, 0.0), "Head": (-16.0, 0.0, 0.0), "LeftUpperLeg": (-26.0, 0.0, 0.0), "LeftLowerLeg": (66.0, 0.0, 0.0), "RightUpperLeg": (-64.0, 0.0, 0.0), "RightLowerLeg": (92.0, 0.0, 0.0)}
    build_action(arm_obj, "Crouch_Walk", [(0, {"Hips": (0, -0.35, 0)}, r_cw0), (15, {"Hips": (0, -0.35, 0)}, r_cw1), (30, {"Hips": (0, -0.35, 0)}, r_cw0)])

    # 6. Prone_Idle (frames 0..42, 1.4s full prone sniper rest -0.78m)
    r_p0 = {**arms, "Hips": (-82.0, 0.0, 0.0), "Spine": (16.0, 0.0, 0.0), "Chest": (14.0, 0.0, 0.0), "Head": (24.0, 0.0, 0.0)}
    r_p1 = {**r_p0, "Chest": (17.0, 0.0, 0.0)}
    build_action(arm_obj, "Prone_Idle", [(0, {"Hips": (0, -0.78, 0)}, r_p0), (21, {"Hips": (0, -0.78, 0)}, r_p1), (42, {"Hips": (0, -0.78, 0)}, r_p0)])

    # 7. Prone_Crawl (frames 0..36, 1.2s low crawl)
    r_pc0 = {**r_p0, "LeftUpperArm": (0.0, -25.0, 58.0), "RightUpperArm": (0.0, 55.0, -20.0), "LeftUpperLeg": (-22.0, 0.0, 0.0), "LeftLowerLeg": (38.0, 0.0, 0.0)}
    r_pc1 = {**r_p0, "LeftUpperArm": (0.0, -55.0, 20.0), "RightUpperArm": (0.0, 25.0, -58.0), "RightUpperLeg": (-22.0, 0.0, 0.0), "RightLowerLeg": (38.0, 0.0, 0.0)}
    build_action(arm_obj, "Prone_Crawl", [(0, {"Hips": (0, -0.79, 0)}, r_pc0), (18, {"Hips": (0, -0.79, 0)}, r_pc1), (36, {"Hips": (0, -0.79, 0)}, r_pc0)])

    # 8. Aim_Rifle_Idle (frames 0..36, 1.2s braced cheek-weld)
    r_aim = {
        "Spine": (4.0, -8.0, 0.0),
        "UpperChest": (3.0, -10.0, 0.0),
        "Head": (-5.0, 14.0, 0.0),
        "RightUpperArm": (0.0, 52.0, -40.0),
        "RightLowerArm": (0.0, 0.0, -78.0),
        "LeftUpperArm": (0.0, -48.0, 48.0),
        "LeftLowerArm": (0.0, 0.0, 68.0),
    }
    build_action(arm_obj, "Aim_Rifle_Idle", [(0, {}, r_aim), (18, {}, {**r_aim, "Chest": (1.5, 0.0, 0.0)}), (36, {}, r_aim)])

    # 9. Cover_Lean_L (frames 0..36, 1.2s lateral left cover peek with weapon tucked)
    r_lean_l = {
        **r_aim,
        "Spine": (8.0, 6.0, -18.0),
        "Chest": (4.0, 4.0, -12.0),
        "Head": (-4.0, -8.0, 14.0),
        "LeftUpperLeg": (-26.0, 0.0, -10.0),
        "LeftLowerLeg": (42.0, 0.0, 0.0),
    }
    build_action(arm_obj, "Cover_Lean_L", [(0, {"Hips": (-0.16, -0.20, 0.0)}, r_lean_l), (18, {"Hips": (-0.18, -0.21, 0.0)}, {**r_lean_l, "Chest": (5.5, 4.0, -14.0)}), (36, {"Hips": (-0.16, -0.20, 0.0)}, r_lean_l)])

    # 10. Cover_Lean_R (frames 0..36, 1.2s lateral right cover peek with weapon tucked)
    r_lean_r = {
        **r_aim,
        "Spine": (8.0, -6.0, 18.0),
        "Chest": (4.0, -4.0, 12.0),
        "Head": (-4.0, 8.0, -14.0),
        "RightUpperLeg": (-26.0, 0.0, 10.0),
        "RightLowerLeg": (42.0, 0.0, 0.0),
    }
    build_action(arm_obj, "Cover_Lean_R", [(0, {"Hips": (0.16, -0.20, 0.0)}, r_lean_r), (18, {"Hips": (0.18, -0.21, 0.0)}, {**r_lean_r, "Chest": (5.5, -4.0, 14.0)}), (36, {"Hips": (0.16, -0.20, 0.0)}, r_lean_r)])

    # 11. Gadget_Deploy (frames 0..42, 1.4s crouched reach-forward placement cycle)
    r_gd0 = {
        **arms,
        "Spine": (24.0, 0.0, 0.0),
        "Chest": (14.0, -6.0, 0.0),
        "Head": (-18.0, 0.0, 0.0),
        "LeftUpperLeg": (-58.0, 0.0, 0.0),
        "LeftLowerLeg": (92.0, 0.0, 0.0),
        "RightUpperLeg": (-36.0, 0.0, 0.0),
        "RightLowerLeg": (76.0, 0.0, 0.0),
    }
    r_gd1 = {
        **r_gd0,
        "Spine": (34.0, 0.0, 0.0),
        "RightUpperArm": (-48.0, 18.0, -18.0),
        "RightLowerArm": (0.0, 0.0, -24.0),
        "LeftUpperArm": (-18.0, -32.0, 38.0),
    }
    build_action(arm_obj, "Gadget_Deploy", [(0, {"Hips": (0.0, -0.38, 0.0)}, r_gd0), (21, {"Hips": (0.0, -0.42, 0.06)}, r_gd1), (42, {"Hips": (0.0, -0.38, 0.0)}, r_gd0)])

    # 12. Sniper_Brace (frames 0..36, 1.2s high-stability kneeling barricade brace)
    r_brace = {
        **r_aim,
        "Spine": (10.0, -4.0, 0.0),
        "Chest": (6.0, -6.0, 0.0),
        "Head": (-8.0, 10.0, 0.0),
        "LeftUpperArm": (-28.0, -44.0, 52.0),
        "LeftLowerArm": (0.0, 0.0, 82.0),
        "LeftUpperLeg": (-56.0, 0.0, 0.0),
        "LeftLowerLeg": (86.0, 0.0, 0.0),
        "RightUpperLeg": (12.0, 0.0, 0.0),
        "RightLowerLeg": (92.0, 0.0, 0.0),
    }
    build_action(arm_obj, "Sniper_Brace", [(0, {"Hips": (0.0, -0.30, 0.0)}, r_brace), (18, {"Hips": (0.0, -0.305, 0.0)}, {**r_brace, "Chest": (7.0, -6.0, 0.0)}), (36, {"Hips": (0.0, -0.30, 0.0)}, r_brace)])

    # 13. Injury_Limp_Walk (frames 0..36, 1.2s asymmetric wounded stride)
    r_limp0 = {**arms, "Spine": (12.0, 4.0, -6.0), "Head": (-10.0, 0.0, 4.0), "LeftUpperLeg": (-22.0, 0.0, 0.0), "LeftLowerLeg": (28.0, 0.0, 0.0), "RightUpperLeg": (14.0, 0.0, 0.0), "RightLowerLeg": (10.0, 0.0, 0.0)}
    r_limp1 = {**arms, "Spine": (18.0, -4.0, 10.0), "Head": (-12.0, 0.0, -6.0), "LeftUpperLeg": (16.0, 0.0, 0.0), "LeftLowerLeg": (18.0, 0.0, 0.0), "RightUpperLeg": (-12.0, 0.0, 0.0), "RightLowerLeg": (14.0, 0.0, 0.0)}
    build_action(arm_obj, "Injury_Limp_Walk", [(0, {"Hips": (0.0, -0.04, 0.0)}, r_limp0), (18, {"Hips": (0.02, -0.10, 0.0)}, r_limp1), (36, {"Hips": (0.0, -0.04, 0.0)}, r_limp0)])

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED LOCOMOTION ANIM LIBRARY: {out_path} ({len(arm_obj.animation_data.nla_tracks)} NLA clips)")


if __name__ == "__main__":
    main()
