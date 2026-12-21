"""Zero Line — Reinforced Sub-Arctic Concrete Command Bunker (env_subarctic_bunker_v1) Builder.

Generates art-source/environments/env_subarctic_bunker_v1.blend (Subphase P30.4):
  - 8.0m x 6.0m x 3.4m cast-concrete arctic fortification with chamfered corner buttresses
  - Walkable interior (2.65m headroom), armored south blast doorway (1.4m x 2.35m)
  - North/East/West panoramic sniper embrasure firing slits with steel blast shutters
  - Interior comms desk, tactical map board, wall gear locker, roof exhaust stack & snow parapet
  - Non-blocking multi-part _COL hulls keeping doorway and interior walkable
  - LOD0, LOD1, LOD2 + _COL with Smart UVs and PBR materials.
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
    parser = argparse.ArgumentParser(description="Build Reinforced Sub-Arctic Command Bunker.")
    parser.add_argument("--out", required=True, help="Output .blend path")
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


def add_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], rot_deg: tuple[float, float, float], mat: bpy.types.Material | None, bevel: float = 0.0) -> bpy.types.Object:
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
        bm.to_mesh(obj.data)
        bm.free()
    if mat is not None:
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


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    m_conc = make_pbr_mat("MAT_Bunker_FrostConcrete", (0.46, 0.49, 0.52), metallic=0.0, roughness=0.88)
    m_dark_conc = make_pbr_mat("MAT_Bunker_PlinthConcrete", (0.30, 0.33, 0.36), metallic=0.0, roughness=0.90)
    m_steel = make_pbr_mat("MAT_Bunker_ArmorSteel", (0.18, 0.21, 0.24), metallic=0.72, roughness=0.38)
    m_snow = make_pbr_mat("MAT_Bunker_RoofSnowDrift", (0.86, 0.90, 0.94), metallic=0.0, roughness=0.74)
    m_console = make_pbr_mat("MAT_Bunker_CommsConsole", (0.14, 0.17, 0.20), metallic=0.45, roughness=0.42)
    m_screen = make_pbr_mat("MAT_Bunker_TacticalScreen", (0.10, 0.42, 0.34), metallic=0.10, roughness=0.18)

    parts: list[bpy.types.Object] = []

    # Foundation plinth & walkable interior floor (Z=0..0.20)
    parts.append(add_box("FloorSlab", (0.0, 0.0, 0.10), (8.2, 6.2, 0.20), (0.0, 0.0, 0.0), m_dark_conc, 0.02))

    # North wall (Y=+2.80) with panoramic embrasure firing slit (Z=1.25..1.80)
    parts.append(add_box("WallN_Lower", (0.0, 2.80, 0.725), (8.0, 0.40, 1.05), (0.0, 0.0, 0.0), m_conc, 0.02))
    parts.append(add_box("WallN_Upper", (0.0, 2.80, 2.35), (8.0, 0.40, 1.10), (0.0, 0.0, 0.0), m_conc, 0.02))
    parts.append(add_box("WallN_PillarL", (-3.15, 2.80, 1.525), (1.70, 0.40, 0.55), (0.0, 0.0, 0.0), m_conc, 0.01))
    parts.append(add_box("WallN_PillarR", (3.15, 2.80, 1.525), (1.70, 0.40, 0.55), (0.0, 0.0, 0.0), m_conc, 0.01))
    parts.append(add_box("EmbrasureShutterN", (0.0, 3.04, 1.92), (4.70, 0.10, 0.26), (-22.0, 0.0, 0.0), m_steel, 0.01))

    # South wall (Y=-2.80) with open 1.4m x 2.35m armored doorway centered at X=0
    parts.append(add_box("WallS_Left", (-2.35, -2.80, 1.55), (3.30, 0.40, 2.70), (0.0, 0.0, 0.0), m_conc, 0.02))
    parts.append(add_box("WallS_Right", (2.35, -2.80, 1.55), (3.30, 0.40, 2.70), (0.0, 0.0, 0.0), m_conc, 0.02))
    parts.append(add_box("WallS_Lintel", (0.0, -2.80, 2.725), (1.40, 0.40, 0.35), (0.0, 0.0, 0.0), m_conc, 0.02))
    # Armored steel door jambs & blast canopy
    parts.append(add_box("DoorJambL", (-0.74, -2.80, 1.375), (0.10, 0.46, 2.35), (0.0, 0.0, 0.0), m_steel, 0.01))
    parts.append(add_box("DoorJambR", (0.74, -2.80, 1.375), (0.10, 0.46, 2.35), (0.0, 0.0, 0.0), m_steel, 0.01))
    parts.append(add_box("DoorCanopy", (0.0, -3.28, 2.66), (2.20, 0.72, 0.16), (8.0, 0.0, 0.0), m_steel, 0.01))

    # West & East walls (X=-3.80, X=+3.80) with side firing slits
    for sx, tag in ((-3.80, "W"), (3.80, "E")):
        parts.append(add_box(f"Wall{tag}_Lower", (sx, 0.0, 0.725), (0.40, 5.20, 1.05), (0.0, 0.0, 0.0), m_conc, 0.02))
        parts.append(add_box(f"Wall{tag}_Upper", (sx, 0.0, 2.35), (0.40, 5.20, 1.10), (0.0, 0.0, 0.0), m_conc, 0.02))
        parts.append(add_box(f"Wall{tag}_PillarN", (sx, 1.85, 1.525), (0.40, 1.50, 0.55), (0.0, 0.0, 0.0), m_conc, 0.01))
        parts.append(add_box(f"Wall{tag}_PillarS", (sx, -1.85, 1.525), (0.40, 1.50, 0.55), (0.0, 0.0, 0.0), m_conc, 0.01))

    # Chamfered reinforced corner buttresses
    for bx in (-3.95, 3.95):
        for by in (-2.95, 2.95):
            parts.append(add_box(f"Buttress_{bx}_{by}", (bx, by, 1.55), (0.68, 0.68, 2.85), (0.0, 0.0, 45.0), m_dark_conc, 0.02))

    # Reinforced concrete roof slab + snow drift cap + exhaust stack
    parts.append(add_box("RoofSlab", (0.0, 0.0, 3.08), (8.45, 6.45, 0.38), (0.0, 0.0, 0.0), m_conc, 0.04))
    parts.append(add_box("RoofSnowCap", (0.0, 0.10, 3.34), (7.80, 5.80, 0.18), (0.0, 0.0, 0.0), m_snow, 0.06))
    parts.append(add_cyl("ExhaustStack", (2.60, 1.60, 3.78), 0.16, 0.95, (0.0, 0.0, 0.0), 12, m_steel))
    parts.append(add_cyl("ExhaustCap", (2.60, 1.60, 4.30), 0.24, 0.08, (0.0, 0.0, 0.0), 12, m_steel))
    parts.append(add_cyl("ArcticAntennaMast", (-2.80, 1.80, 4.35), 0.045, 2.10, (0.0, 0.0, 0.0), 8, m_steel))

    # Interior storytelling furnishings: comms console, tactical screen & gear locker
    parts.append(add_box("CommsDesk", (-1.85, 2.05, 0.62), (1.75, 0.72, 0.84), (0.0, 0.0, 0.0), m_console, 0.015))
    parts.append(add_box("CommsMonitor", (-1.85, 2.22, 1.24), (1.10, 0.14, 0.44), (-12.0, 0.0, 0.0), m_screen, 0.01))
    parts.append(add_box("GearLocker", (2.75, 1.95, 1.15), (0.95, 0.56, 1.90), (0.0, 0.0, 0.0), m_steel, 0.015))
    parts.append(add_box("AmmoBench", (2.45, -1.65, 0.48), (1.35, 0.58, 0.56), (0.0, 0.0, 0.0), m_console, 0.015))

    lod0 = join_and_uv(parts, "SubarcticBunker_LOD0")
    for suffix, ratio in (("_LOD1", 0.55), ("_LOD2", 0.30)):
        dup = lod0.copy()
        dup.data = lod0.data.copy()
        dup.name = f"SubarcticBunker{suffix}"
        bpy.context.scene.collection.objects.link(dup)
        mod = dup.modifiers.new(name="Decimate", type="DECIMATE")
        mod.ratio = ratio
        bpy.ops.object.select_all(action="DESELECT")
        dup.select_set(True)
        bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=mod.name)

    # Non-blocking multi-part _COL hulls (doorway & interior completely open!)
    col_specs = [
        ("SubarcticBunker_Floor_COL", (0.0, 0.0, 0.10), (8.2, 6.2, 0.20)),
        ("SubarcticBunker_Roof_COL", (0.0, 0.0, 3.08), (8.45, 6.45, 0.38)),
        ("SubarcticBunker_WallN_COL", (0.0, 2.80, 1.55), (8.0, 0.42, 2.70)),
        ("SubarcticBunker_WallW_COL", (-3.80, 0.0, 1.55), (0.42, 5.20, 2.70)),
        ("SubarcticBunker_WallE_COL", (3.80, 0.0, 1.55), (0.42, 5.20, 2.70)),
        ("SubarcticBunker_WallSL_COL", (-2.35, -2.80, 1.55), (3.30, 0.42, 2.70)),
        ("SubarcticBunker_WallSR_COL", (2.35, -2.80, 1.55), (3.30, 0.42, 2.70)),
    ]
    for cname, cloc, cdims in col_specs:
        add_box(cname, cloc, cdims, (0.0, 0.0, 0.0), None, 0.0)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED SUBARCTIC BUNKER: {out_path}")


if __name__ == "__main__":
    main()
