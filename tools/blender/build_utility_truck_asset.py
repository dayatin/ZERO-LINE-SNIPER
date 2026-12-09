"""Zero Line — 4x4 Tactical/Civilian Off-Road Utility Truck Generator (prop_utility_truck_v1).

Dimensions: ~4.65 m long (Y), 2.02 m wide (X), 2.05 m tall (Z up in Blender -> +Y in Godot).
Targets 3,500–5,500 tris LOD0 with separate axle-centered Wheel_{FL,FR,RL,RR}_LOD0 objects
so Stage 17 ambient traffic can animate wheel rotation independently.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_field_outpost_asset as arch_lib  # noqa: E402


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build prop_utility_truck_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def add_cylinder_axis(
    name: str,
    loc: tuple[float, float, float],
    radius: float,
    depth: float,
    segs: int,
    mat: bpy.types.Material | None,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_wheel(
    name: str,
    loc: tuple[float, float, float],
    mat_rubber: bpy.types.Material,
    mat_rim: bpy.types.Material,
    mat_steel: bpy.types.Material,
    segs: int,
    include_treads: bool,
) -> bpy.types.Object:
    """Create a wheel centered locally at (0,0,0) positioned at world axle location `loc`."""
    parts: list[bpy.types.Object] = []
    # Main tire casing extruded along X (rotate Y 90 deg)
    tire = add_cylinder_axis(f"{name}_Tire", (0.0, 0.0, 0.0), 0.42, 0.28, segs, mat_rubber, (0.0, 90.0, 0.0))
    # Add beveled sidewall chamfers via bmesh bevel on outer rim edges
    bpy.ops.object.select_all(action="DESELECT")
    tire.select_set(True)
    bpy.context.view_layer.objects.active = tire
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(tire.data)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.036, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(tire.data)
    bm.free()
    parts.append(tire)

    # Alloy rim & hubcap
    parts.append(add_cylinder_axis(f"{name}_Rim", (0.0, 0.0, 0.0), 0.24, 0.295, max(8, segs - 2), mat_rim, (0.0, 90.0, 0.0)))
    parts.append(add_cylinder_axis(f"{name}_Hub", (0.04 if loc[0] > 0 else -0.04, 0.0, 0.0), 0.085, 0.26, 8, mat_steel, (0.0, 90.0, 0.0)))

    if include_treads:
        # 10 off-road tread lugs + 5 wheel lug bolts
        lug_count = 10
        for k in range(lug_count):
            ang = (2.0 * math.pi * k) / lug_count
            ty = math.cos(ang) * 0.415
            tz = math.sin(ang) * 0.415
            rot_x = math.degrees(ang)
            parts.append(arch_lib.add_box(f"{name}_Tread{k}", (0.0, ty, tz), (0.25, 0.055, 0.032), mat_rubber, (rot_x, 0.0, 0.0)))
        sign_x = 0.145 if loc[0] >= 0.0 else -0.145
        for b in range(5):
            ang = (2.0 * math.pi * b) / 5.0
            parts.append(add_cylinder_axis(f"{name}_Bolt{b}", (sign_x, math.cos(ang) * 0.125, math.sin(ang) * 0.125), 0.016, 0.03, 6, mat_steel, (0.0, 90.0, 0.0)))

    joined = arch_lib.join_parts(parts, name, uv=True)
    joined.location = loc
    return joined


def build_body_parts(
    lod: int,
    mats: dict[str, bpy.types.Material],
) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    paint = mats["paint"]
    trim = mats["trim"]
    steel = mats["steel"]
    glass = mats["glass"]
    light = mats["light"]
    amber = mats["amber"]
    rust = mats["rust"]

    # Ladder chassis rails & axles
    parts.append(arch_lib.add_box(f"ChassisL_L{lod}", (-0.52, 0.0, 0.50), (0.14, 4.35, 0.16), steel))
    parts.append(arch_lib.add_box(f"ChassisR_L{lod}", (0.52, 0.0, 0.50), (0.14, 4.35, 0.16), steel))
    parts.append(arch_lib.add_box(f"AxleF_L{lod}", (0.0, -1.45, 0.42), (1.76, 0.14, 0.12), steel))
    parts.append(arch_lib.add_box(f"AxleR_L{lod}", (0.0, 1.40, 0.42), (1.76, 0.14, 0.12), steel))

    # Front & rear heavy tactical bumpers
    parts.append(arch_lib.add_box(f"BumperF_L{lod}", (0.0, -2.26, 0.62), (1.98, 0.24, 0.26), trim))
    parts.append(arch_lib.add_box(f"BumperR_L{lod}", (0.0, 2.28, 0.60), (1.96, 0.20, 0.22), trim))
    if lod <= 1:
        # Open steel tubular bullbar frame so grille slats remain clearly visible
        parts.append(arch_lib.add_box(f"BullBarTop_L{lod}", (0.0, -2.35, 1.16), (1.06, 0.055, 0.055), steel))
        parts.append(arch_lib.add_box(f"BullBarPostL_L{lod}", (-0.36, -2.35, 0.94), (0.06, 0.06, 0.42), steel))
        parts.append(arch_lib.add_box(f"BullBarPostR_L{lod}", (0.36, -2.35, 0.94), (0.06, 0.06, 0.42), steel))
        parts.append(arch_lib.add_box(f"SkidPlate_L{lod}", (0.0, -1.96, 0.46), (0.96, 0.55, 0.06), steel, (24.0, 0.0, 0.0)))

    # Sculpted lower body tub, hood & side wheel arches (-Y forward in Blender -> -Z/-X forward ready)
    parts.append(arch_lib.add_box(f"HoodLower_L{lod}", (0.0, -1.52, 0.96), (1.84, 1.32, 0.62), paint))
    parts.append(arch_lib.add_box(f"HoodBonnet_L{lod}", (0.0, -1.56, 1.29), (1.36, 1.18, 0.09), paint, (4.5, 0.0, 0.0)))
    parts.append(arch_lib.add_box(f"GrilleFrame_L{lod}", (0.0, -2.18, 1.02), (1.28, 0.06, 0.38), trim))
    if lod == 0:
        for gi in range(5):
            parts.append(arch_lib.add_box(f"GrilleSlat{gi}", (0.0, -2.21, 0.88 + gi * 0.07), (1.16, 0.03, 0.03), steel))

    # Headlights & tail lamps
    for sx in (-0.72, 0.72):
        parts.append(arch_lib.add_box(f"Headlight_{sx}_L{lod}", (sx, -2.19, 1.04), (0.24, 0.05, 0.16), light))
        parts.append(arch_lib.add_box(f"TurnLamp_{sx}_L{lod}", (sx * 1.18, -2.17, 1.04), (0.08, 0.05, 0.14), amber))
        parts.append(arch_lib.add_box(f"TailLamp_{sx}_L{lod}", (sx * 1.16, 2.24, 1.02), (0.14, 0.05, 0.24), amber))

    # Front & rear flared wheel fender eyebrows (visual wheel clearance)
    for fy in (-1.45, 1.40):
        for fx in (-0.93, 0.93):
            parts.append(arch_lib.add_box(f"FenderFlare_{fx}_{fy}_L{lod}", (fx, fy, 0.96), (0.16, 0.84, 0.11), trim))
            parts.append(arch_lib.add_box(f"RockerStep_{fx}_{fy}_L{lod}", (fx * 0.98, 0.0, 0.56), (0.14, 1.85, 0.07), trim))

    # Cab interior floor, bench seats, dashboard & steering wheel
    parts.append(arch_lib.add_box(f"CabFloor_L{lod}", (0.0, -0.22, 0.68), (1.84, 1.42, 0.12), trim))
    parts.append(arch_lib.add_box(f"CabLowerDoors_L{lod}", (0.0, -0.24, 1.02), (1.92, 1.38, 0.62), paint))
    if lod <= 1:
        parts.append(arch_lib.add_box(f"CabDash_L{lod}", (0.0, -0.78, 1.24), (1.56, 0.34, 0.32), trim))
        parts.append(arch_lib.add_box(f"CabSeatL_L{lod}", (-0.44, -0.14, 1.08), (0.56, 0.52, 0.66), trim))
        parts.append(arch_lib.add_box(f"CabSeatR_L{lod}", (0.44, -0.14, 1.08), (0.56, 0.52, 0.66), trim))
        parts.append(add_cylinder_axis(f"SteerWheel_L{lod}", (-0.44, -0.60, 1.32), 0.18, 0.04, 10, steel, (-58.0, 0.0, 0.0)))

    # Cab pillars, roof, rear bulkhead, windshield & door glass
    parts.append(arch_lib.add_box(f"CabBackWall_L{lod}", (0.0, 0.42, 1.36), (1.86, 0.14, 1.18), paint))
    parts.append(arch_lib.add_box(f"CabRoof_L{lod}", (0.0, -0.14, 1.96), (1.76, 1.22, 0.10), paint))
    for px in (-0.82, 0.82):
        parts.append(arch_lib.add_box(f"APillar_{px}_L{lod}", (px, -0.76, 1.62), (0.09, 0.10, 0.68), paint, (26.0, 0.0, 0.0)))
        parts.append(arch_lib.add_box(f"BPillar_{px}_L{lod}", (px, 0.38, 1.62), (0.11, 0.14, 0.68), paint))
        if lod <= 1:
            parts.append(arch_lib.add_box(f"Mirror_{px}_L{lod}", (px * 1.24, -0.74, 1.42), (0.16, 0.10, 0.22), trim))
            parts.append(arch_lib.add_box(f"DoorHandle_{px}_L{lod}", (px * 1.17, 0.12, 1.18), (0.05, 0.16, 0.05), steel))
            parts.append(arch_lib.add_box(f"SideWindow_{px}_L{lod}", (px * 1.04, -0.18, 1.58), (0.03, 0.88, 0.52), glass))
    parts.append(arch_lib.add_box(f"Windshield_L{lod}", (0.0, -0.78, 1.62), (1.52, 0.04, 0.62), glass, (26.0, 0.0, 0.0)))
    parts.append(arch_lib.add_box(f"RearGlass_L{lod}", (0.0, 0.44, 1.62), (1.38, 0.04, 0.46), glass))

    # Roof rack & amber emergency beacon bar
    if lod <= 1:
        parts.append(arch_lib.add_box(f"RoofRackL_L{lod}", (-0.68, -0.14, 2.04), (0.06, 1.08, 0.06), steel))
        parts.append(arch_lib.add_box(f"RoofRackR_L{lod}", (0.68, -0.14, 2.04), (0.06, 1.08, 0.06), steel))
        parts.append(arch_lib.add_box(f"BeaconBar_L{lod}", (0.0, -0.22, 2.06), (0.96, 0.20, 0.10), amber))

    # Open cargo bed walls, floor & tailgate
    parts.append(arch_lib.add_box(f"BedFloor_L{lod}", (0.0, 1.38, 0.84), (1.68, 1.68, 0.10), rust))
    for bx in (-0.88, 0.88):
        parts.append(arch_lib.add_box(f"BedSide_{bx}_L{lod}", (bx, 1.38, 1.12), (0.14, 1.72, 0.56), paint))
    parts.append(arch_lib.add_box(f"Tailgate_L{lod}", (0.0, 2.22, 1.12), (1.84, 0.10, 0.54), paint))

    # Rollbar frame & cargo bed spare tire / fuel jerrycan
    if lod <= 1:
        parts.append(arch_lib.add_box(f"RollbarTop_L{lod}", (0.0, 0.66, 1.94), (1.60, 0.08, 0.08), steel))
        parts.append(arch_lib.add_box(f"RollbarL_L{lod}", (-0.76, 0.66, 1.62), (0.08, 0.08, 0.64), steel))
        parts.append(arch_lib.add_box(f"RollbarR_L{lod}", (0.76, 0.66, 1.62), (0.08, 0.08, 0.64), steel))
        parts.append(arch_lib.add_box(f"JerryCan_L{lod}", (-0.54, 1.02, 1.08), (0.20, 0.34, 0.44), rust))
        parts.append(add_cylinder_axis(f"SpareTire_L{lod}", (0.36, 1.10, 1.04), 0.38, 0.24, 12, mats["rubber"], (0.0, 0.0, 0.0)))

    # Smooth beveled chamfer pass on LOD0 body for light-catching silhouettes
    body = arch_lib.join_parts(parts, f"UtilityTruck_Body_LOD{lod}" if lod == 0 else f"UtilityTruck_LOD{lod}", uv=False)
    if lod == 0:
        bm = bmesh.new()
        bm.from_mesh(body.data)
        # Bevel sharp structural edges cleanly while preserving face groups
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.012, segments=1, affect="EDGES", clamp_overlap=True)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(body.data)
        bm.free()

    # Smart UV unwrap final body
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    return body


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "paint": arch_lib.make_pbr_material("MAT_Truck_OlivePaint", (0.16, 0.20, 0.14), 0.15, 0.56),
        "trim": arch_lib.make_pbr_material("MAT_Truck_MatteTrim", (0.08, 0.085, 0.09), 0.10, 0.78),
        "steel": arch_lib.make_pbr_material("MAT_Truck_GalvSteel", (0.22, 0.24, 0.25), 0.72, 0.44),
        "rim": arch_lib.make_pbr_material("MAT_Truck_AlloyRim", (0.34, 0.36, 0.38), 0.78, 0.36),
        "rubber": arch_lib.make_pbr_material("MAT_Truck_MudTire", (0.075, 0.075, 0.08), 0.0, 0.88),
        "glass": arch_lib.make_pbr_material("MAT_Truck_CabGlass", (0.12, 0.18, 0.21), 0.12, 0.14),
        "light": arch_lib.make_pbr_material("MAT_Truck_Headlight", (0.78, 0.80, 0.72), 0.0, 0.18),
        "amber": arch_lib.make_pbr_material("MAT_Truck_AmberLens", (0.68, 0.34, 0.06), 0.05, 0.22),
        "rust": arch_lib.make_pbr_material("MAT_Truck_BedWear", (0.24, 0.14, 0.09), 0.35, 0.72),
    }

    wheel_coords = [
        ("Wheel_FL", (-0.86, -1.45, 0.42)),
        ("Wheel_FR", (0.86, -1.45, 0.42)),
        ("Wheel_RL", (-0.86, 1.40, 0.42)),
        ("Wheel_RR", (0.86, 1.40, 0.42)),
    ]

    # LOD0: separate body + 4 rotatable axle-centered wheels (3,500–5,500 tris)
    build_body_parts(0, mats)
    for wname, wpos in wheel_coords:
        build_wheel(f"UtilityTruck_{wname}_LOD0", wpos, mats["rubber"], mats["rim"], mats["steel"], segs=14, include_treads=True)

    # LOD1 & LOD2 combined meshes
    for lod, w_segs in ((1, 12), (2, 8)):
        body_lod = build_body_parts(lod, mats)
        combined = [body_lod]
        for wname, wpos in wheel_coords:
            combined.append(build_wheel(f"Temp_{wname}_L{lod}", wpos, mats["rubber"], mats["rim"], mats["steel"], segs=w_segs, include_treads=False))
        arch_lib.join_parts(combined, f"UtilityTruck_LOD{lod}", uv=True)

    # Low-poly compound _COL boxes
    col_parts = [
        arch_lib.add_box("Truck_Hull_COL", (0.0, 0.02, 0.88), (1.96, 4.52, 0.78), None),
        arch_lib.add_box("Truck_Cab_COL", (0.0, -0.14, 1.62), (1.82, 1.38, 0.76), None),
    ]
    for p in col_parts:
        apply_transforms(p)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED UTILITY TRUCK: {out_path}")


if __name__ == "__main__":
    main()
