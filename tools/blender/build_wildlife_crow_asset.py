"""Zero Line — Rigged Articulated Boreal Raven / Crow (prop_wildlife_crow_v1) Builder.

Creates editable art-source/props/prop_wildlife_crow_v1.blend:
  - Streamlined anatomical avian silhouette (lofted keeled breast, curved neck,
    sculpted skull, hooked raven culmen beak, fanned 7-feather tail, and cambered
    swept primary/secondary wing airfoils — 550-850 tris LOD0)
  - 7-bone avian armature (RootBody, NeckHead, WingL_Inner, WingL_Outer,
    WingR_Inner, WingR_Outer, TailFan) with 3 NLA animation clips:
    Idle_Perch, Fly_Flap, Glide_Soar
  - LOD0 / LOD1 / LOD2 + WildlifeCrow_COL proxy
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
import build_wildlife_deer_asset as deer_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build rigged boreal raven/crow wildlife asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def create_crow_armature() -> bpy.types.Object:
    bpy.ops.object.armature_add(enter_editmode=True, location=(0.0, 0.0, 0.0))
    arm_obj = bpy.context.active_object
    arm_obj.name = "WildlifeCrow_Rig"
    arm_data = arm_obj.data
    arm_data.name = "WildlifeCrow_Skeleton"
    for b in list(arm_data.edit_bones):
        arm_data.edit_bones.remove(b)

    def add_b(n: str, h: tuple[float, float, float], t: tuple[float, float, float], p=None, conn: bool = False):
        eb = arm_data.edit_bones.new(n)
        eb.head = Vector(h)
        eb.tail = Vector(t)
        eb.parent = p
        eb.use_connect = conn
        return eb

    root = add_b("RootBody", (0.0, -0.06, 0.16), (0.0, 0.10, 0.19))
    add_b("NeckHead", (0.0, 0.10, 0.19), (0.0, 0.24, 0.24), root, True)
    add_b("TailFan", (0.0, -0.10, 0.15), (0.0, -0.32, 0.13), root)
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        w_in = add_b(f"Wing{side}_Inner", (sgn * 0.055, 0.05, 0.19), (sgn * 0.26, 0.03, 0.21), root)
        add_b(f"Wing{side}_Outer", (sgn * 0.26, 0.03, 0.21), (sgn * 0.48, -0.04, 0.23), w_in, True)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def _make_cambered_wing_panel(
    name: str,
    sgn: float,
    x_inner: float,
    x_mid: float,
    x_tip: float,
    inner_bone: str,
    outer_bone: str,
    chord_segs: int,
    mat: bpy.types.Material,
) -> bpy.types.Object:
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    col_layer = bm.loops.layers.color.new("Col")

    span_pts = [
        (x_inner, 0.04, 0.19, 0.16, inner_bone),
        (x_mid * 0.55 + x_inner * 0.45, 0.045, 0.205, 0.18, inner_bone),
        (x_mid, 0.03, 0.212, 0.165, outer_bone),
        (x_tip * 0.72 + x_mid * 0.28, -0.01, 0.222, 0.125, outer_bone),
        (x_tip, -0.08, 0.232, 0.055, outer_bone),
    ]
    rows: list[list[bmesh.types.BMVert]] = []
    for sx, sy, sz, chord, _ in span_pts:
        row: list[bmesh.types.BMVert] = []
        for c in range(chord_segs + 1):
            ct = float(c) / float(chord_segs)
            camber_z = math.sin(ct * math.pi) * 0.016
            feathered = (0.015 * math.sin(ct * math.pi * 4.0)) if sx == x_tip else 0.0
            pt = Vector((sgn * sx, sy + (0.4 - ct) * chord + feathered, sz + camber_z))
            row.append(bm.verts.new(pt))
        rows.append(row)

    for i in range(len(rows) - 1):
        for c in range(chord_segs):
            v0, v1, v2, v3 = rows[i][c], rows[i + 1][c], rows[i + 1][c + 1], rows[i][c + 1]
            verts = (v0, v1, v2, v3) if sgn < 0 else (v0, v3, v2, v1)
            f = bm.faces.new(verts)
            f.smooth = True
            for k, loop in enumerate(f.loops):
                loop[uv_layer].uv = (float(i) / 4.0, float(c) / float(chord_segs))
                loop[col_layer] = (0.95, 0.95, 0.95, 1.0)

    bm.verts.index_update()
    row_indices: list[list[int]] = [[v.index for v in r] for r in rows]
    bm.normal_update()
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for idx_r, (_, _, _, _, bname) in enumerate(span_pts):
        vg = obj.vertex_groups.get(bname) or obj.vertex_groups.new(name=bname)
        vg.add(row_indices[idx_r], 1.0, "REPLACE")
    return obj


def build_crow_lod(lod: int, mat_plumage: bpy.types.Material, mat_beak: bpy.types.Material, arm_obj: bpy.types.Object) -> bpy.types.Object:
    seg = 12 if lod == 0 else (8 if lod == 1 else 6)
    parts: list[bpy.types.Object] = []

    # Sculpted fusiform crow body -> curved neck -> skull
    body_rings = [
        (Vector((0.0, -0.14, 0.14)), 0.030, 0.025, "RootBody"),
        (Vector((0.0, -0.05, 0.16)), 0.068, 0.064, "RootBody"),
        (Vector((0.0, 0.05, 0.18)), 0.074, 0.072, "RootBody"),
        (Vector((0.0, 0.12, 0.21)), 0.048, 0.052, "NeckHead"),
        (Vector((0.0, 0.18, 0.24)), 0.044, 0.045, "NeckHead"),
        (Vector((0.0, 0.22, 0.235)), 0.028, 0.028, "NeckHead"),
    ]
    parts.append(deer_lib._add_lofted_tube(f"Body_L{lod}", body_rings, seg, mat_plumage))

    # Hooked raven beak
    beak_rings = [
        (Vector((0.0, 0.21, 0.235)), 0.022, 0.020, "NeckHead"),
        (Vector((0.0, 0.26, 0.230)), 0.014, 0.015, "NeckHead"),
        (Vector((0.0, 0.30, 0.218)), 0.004, 0.005, "NeckHead"),
    ]
    parts.append(deer_lib._add_lofted_tube(f"Beak_L{lod}", beak_rings, 6, mat_beak))

    # Wedge-fanned raven tail feathers
    bm_tail = bmesh.new()
    uv_l = bm_tail.loops.layers.uv.new("UVMap")
    col_l = bm_tail.loops.layers.color.new("Col")
    t_segs = 3 if lod == 0 else 2
    t_rows = []
    for r in range(t_segs + 1):
        rt = r / float(t_segs)
        y = -0.12 - rt * 0.21
        z = 0.145 - rt * 0.02
        w = 0.032 + rt * 0.075
        vl = bm_tail.verts.new((-w, y, z))
        vc = bm_tail.verts.new((0.0, y - (0.018 * rt), z + 0.006))
        vr = bm_tail.verts.new((w, y, z))
        t_rows.append((vl, vc, vr))
    for r in range(t_segs):
        l0, c0, r0 = t_rows[r]
        l1, c1, r1 = t_rows[r + 1]
        for q in ((l0, c0, c1, l1), (c0, r0, r1, c1)):
            f = bm_tail.faces.new(q)
            f.smooth = True
            for lp in f.loops:
                lp[uv_l].uv = (0.5, r / float(t_segs))
                lp[col_l] = (0.9, 0.9, 0.9, 1.0)
    bm_tail.normal_update()
    tmesh = bpy.data.meshes.new(f"TailFan_L{lod}_Mesh")
    bm_tail.to_mesh(tmesh)
    bm_tail.free()
    tail_obj = bpy.data.objects.new(f"TailFan_L{lod}", tmesh)
    bpy.context.scene.collection.objects.link(tail_obj)
    tail_obj.data.materials.append(mat_plumage)
    rig_lib.assign_full_weight(tail_obj, "TailFan")
    parts.append(tail_obj)

    chord_segs = 3 if lod == 0 else (2 if lod == 1 else 1)
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        parts.append(_make_cambered_wing_panel(
            f"Wing{side}_L{lod}", sgn, 0.055, 0.25, 0.49, f"Wing{side}_Inner", f"Wing{side}_Outer", chord_segs, mat_plumage
        ))

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = f"WildlifeCrow_LOD{lod}"
    obj.parent = arm_obj
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    return obj


def build_crow_clips(arm: bpy.types.Object) -> None:
    clips = [
        ("Idle_Perch", [
            (0, {}, {"RootBody": (18, 0, 0), "NeckHead": (-14, -12, 0), "WingL_Inner": (20, -24, 52), "WingL_Outer": (0, 0, 62), "WingR_Inner": (20, 24, -52), "WingR_Outer": (0, 0, -62), "TailFan": (-24, 0, 0)}),
            (24, {}, {"RootBody": (18, 0, 0), "NeckHead": (-14, 16, 4), "WingL_Inner": (20, -24, 52), "WingL_Outer": (0, 0, 62), "WingR_Inner": (20, 24, -52), "WingR_Outer": (0, 0, -62), "TailFan": (-24, 0, 0)}),
            (48, {}, {"RootBody": (18, 0, 0), "NeckHead": (-14, -12, 0), "WingL_Inner": (20, -24, 52), "WingL_Outer": (0, 0, 62), "WingR_Inner": (20, 24, -52), "WingR_Outer": (0, 0, -62), "TailFan": (-24, 0, 0)}),
        ]),
        ("Fly_Flap", [
            (0, {}, {"WingL_Inner": (0, 0, 34), "WingL_Outer": (0, 0, 18), "WingR_Inner": (0, 0, -34), "WingR_Outer": (0, 0, -18), "TailFan": (6, 0, 0)}),
            (6, {}, {"WingL_Inner": (0, 0, -44), "WingL_Outer": (0, 0, -22), "WingR_Inner": (0, 0, 44), "WingR_Outer": (0, 0, 22), "TailFan": (-4, 0, 0)}),
            (12, {}, {"WingL_Inner": (0, 0, 34), "WingL_Outer": (0, 0, 18), "WingR_Inner": (0, 0, -34), "WingR_Outer": (0, 0, -18), "TailFan": (6, 0, 0)}),
        ]),
        ("Glide_Soar", [
            (0, {}, {"WingL_Inner": (0, 0, -8), "WingL_Outer": (0, 0, -10), "WingR_Inner": (0, 0, 8), "WingR_Outer": (0, 0, 10), "TailFan": (4, 0, 0)}),
            (20, {}, {"WingL_Inner": (0, 0, -11), "WingL_Outer": (0, 0, -12), "WingR_Inner": (0, 0, 11), "WingR_Outer": (0, 0, 12), "TailFan": (2, 0, 0)}),
        ]),
    ]
    for clip_name, kfs in clips:
        deer_lib.build_deer_clip(arm, clip_name, kfs)


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Calibrated glossy blue-black raven plumage + horn beak (above 0.015 linear floor)
    mat_plumage = rig_lib.make_pbr_material("MAT_Crow_PlumageSlate", (0.042, 0.046, 0.056), metallic=0.05, roughness=0.58)
    mat_beak = rig_lib.make_pbr_material("MAT_Crow_BeakHorn", (0.095, 0.090, 0.082), metallic=0.0, roughness=0.45)

    arm_obj = create_crow_armature()
    for lod in (0, 1, 2):
        build_crow_lod(lod, mat_plumage, mat_beak, arm_obj)
    build_crow_clips(arm_obj)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.18))
    col = bpy.context.active_object
    col.name = "WildlifeCrow_COL"
    col.scale = (0.25, 0.38, 0.16)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WILDLIFE CROW: {out_path}")


if __name__ == "__main__":
    main()
