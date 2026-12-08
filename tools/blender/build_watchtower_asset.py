"""Zero Line — Regional Timber & Galvanized Steel Sniper Watchtower (env_watchtower_v1) Builder.

Creates editable art-source/environments/env_watchtower_v1.blend:
  - Concrete foundation footings, galvanized steel frame & cross-bracing struts
  - Heavy weathered timber deck (top flush at Z=2.40m, 2.2 x 2.2 m footprint) + kickboards
  - Front steel ladder centered at (X=+0.68, Y=-1.22) matching WatchtowerLadderClimb ClimbableVolume
  - Extended corner posts + pitched corrugated metal sniper canopy roof (Z=4.35-4.72m)
    with rain eaves & tactical lower wind-baffle boards leaving full standing/crouch/prone view
  - LOD0 / LOD1 / LOD2 + walkable Deck/Rail *_COL colliders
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


def add_beam(name: str, p1: tuple[float, float, float], p2: tuple[float, float, float], radius: float, segs: int, mat: bpy.types.Material) -> bpy.types.Object:
    v1, v2 = Vector(p1), Vector(p2)
    diff = v2 - v1
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=diff.length, location=(v1 + v2) * 0.5)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = diff.to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def add_box(name: str, center: tuple[float, float, float], size: tuple[float, float, float], mat: bpy.types.Material | None = None, rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_tower_mesh(
    prefix: str,
    mat_steel: bpy.types.Material,
    mat_wood: bpy.types.Material,
    mat_ladder: bpy.types.Material,
    mat_conc: bpy.types.Material,
    mat_roof: bpy.types.Material,
    segs: int,
    lod: int,
) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    half_w = 1.10
    deck_z = 2.40
    rail_z = 3.35
    canopy_z = 4.48

    # 4 corner structural posts extending up to canopy roof + concrete pier blocks
    corners = [(-half_w, -half_w), (half_w, -half_w), (-half_w, half_w), (half_w, half_w)]
    for i, (cx, cy) in enumerate(corners):
        post_h = canopy_z if lod <= 1 else rail_z
        parts.append(add_box(f"{prefix}_Post{i}", (cx, cy, post_h * 0.5), (0.11, 0.11, post_h), mat_steel))
        parts.append(add_box(f"{prefix}_ConcretePier{i}", (cx, cy, 0.08), (0.30, 0.30, 0.24), mat_conc))

    # Deck perimeter steel framing + sub-joists
    parts.append(add_box(f"{prefix}_RimF", (0.0, -half_w, deck_z - 0.06), (2.10, 0.08, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimB", (0.0, half_w, deck_z - 0.06), (2.10, 0.08, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimL", (-half_w, 0.0, deck_z - 0.06), (0.08, 2.10, 0.12), mat_steel))
    parts.append(add_box(f"{prefix}_RimR", (half_w, 0.0, deck_z - 0.06), (0.08, 2.10, 0.12), mat_steel))

    # Timber deck planks (top flush at Z = 2.40 m)
    if lod == 0:
        for idx in range(8):
            py = -0.96 + idx * 0.274
            parts.append(add_box(f"{prefix}_Plank{idx}", (0.0, py, deck_z - 0.025), (2.10, 0.24, 0.05), mat_wood))
        # Timber wind-baffle boards on side/back deck perimeter
        parts.append(add_box(f"{prefix}_BaffleB", (0.0, half_w - 0.05, 2.66), (2.06, 0.04, 0.42), mat_wood))
        parts.append(add_box(f"{prefix}_BaffleL", (-half_w + 0.05, 0.0, 2.66), (0.04, 2.06, 0.42), mat_wood))
        parts.append(add_box(f"{prefix}_BaffleR", (half_w - 0.05, 0.0, 2.66), (0.04, 2.06, 0.42), mat_wood))
    else:
        parts.append(add_box(f"{prefix}_DeckSolid", (0.0, 0.0, deck_z - 0.025), (2.12, 2.12, 0.05), mat_wood))

    # Perimeter safety rails + open +X side front ladder notch
    parts.append(add_box(f"{prefix}_RailB_Top", (0.0, half_w, rail_z), (2.26, 0.06, 0.06), mat_wood))
    parts.append(add_box(f"{prefix}_RailL_Top", (-half_w, 0.0, rail_z), (0.06, 2.26, 0.06), mat_wood))
    parts.append(add_box(f"{prefix}_RailR_Top", (half_w, 0.0, rail_z), (0.06, 2.26, 0.06), mat_wood))
    parts.append(add_box(f"{prefix}_RailF_Top", (-0.42, -half_w, rail_z), (1.36, 0.06, 0.06), mat_wood))
    parts.append(add_box(f"{prefix}_RailF_Mid", (-0.42, -half_w, 2.88), (1.36, 0.04, 0.04), mat_steel))
    parts.append(add_box(f"{prefix}_GatePost", (0.26, -half_w, 2.88), (0.06, 0.06, 0.98), mat_steel))

    # Sloped corrugated metal watchtower canopy roof (high at +Y back -> draining front/back cleanly)
    if lod <= 1:
        parts.append(add_box(f"{prefix}_CanopyRoof", (0.0, 0.0, canopy_z + 0.05), (2.82, 2.82, 0.08), mat_roof, (7.5, 0.0, 0.0)))
        parts.append(add_box(f"{prefix}_HeaderL", (-half_w, 0.0, canopy_z - 0.06), (0.08, 2.28, 0.12), mat_wood))
        parts.append(add_box(f"{prefix}_HeaderR", (half_w, 0.0, canopy_z - 0.06), (0.08, 2.28, 0.12), mat_wood))
        if lod == 0:
            for rx in (-2, -1, 0, 1, 2):
                parts.append(add_box(f"{prefix}_CanopyRib_{rx}", (rx * 0.56, 0.0, canopy_z + 0.11), (0.04, 2.80, 0.04), mat_steel, (7.5, 0.0, 0.0)))

    # Diagonal structural X-braces
    if lod <= 1:
        for sx in (-half_w, half_w):
            parts.append(add_beam(f"{prefix}_BraceSideA_{sx:.1f}", (sx, -half_w, 0.15), (sx, half_w, 2.25), 0.025, segs, mat_steel))
            parts.append(add_beam(f"{prefix}_BraceSideB_{sx:.1f}", (sx, half_w, 0.15), (sx, -half_w, 2.25), 0.025, segs, mat_steel))
        parts.append(add_beam(f"{prefix}_BraceBackA", (-half_w, half_w, 0.15), (half_w, half_w, 2.25), 0.025, segs, mat_steel))
        parts.append(add_beam(f"{prefix}_BraceBackB", (half_w, half_w, 0.15), (-half_w, half_w, 2.25), 0.025, segs, mat_steel))

    # Front Steel Ladder centered at X = +0.68 m, Y = -1.22 m
    lx_l, lx_r, ly = 0.44, 0.92, -1.22
    parts.append(add_beam(f"{prefix}_LadderRailL", (lx_l, ly, 0.0), (lx_l, -1.16, deck_z + 0.55), 0.022, segs, mat_ladder))
    parts.append(add_beam(f"{prefix}_LadderRailR", (lx_r, ly, 0.0), (lx_r, -1.16, deck_z + 0.55), 0.022, segs, mat_ladder))
    rung_count = 8 if lod == 0 else 4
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
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return tower


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_steel = make_pbr_material("MAT_Tower_GalvanizedSteel", (0.24, 0.26, 0.28), metallic=0.72, roughness=0.48)
    mat_wood = make_pbr_material("MAT_Tower_AgedTimber", (0.26, 0.19, 0.13), metallic=0.0, roughness=0.82)
    mat_ladder = make_pbr_material("MAT_Tower_SafetySteel", (0.45, 0.36, 0.12), metallic=0.35, roughness=0.52)
    mat_conc = make_pbr_material("MAT_Tower_CastConcrete", (0.33, 0.34, 0.32), metallic=0.0, roughness=0.90)
    mat_roof = make_pbr_material("MAT_Tower_CorrugatedSteel", (0.16, 0.18, 0.19), metallic=0.55, roughness=0.52)

    build_tower_mesh("Watchtower_LOD0", mat_steel, mat_wood, mat_ladder, mat_conc, mat_roof, segs=10, lod=0)
    build_tower_mesh("Watchtower_LOD1", mat_steel, mat_wood, mat_ladder, mat_conc, mat_roof, segs=6, lod=1)
    build_tower_mesh("Watchtower_LOD2", mat_steel, mat_wood, mat_ladder, mat_conc, mat_roof, segs=5, lod=2)

    col_specs = [
        ("Watchtower_COL_Deck", (0.0, 0.0, 2.34), (2.30, 2.30, 0.12)),
        ("Watchtower_COL_RailB", (0.0, 1.10, 2.92), (2.26, 0.10, 0.95)),
        ("Watchtower_COL_RailL", (-1.10, 0.0, 2.92), (0.10, 2.26, 0.95)),
        ("Watchtower_COL_RailR", (1.10, 0.0, 2.92), (0.10, 2.26, 0.95)),
        ("Watchtower_COL_RailF", (-0.42, -1.10, 2.92), (1.38, 0.10, 0.95)),
        ("Watchtower_COL_Canopy", (0.0, 0.0, 4.52), (2.75, 2.75, 0.12)),
    ]
    for cname, cpos, csize in col_specs:
        add_box(cname, cpos, csize)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WATCHTOWER: {out_path}")


if __name__ == "__main__":
    main()
