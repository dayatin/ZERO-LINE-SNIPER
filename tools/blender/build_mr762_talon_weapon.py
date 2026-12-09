"""Zero Line — Hero MR-762 Talon Bolt-Action Sniper Rifle Generator (wpn_mr762_talon_v1).

Target: 7,000–11,000 tris LOD0 across articulated Godot-animated components:
  - Talon_Body_LOD0     (chassis, M-LOK forend, Picatinny rail, fluted barrel, baffled suppressor, stock, grip)
  - Talon_Optic_LOD0    (4-16x50 FFP optic with sunshade hood, knurled turrets, throw lever & multi-coated glass)
  - Talon_Bolt_LOD0     (bolt sleeve, extractor, swept arm & knurled tactical bolt knob)
  - Talon_Magazine_LOD0 (5-round ribbed steel box mag + floorplate)
  - Talon_Bipod_LOD0    (articulated notched folding bipod yoke, struts & traction feet)
  - Talon_Body_LOD1     (simplified mid-range combined LOD)
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate wpn_mr762_talon_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, color: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def add_uvs(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")


def add_box(name: str, loc: tuple[float, float, float], size: tuple[float, float, float], mat: bpy.types.Material, rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    obj.data.materials.append(mat)
    return obj


def add_beveled_box(
    name: str,
    loc: tuple[float, float, float],
    size: tuple[float, float, float],
    mat: bpy.types.Material,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel_m: float = 0.0025,
    bevel_segs: int = 1,
) -> bpy.types.Object:
    obj = add_box(name, loc, size, mat, rot_deg)
    apply_transforms(obj)
    if bevel_segs > 0:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_m, segments=bevel_segs, affect="EDGES", clamp_overlap=True)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()
    return obj


def add_cyl_y(name: str, loc: tuple[float, float, float], radius: float, length: float, verts: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    obj.data.materials.append(mat)
    return obj


def add_cyl_between(name: str, p1: tuple[float, float, float], p2: tuple[float, float, float], radius: float, verts: int, mat: bpy.types.Material) -> bpy.types.Object:
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=diff.length, location=(v1 + v2) * 0.5)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = diff.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)
    return obj


def add_fluted_cylinder_y(
    name: str,
    loc: tuple[float, float, float],
    radius: float,
    length: float,
    verts: int,
    flute_depth: float,
    mat: bpy.types.Material,
    flutes: int = 8,
) -> bpy.types.Object:
    """Create a sculpted fluted precision barrel or knurled suppressor body along Y."""
    bm = bmesh.new()
    rings = 10
    ring_verts = []
    for ri in range(rings + 1):
        t = ri / rings
        y = (t - 0.5) * length
        in_flute = 0.08 < t < 0.90
        rv = []
        for s in range(verts):
            th = (2.0 * math.pi * s) / verts
            flute_wave = max(0.0, math.cos(th * flutes)) if in_flute else 0.0
            r = radius - flute_depth * flute_wave
            rv.append(bm.verts.new(Vector((math.cos(th) * r, y, math.sin(th) * r))))
        ring_verts.append(rv)
    for ri in range(rings):
        r0, r1 = ring_verts[ri], ring_verts[ri + 1]
        for s in range(verts):
            ns = (s + 1) % verts
            bm.faces.new((r0[s], r1[s], r1[ns], r0[ns]))
    cb = bm.verts.new(Vector((0.0, -length * 0.5, 0.0)))
    ct = bm.verts.new(Vector((0.0, length * 0.5, 0.0)))
    for s in range(verts):
        ns = (s + 1) % verts
        bm.faces.new((cb, ring_verts[0][s], ring_verts[0][ns]))
        bm.faces.new((ct, ring_verts[-1][ns], ring_verts[-1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.data.materials.append(mat)
    return obj


def add_knurled_turret(
    name: str,
    loc: tuple[float, float, float],
    radius: float,
    depth: float,
    knurls: int,
    mat_body: bpy.types.Material,
    mat_accent: bpy.types.Material | None = None,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> list[bpy.types.Object]:
    """Create a tactical milled optic turret dial with crisp radial knurling & collar ring."""
    parts = [add_fluted_cylinder_y(name, loc, radius, depth, max(24, knurls * 2), radius * 0.07, mat_body, flutes=knurls)]
    # Rotate from Y-axis cylinder back to turret axis (`rot_deg`: Z up -> rotate X -90 first)
    turret = parts[0]
    turret.rotation_euler = Euler((math.radians(-90.0 + rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ")
    if mat_accent is not None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=radius * 0.92, depth=depth * 0.18, location=loc)
        cap = bpy.context.active_object
        cap.name = f"{name}_Cap"
        cap.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        cap.data.materials.append(mat_accent)
        parts.append(cap)
    return parts


def add_picatinny_rail(
    prefix: str,
    start_y: float,
    end_y: float,
    z_base: float,
    slots: int,
    mat: bpy.types.Material,
    x: float = 0.0,
    width: float = 0.021,
) -> list[bpy.types.Object]:
    length = abs(end_y - start_y)
    mid_y = (start_y + end_y) * 0.5
    parts = [add_beveled_box(f"{prefix}_Spine", (x, mid_y, z_base), (width * 0.72, length, 0.006), mat, (0.0, 0.0, 0.0), 0.001, 1)]
    step = length / max(1, slots)
    tooth_len = step * 0.54
    for i in range(slots):
        ty = min(start_y, end_y) + (i + 0.5) * step
        parts.append(add_beveled_box(f"{prefix}_T{i}", (x, ty, z_base + 0.0055), (width, tooth_len, 0.0045), mat, (0.0, 0.0, 0.0), 0.0008, 1))
    return parts


def join_parts(parts: list[bpy.types.Object], final_name: str, pivot_world: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    apply_transforms(obj)
    pv = Vector(pivot_world)
    if pv.length_squared > 1e-8:
        bpy.context.scene.cursor.location = pv
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    add_uvs(obj)
    return obj


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_chassis = make_pbr_material("MAT_Talon_ChassisOD", (0.14, 0.16, 0.135), metallic=0.62, roughness=0.50)
    mat_steel = make_pbr_material("MAT_Talon_ParkerizedSteel", (0.08, 0.09, 0.10), metallic=0.88, roughness=0.34)
    mat_polymer = make_pbr_material("MAT_Talon_PolymerGrip", (0.055, 0.060, 0.065), metallic=0.0, roughness=0.76)
    mat_optic = make_pbr_material("MAT_Talon_ScopeAnodized", (0.07, 0.075, 0.082), metallic=0.80, roughness=0.32)
    # Dark obsidian-emerald optical glass base (paired with optic_coated_glass.gdshader in Godot)
    mat_lens = make_pbr_material("MAT_Talon_CoatedLens", (0.025, 0.032, 0.038), metallic=0.35, roughness=0.06)
    mat_brass = make_pbr_material("MAT_Talon_BrassAccent", (0.58, 0.45, 0.18), metallic=0.90, roughness=0.28)

    # 1. Hero Rifle Chassis, Receiver, M-LOK Forend, Fluted Barrel, Suppressor & Precision Stock
    body_parts: list[bpy.types.Object] = []
    body_parts.append(add_beveled_box("Rec_Upper", (0.0, 0.0, 0.017), (0.044, 0.23, 0.046), mat_chassis, bevel_m=0.004, bevel_segs=2))
    body_parts.extend(add_picatinny_rail("Rec_TopRail", -0.105, 0.34, 0.043, 22, mat_steel))
    body_parts.append(add_beveled_box("Chassis_Lower", (0.0, 0.02, -0.024), (0.042, 0.24, 0.034), mat_chassis, bevel_m=0.003, bevel_segs=2))
    body_parts.append(add_beveled_box("EjectionPortHood", (-0.012, 0.02, 0.028), (0.022, 0.085, 0.014), mat_steel, bevel_m=0.002, bevel_segs=1))
    body_parts.append(add_beveled_box("TriggerGuard", (0.0, -0.055, -0.055), (0.014, 0.056, 0.030), mat_steel, bevel_m=0.003, bevel_segs=2))
    body_parts.append(add_beveled_box("TriggerShoe", (0.0, -0.055, -0.052), (0.005, 0.008, 0.024), mat_brass, (-12.0, 0.0, 0.0), 0.001, 1))
    # Contoured tactical pistol grip + palm swell & finger shelves
    body_parts.append(add_beveled_box("PistolGrip", (0.0, -0.095, -0.068), (0.033, 0.046, 0.102), mat_polymer, (-18.0, 0.0, 0.0), 0.006, 2))
    body_parts.append(add_beveled_box("GripBeavertail", (0.0, -0.102, -0.024), (0.028, 0.036, 0.022), mat_polymer, (-18.0, 0.0, 0.0), 0.004, 1))

    # M-LOK Octagonal Free-Float Handguard + Side Rail Panels + Hex Fasteners
    body_parts.append(add_beveled_box("Forend_Core", (0.0, 0.255, 0.012), (0.048, 0.295, 0.050), mat_chassis, bevel_m=0.006, bevel_segs=2))
    for si in range(6):
        sy = 0.145 + si * 0.044
        for sx in (-0.025, 0.025):
            body_parts.append(add_beveled_box(f"MLOK_Rib_{si}_{sx}", (sx, sy, 0.012), (0.004, 0.012, 0.024), mat_steel, bevel_m=0.001, bevel_segs=1))
    for fx in (-0.022, 0.022):
        for fy in (0.10, 0.13):
            body_parts.append(add_cyl_y(f"ChassisBolt_{fx}_{fy}", (fx, fy, 0.005), 0.0035, 0.004, 8, mat_steel))

    # Fluted Free-Float Precision Barrel + Muzzle Thread Collar + Multi-Section Knurled Suppressor
    body_parts.append(add_fluted_cylinder_y("Barrel_Fluted", (0.0, 0.36, 0.020), 0.0135, 0.48, 28, 0.0022, mat_steel, flutes=8))
    body_parts.append(add_cyl_y("MuzzleBrakeCollar", (0.0, 0.562, 0.020), 0.019, 0.024, 20, mat_brass))
    body_parts.append(add_fluted_cylinder_y("Suppressor_Can", (0.0, 0.672, 0.020), 0.0235, 0.205, 28, 0.0015, mat_steel, flutes=12))
    body_parts.append(add_cyl_y("Suppressor_FrontCap", (0.0, 0.774, 0.020), 0.022, 0.010, 20, mat_polymer))

    # Skeletonized Precision Stock + Adjustable Cheek Riser + Thumbwheels + Rubber Buttpad
    body_parts.append(add_beveled_box("Stock_UpperBoom", (0.0, -0.24, 0.012), (0.032, 0.26, 0.028), mat_chassis, bevel_m=0.004, bevel_segs=2))
    body_parts.append(add_beveled_box("Stock_LowerStrut", (0.0, -0.240, -0.062), (0.022, 0.255, 0.020), mat_chassis, (-8.0, 0.0, 0.0), 0.003, 1))
    body_parts.append(add_beveled_box("Stock_CheekRiser", (0.0, -0.24, 0.038), (0.040, 0.145, 0.026), mat_polymer, bevel_m=0.006, bevel_segs=2))
    body_parts.append(add_cyl_y("Stock_Thumbwheel", (0.018, -0.23, -0.010), 0.011, 0.012, 16, mat_brass))
    body_parts.append(add_beveled_box("Stock_Buttpad", (0.0, -0.376, -0.020), (0.040, 0.030, 0.128), mat_polymer, bevel_m=0.006, bevel_segs=2))
    join_parts(body_parts, "Talon_Body_LOD0", (0.0, 0.0, 0.0))

    # 2. Hero 4-16x50 FFP Scope Assembly with Knurled Turrets, Throw Lever & Dark Multi-Coated Optics
    optic_parts: list[bpy.types.Object] = []
    optic_parts.append(add_cyl_y("Optic_Tube", (0.0, 0.03, 0.088), 0.0175, 0.24, 24, mat_optic))
    optic_parts.append(add_cyl_y("Optic_ObjectiveBell", (0.0, 0.155, 0.088), 0.029, 0.105, 28, mat_optic))
    optic_parts.append(add_cyl_y("Optic_SunshadeRim", (0.0, 0.205, 0.088), 0.0295, 0.016, 28, mat_steel))
    optic_parts.append(add_cyl_y("Optic_OcularBell", (0.0, -0.088, 0.088), 0.023, 0.078, 24, mat_optic))
    optic_parts.append(add_cyl_y("Optic_OcularEyecup", (0.0, -0.128, 0.088), 0.024, 0.012, 24, mat_polymer))
    # Dark multi-coated objective & ocular optical glass recessed inside bezel hoods
    optic_parts.append(add_cyl_y("Optic_FrontLens", (0.0, 0.194, 0.088), 0.0245, 0.005, 24, mat_lens))
    optic_parts.append(add_cyl_y("Optic_RearLens", (0.0, -0.118, 0.088), 0.0185, 0.005, 24, mat_lens))
    # Magnification ring + angled throw lever
    optic_parts.append(add_fluted_cylinder_y("Optic_MagRing", (0.0, -0.056, 0.088), 0.0245, 0.020, 28, 0.0018, mat_optic, flutes=14))
    optic_parts.append(add_cyl_between("Optic_ThrowLever", (-0.018, -0.056, 0.102), (-0.036, -0.056, 0.118), 0.0035, 8, mat_brass))

    # Knurled Elevation, Windage & Side Parallax Turrets
    optic_parts.extend(add_knurled_turret("Turret_Elevation", (0.0, 0.025, 0.116), 0.0165, 0.024, 16, mat_optic, mat_brass, (0.0, 0.0, 0.0)))
    optic_parts.extend(add_knurled_turret("Turret_Windage", (0.027, 0.025, 0.088), 0.0155, 0.022, 16, mat_optic, mat_brass, (0.0, 90.0, 0.0)))
    optic_parts.extend(add_knurled_turret("Turret_Parallax", (-0.025, 0.025, 0.088), 0.014, 0.018, 14, mat_optic, mat_steel, (0.0, -90.0, 0.0)))

    # Dual Tactical Cantilever Scope Rings + Hex Cap Screws
    for ry, rname in ((0.085, "F"), (-0.035, "R")):
        optic_parts.append(add_beveled_box(f"Optic_RingBase_{rname}", (0.0, ry, 0.064), (0.040, 0.026, 0.038), mat_steel, bevel_m=0.002, bevel_segs=2))
        optic_parts.append(add_cyl_y(f"Optic_RingCap_{rname}", (0.0, ry, 0.088), 0.0235, 0.026, 20, mat_steel))
        for sx in (-0.018, 0.018):
            optic_parts.append(add_cyl_y(f"Optic_RingScrew_{rname}_{sx}", (sx, ry, 0.088), 0.0035, 0.028, 8, mat_brass))

    join_parts(optic_parts, "Talon_Optic_LOD0", (0.0, 0.0, 0.0))

    # 3. Articulated Bolt, Spiral-Fluted Bolt Body & Knurled Tactical Bolt Knob
    bolt_parts: list[bpy.types.Object] = []
    bolt_parts.append(add_fluted_cylinder_y("Bolt_Body", (0.0, -0.01, 0.020), 0.0115, 0.165, 20, 0.0012, mat_steel, flutes=6))
    bolt_parts.append(add_beveled_box("Bolt_Shroud", (0.0, -0.095, 0.022), (0.020, 0.022, 0.022), mat_chassis, bevel_m=0.002, bevel_segs=2))
    bolt_parts.append(add_cyl_between("Bolt_Stem", (0.008, -0.055, 0.020), (0.048, -0.065, 0.002), 0.0058, 12, mat_steel))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.0115, location=(0.050, -0.066, -0.002))
    knob = bpy.context.active_object
    knob.name = "Bolt_Knob"
    knob.data.materials.append(mat_brass)
    bolt_parts.append(knob)
    join_parts(bolt_parts, "Talon_Bolt_LOD0", (0.0, -0.055, 0.020))

    # 4. Detachable Ribbed 5-Round Box Magazine
    mag_parts: list[bpy.types.Object] = []
    mag_parts.append(add_beveled_box("Mag_Body", (0.0, 0.040, -0.072), (0.026, 0.078, 0.078), mat_steel, (-6.0, 0.0, 0.0), 0.003, 2))
    mag_parts.append(add_beveled_box("Mag_Rib", (0.0, 0.040, -0.070), (0.028, 0.032, 0.055), mat_chassis, (-6.0, 0.0, 0.0), 0.002, 1))
    mag_parts.append(add_beveled_box("Mag_Floorplate", (0.0, 0.036, -0.112), (0.031, 0.085, 0.011), mat_polymer, (-6.0, 0.0, 0.0), 0.002, 2))
    join_parts(mag_parts, "Talon_Magazine_LOD0", (0.0, 0.040, -0.038))

    # 5. Telescopic Tactical Folding Bipod with Return Springs & Rubber Feet
    bipod_parts: list[bpy.types.Object] = []
    bipod_parts.append(add_beveled_box("Bipod_Yoke", (0.0, 0.37, -0.020), (0.052, 0.044, 0.024), mat_steel, bevel_m=0.003, bevel_segs=2))
    for sgn, lname in ((-1.0, "L"), (1.0, "R")):
        bipod_parts.append(add_cyl_between(f"Bipod_UpperLeg{lname}", (sgn * 0.022, 0.37, -0.026), (sgn * 0.068, 0.376, -0.118), 0.009, 12, mat_steel))
        bipod_parts.append(add_cyl_between(f"Bipod_InnerLeg{lname}", (sgn * 0.068, 0.376, -0.118), (sgn * 0.096, 0.38, -0.185), 0.0068, 12, mat_brass))
        bipod_parts.append(add_beveled_box(f"Bipod_Foot{lname}", (sgn * 0.098, 0.38, -0.190), (0.028, 0.034, 0.018), mat_polymer, bevel_m=0.003, bevel_segs=2))
    join_parts(bipod_parts, "Talon_Bipod_LOD0", (0.0, 0.37, -0.020))

    # 6. Simplified LOD1 mid-range fallback
    lod1_parts: list[bpy.types.Object] = [
        add_box("Talon_LOD1_Rec", (0.0, 0.02, 0.008), (0.044, 0.56, 0.052), mat_chassis),
        add_cyl_y("Talon_LOD1_Brl", (0.0, 0.44, 0.020), 0.016, 0.58, 10, mat_steel),
        add_cyl_y("Talon_LOD1_Opt", (0.0, 0.03, 0.088), 0.022, 0.28, 10, mat_optic),
    ]
    join_parts(lod1_parts, "Talon_Body_LOD1", (0.0, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED HERO MR-762 TALON: {out_path}")


if __name__ == "__main__":
    main()
