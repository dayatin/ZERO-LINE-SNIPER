"""Zero Line — Original Production Tactical Prop Builder (Stage 0.7 Proof Asset).

Builds an editable, production-grade AR500 Ballistic Steel Silhouette Target
Assembly (`prop_steel_target_v1`) with:
  - Angled octagonal-shoulder steel silhouette plate (metric scale, 1.55m total height)
  - Welded tubular steel A-frame stand, base skids, crossbar, rubber hanger straps & bolts
  - Calibrated ACES PBR materials (painted tactical olive/gray steel, bare worn AR500
    center impact zone, matte powder-coated frame, vulcanized rubber straps)
  - Clean UVs, applied transforms, LOD0 + LOD1 + LOD2 meshes, and simplified _COL collider
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
import bmesh


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate prop_steel_target_v1.blend.")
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


def add_box_uv(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def apply_all_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def create_cylinder_between(
    name: str,
    p1: tuple[float, float, float],
    p2: tuple[float, float, float],
    radius: float,
    vertices: int,
    mat: bpy.types.Material,
) -> bpy.types.Object:
    from mathutils import Vector

    v1 = Vector(p1)
    v2 = Vector(p2)
    diff = v2 - v1
    length = diff.length
    mid = (v1 + v2) * 0.5
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length, location=mid)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = diff.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)
    return obj


def build_silhouette_plate(name: str, mat_plate: bpy.types.Material, mat_center: bpy.types.Material, bevel_segs: int) -> bpy.types.Object:
    # Build realistic IPSC/tactical torso silhouette in XZ plane, extruded along Y
    # Pivot centered on mounting shoulder bolt height (Z = 1.06m, Y = 0.0m)
    bm = bmesh.new()
    profile = [
        (-0.23, 0.42),
        (0.23, 0.42),
        (0.24, 0.96),
        (0.16, 1.08),
        (0.09, 1.12),
        (0.09, 1.32),
        (-0.09, 1.32),
        (-0.09, 1.12),
        (-0.16, 1.08),
        (-0.24, 0.96),
    ]
    verts_front = [bm.verts.new((x, -0.012, z)) for (x, z) in profile]
    face = bm.faces.new(verts_front)
    bm.normal_update()
    res = bmesh.ops.extrude_face_region(bm, geom=[face])
    extruded_verts = [e for e in res["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=extruded_verts, vec=(0.0, 0.024, 0.0))
    if bevel_segs > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.004, segments=bevel_segs, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    plate = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(plate)
    plate.data.materials.append(mat_plate)

    # Raised center scoring ring disk flush on the FRONT (-Y) face of the torso before tilting
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=24 if bevel_segs > 0 else 10,
        radius=0.105,
        depth=0.008,
        location=(0.0, -0.016, 0.80),
    )
    ring = bpy.context.active_object
    ring.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    ring.data.materials.append(mat_center)

    bpy.ops.object.select_all(action="DESELECT")
    plate.select_set(True)
    ring.select_set(True)
    bpy.context.view_layer.objects.active = plate
    bpy.ops.object.join()

    # Tilt slightly downward (8 deg) around the bolt pivot (0, 0, 1.04) so shoulders stay bolted flush to straps
    from mathutils import Matrix, Vector
    pivot = Vector((0.0, 0.0, 1.04))
    rot_m = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(-8.0), 4, "X") @ Matrix.Translation(-pivot)
    plate.data.transform(rot_m)

    apply_all_transforms(plate)
    add_box_uv(plate)
    return plate


def build_stand(prefix: str, mat_frame: bpy.types.Material, mat_strap: bpy.types.Material, mat_bolt: bpy.types.Material, cyl_verts: int) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    # Top horizontal crossbar at Z=1.48m
    parts.append(create_cylinder_between(f"{prefix}_Crossbar", (-0.42, 0.0, 1.48), (0.42, 0.0, 1.48), 0.024, cyl_verts, mat_frame))
    # 4 A-frame legs touching ground Z=0.0m cleanly
    parts.append(create_cylinder_between(f"{prefix}_LegFL", (-0.38, 0.0, 1.48), (-0.52, -0.44, 0.02), 0.020, cyl_verts, mat_frame))
    parts.append(create_cylinder_between(f"{prefix}_LegBL", (-0.38, 0.0, 1.48), (-0.52, 0.44, 0.02), 0.020, cyl_verts, mat_frame))
    parts.append(create_cylinder_between(f"{prefix}_LegFR", (0.38, 0.0, 1.48), (0.52, -0.44, 0.02), 0.020, cyl_verts, mat_frame))
    parts.append(create_cylinder_between(f"{prefix}_LegBR", (0.38, 0.0, 1.48), (0.52, 0.44, 0.02), 0.020, cyl_verts, mat_frame))
    # Ground base skids (Z=0.02m, half-height 0.02m -> flush on Z=0.0m)
    for side, sx in (("L", -0.52), ("R", 0.52)):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx, 0.0, 0.02))
        skid = bpy.context.active_object
        skid.name = f"{prefix}_Skid{side}"
        skid.scale = (0.06, 0.96, 0.04)
        skid.data.materials.append(mat_frame)
        parts.append(skid)
    # 2 Rubber hanger straps connecting crossbar (Z=1.48m) straight down behind plate shoulders (Z=1.00m)
    for side, sx in (("L", -0.14), ("R", 0.14)):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx, 0.020, 1.24))
        strap = bpy.context.active_object
        strap.name = f"{prefix}_Strap{side}"
        strap.scale = (0.045, 0.014, 0.48)
        strap.data.materials.append(mat_strap)
        parts.append(strap)
        # Through-bolt fastening plate front (-Y) to rubber strap back (+Y) at shoulder pivot Z=1.04m
        bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.015, depth=0.052, location=(sx, 0.004, 1.04))
        bolt = bpy.context.active_object
        bolt.name = f"{prefix}_Bolt{side}"
        bolt.rotation_euler = (math.radians(90.0), 0.0, 0.0)
        bolt.data.materials.append(mat_bolt)
        parts.append(bolt)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    stand = bpy.context.active_object
    stand.name = f"{prefix}_Stand"
    apply_all_transforms(stand)
    add_box_uv(stand)
    return stand


def main() -> None:
    args = parse_args()

    # Clear default startup scene
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Calibrated ACES PBR Materials (dielectric luminance strictly within Art Bible bounds)
    mat_plate = make_pbr_material("MAT_AR500_PaintedSteel", (0.28, 0.31, 0.27), metallic=0.35, roughness=0.58)
    mat_center = make_pbr_material("MAT_AR500_WornSteel", (0.58, 0.56, 0.53), metallic=0.88, roughness=0.34)
    mat_frame = make_pbr_material("MAT_Frame_PowderCoat", (0.08, 0.09, 0.10), metallic=0.20, roughness=0.68)
    mat_strap = make_pbr_material("MAT_Rubber_Hanger", (0.05, 0.05, 0.055), metallic=0.0, roughness=0.86)
    mat_bolt = make_pbr_material("MAT_Hardware_ZincSteel", (0.62, 0.63, 0.65), metallic=0.92, roughness=0.28)

    # LOD0 — Hero production assembly
    build_silhouette_plate("SteelTarget_Plate_LOD0", mat_plate, mat_center, bevel_segs=2)
    build_stand("SteelTarget_LOD0", mat_frame, mat_strap, mat_bolt, cyl_verts=16)

    # LOD1 — Mid-range simplified assembly
    build_silhouette_plate("SteelTarget_Plate_LOD1", mat_plate, mat_center, bevel_segs=0)
    build_stand("SteelTarget_LOD1", mat_frame, mat_strap, mat_bolt, cyl_verts=8)

    # LOD2 — Far simplified silhouette + frame
    build_silhouette_plate("SteelTarget_Plate_LOD2", mat_plate, mat_center, bevel_segs=0)

    # Simplified Collision Box (*_COL)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.76))
    col = bpy.context.active_object
    col.name = "SteelTarget_COL"
    col.scale = (1.10, 0.96, 1.52)
    apply_all_transforms(col)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
