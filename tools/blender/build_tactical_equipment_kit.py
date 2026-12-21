"""Zero Line — Tactical Equipment & Maritime Objective Kit Builder (Subphase P30.3).

Generates 3 editable .blend assets under art-source/props/:
  1. prop_maritime_fuel_tank_v1.blend  (pressurized steel fuel tank on cradles + manifold/valves)
  2. prop_recon_drone_v1.blend         (tactical quad-rotor micro-UAV + EO/IR optical gimbal)
  3. prop_field_gadget_kit_v1.blend    (laser tripwire stake + acoustic decoy emitter)

Each asset includes LOD0, LOD1, LOD2, and _COL meshes with clean PBR materials,
Smart UVs, applied transforms, and metric scale (1 unit = 1 m).
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build P30.3 tactical equipment & maritime fuel tank kit.")
    parser.add_argument("--out-dir", required=True, help="Output directory for .blend files (e.g. art-source/props)")
    return parser.parse_args(argv)


def make_pbr_mat(name: str, color: tuple[float, float, float], metallic: float = 0.0, roughness: float = 0.5) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_uv_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], rot_deg: tuple[float, float, float], mat: bpy.types.Material, bevel: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(obj.data)
        bm.free()
    obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, loc: tuple[float, float, float], radius: float, depth: float, rot_deg: tuple[float, float, float], verts: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.materials.append(mat)
    return obj


def add_sphere(name: str, loc: tuple[float, float, float], scale: tuple[float, float, float], segs: int, rings: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.materials.append(mat)
    return obj


def join_and_uv(objs: list[bpy.types.Object], final_name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    merged = bpy.context.active_object
    merged.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return merged


def build_decimated_lods(lod0: bpy.types.Object, prefix: str, r1: float = 0.50, r2: float = 0.25) -> None:
    for suffix, ratio in (("_LOD1", r1), ("_LOD2", r2)):
        dup = lod0.copy()
        dup.data = lod0.data.copy()
        dup.name = f"{prefix}{suffix}"
        bpy.context.scene.collection.objects.link(dup)
        mod = dup.modifiers.new(name="Decimate", type="DECIMATE")
        mod.ratio = ratio
        bpy.ops.object.select_all(action="DESELECT")
        dup.select_set(True)
        bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=mod.name)


def build_maritime_fuel_tank(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_steel = make_pbr_mat("MAT_FuelTank_PaintedSteel", (0.58, 0.59, 0.56), metallic=0.35, roughness=0.48)
    m_hazard = make_pbr_mat("MAT_FuelTank_HazardRed", (0.64, 0.14, 0.11), metallic=0.12, roughness=0.44)
    m_stripe = make_pbr_mat("MAT_FuelTank_HazardYellow", (0.82, 0.62, 0.10), metallic=0.05, roughness=0.52)
    m_cradle = make_pbr_mat("MAT_FuelTank_CradleConcrete", (0.34, 0.35, 0.34), metallic=0.0, roughness=0.86)
    m_pipe = make_pbr_mat("MAT_FuelTank_ValveSteel", (0.20, 0.22, 0.24), metallic=0.78, roughness=0.32)

    parts: list[bpy.types.Object] = []
    # Main pressurized horizontal cylinder + domed endcaps (center Y=0, Z=0.92m)
    parts.append(add_cyl("TankBody", (0.0, 0.0, 0.92), 0.60, 2.20, (0.0, 90.0, 0.0), 24, m_steel))
    parts.append(add_sphere("CapL", (-1.10, 0.0, 0.92), (0.30, 0.60, 0.60), 20, 12, m_steel))
    parts.append(add_sphere("CapR", (1.10, 0.0, 0.92), (0.30, 0.60, 0.60), 20, 12, m_steel))
    # Raised hazard bands & reinforcement rings
    for bx in (-0.72, 0.72):
        parts.append(add_cyl(f"HazardBand_{bx}", (bx, 0.0, 0.92), 0.618, 0.16, (0.0, 90.0, 0.0), 24, m_hazard))
    parts.append(add_cyl("CenterBand", (0.0, 0.0, 0.92), 0.615, 0.10, (0.0, 90.0, 0.0), 24, m_stripe))
    # Twin concrete/steel support cradles grounded at Z=0
    for cx in (-0.68, 0.68):
        parts.append(add_uv_box(f"CradleBase_{cx}", (cx, 0.0, 0.28), (0.30, 1.32, 0.56), (0.0, 0.0, 0.0), m_cradle, 0.015))
        parts.append(add_uv_box(f"CradleSkid_{cx}", (cx, 0.0, 0.04), (0.42, 1.46, 0.08), (0.0, 0.0, 0.0), m_pipe, 0.01))
    # Top inspection dome, pressure manifold, relief pipe & shutoff valve wheel
    parts.append(add_cyl("ManwayCollar", (0.0, 0.0, 1.54), 0.22, 0.12, (0.0, 0.0, 0.0), 16, m_pipe))
    parts.append(add_cyl("ManwayLid", (0.0, 0.0, 1.62), 0.25, 0.04, (0.0, 0.0, 0.0), 16, m_hazard))
    parts.append(add_cyl("FeedPipe", (0.65, 0.0, 1.60), 0.045, 0.36, (0.0, 0.0, 0.0), 10, m_pipe))
    parts.append(add_cyl("FeedElbow", (0.85, 0.0, 1.76), 0.042, 0.44, (0.0, 90.0, 0.0), 10, m_pipe))
    parts.append(add_cyl("ValveWheel", (0.65, 0.12, 1.66), 0.11, 0.025, (90.0, 0.0, 0.0), 12, m_hazard))

    lod0 = join_and_uv(parts, "MaritimeFuelTank_LOD0")
    build_decimated_lods(lod0, "MaritimeFuelTank", 0.52, 0.28)

    col = add_uv_box("MaritimeFuelTank_COL", (0.0, 0.0, 0.85), (2.75, 1.46, 1.70), (0.0, 0.0, 0.0), m_cradle, 0.0)
    col.data.materials.clear()

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED MARITIME FUEL TANK: {out_path}")


def build_recon_drone(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_carbon = make_pbr_mat("MAT_Drone_CarbonMatte", (0.10, 0.11, 0.12), metallic=0.18, roughness=0.42)
    m_shell = make_pbr_mat("MAT_Drone_OliveComposite", (0.20, 0.23, 0.19), metallic=0.05, roughness=0.58)
    m_lens = make_pbr_mat("MAT_Drone_EoIrLens", (0.04, 0.10, 0.14), metallic=0.45, roughness=0.08)
    m_accent = make_pbr_mat("MAT_Drone_RotorTip", (0.72, 0.44, 0.10), metallic=0.0, roughness=0.50)

    parts: list[bpy.types.Object] = []
    # Fuselage body & top battery pack
    parts.append(add_uv_box("DroneBody", (0.0, 0.0, 0.10), (0.14, 0.22, 0.052), (0.0, 0.0, 0.0), m_shell, 0.012))
    parts.append(add_uv_box("BatteryPack", (0.0, -0.01, 0.135), (0.095, 0.14, 0.030), (0.0, 0.0, 0.0), m_carbon, 0.006))
    # Under-slung EO/IR optical gimbal turret
    parts.append(add_cyl("GimbalMount", (0.0, 0.075, 0.068), 0.022, 0.024, (0.0, 0.0, 0.0), 12, m_carbon))
    parts.append(add_sphere("GimbalPod", (0.0, 0.085, 0.048), (0.030, 0.032, 0.028), 14, 10, m_carbon))
    parts.append(add_cyl("GimbalLens", (0.0, 0.114, 0.048), 0.016, 0.012, (90.0, 0.0, 0.0), 12, m_lens))
    # Landing skids
    for sx in (-0.075, 0.075):
        parts.append(add_cyl(f"SkidRail_{sx}", (sx, 0.0, 0.012), 0.006, 0.19, (90.0, 0.0, 0.0), 8, m_carbon))
        for sy in (-0.055, 0.055):
            parts.append(add_cyl(f"SkidStrut_{sx}_{sy}", (sx * 0.85, sy, 0.050), 0.005, 0.08, (0.0, 14.0 if sx > 0 else -14.0, 0.0), 8, m_carbon))
    # 4 diagonal motor booms, brushless bells & dual-blade rotors
    for ix, sx in enumerate((-1.0, 1.0)):
        for iy, sy in enumerate((-1.0, 1.0)):
            ax = sx * 0.115
            ay = sy * 0.115
            yaw = math.degrees(math.atan2(ay, ax))
            parts.append(add_uv_box(f"Boom_{ix}_{iy}", (ax * 0.55, ay * 0.55, 0.108), (0.17, 0.018, 0.014), (0.0, 0.0, yaw), m_carbon, 0.003))
            parts.append(add_cyl(f"Motor_{ix}_{iy}", (ax, ay, 0.122), 0.018, 0.026, (0.0, 0.0, 0.0), 12, m_carbon))
            parts.append(add_uv_box(f"Blade_{ix}_{iy}", (ax, ay, 0.138), (0.165, 0.018, 0.003), (0.0, 0.0, yaw + 35.0), m_accent, 0.0))

    lod0 = join_and_uv(parts, "ReconDrone_LOD0")
    build_decimated_lods(lod0, "ReconDrone", 0.55, 0.30)

    col = add_uv_box("ReconDrone_COL", (0.0, 0.0, 0.08), (0.42, 0.42, 0.16), (0.0, 0.0, 0.0), m_carbon, 0.0)
    col.data.materials.clear()

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED RECON DRONE: {out_path}")


def build_field_gadget_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_body = make_pbr_mat("MAT_Gadget_OliveMetal", (0.21, 0.24, 0.18), metallic=0.35, roughness=0.52)
    m_dark = make_pbr_mat("MAT_Gadget_AnodizedBlack", (0.08, 0.09, 0.10), metallic=0.55, roughness=0.38)
    m_emitter = make_pbr_mat("MAT_Gadget_LaserDiode", (0.85, 0.12, 0.10), metallic=0.1, roughness=0.15)

    parts: list[bpy.types.Object] = []
    # Laser Tripwire Stake (left at X=-0.12)
    parts.append(add_cyl("TripwireStake", (-0.12, 0.0, 0.14), 0.014, 0.28, (0.0, 0.0, 0.0), 10, m_dark))
    parts.append(add_uv_box("TripwireHead", (-0.12, 0.0, 0.27), (0.064, 0.056, 0.092), (0.0, 0.0, 0.0), m_body, 0.006))
    parts.append(add_cyl("LaserAperture", (-0.12, 0.032, 0.28), 0.013, 0.014, (90.0, 0.0, 0.0), 12, m_emitter))
    # Acoustic Decoy Emitter (right at X=+0.12)
    parts.append(add_cyl("DecoyCylinder", (0.12, 0.0, 0.12), 0.048, 0.15, (0.0, 0.0, 0.0), 16, m_body))
    parts.append(add_cyl("DecoyGrilleTop", (0.12, 0.0, 0.205), 0.044, 0.025, (0.0, 0.0, 0.0), 16, m_dark))
    for k in range(3):
        ang = math.radians(k * 120.0)
        lx = 0.12 + math.cos(ang) * 0.055
        ly = math.sin(ang) * 0.055
        parts.append(add_cyl(f"DecoyLeg_{k}", (lx, ly, 0.042), 0.007, 0.095, (math.degrees(math.sin(ang) * 0.4), math.degrees(-math.cos(ang) * 0.4), 0.0), 8, m_dark))

    lod0 = join_and_uv(parts, "FieldGadgetKit_LOD0")
    build_decimated_lods(lod0, "FieldGadgetKit", 0.55, 0.30)

    col = add_uv_box("FieldGadgetKit_COL", (0.0, 0.0, 0.16), (0.36, 0.18, 0.32), (0.0, 0.0, 0.0), m_dark, 0.0)
    col.data.materials.clear()

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED FIELD GADGET KIT: {out_path}")


def main() -> None:
    args = parse_args()
    out_dir = Path(args.out_dir).resolve()
    build_maritime_fuel_tank(out_dir / "prop_maritime_fuel_tank_v1.blend")
    build_recon_drone(out_dir / "prop_recon_drone_v1.blend")
    build_field_gadget_kit(out_dir / "prop_field_gadget_kit_v1.blend")


if __name__ == "__main__":
    main()
