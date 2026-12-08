"""Zero Line — Tactical Sniper Observation Watchtower Generator (env_watchtower_v1).

Creates an editable Blender project with:
  - 4 grounded structural steel legs (2.4 m deck height, 2.2 x 2.2 m footprint)
  - Timber plank deck at Z = 2.40 m + steel perimeter framing
  - Waist-high perimeter safety rails (open front ladder notch for clean entry)
  - Cross-bracing struts + front steel ladder with 8 rungs
  - Calibrated ACES PBR materials, smart UVs, LOD0, LOD1, and multi-part *_COL colliders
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
    parser = argparse.ArgumentParser(description="Generate env_watchtower_v1.blend.")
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


def add_uvs(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def add_beam(name: str, p1: tuple[float, float, float], p2: tuple[float, float, float], radius: float, segs: int, mat: bpy.types.Material) -> bpy.types.Object:
    v1 = Vector(p1)
    v2 = Vector(p2)
    diff = v2 - v1
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=diff.length, location=(v1 + v2) * 0.5)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = diff.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)
    return obj


def add_box(name: str, center: tuple[float, float, float], size: tuple[float, float, float], mat: bpy.types.Material | None = None) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_tower_mesh(prefix: str, mat_steel: bpy.types.Material, mat_wood: bpy.types.Material, mat_ladder: bpy.types.Material, segs: int, detailed: bool) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    half_w = 1.10
    deck_z = 2.40
    rail_z = 3.35

    # 4 corner columns (ground Z=0.0 to rail top Z=3.35) + base footplates
    corners = [(-half_w, -half_w), (half_w, -half_w), (-half_w, half_w), (half_w, half_w)]
    for i, (cx, cy) in enumerate(corners):
        parts.append(add_box(f"{prefix}_Post{i}", (cx, cy, rail_z * 0.5), (0.10, 0.10, rail_z), mat_steel))
        parts.append(add_box(f"{prefix}_Foot{i}", (cx, cy, 0.02), (0.24, 0.24, 0.04), mat_steel))

    # Deck perimeter steel frame spanning cleanly between posts (no coplanar corner z-fighting)
    parts.append(add_box(f"{prefix}_RimF", (0.0, -half_w, deck_z - 0.06), (2.10, 0.08, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimB", (0.0, half_w, deck_z - 0.06), (2.10, 0.08, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimL", (-half_w, 0.0, deck_z - 0.06), (0.08, 2.10, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimR", (half_w, 0.0, deck_z - 0.06), (0.08, 2.10, 0.12), mat_steel))

    # Timber deck planks (top flush at Z = 2.40 m)
    if detailed:
        num_planks = 8
        for idx in range(num_planks):
            py = -0.96 + idx * 0.274
            parts.append(add_box(f"{prefix}_Plank{idx}", (0.0, py, deck_z - 0.025), (2.10, 0.24, 0.05), mat_wood))
    else:
        parts.append(add_box(f"{prefix}_DeckSolid", (0.0, 0.0, deck_z - 0.025), (2.12, 2.12, 0.05), mat_wood))

    # Perimeter safety rails (Back rail full, Left/Right rails full, Front (-Y) partial leaving ladder gap at +X side)
    parts.append(add_box(f"{prefix}_RailB_Top", (0.0, half_w, rail_z), (2.26, 0.06, 0.06), mat_steel))
    parts.append(add_box(f"{prefix}_RailB_Mid", (0.0, half_w, 2.88), (2.20, 0.04, 0.04), mat_steel))
    parts.append(add_box(f"{prefix}_RailL_Top", (-half_w, 0.0, rail_z), (0.06, 2.26, 0.06), mat_steel))
    parts.append(add_box(f"{prefix}_RailL_Mid", (-half_w, 0.0, 2.88), (0.04, 2.20, 0.04), mat_steel))
    parts.append(add_box(f"{prefix}_RailR_Top", (half_w, 0.0, rail_z), (0.06, 2.26, 0.06), mat_steel))
    parts.append(add_box(f"{prefix}_RailR_Mid", (half_w, 0.0, 2.88), (0.04, 2.20, 0.04), mat_steel))
    # Front rail: leave 0.75 m opening on right side (x from +0.35 to +1.10) for ladder climb access
    parts.append(add_box(f"{prefix}_RailF_Top", (-0.42, -half_w, rail_z), (1.36, 0.06, 0.06), mat_steel))
    parts.append(add_box(f"{prefix}_RailF_Mid", (-0.42, -half_w, 2.88), (1.36, 0.04, 0.04), mat_steel))
    parts.append(add_box(f"{prefix}_GatePost", (0.26, -half_w, 2.88), (0.06, 0.06, 0.98), mat_steel))

    # Diagonal structural X-braces on Left, Right, and Back bays
    if detailed:
        for sx in (-half_w, half_w):
            parts.append(add_beam(f"{prefix}_BraceSideA_{sx:.1f}", (sx, -half_w, 0.15), (sx, half_w, 2.25), 0.025, segs, mat_steel))
            parts.append(add_beam(f"{prefix}_BraceSideB_{sx:.1f}", (sx, half_w, 0.15), (sx, -half_w, 2.25), 0.025, segs, mat_steel))
        parts.append(add_beam(f"{prefix}_BraceBackA", (-half_w, half_w, 0.15), (half_w, half_w, 2.25), 0.025, segs, mat_steel))
        parts.append(add_beam(f"{prefix}_BraceBackB", (half_w, half_w, 0.15), (-half_w, half_w, 2.25), 0.025, segs, mat_steel))

    # Front Steel Ladder centered at X = +0.68m, Y = -1.24m (flush against front edge)
    lx_l, lx_r = 0.44, 0.92
    ly = -1.22
    parts.append(add_beam(f"{prefix}_LadderRailL", (lx_l, ly, 0.0), (lx_l, -1.16, deck_z + 0.55), 0.022, segs, mat_ladder))
    parts.append(add_beam(f"{prefix}_LadderRailR", (lx_r, ly, 0.0), (lx_r, -1.16, deck_z + 0.55), 0.022, segs, mat_ladder))
    rung_count = 8 if detailed else 4
    for r in range(rung_count):
        rz = 0.28 + r * (2.10 / max(rung_count - 1, 1))
        ry = -1.22 + (rz / 2.95) * 0.06
        parts.append(add_beam(f"{prefix}_Rung{r}", (lx_l, ry, rz), (lx_r, ry, rz), 0.015, segs, mat_ladder))

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    tower = bpy.context.active_object
    tower.name = prefix
    apply_transforms(tower)
    add_uvs(tower)
    return tower


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_steel = make_pbr_material("MAT_Tower_GalvanizedSteel", (0.24, 0.26, 0.28), metallic=0.72, roughness=0.48)
    mat_wood = make_pbr_material("MAT_Tower_WeatheredTimber", (0.29, 0.22, 0.15), metallic=0.0, roughness=0.82)
    mat_ladder = make_pbr_material("MAT_Tower_SafetySteel", (0.45, 0.36, 0.12), metallic=0.35, roughness=0.52)

    build_tower_mesh("Watchtower_LOD0", mat_steel, mat_wood, mat_ladder, segs=10, detailed=True)
    build_tower_mesh("Watchtower_LOD1", mat_steel, mat_wood, mat_ladder, segs=6, detailed=False)

    # Walkable deck + back/side rail colliders (*_COL) so player can stand & move on top deck
    col_specs = [
        ("Watchtower_COL_Deck", (0.0, 0.0, 2.34), (2.30, 2.30, 0.12)),
        ("Watchtower_COL_RailB", (0.0, 1.10, 2.92), (2.26, 0.10, 0.95)),
        ("Watchtower_COL_RailL", (-1.10, 0.0, 2.92), (0.10, 2.26, 0.95)),
        ("Watchtower_COL_RailR", (1.10, 0.0, 2.92), (0.10, 2.26, 0.95)),
        ("Watchtower_COL_RailF", (-0.42, -1.10, 2.92), (1.38, 0.10, 0.95)),
    ]
    for cname, cpos, csize in col_specs:
        cobj = add_box(cname, cpos, csize)
        apply_transforms(cobj)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
