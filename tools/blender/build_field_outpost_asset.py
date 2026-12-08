"""Zero Line — Regional Nordic Timber & Concrete Field Outpost (env_field_outpost_v1) Builder.

Creates editable art-source/environments/env_field_outpost_v1.blend (6.0m x 5.0m footprint):
  - Enterable concrete-and-timber tactical station preserving clear 1.4m +Y doorway
    (X in -0.70..+0.70, Z < 2.35) and open -Y/+-X sniper window bays (back bay matches
    OutpostWindowGlass at 2.55x1.08 centered at (0, -2.35, 1.56) Blender / +2.35 Z glTF)
  - Granite foundation plinth, sloped corrugated metal roof overhang + gutters/downspout,
    horizontally clad timber upper facade, corner pilasters, mullioned steel window frames
  - Furnished sniper interior: comms desk & monitor (-1.35, -1.65), wall weapon locker,
    tactical shelf/crates, overhead caged work lamp, concrete entry stoop
  - LOD0 / LOD1 / LOD2 + non-overlapping multi-part Outpost_*_COL proxies
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build regional Nordic/concrete field outpost interior asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def add_box(
    name: str,
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    mat: bpy.types.Material | None = None,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = dims
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def add_cyl(
    name: str,
    loc: tuple[float, float, float],
    radius: float,
    depth: float,
    segs: int,
    mat: bpy.types.Material,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def join_parts(parts: list[bpy.types.Object], final_name: str, uv: bool = True) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if uv:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def wall_specs() -> list[tuple[str, tuple[float, float, float], tuple[float, float, float], str]]:
    """Return structural collision & core wall shells: doorway (+Y) and 3 sniper windows remain open."""
    return [
        ("Floor", (0.0, 0.0, 0.08), (6.0, 5.0, 0.16), "concrete"),
        ("Roof", (0.0, 0.0, 3.06), (6.1, 5.1, 0.18), "concrete"),
        # Back wall (-Y = -2.35): center 2.6m window (X in -1.30..+1.30, Z in 1.00..2.12) clear for OutpostWindowGlass
        ("BackSill", (0.0, -2.35, 0.58), (5.6, 0.30, 0.84), "concrete"),
        ("BackHead", (0.0, -2.35, 2.58), (5.6, 0.30, 0.92), "timber"),
        ("BackPierL", (-2.05, -2.35, 1.56), (1.5, 0.30, 1.12), "timber"),
        ("BackPierR", (2.05, -2.35, 1.56), (1.5, 0.30, 1.12), "timber"),
        # Front wall (+Y = +2.35): center doorway (X in -0.70..+0.70, Z < 2.35) clear!
        ("FrontL", (-1.85, 2.35, 1.59), (2.3, 0.30, 2.90), "timber"),
        ("FrontR", (1.85, 2.35, 1.59), (2.3, 0.30, 2.90), "timber"),
        ("FrontLintel", (0.0, 2.35, 2.71), (1.4, 0.30, 0.66), "steel"),
        # Left wall (-X = -2.85): middle window open
        ("LeftSill", (-2.85, 0.0, 0.58), (0.30, 4.4, 0.84), "concrete"),
        ("LeftHead", (-2.85, 0.0, 2.58), (0.30, 4.4, 0.92), "timber"),
        ("LeftPierF", (-2.85, 1.60, 1.56), (0.30, 1.2, 1.12), "timber"),
        ("LeftPierB", (-2.85, -1.60, 1.56), (0.30, 1.2, 1.12), "timber"),
        # Right wall (+X = +2.85): middle window open
        ("RightSill", (2.85, 0.0, 0.58), (0.30, 4.4, 0.84), "concrete"),
        ("RightHead", (2.85, 0.0, 2.58), (0.30, 4.4, 0.92), "timber"),
        ("RightPierF", (2.85, 1.60, 1.56), (0.30, 1.2, 1.12), "timber"),
        ("RightPierB", (2.85, -1.60, 1.56), (0.30, 1.2, 1.12), "timber"),
    ]


def add_architectural_detail(parts: list[bpy.types.Object], mats: dict[str, bpy.types.Material]) -> None:
    # 1. Stepped stone foundation plinth & front concrete doorstep
    parts.append(add_box("StonePlinthBase", (0.0, 0.0, -0.04), (6.24, 5.24, 0.24), mats["stone"]))
    parts.append(add_box("EntryStoopStep", (0.0, 2.75, 0.08), (1.85, 0.72, 0.16), mats["concrete"]))

    # 2. Corner steel & timber pilasters + horizontal lower concrete wainscot band
    for cx in (-2.96, 2.96):
        for cy in (-2.46, 2.46):
            parts.append(add_box(f"CornerPost_{cx}_{cy}", (cx, cy, 1.58), (0.20, 0.20, 3.08), mats["steel"]))
    parts.append(add_box("FrontWainscotL", (-1.85, 2.49, 0.58), (2.25, 0.06, 0.86), mats["concrete"]))
    parts.append(add_box("FrontWainscotR", (1.85, 2.49, 0.58), (2.25, 0.06, 0.86), mats["concrete"]))
    parts.append(add_box("DoorFrameL", (-0.72, 2.38, 1.26), (0.09, 0.36, 2.24), mats["steel"]))
    parts.append(add_box("DoorFrameR", (0.72, 2.38, 1.26), (0.09, 0.36, 2.24), mats["steel"]))
    parts.append(add_box("DoorAwningPorch", (0.0, 2.86, 2.62), (2.10, 0.88, 0.09), mats["roof"], (-10.0, 0.0, 0.0)))
    parts.append(add_box("PorchBracketL", (-0.88, 2.72, 2.42), (0.06, 0.65, 0.08), mats["steel"], (-28.0, 0.0, 0.0)))
    parts.append(add_box("PorchBracketR", (0.88, 2.72, 2.42), (0.06, 0.65, 0.08), mats["steel"], (-28.0, 0.0, 0.0)))

    # 3. Seated pitched corrugated metal roof (no wedge gap above ceiling slab) + perimeter eaves
    parts.append(add_box("ClerestoryCurb", (0.0, 0.0, 3.16), (6.08, 5.08, 0.24), mats["steel"]))
    parts.append(add_box("PitchedRoofDeck", (0.0, 0.0, 3.24), (6.92, 5.88, 0.16), mats["roof"], (-3.2, 0.0, 0.0)))
    parts.append(add_box("RoofFrontFascia", (0.0, 2.92, 3.38), (6.96, 0.10, 0.18), mats["steel"]))
    parts.append(add_box("RoofBackGutter", (0.0, -2.92, 3.04), (6.96, 0.12, 0.12), mats["steel"]))
    parts.append(add_cyl("RainDownspout", (-2.98, -2.62, 1.52), 0.048, 3.04, 8, mats["steel"]))
    for rx in range(-3, 4):
        parts.append(add_box(f"RoofStandingRib_{rx}", (rx * 0.96, 0.0, 3.34), (0.07, 5.82, 0.05), mats["steel"], (-3.2, 0.0, 0.0)))

    # 4. Concrete window sills & steel mullions around Back, Left, Right sniper windows
    parts.append(add_box("BackWindowSill", (0.0, -2.42, 0.99), (2.78, 0.42, 0.07), mats["concrete"]))
    parts.append(add_box("BackWindowMullionL", (-0.52, -2.35, 1.56), (0.05, 0.14, 1.12), mats["steel"]))
    parts.append(add_box("BackWindowMullionR", (0.52, -2.35, 1.56), (0.05, 0.14, 1.12), mats["steel"]))
    for sgn, nm in ((-1.0, "L"), (1.0, "R")):
        parts.append(add_box(f"SideSill_{nm}", (sgn * 2.90, 0.0, 0.99), (0.42, 2.16, 0.07), mats["concrete"]))
        parts.append(add_box(f"SideMullion_{nm}", (sgn * 2.85, 0.0, 1.56), (0.14, 0.05, 1.12), mats["steel"]))

    # 5. Furnished walkable interior (preserving -1.35, -1.65 comms desk clear of doorway lane)
    parts.append(add_box("InteriorDeskTop", (-1.35, -1.65, 0.92), (1.8, 0.75, 0.06), mats["timber"]))
    parts.append(add_box("InteriorDeskLegL", (-2.15, -1.65, 0.54), (0.08, 0.65, 0.76), mats["steel"]))
    parts.append(add_box("InteriorDeskLegR", (-0.55, -1.65, 0.54), (0.08, 0.65, 0.76), mats["steel"]))
    parts.append(add_box("CommsTerminal", (-1.35, -1.70, 1.15), (0.75, 0.35, 0.40), mats["console"]))
    parts.append(add_box("CommsScreen", (-1.35, -1.52, 1.18), (0.58, 0.03, 0.26), mats["screen"]))
    # East wall weapon rack & ammo supply crate (tucked flush against X = +2.50 inside wall)
    parts.append(add_box("WallLocker", (2.32, -1.55, 1.12), (0.52, 1.05, 1.92), mats["steel"]))
    parts.append(add_box("SupplyCrate", (2.28, 1.38, 0.42), (0.62, 0.88, 0.52), mats["timber"]))
    parts.append(add_box("WoodBench", (-2.28, 1.35, 0.38), (0.48, 1.45, 0.44), mats["timber"]))
    parts.append(add_cyl("CeilingLampShade", (0.0, 0.0, 2.86), 0.22, 0.14, 10, mats["steel"]))


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_conc = make_pbr_material("MAT_Outpost_CastConcrete", (0.33, 0.34, 0.32), 0.0, 0.88)
    mat_timber = make_pbr_material("MAT_Outpost_AgedTimber", (0.23, 0.16, 0.10), 0.0, 0.82)
    mat_roof = make_pbr_material("MAT_Outpost_CorrugatedSteel", (0.17, 0.19, 0.20), 0.55, 0.54)
    mat_steel = make_pbr_material("MAT_Outpost_ReinforcedSteel", (0.14, 0.15, 0.16), 0.72, 0.48)
    mat_stone = make_pbr_material("MAT_Outpost_GranitePlinth", (0.26, 0.26, 0.25), 0.0, 0.90)
    mat_console = make_pbr_material("MAT_Outpost_CommsConsole", (0.09, 0.11, 0.12), 0.35, 0.55)
    mat_screen = make_pbr_material("MAT_Outpost_RadarScreen", (0.12, 0.42, 0.28), 0.05, 0.20)
    mats = {
        "concrete": mat_conc,
        "timber": mat_timber,
        "roof": mat_roof,
        "steel": mat_steel,
        "stone": mat_stone,
        "console": mat_console,
        "screen": mat_screen,
    }

    specs = wall_specs()
    lod0_parts = [add_box(f"{t}_L0", loc, dims, mats[m]) for t, loc, dims, m in specs]
    add_architectural_detail(lod0_parts, mats)
    join_parts(lod0_parts, "FieldOutpost_LOD0", uv=True)

    lod1_parts = [add_box(f"{t}_L1", loc, dims, mats[m]) for t, loc, dims, m in specs]
    lod1_parts.append(add_box("PitchedRoof_L1", (0.0, 0.0, 3.36), (6.95, 5.95, 0.14), mats["roof"], (-5.5, 0.0, 0.0)))
    lod1_parts.append(add_box("Plinth_L1", (0.0, 0.0, -0.04), (6.24, 5.24, 0.24), mats["stone"]))
    join_parts(lod1_parts, "FieldOutpost_LOD1", uv=True)

    lod2_parts = [
        add_box("OutpostHull_L2", (0.0, 0.0, 1.56), (6.0, 5.0, 3.12), mats["timber"]),
        add_box("OutpostRoof_L2", (0.0, 0.0, 3.36), (6.95, 5.95, 0.16), mats["roof"], (-5.5, 0.0, 0.0)),
    ]
    join_parts(lod2_parts, "FieldOutpost_LOD2", uv=True)

    for t, loc, dims, _m in specs:
        add_box(f"Outpost_{t}_COL", loc, dims, None)
    add_box("Outpost_RoofPitch_COL", (0.0, 0.0, 3.36), (6.95, 5.95, 0.14), None, (-5.5, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED FIELD OUTPOST: {out_path}")


if __name__ == "__main__":
    main()
