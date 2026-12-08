"""Zero Line — MR-762 Talon Bolt-Action Sniper Rifle Generator (wpn_mr762_talon_v1).

Orientation (Blender -> glTF Y-up):
  +Y = Muzzle / Downrange (-Z in Godot)
  +Z = Up / Top Rail (+Y in Godot)
  +X = Right / Bolt Handle (+X in Godot)

Articulated separate objects for Godot animation:
  - Talon_Body_LOD0 (receiver, chassis, forend, fluted barrel, suppressor, adjustable stock, pistol grip)
  - Talon_Optic_LOD0 (4-16x50 FFP scope tube, rings, bells, turrets, coated glass lenses)
  - Talon_Bolt_LOD0 (bolt sleeve + swept handle, origin at bolt axis for lift + pull-back)
  - Talon_Magazine_LOD0 (5-round detachable mag, origin at magwell top)
  - Talon_Bipod_LOD0 (folding bipod yoke + legs, origin at forend mount)
  - Talon_Body_LOD1 (simplified mid-range combined LOD)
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
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def add_box(name: str, loc: tuple[float, float, float], size: tuple[float, float, float], mat: bpy.types.Material, rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    obj.data.materials.append(mat)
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


def join_parts(parts: list[bpy.types.Object], final_name: str, pivot_world: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    apply_transforms(obj)
    # Shift mesh vertices so object origin sits cleanly at pivot_world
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

    mat_chassis = make_pbr_material("MAT_Talon_ChassisOD", (0.14, 0.16, 0.14), metallic=0.65, roughness=0.52)
    mat_steel = make_pbr_material("MAT_Talon_ParkerizedSteel", (0.08, 0.09, 0.10), metallic=0.88, roughness=0.36)
    mat_polymer = make_pbr_material("MAT_Talon_PolymerGrip", (0.05, 0.055, 0.06), metallic=0.0, roughness=0.78)
    mat_optic = make_pbr_material("MAT_Talon_ScopeAnodized", (0.07, 0.075, 0.08), metallic=0.78, roughness=0.34)
    mat_lens = make_pbr_material("MAT_Talon_CoatedLens", (0.06, 0.18, 0.22), metallic=0.15, roughness=0.06)
    mat_brass = make_pbr_material("MAT_Talon_BrassAccent", (0.58, 0.45, 0.18), metallic=0.90, roughness=0.28)

    # 1. Main Receiver, Chassis, Forend, Stock, Barrel & Suppressor (Talon_Body_LOD0)
    body_parts: list[bpy.types.Object] = []
    # Upper receiver & Picatinny rail
    body_parts.append(add_box("Rec_Main", (0.0, 0.0, 0.015), (0.044, 0.23, 0.048), mat_chassis))
    body_parts.append(add_box("Rec_TopRail", (0.0, 0.06, 0.044), (0.022, 0.34, 0.012), mat_steel))
    # Lower chassis & magwell
    body_parts.append(add_box("Chassis_Lower", (0.0, 0.02, -0.024), (0.042, 0.24, 0.036), mat_chassis))
    body_parts.append(add_box("TriggerGuard", (0.0, -0.055, -0.055), (0.014, 0.055, 0.030), mat_steel))
    body_parts.append(add_box("TriggerBlade", (0.0, -0.055, -0.052), (0.005, 0.008, 0.024), mat_brass))
    # Angled tactical pistol grip seated flush into lower chassis (top near trigger, bottom angled rearwards)
    body_parts.append(add_box("PistolGrip", (0.0, -0.095, -0.068), (0.032, 0.044, 0.098), mat_polymer, (-18.0, 0.0, 0.0)))
    # Ventilated octagonal forend / handguard
    body_parts.append(add_box("Forend_Core", (0.0, 0.26, 0.012), (0.046, 0.29, 0.048), mat_chassis))
    # Free-float heavy precision barrel + suppressor
    body_parts.append(add_cyl_y("Barrel_Heavy", (0.0, 0.36, 0.020), 0.013, 0.48, 16, mat_steel))
    body_parts.append(add_cyl_y("Suppressor_Can", (0.0, 0.66, 0.020), 0.023, 0.21, 20, mat_steel))
    # Precision skeletonized adjustable stock + cheek riser + rubber buttpad
    body_parts.append(add_box("Stock_UpperBoom", (0.0, -0.24, 0.012), (0.030, 0.26, 0.028), mat_chassis))
    body_parts.append(add_box("Stock_LowerStrut", (0.0, -0.240, -0.062), (0.022, 0.255, 0.020), mat_chassis, (-8.0, 0.0, 0.0)))
    body_parts.append(add_box("Stock_CheekRiser", (0.0, -0.24, 0.036), (0.038, 0.14, 0.024), mat_polymer))
    body_parts.append(add_box("Stock_Buttpad", (0.0, -0.375, -0.020), (0.038, 0.028, 0.125), mat_polymer))
    join_parts(body_parts, "Talon_Body_LOD0", (0.0, 0.0, 0.0))

    # 2. Vortex-M 4-16x50 FFP Scope Assembly (Talon_Optic_LOD0)
    optic_parts: list[bpy.types.Object] = []
    optic_parts.append(add_cyl_y("Optic_Tube", (0.0, 0.03, 0.088), 0.017, 0.24, 18, mat_optic))
    optic_parts.append(add_cyl_y("Optic_Objective", (0.0, 0.15, 0.088), 0.028, 0.095, 20, mat_optic))
    optic_parts.append(add_cyl_y("Optic_Ocular", (0.0, -0.085, 0.088), 0.022, 0.075, 18, mat_optic))
    optic_parts.append(add_cyl_y("Optic_FrontLens", (0.0, 0.194, 0.088), 0.025, 0.006, 18, mat_lens))
    optic_parts.append(add_cyl_y("Optic_RearLens", (0.0, -0.120, 0.088), 0.019, 0.006, 18, mat_lens))
    # Mount rings gripping top rail
    optic_parts.append(add_box("Optic_RingF", (0.0, 0.085, 0.066), (0.038, 0.026, 0.044), mat_steel))
    optic_parts.append(add_box("Optic_RingR", (0.0, -0.035, 0.066), (0.038, 0.026, 0.044), mat_steel))
    # Elevation & Windage Turrets
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.016, depth=0.026, location=(0.0, 0.025, 0.114))
    el_turret = bpy.context.active_object
    el_turret.data.materials.append(mat_optic)
    optic_parts.append(el_turret)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.015, depth=0.026, location=(0.026, 0.025, 0.088))
    w_turret = bpy.context.active_object
    w_turret.rotation_euler = (0.0, math.radians(90.0), 0.0)
    w_turret.data.materials.append(mat_optic)
    optic_parts.append(w_turret)
    join_parts(optic_parts, "Talon_Optic_LOD0", (0.0, 0.0, 0.0))

    # 3. Articulated Bolt & Swept Handle (Talon_Bolt_LOD0)
    bolt_parts: list[bpy.types.Object] = []
    bolt_parts.append(add_cyl_y("Bolt_Body", (0.0, -0.01, 0.020), 0.011, 0.16, 14, mat_steel))
    bolt_parts.append(add_cyl_between("Bolt_Stem", (0.008, -0.055, 0.020), (0.048, -0.065, 0.002), 0.0055, 10, mat_steel))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.011, location=(0.050, -0.066, -0.002))
    knob = bpy.context.active_object
    knob.data.materials.append(mat_brass)
    bolt_parts.append(knob)
    join_parts(bolt_parts, "Talon_Bolt_LOD0", (0.0, -0.055, 0.020))

    # 4. Detachable 5-Round Box Magazine (Talon_Magazine_LOD0)
    mag_parts: list[bpy.types.Object] = []
    mag_parts.append(add_box("Mag_Body", (0.0, 0.040, -0.072), (0.026, 0.078, 0.078), mat_steel, (-6.0, 0.0, 0.0)))
    mag_parts.append(add_box("Mag_Floorplate", (0.0, 0.036, -0.112), (0.030, 0.084, 0.010), mat_polymer, (-6.0, 0.0, 0.0)))
    join_parts(mag_parts, "Talon_Magazine_LOD0", (0.0, 0.040, -0.038))

    # 5. Folding Tactical Bipod (Talon_Bipod_LOD0)
    bipod_parts: list[bpy.types.Object] = []
    bipod_parts.append(add_box("Bipod_Yoke", (0.0, 0.37, -0.020), (0.050, 0.042, 0.022), mat_steel))
    bipod_parts.append(add_cyl_between("Bipod_LegL", (-0.022, 0.37, -0.026), (-0.095, 0.38, -0.185), 0.008, 10, mat_steel))
    bipod_parts.append(add_cyl_between("Bipod_LegR", (0.022, 0.37, -0.026), (0.095, 0.38, -0.185), 0.008, 10, mat_steel))
    bipod_parts.append(add_box("Bipod_FootL", (-0.098, 0.38, -0.190), (0.026, 0.032, 0.016), mat_polymer))
    bipod_parts.append(add_box("Bipod_FootR", (0.098, 0.38, -0.190), (0.026, 0.032, 0.016), mat_polymer))
    join_parts(bipod_parts, "Talon_Bipod_LOD0", (0.0, 0.37, -0.020))

    # 6. Simplified LOD1 fallback mesh
    lod1_parts: list[bpy.types.Object] = []
    lod1_parts.append(add_box("Talon_LOD1_Rec", (0.0, 0.02, 0.008), (0.044, 0.56, 0.052), mat_chassis))
    lod1_parts.append(add_cyl_y("Talon_LOD1_Brl", (0.0, 0.44, 0.020), 0.016, 0.58, 8, mat_steel))
    lod1_parts.append(add_cyl_y("Talon_LOD1_Opt", (0.0, 0.03, 0.088), 0.022, 0.28, 8, mat_optic))
    join_parts(lod1_parts, "Talon_Body_LOD1", (0.0, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
