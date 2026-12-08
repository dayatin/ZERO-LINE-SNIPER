"""Zero Line — P-9C Kestrel Suppressed Tactical Sidearm Generator (wpn_p9c_kestrel_v1).

Orientation (Blender -> glTF Y-up): +Y = Muzzle (-Z in Godot), +Z = Up, +X = Right.
Articulated parts:
  - Kestrel_Frame_LOD0 (frame, under-rail, textured grip, suppressor)
  - Kestrel_Slide_LOD0 (reciprocating slide + iron sights, origin at frame rail)
  - Kestrel_Magazine_LOD0 (15-round detachable mag)
  - Kestrel_Frame_LOD1 (simplified LOD1)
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
    parser = argparse.ArgumentParser(description="Generate wpn_p9c_kestrel_v1.blend.")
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

    mat_frame = make_pbr_material("MAT_Kestrel_PolymerFrame", (0.07, 0.075, 0.08), metallic=0.05, roughness=0.72)
    mat_slide = make_pbr_material("MAT_Kestrel_NitrideSteel", (0.10, 0.11, 0.12), metallic=0.86, roughness=0.34)
    mat_sight = make_pbr_material("MAT_Kestrel_TritiumSight", (0.20, 0.72, 0.24), metallic=0.0, roughness=0.40)

    # 1. Pistol Frame + Grip + Suppressor (Kestrel_Frame_LOD0)
    frame_parts: list[bpy.types.Object] = []
    frame_parts.append(add_box("Frame_Rail", (0.0, 0.015, 0.0), (0.028, 0.175, 0.022), mat_frame))
    frame_parts.append(add_box("Frame_Grip", (0.0, -0.052, -0.054), (0.030, 0.046, 0.102), mat_frame, (-16.0, 0.0, 0.0)))
    frame_parts.append(add_box("Frame_TriggerGuard", (0.0, 0.005, -0.022), (0.014, 0.046, 0.026), mat_frame))
    frame_parts.append(add_cyl_y("Frame_Suppressor", (0.0, 0.175, 0.016), 0.016, 0.145, 18, mat_slide))
    join_parts(frame_parts, "Kestrel_Frame_LOD0", (0.0, 0.0, 0.0))

    # 2. Reciprocating Slide + Tall Suppressor-Height Iron Sights (Kestrel_Slide_LOD0)
    slide_parts: list[bpy.types.Object] = []
    slide_parts.append(add_box("Slide_Body", (0.0, 0.010, 0.020), (0.028, 0.185, 0.026), mat_slide))
    slide_parts.append(add_box("Slide_RearSight", (0.0, -0.072, 0.036), (0.016, 0.010, 0.007), mat_sight))
    slide_parts.append(add_box("Slide_FrontSight", (0.0, 0.092, 0.036), (0.004, 0.008, 0.007), mat_sight))
    join_parts(slide_parts, "Kestrel_Slide_LOD0", (0.0, 0.010, 0.020))

    # 3. Detachable Magazine (Kestrel_Magazine_LOD0)
    mag_parts: list[bpy.types.Object] = []
    mag_parts.append(add_box("Mag_Tube", (0.0, -0.052, -0.056), (0.022, 0.036, 0.096), mat_slide, (-16.0, 0.0, 0.0)))
    mag_parts.append(add_box("Mag_Basepad", (0.0, -0.068, -0.108), (0.028, 0.044, 0.012), mat_frame, (-16.0, 0.0, 0.0)))
    join_parts(mag_parts, "Kestrel_Magazine_LOD0", (0.0, -0.052, -0.035))

    # 4. Simplified LOD1
    lod1_parts: list[bpy.types.Object] = []
    lod1_parts.append(add_box("Kestrel_LOD1_Body", (0.0, 0.010, 0.010), (0.030, 0.185, 0.042), mat_slide))
    lod1_parts.append(add_cyl_y("Kestrel_LOD1_Supp", (0.0, 0.175, 0.016), 0.016, 0.145, 8, mat_slide))
    join_parts(lod1_parts, "Kestrel_Frame_LOD1", (0.0, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
