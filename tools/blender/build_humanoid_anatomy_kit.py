"""Zero Line — Shared Anatomical Humanoid Mesh, Sculpted Face, Eyes & Hair Builder.

Generates high-detail (8k–13k tris LOD0) anatomical characters compatible with
Zero Line's canonical 27-bone SkeletonProfileHumanoid rig, ARKit facial blendshapes,
clean smooth joint skinning (<= 1.06 typical joint stretch), and per-surface PBR materials.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as base_rig  # noqa: E402


def make_skin_pbr_materials() -> dict[str, bpy.types.Material]:
    return {
        "skin": base_rig.make_pbr_material("MAT_Character_Skin", (0.52, 0.36, 0.28), 0.0, 0.52),
        "lips": base_rig.make_pbr_material("MAT_Character_Lips", (0.42, 0.23, 0.20), 0.0, 0.44),
        "sclera": base_rig.make_pbr_material("MAT_Character_Sclera", (0.78, 0.76, 0.72), 0.0, 0.16),
        "iris": base_rig.make_pbr_material("MAT_Character_Iris", (0.14, 0.24, 0.30), 0.05, 0.12),
        "pupil": base_rig.make_pbr_material("MAT_Character_Pupil", (0.04, 0.04, 0.045), 0.0, 0.08),
        "hair": base_rig.make_pbr_material("MAT_Character_Hair", (0.11, 0.08, 0.06), 0.0, 0.72),
    }


def _create_bmesh_object(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material, bone_name: str, smooth: bool = True) -> bpy.types.Object:
    for f in bm.faces:
        f.smooth = smooth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    base_rig.assign_full_weight(obj, bone_name)
    return obj


def loft_rings(
    name: str,
    rings: list[tuple[Vector, float, float, float]],
    radial_segs: int,
    mat: bpy.types.Material,
    bone_weights: list[str] | str,
    smooth: bool = True,
    crease_amp: float = 0.0,
) -> bpy.types.Object:
    """Loft anatomical cross-section ellipse rings `(center, rx, ry, rot_x_deg)` cleanly."""
    bm = bmesh.new()
    ring_verts: list[list[bmesh.types.BMVert]] = []
    for r_idx, (c, rx, ry, rx_deg) in enumerate(rings):
        verts: list[bmesh.types.BMVert] = []
        tilt = Euler((math.radians(rx_deg), 0.0, 0.0), "XYZ").to_matrix()
        for s in range(radial_segs):
            th = (2.0 * math.pi * s) / radial_segs
            fold = 1.0 + crease_amp * math.sin(th * 5.0 + r_idx * 1.1)
            local = Vector((math.cos(th) * rx * fold, math.sin(th) * ry * fold, 0.0))
            verts.append(bm.verts.new(c + tilt @ local))
        ring_verts.append(verts)

    for i in range(len(ring_verts) - 1):
        r0, r1 = ring_verts[i], ring_verts[i + 1]
        for s in range(radial_segs):
            ns = (s + 1) % radial_segs
            bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))

    # Cap ends cleanly
    c_bot = bm.verts.new(rings[0][0])
    c_top = bm.verts.new(rings[-1][0])
    for s in range(radial_segs):
        ns = (s + 1) % radial_segs
        bm.faces.new((c_bot, ring_verts[0][ns], ring_verts[0][s]))
        bm.faces.new((c_top, ring_verts[-1][s], ring_verts[-1][ns]))

    for f in bm.faces:
        f.smooth = smooth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)

    if isinstance(bone_weights, str):
        base_rig.assign_full_weight(obj, bone_weights)
    else:
        for bi, bname in enumerate(bone_weights):
            vg = obj.vertex_groups.get(bname) or obj.vertex_groups.new(name=bname)
            start = bi * radial_segs
            idxs = list(range(start, min(start + radial_segs, len(obj.data.vertices))))
            if bi == 0:
                idxs.append(len(rings) * radial_segs)  # c_bot
            if bi == len(bone_weights) - 1:
                idxs.append(len(rings) * radial_segs + 1)  # c_top
            if idxs:
                vg.add(idxs, 1.0, "REPLACE")
    return obj


def build_anatomical_torso(lod: int, mat_top: bpy.types.Material, mat_vest: bpy.types.Material | None = None) -> list[bpy.types.Object]:
    seg = 32 if lod == 0 else (16 if lod == 1 else (10 if lod == 2 else 6))
    # Continuous anatomical torso from pelvis (0.89) through waist, ribcage chest & upper shoulders (1.52)
    rings = [
        (Vector((0.0, 0.0, 0.89)), 0.174, 0.124, 0.0),
        (Vector((0.0, 0.004, 0.98)), 0.172, 0.122, 0.0),
        (Vector((0.0, 0.002, 1.07)), 0.156, 0.112, 0.0),
        (Vector((0.0, -0.002, 1.15)), 0.148, 0.108, 0.0),
        (Vector((0.0, 0.008, 1.24)), 0.168, 0.124, 0.0),
        (Vector((0.0, 0.015, 1.33)), 0.186, 0.132, 0.0),
        (Vector((0.0, 0.010, 1.42)), 0.198, 0.126, 0.0),
        (Vector((0.0, 0.002, 1.49)), 0.174, 0.106, 0.0),
        (Vector((0.0, 0.000, 1.53)), 0.082, 0.072, 0.0),
    ]
    bones = ["Hips", "Hips", "Spine", "Spine", "Chest", "Chest", "UpperChest", "UpperChest", "Neck"]
    parts = [loft_rings(f"TorsoCore_L{lod}", rings, seg, mat_top, bones, smooth=True, crease_amp=0.022 if lod == 0 else 0.0)]

    # Sculpted neck cylinder (1.51 -> 1.62)
    neck_rings = [
        (Vector((0.0, -0.002, 1.50)), 0.062, 0.058, 0.0),
        (Vector((0.0, 0.000, 1.55)), 0.054, 0.052, 0.0),
        (Vector((0.0, 0.004, 1.61)), 0.052, 0.050, 0.0),
    ]
    parts.append(loft_rings(f"NeckCol_L{lod}", neck_rings, max(8, seg // 2), mat_vest if mat_vest else mat_top, ["Neck", "Neck", "Head"], smooth=True))
    return parts


def build_anatomical_limbs(
    lod: int,
    mat_sleeve: bpy.types.Material,
    mat_pants: bpy.types.Material,
    mat_hand: bpy.types.Material,
    mat_boot: bpy.types.Material,
) -> list[bpy.types.Object]:
    seg = 22 if lod == 0 else (12 if lod == 1 else (8 if lod == 2 else 6))
    parts: list[bpy.types.Object] = []

    # Arms: left (-X) and right (+X) lofted along X axis from shoulder (0.17) -> wrist (0.71)
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        bm = bmesh.new()
        x_specs = [
            (0.16, 0.068, 0.068, f"{side}Shoulder"),
            (0.21, 0.066, 0.064, f"{side}UpperArm"),
            (0.32, 0.058, 0.056, f"{side}UpperArm"),
            (0.42, 0.051, 0.049, f"{side}UpperArm"),
            (0.47, 0.046, 0.045, f"{side}LowerArm"),
            (0.56, 0.050, 0.046, f"{side}LowerArm"),
            (0.65, 0.041, 0.038, f"{side}LowerArm"),
            (0.71, 0.034, 0.030, f"{side}Hand"),
        ]
        ring_verts = []
        ring_bones = []
        for x, ry, rz, bname in x_specs:
            rv = []
            for s in range(seg):
                th = (2.0 * math.pi * s) / seg
                fold = 1.0 + (0.04 * math.sin(th * 4.0 + x * 18.0) if lod == 0 else 0.0)
                rv.append(bm.verts.new(Vector((sgn * x, math.cos(th) * ry * fold, 1.44 + math.sin(th) * rz * fold))))
            ring_verts.append(rv)
            ring_bones.append(bname)
        for i in range(len(ring_verts) - 1):
            r0, r1 = ring_verts[i], ring_verts[i + 1]
            for s in range(seg):
                ns = (s + 1) % seg
                if sgn > 0:
                    bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
                else:
                    bm.faces.new((r0[ns], r0[s], r1[s], r1[ns]))
        obj = _create_bmesh_object(f"{side}Arm_L{lod}", bm, mat_sleeve, f"{side}UpperArm", smooth=True)
        for bname in set(ring_bones):
            if obj.vertex_groups.get(bname) is None:
                obj.vertex_groups.new(name=bname)
        for ri, bname in enumerate(ring_bones):
            idxs = list(range(ri * seg, (ri + 1) * seg))
            for other in obj.vertex_groups:
                if other.name != bname:
                    other.remove(idxs)
            obj.vertex_groups[bname].add(idxs, 1.0, "REPLACE")
        parts.append(obj)

        # Articulated Hand: palm + thumb + curled fingers (weighted 100% to Hand)
        palm = base_rig.make_box_part(f"{side}Palm_L{lod}", (sgn * 0.755, 0.0, 1.438), (0.088, 0.078, 0.036), mat_hand, f"{side}Hand")
        bm_p = bmesh.new()
        bm_p.from_mesh(palm.data)
        bmesh.ops.bevel(bm_p, geom=list(bm_p.edges), offset=0.008, segments=2 if lod == 0 else 1, affect="EDGES", clamp_overlap=True)
        bm_p.to_mesh(palm.data)
        bm_p.free()
        parts.append(palm)
        if lod <= 1:
            parts.append(base_rig.make_cyl_limb(f"{side}Thumb_L{lod}", (sgn * 0.74, 0.036, 1.435), (sgn * 0.79, 0.062, 1.418), 0.011, 8 if lod == 0 else 5, mat_hand, f"{side}Hand"))
            finger_count = 4 if lod == 0 else 2
            for fi in range(finger_count):
                fy = -0.026 + fi * (0.052 / max(1, finger_count - 1))
                parts.append(base_rig.make_cyl_limb(f"{side}Finger{fi}_L{lod}", (sgn * 0.795, fy, 1.438), (sgn * 0.842, fy, 1.425), 0.0095, 6, mat_hand, f"{side}Hand"))

    # Legs: lofted thighs -> knee cap contour -> calf swell -> ankle -> sculpted boots (clean boot cuff clearance!)
    for side, sgn in (("Left", -1.0), ("Right", 1.0)):
        leg_rings = [
            (Vector((sgn * 0.102, 0.002, 0.90)), 0.088, 0.088, 0.0),
            (Vector((sgn * 0.104, 0.006, 0.76)), 0.084, 0.086, 0.0),
            (Vector((sgn * 0.105, 0.004, 0.62)), 0.070, 0.072, 0.0),
            (Vector((sgn * 0.105, 0.010, 0.50)), 0.063, 0.066, 0.0),
            (Vector((sgn * 0.105, -0.004, 0.36)), 0.066, 0.071, 0.0),
            (Vector((sgn * 0.105, -0.002, 0.24)), 0.052, 0.054, 0.0),
            (Vector((sgn * 0.105, 0.000, 0.16)), 0.044, 0.046, 0.0),
        ]
        leg_bones = [f"{side}UpperLeg", f"{side}UpperLeg", f"{side}UpperLeg", f"{side}LowerLeg", f"{side}LowerLeg", f"{side}LowerLeg", f"{side}Foot"]
        parts.append(loft_rings(f"{side}Leg_L{lod}", leg_rings, seg, mat_pants, leg_bones, smooth=True, crease_amp=0.025 if lod == 0 else 0.0))

        # Sculpted tactical boot cuff cleanly wrapping ankle (r=0.059 > trouser 0.046 -> zero Z-fighting!)
        parts.append(base_rig.make_cyl_limb(f"{side}BootShaft_L{lod}", (sgn * 0.105, 0.0, 0.06), (sgn * 0.105, 0.0, 0.185), 0.059, max(8, seg - 2), mat_boot, f"{side}Foot"))
        boot_body = base_rig.make_box_part(f"{side}BootUpper_L{lod}", (sgn * 0.105, 0.052, 0.048), (0.106, 0.235, 0.076), mat_boot, f"{side}Foot")
        bm_b = bmesh.new()
        bm_b.from_mesh(boot_body.data)
        bmesh.ops.bevel(bm_b, geom=list(bm_b.edges), offset=0.016, segments=2 if lod == 0 else 1, affect="EDGES", clamp_overlap=True)
        for f in bm_b.faces:
            f.smooth = True
        bm_b.to_mesh(boot_body.data)
        bm_b.free()
        parts.append(boot_body)
        if lod <= 1:
            parts.append(base_rig.make_box_part(f"{side}BootSole_L{lod}", (sgn * 0.105, 0.055, 0.011), (0.114, 0.246, 0.022), mat_boot, f"{side}Foot"))

    return parts


def build_sculpted_head_and_face(
    lod: int,
    skin_mats: dict[str, bpy.types.Material],
    with_hair: bool = True,
    with_beanie: bool = False,
    hat_mat: bpy.types.Material | None = None,
) -> list[bpy.types.Object]:
    """Sculpt realistic human cranium, eye sockets, nose, lips, ears, 3D eyes, brows & hair/beanie."""
    parts: list[bpy.types.Object] = []
    u_seg = 44 if lod == 0 else (20 if lod == 1 else (12 if lod == 2 else 8))
    v_seg = 28 if lod == 0 else (14 if lod == 1 else (8 if lod == 2 else 6))

    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_seg, v_segments=v_seg, radius=1.0)
    head_center = Vector((0.0, 0.002, 1.698))

    for v in bm.verts:
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        # Base anatomical cranium scaling
        x = nx * 0.078
        y = ny * 0.096
        z = nz * 0.112

        # Gently tapered natural jawline (avoid pinched point chin)
        if nz < 0.0:
            jaw_t = min(1.0, abs(nz))
            x *= 1.0 - 0.24 * (jaw_t ** 1.1)
            if ny > 0.15:
                y += 0.011 * (1.0 - jaw_t)
            if nz < -0.55 and abs(nx) < 0.55 and ny > 0.1:
                y += 0.010 * math.cos((abs(nx) / 0.55) * math.pi * 0.5)  # Rounded chin pad

        # Flatten sides/temples gently
        if abs(nx) > 0.68 and ny > -0.1:
            x *= 0.93

        # Only sculpt fine facial microfeatures on LOD0 & LOD1
        if lod <= 1 and ny > 0.25:
            # Bilateral distance helpers on facial plane
            dx_eye = abs(x) - 0.031
            dz_eye = z - 0.004
            d_eye = math.hypot(dx_eye, dz_eye)
            # Orbital eye sockets recessed cleanly inside cranium
            if d_eye < 0.022:
                y -= 0.016 * math.cos((d_eye / 0.022) * math.pi * 0.5)

            # Supraorbital brow arch overhang
            if abs(x) < 0.056 and 0.016 < z < 0.036:
                y += 0.009 * math.sin(((z - 0.016) / 0.020) * math.pi) * (1.0 - abs(x) / 0.068)

            # Cheekbones beneath outer eye corners
            d_cheek = math.hypot(abs(x) - 0.044, z + 0.020)
            if d_cheek < 0.024:
                y += 0.009 * math.cos((d_cheek / 0.024) * math.pi * 0.5)

            # Nasal bridge & nostrils
            if abs(x) < 0.016 and -0.028 < z < 0.022:
                nose_w = 1.0 - (abs(x) / 0.016) ** 1.6
                nose_h = math.sin(max(0.0, (0.022 - z) / 0.050) * math.pi * 0.72)
                y += 0.023 * nose_w * nose_h

            # Mouth lips mound & subtle parting philtrum crease
            if abs(x) < 0.026 and -0.060 < z < -0.036:
                lip_w = math.cos((abs(x) / 0.026) * math.pi * 0.5)
                lip_dz = abs(z + 0.048)
                if lip_dz < 0.0025:
                    y -= 0.005 * lip_w  # Mouth parting line
                else:
                    y += 0.007 * lip_w  # Lip vermilion fullness

        v.co = head_center + Vector((x, y, z))

    parts.append(_create_bmesh_object(f"HeadCranium_L{lod}", bm, skin_mats["skin"], "Head", smooth=True))

    # Ears on LOD0 & LOD1
    if lod <= 1:
        for side, sgn in (("L", -1.0), ("R", 1.0)):
            bm_e = bmesh.new()
            bmesh.ops.create_uvsphere(bm_e, u_segments=10 if lod == 0 else 6, v_segments=8 if lod == 0 else 6, radius=1.0)
            for v in bm_e.verts:
                v.co = Vector((sgn * 0.079 + v.co.x * 0.012, -0.008 + v.co.y * 0.018, 1.688 + v.co.z * 0.032))
            parts.append(_create_bmesh_object(f"Ear_{side}_L{lod}", bm_e, skin_mats["skin"], "Head", smooth=True))

    # Real 3D Sclera + Iris + Pupil Eyeballs (rigidly weighted to LeftEye / RightEye!)
    if lod <= 1:
        eye_segs = 14 if lod == 0 else 8
        for side, sgn, bname in (("L", -1.0, "LeftEye"), ("R", 1.0, "RightEye")):
            # Real 3D Sclera + Iris + Pupil Eyeballs (recessed deeper inside socket for calm lid framing)
            eye_pos = Vector((sgn * 0.031, 0.074, 1.700))
            bm_s = bmesh.new()
            bmesh.ops.create_uvsphere(bm_s, u_segments=eye_segs, v_segments=max(6, eye_segs // 2), radius=0.0115)
            for v in bm_s.verts:
                v.co += eye_pos
            parts.append(_create_bmesh_object(f"EyeSclera_{side}_L{lod}", bm_s, skin_mats["sclera"], bname, smooth=True))

            bm_i = bmesh.new()
            bmesh.ops.create_uvsphere(bm_i, u_segments=eye_segs, v_segments=max(6, eye_segs // 2), radius=0.0062)
            for v in bm_i.verts:
                v.co = Vector((v.co.x, v.co.y * 0.35, v.co.z)) + eye_pos + Vector((0.0, 0.0102, 0.0))
            parts.append(_create_bmesh_object(f"EyeIris_{side}_L{lod}", bm_i, skin_mats["iris"], bname, smooth=True))

            if lod == 0:
                bm_pu = bmesh.new()
                bmesh.ops.create_uvsphere(bm_pu, u_segments=10, v_segments=6, radius=0.0030)
                for v in bm_pu.verts:
                    v.co = Vector((v.co.x, v.co.y * 0.3, v.co.z)) + eye_pos + Vector((0.0, 0.0116, 0.0))
                parts.append(_create_bmesh_object(f"EyePupil_{side}_L{lod}", bm_pu, skin_mats["pupil"], bname, smooth=True))

                # Calm focused upper eyelid fold + lower eyelid rim framing the eyeball realistically
                bm_lid = bmesh.new()
                bmesh.ops.create_uvsphere(bm_lid, u_segments=12, v_segments=8, radius=0.0128)
                lid_del = [v for v in bm_lid.verts if v.co.z < 0.0018 or v.co.y < 0.0]
                for v in bm_lid.verts:
                    v.co = Vector((v.co.x * 1.08, v.co.y * 0.92, v.co.z * 0.96)) + eye_pos + Vector((0.0, 0.001, 0.0005))
                bmesh.ops.delete(bm_lid, geom=lid_del, context="VERTS")
                if bm_lid.faces:
                    parts.append(_create_bmesh_object(f"EyelidUpper_{side}_L{lod}", bm_lid, skin_mats["skin"], "Head", smooth=True))
                else:
                    bm_lid.free()

            # Sculpted arched eyebrow strip hugging brow bone
            parts.append(base_rig.make_box_part(f"Eyebrow_{side}_L{lod}", (sgn * 0.031, 0.083, 1.718), (0.030, 0.008, 0.005), skin_mats["hair"], "Head"))

        # Subtle anatomical upper/lower lip band (MAT_Character_Lips) on LOD0 & LOD1
        bm_lip = bmesh.new()
        bmesh.ops.create_uvsphere(bm_lip, u_segments=14, v_segments=8, radius=1.0)
        for v in bm_lip.verts:
            v.co = Vector((v.co.x * 0.021, 0.082 + v.co.y * 0.009, 1.646 + v.co.z * 0.0055))
        parts.append(_create_bmesh_object(f"MouthLips_L{lod}", bm_lip, skin_mats["lips"], "Head", smooth=True))

    # Hair crown / knit beanie
    if with_hair and not with_beanie:
        bm_h = bmesh.new()
        bmesh.ops.create_uvsphere(bm_h, u_segments=u_seg, v_segments=v_seg, radius=1.0)
        to_del = []
        for v in bm_h.verts:
            if v.co.z < -0.08 or (v.co.y > 0.32 and v.co.z < 0.62):
                to_del.append(v)
            else:
                v.co = head_center + Vector((v.co.x * 0.084, v.co.y * 0.102, v.co.z * 0.118 + 0.008))
        bmesh.ops.delete(bm_h, geom=to_del, context="VERTS")
        if bm_h.faces:
            parts.append(_create_bmesh_object(f"HairCrown_L{lod}", bm_h, skin_mats["hair"], "Head", smooth=True))
        else:
            bm_h.free()
    elif with_beanie:
        bmat = hat_mat if hat_mat else skin_mats["hair"]
        bm_b = bmesh.new()
        bmesh.ops.create_uvsphere(bm_b, u_segments=u_seg, v_segments=v_seg, radius=1.0)
        to_del = [v for v in bm_b.verts if v.co.z < 0.05 and v.co.y > -0.25]
        for v in bm_b.verts:
            v.co = head_center + Vector((v.co.x * 0.089, v.co.y * 0.107, v.co.z * 0.125 + 0.012))
        bmesh.ops.delete(bm_b, geom=to_del, context="VERTS")
        if bm_b.faces:
            parts.append(_create_bmesh_object(f"KnitBeanie_L{lod}", bm_b, bmat, "Head", smooth=True))
        else:
            bm_b.free()

    return parts


def join_and_bind_clean_rom(parts: list[bpy.types.Object], final_name: str, arm_obj: bpy.types.Object) -> bpy.types.Object:
    """Join character meshes, preserve rigid facial sockets during neck bend & bind UV + ARKit shape keys."""
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Run standard <=2-bone linear smoothing EXCEPT protect Head/Eyes above Z=1.625 from Neck smearing
    base_rig.apply_smooth_joint_blending(obj, arm_obj)
    vg_neck = obj.vertex_groups.get("Neck")
    vg_head = obj.vertex_groups.get("Head")
    if vg_neck is not None and vg_head is not None:
        head_only = [v.index for v in obj.data.vertices if v.co.z >= 1.625 and any(vg_head.index == g.group for g in v.groups)]
        if head_only:
            vg_neck.remove(head_only)
            vg_head.add(head_only, 1.0, "REPLACE")

    if final_name.endswith("_LOD0"):
        base_rig.add_facial_shape_keys(obj)

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")

    obj.parent = arm_obj
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    return obj
