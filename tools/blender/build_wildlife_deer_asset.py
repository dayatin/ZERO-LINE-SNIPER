"""Zero Line — Rigged Boreal Red Deer / Stag (chr_wildlife_deer_v1) Blender Builder.

Creates editable art-source/characters/chr_wildlife_deer_v1.blend:
  - Sculpted anatomical quadruped stag (~1.26 m shoulder height, ~1.84 m length)
    built from multi-ring lofted BMesh anatomy (barrel chest, slender flanks,
    arched neck, sculpted muzzle, cupped ears, forked antlers, hooves, white tail)
  - 22-bone quadruped armature with normalized <=2-bone joint blending
  - 5 cyclic/posed NLA animation clips exported cleanly for Godot AnimationPlayer:
    Idle_Graze, Walk_Forage, Trot_Alert, Alert_Stare, Flee_Gallop
  - LOD0 (2,800-4,200 tris), LOD1 (~1,150 tris), LOD2 (~420 tris) + WildlifeDeer_COL
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as rig_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build rigged boreal deer/stag character.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _assign_loop_uv_and_col(bm: bmesh.types.BMesh, f: bmesh.types.BMFace, uvs: list[tuple[float, float]], col_val: tuple[float, float, float, float]) -> None:
    uv_layer = bm.loops.layers.uv.verify()
    col_layer = bm.loops.layers.color.verify()
    for i, loop in enumerate(f.loops):
        loop[uv_layer].uv = uvs[i]
        loop[col_layer] = col_val


def _add_lofted_tube(
    name: str,
    profile_rings: list[tuple[Vector, float, float, str]],
    segs: int,
    mat: bpy.types.Material,
    forward_axis: Vector = Vector((0.0, 1.0, 0.0)),
    cap_ends: bool = True,
) -> bpy.types.Object:
    """Create sculpted elliptical mesh rings oriented cleanly along each segment with direct vertex-group assignment."""
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    bm.loops.layers.color.new("Col")
    rings_verts: list[list[bmesh.types.BMVert]] = []
    ring_bones: list[str] = []

    n_rings = len(profile_rings)
    for r_i, (center, rx, rz, bone_name) in enumerate(profile_rings):
        if n_rings > 1:
            if r_i == 0:
                tangent = (profile_rings[1][0] - center).normalized()
            elif r_i == n_rings - 1:
                tangent = (center - profile_rings[r_i - 1][0]).normalized()
            else:
                tangent = (profile_rings[r_i + 1][0] - profile_rings[r_i - 1][0]).normalized()
        else:
            tangent = forward_axis.normalized()

        world_x = Vector((1.0, 0.0, 0.0))
        side_x = world_x if abs(tangent.dot(world_x)) < 0.9 else Vector((0.0, 1.0, 0.0))
        up_axis = side_x.cross(tangent).normalized()
        side_axis = tangent.cross(up_axis).normalized()

        ring: list[bmesh.types.BMVert] = []
        for s in range(segs):
            ang = (float(s) / float(segs)) * math.tau
            pt = center + side_axis * (math.cos(ang) * rx) + up_axis * (math.sin(ang) * rz)
            ring.append(bm.verts.new(pt))
        rings_verts.append(ring)
        ring_bones.append(bone_name)

    for r_i in range(n_rings - 1):
        v0 = r_i / max(n_rings - 1, 1)
        v1 = (r_i + 1) / max(n_rings - 1, 1)
        for s in range(segs):
            sn = (s + 1) % segs
            u0 = s / float(segs)
            u1 = (s + 1) / float(segs)
            f = bm.faces.new((rings_verts[r_i][s], rings_verts[r_i][sn], rings_verts[r_i + 1][sn], rings_verts[r_i + 1][s]))
            f.smooth = True
            _assign_loop_uv_and_col(bm, f, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], (0.95, 0.95, 0.95, 1.0))

    if cap_ends:
        f_start = bm.faces.new(list(reversed(rings_verts[0])))
        f_start.smooth = True
        _assign_loop_uv_and_col(bm, f_start, [(0.5 + 0.4 * math.cos(i / segs * math.tau), 0.5 + 0.4 * math.sin(i / segs * math.tau)) for i in range(segs)], (0.85, 0.85, 0.85, 1.0))
        f_end = bm.faces.new(rings_verts[-1])
        f_end.smooth = True
        _assign_loop_uv_and_col(bm, f_end, [(0.5 + 0.4 * math.cos(i / segs * math.tau), 0.5 + 0.4 * math.sin(i / segs * math.tau)) for i in range(segs)], (0.85, 0.85, 0.85, 1.0))

    bm.verts.index_update()
    ring_indices: list[list[int]] = [[v.index for v in ring] for ring in rings_verts]
    bm.normal_update()
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for r_i, v_idxs in enumerate(ring_indices):
        vg = obj.vertex_groups.get(ring_bones[r_i]) or obj.vertex_groups.new(name=ring_bones[r_i])
        vg.add(v_idxs, 1.0, "REPLACE")
    return obj


def create_deer_armature() -> bpy.types.Object:
    bpy.ops.object.armature_add(enter_editmode=True, location=(0.0, 0.0, 0.0))
    arm_obj = bpy.context.active_object
    arm_obj.name = "WildlifeDeer_Rig"
    arm_data = arm_obj.data
    arm_data.name = "WildlifeDeer_Skeleton"
    for b in list(arm_data.edit_bones):
        arm_data.edit_bones.remove(b)

    def add_bone(bname: str, head: tuple[float, float, float], tail: tuple[float, float, float], parent: bpy.types.EditBone | None = None, connected: bool = False) -> bpy.types.EditBone:
        eb = arm_data.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        eb.parent = parent
        eb.use_connect = connected
        return eb

    pelvis = add_bone("Pelvis", (0.0, -0.34, 1.04), (0.0, -0.14, 1.06))
    spine_mid = add_bone("SpineMid", (0.0, -0.14, 1.06), (0.0, 0.14, 1.08), pelvis, True)
    chest = add_bone("Chest", (0.0, 0.14, 1.08), (0.0, 0.42, 1.16), spine_mid, True)
    neck_low = add_bone("NeckLower", (0.0, 0.42, 1.16), (0.0, 0.56, 1.38), chest, True)
    neck_up = add_bone("NeckUpper", (0.0, 0.56, 1.38), (0.0, 0.64, 1.56), neck_low, True)
    head = add_bone("Head", (0.0, 0.64, 1.56), (0.0, 0.86, 1.50), neck_up, True)
    add_bone("EarL", (-0.06, 0.63, 1.60), (-0.15, 0.58, 1.72), head)
    add_bone("EarR", (0.06, 0.63, 1.60), (0.15, 0.58, 1.72), head)
    add_bone("Tail", (0.0, -0.44, 1.06), (0.0, -0.58, 0.94), pelvis)

    for side, sgn in (("L", -1.0), ("R", 1.0)):
        f_sh = add_bone(f"FrontShoulder{side}", (sgn * 0.12, 0.36, 1.12), (sgn * 0.14, 0.34, 0.88), chest)
        f_up = add_bone(f"FrontUpperLeg{side}", (sgn * 0.14, 0.34, 0.88), (sgn * 0.13, 0.36, 0.54), f_sh, True)
        f_lo = add_bone(f"FrontLowerLeg{side}", (sgn * 0.13, 0.36, 0.54), (sgn * 0.12, 0.36, 0.12), f_up, True)
        add_bone(f"FrontHoof{side}", (sgn * 0.12, 0.36, 0.12), (sgn * 0.12, 0.42, 0.0), f_lo, True)

        r_th = add_bone(f"RearThigh{side}", (sgn * 0.13, -0.34, 1.02), (sgn * 0.14, -0.30, 0.64), pelvis)
        r_lo = add_bone(f"RearLowerLeg{side}", (sgn * 0.14, -0.30, 0.64), (sgn * 0.13, -0.44, 0.36), r_th, True)
        r_hk = add_bone(f"RearHock{side}", (sgn * 0.13, -0.44, 0.36), (sgn * 0.12, -0.40, 0.10), r_lo, True)
        add_bone(f"RearHoof{side}", (sgn * 0.12, -0.40, 0.10), (sgn * 0.12, -0.34, 0.0), r_hk, True)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def build_deer_lod(
    lod: int,
    mat_coat: bpy.types.Material,
    mat_belly: bpy.types.Material,
    mat_antler: bpy.types.Material,
    mat_dark: bpy.types.Material,
) -> list[bpy.types.Object]:
    t_seg = 24 if lod == 0 else (12 if lod == 1 else 8)
    l_seg = 16 if lod == 0 else (8 if lod == 1 else 6)
    parts: list[bpy.types.Object] = []

    # Sculpted barrel chest -> slim waist -> arched rump (multi-ring smooth contour for 2,800-4,200 tris LOD0)
    torso_rings = [
        (Vector((0.0, -0.46, 1.00)), 0.08, 0.10, "Pelvis"),
        (Vector((0.0, -0.36, 1.03)), 0.15, 0.20, "Pelvis"),
        (Vector((0.0, -0.22, 1.04)), 0.16, 0.21, "Pelvis"),
        (Vector((0.0, -0.06, 1.04)), 0.15, 0.20, "SpineMid"),
        (Vector((0.0, 0.10, 1.06)), 0.17, 0.22, "Chest"),
        (Vector((0.0, 0.26, 1.10)), 0.18, 0.25, "Chest"),
        (Vector((0.0, 0.38, 1.14)), 0.16, 0.23, "Chest"),
        (Vector((0.0, 0.46, 1.18)), 0.13, 0.18, "NeckLower"),
    ]
    parts.append(_add_lofted_tube(f"Torso_L{lod}", torso_rings, t_seg, mat_coat))

    # Graceful winter-maned neck
    neck_rings = [
        (Vector((0.0, 0.41, 1.17)), 0.125, 0.165, "NeckLower"),
        (Vector((0.0, 0.48, 1.28)), 0.105, 0.140, "NeckLower"),
        (Vector((0.0, 0.54, 1.39)), 0.090, 0.118, "NeckUpper"),
        (Vector((0.0, 0.60, 1.49)), 0.080, 0.100, "NeckUpper"),
        (Vector((0.0, 0.64, 1.56)), 0.074, 0.088, "NeckUpper"),
    ]
    parts.append(_add_lofted_tube(f"Neck_L{lod}", neck_rings, max(10, t_seg - 4), mat_coat))

    # Cream-buff ventral chest/throat apron & white rump flag
    parts.append(_add_lofted_tube(
        f"ThroatBelly_L{lod}",
        [
            (Vector((0.0, 0.48, 1.24)), 0.08, 0.09, "NeckLower"),
            (Vector((0.0, 0.30, 0.94)), 0.11, 0.09, "Chest"),
            (Vector((0.0, -0.18, 0.91)), 0.09, 0.07, "SpineMid"),
        ],
        8 if lod <= 1 else 6,
        mat_belly,
    ))
    parts.append(_add_lofted_tube(
        f"Tail_L{lod}",
        [
            (Vector((0.0, -0.45, 1.06)), 0.045, 0.055, "Tail"),
            (Vector((0.0, -0.54, 1.00)), 0.038, 0.048, "Tail"),
            (Vector((0.0, -0.59, 0.93)), 0.014, 0.018, "Tail"),
        ],
        6,
        mat_belly,
    ))

    # Sculpted stag cranium + tapered muzzle + wet dark nose
    head_rings = [
        (Vector((0.0, 0.61, 1.56)), 0.075, 0.088, "Head"),
        (Vector((0.0, 0.70, 1.56)), 0.082, 0.092, "Head"),
        (Vector((0.0, 0.78, 1.53)), 0.055, 0.062, "Head"),
        (Vector((0.0, 0.87, 1.49)), 0.036, 0.042, "Head"),
    ]
    parts.append(_add_lofted_tube(f"Head_L{lod}", head_rings, max(8, t_seg - 2), mat_coat))
    parts.append(_add_lofted_tube(
        f"Nose_L{lod}",
        [(Vector((0.0, 0.86, 1.495)), 0.034, 0.038, "Head"), (Vector((0.0, 0.90, 1.485)), 0.020, 0.024, "Head")],
        6,
        mat_dark,
    ))

    # Cupped alert deer ears & multi-tine antlers on LOD0/LOD1
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        parts.append(_add_lofted_tube(
            f"Ear{side}_L{lod}",
            [
                (Vector((sgn * 0.06, 0.62, 1.60)), 0.018, 0.022, f"Ear{side}"),
                (Vector((sgn * 0.12, 0.59, 1.67)), 0.030, 0.016, f"Ear{side}"),
                (Vector((sgn * 0.16, 0.57, 1.73)), 0.008, 0.006, f"Ear{side}"),
            ],
            6,
            mat_coat,
        ))
        if lod <= 1:
            beam = [
                (Vector((sgn * 0.04, 0.65, 1.63)), 0.018, 0.018, "Head"),
                (Vector((sgn * 0.11, 0.61, 1.77)), 0.014, 0.014, "Head"),
                (Vector((sgn * 0.20, 0.54, 1.92)), 0.011, 0.011, "Head"),
                (Vector((sgn * 0.24, 0.58, 2.08)), 0.006, 0.006, "Head"),
            ]
            parts.append(_add_lofted_tube(f"AntlerMain{side}_L{lod}", beam, 6, mat_antler))
            if lod == 0:
                parts.append(_add_lofted_tube(
                    f"AntlerBrow{side}",
                    [(Vector((sgn * 0.10, 0.62, 1.75)), 0.011, 0.011, "Head"), (Vector((sgn * 0.12, 0.77, 1.84)), 0.005, 0.005, "Head")],
                    5,
                    mat_antler,
                ))
                parts.append(_add_lofted_tube(
                    f"AntlerCrown{side}",
                    [(Vector((sgn * 0.20, 0.55, 1.91)), 0.009, 0.009, "Head"), (Vector((sgn * 0.16, 0.69, 2.04)), 0.004, 0.004, "Head")],
                    5,
                    mat_antler,
                ))

        # Front limbs anchored deeply inside Chest muscle core (zero shoulder separation during gallop)
        parts.append(_add_lofted_tube(
            f"FrontLeg{side}_L{lod}",
            [
                (Vector((sgn * 0.05, 0.34, 1.12)), 0.105, 0.130, "Chest"),
                (Vector((sgn * 0.12, 0.35, 1.02)), 0.078, 0.096, f"FrontShoulder{side}"),
                (Vector((sgn * 0.14, 0.34, 0.86)), 0.056, 0.068, f"FrontShoulder{side}"),
                (Vector((sgn * 0.13, 0.36, 0.68)), 0.044, 0.050, f"FrontUpperLeg{side}"),
                (Vector((sgn * 0.13, 0.36, 0.54)), 0.036, 0.042, f"FrontUpperLeg{side}"),
                (Vector((sgn * 0.12, 0.36, 0.32)), 0.028, 0.032, f"FrontLowerLeg{side}"),
                (Vector((sgn * 0.12, 0.36, 0.11)), 0.025, 0.028, f"FrontLowerLeg{side}"),
            ],
            l_seg,
            mat_coat,
        ))
        parts.append(_add_lofted_tube(
            f"FrontHoof{side}_L{lod}",
            [(Vector((sgn * 0.12, 0.36, 0.11)), 0.027, 0.030, f"FrontHoof{side}"), (Vector((sgn * 0.12, 0.40, 0.0)), 0.030, 0.034, f"FrontHoof{side}")],
            8 if lod == 0 else 6,
            mat_dark,
        ))

        # Rear muscular haunch anchored deep in Pelvis + angled hock + hoof (zero hip detachment)
        parts.append(_add_lofted_tube(
            f"RearLeg{side}_L{lod}",
            [
                (Vector((sgn * 0.05, -0.32, 1.03)), 0.120, 0.145, "Pelvis"),
                (Vector((sgn * 0.12, -0.34, 0.96)), 0.095, 0.118, f"RearThigh{side}"),
                (Vector((sgn * 0.14, -0.30, 0.72)), 0.064, 0.078, f"RearThigh{side}"),
                (Vector((sgn * 0.13, -0.44, 0.38)), 0.038, 0.046, f"RearLowerLeg{side}"),
                (Vector((sgn * 0.12, -0.40, 0.22)), 0.028, 0.032, f"RearHock{side}"),
                (Vector((sgn * 0.12, -0.39, 0.10)), 0.026, 0.028, f"RearHock{side}"),
            ],
            l_seg,
            mat_coat,
        ))
        parts.append(_add_lofted_tube(
            f"RearHoof{side}_L{lod}",
            [(Vector((sgn * 0.12, -0.39, 0.10)), 0.027, 0.030, f"RearHoof{side}"), (Vector((sgn * 0.12, -0.35, 0.0)), 0.030, 0.034, f"RearHoof{side}")],
            8 if lod == 0 else 6,
            mat_dark,
        ))

    return parts


def apply_quadruped_joint_blending(mesh_obj: bpy.types.Object, arm_obj: bpy.types.Object) -> None:
    pairs = [
        ("Pelvis", "SpineMid"), ("SpineMid", "Chest"), ("Chest", "NeckLower"), ("NeckLower", "NeckUpper"),
        ("NeckUpper", "Head"), ("Head", "EarL"), ("Head", "EarR"), ("Pelvis", "Tail"),
        ("Chest", "FrontShoulderL"), ("FrontShoulderL", "FrontUpperLegL"), ("FrontUpperLegL", "FrontLowerLegL"), ("FrontLowerLegL", "FrontHoofL"),
        ("Chest", "FrontShoulderR"), ("FrontShoulderR", "FrontUpperLegR"), ("FrontUpperLegR", "FrontLowerLegR"), ("FrontLowerLegR", "FrontHoofR"),
        ("Pelvis", "RearThighL"), ("RearThighL", "RearLowerLegL"), ("RearLowerLegL", "RearHockL"), ("RearHockL", "RearHoofL"),
        ("Pelvis", "RearThighR"), ("RearThighR", "RearLowerLegR"), ("RearLowerLegR", "RearHockR"), ("RearHockR", "RearHoofR"),
    ]
    bones = arm_obj.data.bones
    vg_idx_to_name = {vg.index: vg.name for vg in mesh_obj.vertex_groups}
    vg_name_to_group = {vg.name: vg for vg in mesh_obj.vertex_groups}
    radius = 0.12
    for v in mesh_obj.data.vertices:
        primary = ""
        best_w = -1.0
        for g in v.groups:
            bn = vg_idx_to_name.get(g.group, "")
            if bn in bones and g.weight > best_w:
                best_w = g.weight
                primary = bn
        if not primary:
            continue
        partner = ""
        best_d = radius
        for a, b in pairs:
            other = b if a == primary else (a if b == primary else "")
            if not other or b not in bones:
                continue
            d = (v.co - bones[b].head_local).length
            if d < best_d:
                best_d = d
                partner = other
        if partner and partner in vg_name_to_group:
            blend = 0.28 * (1.0 - best_d / radius)
            if blend > 0.01:
                for g in list(v.groups):
                    nm = vg_idx_to_name.get(g.group, "")
                    if nm and nm not in (primary, partner):
                        vg_name_to_group[nm].remove([v.index])
                vg_name_to_group[primary].add([v.index], 1.0 - blend, "REPLACE")
                vg_name_to_group[partner].add([v.index], blend, "REPLACE")


def key_deer_pose(arm: bpy.types.Object, frame: int, locs: dict, rots: dict) -> None:
    for b in arm.pose.bones:
        b.rotation_mode = "XYZ"
        b.location = Vector(locs.get(b.name, (0.0, 0.0, 0.0)))
        b.rotation_euler = Euler(tuple(math.radians(a) for a in rots.get(b.name, (0.0, 0.0, 0.0))), "XYZ")
        b.keyframe_insert(data_path="location", frame=frame)
        b.keyframe_insert(data_path="rotation_euler", frame=frame)


def build_deer_clip(arm: bpy.types.Object, name: str, keyframes: list[tuple[int, dict, dict]], track_start_frame: int = 0) -> None:
    act = bpy.data.actions.new(name=name)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    for f, locs, rots in keyframes:
        key_deer_pose(arm, f, locs, rots)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name=name, start=track_start_frame + keyframes[0][0], action=act)
    strip.name = name
    if track_start_frame > 0:
        strip.extrapolation = "NOTHING"
    arm.animation_data.action = None


def build_deer_clips(arm: bpy.types.Object) -> None:
    # Alert_Stare evaluates cleanly at frame 1; remaining NLA clips sit at offset frames so frame 1 stays unstacked
    build_deer_clips_list = [
        ("Alert_Stare", 0, [
            (0, {}, {"NeckLower": (10, 0, 0), "Head": (4, -14, 0), "EarL": (10, 0, -8), "EarR": (10, 0, 8), "Tail": (16, 0, 0)}),
            (24, {}, {"NeckLower": (10, 0, 0), "Head": (4, 14, 0), "EarL": (10, 0, -4), "EarR": (10, 0, 4), "Tail": (16, 0, 0)}),
            (48, {}, {"NeckLower": (10, 0, 0), "Head": (4, -14, 0), "EarL": (10, 0, -8), "EarR": (10, 0, 8), "Tail": (16, 0, 0)}),
        ]),
        ("Idle_Graze", 60, [
            (0, {}, {"NeckLower": (-48, 0, 0), "NeckUpper": (-26, 0, 0), "Head": (18, 0, 0), "EarL": (0, 6, 0)}),
            (25, {}, {"NeckLower": (-52, -4, 0), "NeckUpper": (-28, 3, 0), "Head": (24, -6, 0), "Tail": (-8, 0, 12)}),
            (50, {}, {"NeckLower": (-48, 0, 0), "NeckUpper": (-26, 0, 0), "Head": (18, 0, 0), "EarL": (0, 6, 0)}),
        ]),
        ("Walk_Forage", 120, [
            (0, {}, {"NeckLower": (-12, 0, 0), "Head": (8, 0, 0), "FrontUpperLegL": (22, 0, 0), "FrontLowerLegL": (-26, 0, 0), "RearThighR": (-20, 0, 0), "FrontUpperLegR": (-14, 0, 0), "RearThighL": (14, 0, 0)}),
            (15, {}, {"NeckLower": (-16, 0, 0), "Head": (10, 0, 0), "FrontUpperLegL": (-14, 0, 0), "RearThighR": (16, 0, 0), "FrontUpperLegR": (22, 0, 0), "FrontLowerLegR": (-26, 0, 0), "RearThighL": (-20, 0, 0)}),
            (30, {}, {"NeckLower": (-12, 0, 0), "Head": (8, 0, 0), "FrontUpperLegL": (22, 0, 0), "FrontLowerLegL": (-26, 0, 0), "RearThighR": (-20, 0, 0), "FrontUpperLegR": (-14, 0, 0), "RearThighL": (14, 0, 0)}),
        ]),
        ("Trot_Alert", 180, [
            (0, {"Pelvis": (0, 0, 0.03)}, {"NeckLower": (10, 0, 0), "Head": (2, 0, 0), "FrontUpperLegL": (34, 0, 0), "FrontLowerLegL": (-40, 0, 0), "RearThighR": (-32, 0, 0), "FrontUpperLegR": (-22, 0, 0), "RearThighL": (22, 0, 0)}),
            (10, {"Pelvis": (0, 0, -0.02)}, {"NeckLower": (8, 0, 0), "Head": (4, 0, 0), "FrontUpperLegL": (-22, 0, 0), "RearThighR": (22, 0, 0), "FrontUpperLegR": (34, 0, 0), "FrontLowerLegR": (-40, 0, 0), "RearThighL": (-32, 0, 0)}),
            (20, {"Pelvis": (0, 0, 0.03)}, {"NeckLower": (10, 0, 0), "Head": (2, 0, 0), "FrontUpperLegL": (34, 0, 0), "FrontLowerLegL": (-40, 0, 0), "RearThighR": (-32, 0, 0), "FrontUpperLegR": (-22, 0, 0), "RearThighL": (22, 0, 0)}),
        ]),
        ("Flee_Gallop", 240, [
            (0, {"Pelvis": (0, 0, 0.12)}, {"SpineMid": (12, 0, 0), "Chest": (8, 0, 0), "NeckLower": (12, 0, 0), "FrontUpperLegL": (40, 0, 0), "FrontUpperLegR": (36, 0, 0), "RearThighL": (-36, 0, 0), "RearThighR": (-32, 0, 0), "Tail": (58, 0, 0)}),
            (8, {"Pelvis": (0, 0, -0.04)}, {"SpineMid": (-14, 0, 0), "Chest": (-8, 0, 0), "NeckLower": (6, 0, 0), "FrontUpperLegL": (-32, 0, 0), "FrontUpperLegR": (-28, 0, 0), "RearThighL": (34, 0, 0), "RearThighR": (30, 0, 0), "Tail": (64, 0, 0)}),
            (16, {"Pelvis": (0, 0, 0.12)}, {"SpineMid": (12, 0, 0), "Chest": (8, 0, 0), "NeckLower": (12, 0, 0), "FrontUpperLegL": (40, 0, 0), "FrontUpperLegR": (36, 0, 0), "RearThighL": (-36, 0, 0), "RearThighR": (-32, 0, 0), "Tail": (58, 0, 0)}),
        ]),
    ]
    for clip_name, start_off, kfs in build_deer_clips_list:
        build_deer_clip(arm, clip_name, kfs, start_off)


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_coat = rig_lib.make_pbr_material("MAT_Deer_WinterCoat", (0.19, 0.11, 0.055), metallic=0.0, roughness=0.84)
    mat_belly = rig_lib.make_pbr_material("MAT_Deer_CreamBelly", (0.50, 0.43, 0.32), metallic=0.0, roughness=0.88)
    mat_antler = rig_lib.make_pbr_material("MAT_Deer_AntlerIvory", (0.48, 0.42, 0.31), metallic=0.0, roughness=0.62)
    mat_dark = rig_lib.make_pbr_material("MAT_Deer_HoofNose", (0.045, 0.042, 0.040), metallic=0.05, roughness=0.38)

    arm_obj = create_deer_armature()
    for lod in (0, 1, 2):
        parts = build_deer_lod(lod, mat_coat, mat_belly, mat_antler, mat_dark)
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        obj = bpy.context.active_object
        obj.name = f"WildlifeDeer_LOD{lod}"
        apply_quadruped_joint_blending(obj, arm_obj)
        obj.parent = arm_obj
        mod = obj.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = arm_obj

    build_deer_clips(arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.05, 0.85))
    col = bpy.context.active_object
    col.name = "WildlifeDeer_COL"
    col.scale = (0.44, 1.35, 1.25)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WILDLIFE DEER: {out_path}")


if __name__ == "__main__":
    main()
