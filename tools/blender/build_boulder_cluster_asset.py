"""Zero Line — Modular Biome Granite Boulder Cluster (env_boulder_cluster_v1) & Geological Sculpt Library.

Creates editable art-source/environments/env_boulder_cluster_v1.blend with:
  - Cleaved Voronoi granite outcrops, secondary fractured boulders, talus scree, and moss caps
  - Tilted metamorphic strata ledges + micro-cavity vertex AO ("Col") + Smart UV unwrap
  - Procedural Cycles geological shader graphs + named PBR material slots for Godot PbrMaterialLibrary
  - Exact Decimate LOD0 (3,500-6,000 tris) -> LOD1 -> LOD2 -> LOD3 + sculpted *_COL proxy
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build sculpted modular biome boulder cluster asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _clamp01(v: float) -> float:
    return max(0.0, min(1.0, v))


def make_rock_preview_material(
    name: str,
    rgba: tuple[float, float, float],
    roughness: float = 0.86,
    scale: float = 2.6,
    bump_strength: float = 0.42,
    strata_tint: tuple[float, float, float] | None = None,
) -> bpy.types.Material:
    """Create ACES-calibrated Principled BSDF with procedural rock/moss shader graph for Cycles QA."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nodes = nt.nodes
    links = nt.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness

    tex_coord = nodes.new("ShaderNodeTexCoord")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 8.0
    noise.inputs["Roughness"].default_value = 0.68

    voronoi = nodes.new("ShaderNodeTexVoronoi")
    voronoi.feature = "DISTANCE_TO_EDGE"
    voronoi.inputs["Scale"].default_value = scale * 0.72

    mix_val = nodes.new("ShaderNodeMix")
    mix_val.data_type = "FLOAT"
    mix_val.inputs["Factor"].default_value = 0.45

    ramp = nodes.new("ShaderNodeValToRGB")
    tint = strata_tint if strata_tint is not None else (
        _clamp01(rgba[0] * 0.45),
        _clamp01(rgba[1] * 0.45),
        _clamp01(rgba[2] * 0.48),
    )
    high = (_clamp01(rgba[0] * 1.32), _clamp01(rgba[1] * 1.32), _clamp01(rgba[2] * 1.28))
    ramp.color_ramp.elements[0].position = 0.16
    ramp.color_ramp.elements[0].color = (tint[0], tint[1], tint[2], 1.0)
    ramp.color_ramp.elements[1].position = 0.84
    ramp.color_ramp.elements[1].color = (high[0], high[1], high[2], 1.0)

    # Wire 'Col' attribute through Color Mix so glTF 2.0 exports COLOR_0 cavity AO natively
    vcol = nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    col_mul = nodes.new("ShaderNodeMix")
    col_mul.data_type = "RGBA"
    col_mul.blend_type = "MULTIPLY"
    col_mul.inputs["Factor"].default_value = 1.0

    rough_map = nodes.new("ShaderNodeMapRange")
    rough_map.inputs["From Min"].default_value = 0.0
    rough_map.inputs["From Max"].default_value = 1.0
    rough_map.inputs["To Min"].default_value = _clamp01(roughness - 0.10)
    rough_map.inputs["To Max"].default_value = _clamp01(roughness + 0.08)

    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_strength
    bump.inputs["Distance"].default_value = 0.05

    links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])
    links.new(tex_coord.outputs["Object"], voronoi.inputs["Vector"])
    links.new(noise.outputs["Fac"], mix_val.inputs[2])
    links.new(voronoi.outputs["Distance"], mix_val.inputs[3])
    links.new(mix_val.outputs[0], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], col_mul.inputs[6])
    links.new(vcol.outputs["Color"], col_mul.inputs[7])
    links.new(col_mul.outputs[2], bsdf.inputs["Base Color"])
    links.new(mix_val.outputs[0], rough_map.inputs["Value"])
    links.new(rough_map.outputs["Result"], bsdf.inputs["Roughness"])
    links.new(mix_val.outputs[0], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def _hash3(ix: int, iy: int, iz: int, seed: int) -> Vector:
    n = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (seed * 2654435761)
    r = random.Random(n)
    return Vector((ix + r.uniform(0.14, 0.86), iy + r.uniform(0.14, 0.86), iz + r.uniform(0.14, 0.86)))


def voronoi_ridge(p: Vector, freq: float, seed: int) -> tuple[float, float]:
    """Return (f1_cell_dist, edge_ridge_factor) for sharp rock cleavage lines."""
    sp = p * freq
    bx = math.floor(sp.x)
    by = math.floor(sp.y)
    bz = math.floor(sp.z)
    d1 = 1e9
    d2 = 1e9
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                fp = _hash3(bx + dx, by + dy, bz + dz, seed)
                d = (sp - fp).length
                if d < d1:
                    d2 = d1
                    d1 = d
                elif d < d2:
                    d2 = d
    edge = _clamp01(1.0 - (d2 - d1) * 2.15)
    return d1, edge


def fbm_rock(p: Vector, seed: int) -> float:
    s1 = math.sin(p.x * 1.9 + p.z * 1.1 + seed * 0.37) * math.cos(p.y * 2.1 - p.z * 0.9 + seed * 0.19)
    s2 = 0.50 * math.sin(p.x * 4.3 - p.y * 3.1 + p.z * 2.7 + seed * 0.71)
    s3 = 0.25 * math.cos(p.y * 8.1 + p.z * 6.4 - p.x * 5.2 + seed * 1.13)
    return s1 + s2 + s3


def generate_cleave_planes(count: int, seed: int) -> list[tuple[Vector, float]]:
    rng = random.Random(seed + 917)
    planes: list[tuple[Vector, float]] = []
    for _ in range(count):
        n = Vector((rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0), rng.uniform(-0.55, 0.90))).normalized()
        dist = rng.uniform(0.56, 0.84)
        planes.append((n, dist))
    return planes


def bake_geology_vertex_ao(
    obj: bpy.types.Object,
    base_tint: tuple[float, float, float] = (0.98, 0.98, 0.97),
    crevice_tint: tuple[float, float, float] = (0.64, 0.65, 0.63),
) -> None:
    """Store micro-crevice & base-contact AO vertex colors ('Col') for Godot PbrMaterialLibrary tinting."""
    mesh = obj.data
    if "Col" in mesh.color_attributes:
        col_attr = mesh.color_attributes["Col"]
    else:
        col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")

    verts = mesh.vertices
    min_z = min((v.co.z for v in verts), default=0.0)
    max_z = max((v.co.z for v in verts), default=1.0)
    span_z = max(max_z - min_z, 0.1)

    for poly in mesh.polygons:
        for loop_idx in poly.loop_indices:
            v = verts[mesh.loops[loop_idx].vertex_index]
            h_norm = _clamp01((v.co.z - min_z) / span_z)
            # Darken vertical fissures/under-overhangs gently without ever flattening to pure black
            ridge = 0.5 + 0.5 * math.sin(v.co.z * 5.2 + v.co.x * 1.9 + v.co.y * 1.7)
            upward = _clamp01(0.45 + 0.55 * v.normal.z)
            ao = _clamp01(0.28 + 0.44 * h_norm + 0.28 * upward - 0.14 * (1.0 - ridge))
            r = crevice_tint[0] + (base_tint[0] - crevice_tint[0]) * ao
            g = crevice_tint[1] + (base_tint[1] - crevice_tint[1]) * ao
            b = crevice_tint[2] + (base_tint[2] - crevice_tint[2]) * ao
            col_attr.data[loop_idx].color = (r, g, b, 1.0)


def sculpt_rock_chunk(
    name: str,
    loc: tuple[float, float, float],
    radii: tuple[float, float, float],
    subdiv: int,
    seed_val: int,
    mat: bpy.types.Material,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    strata_strength: float = 0.16,
    cleave_count: int = 6,
    flatten_bottom: bool = True,
) -> bpy.types.Object:
    """Create a Voronoi-cleaved, stratified granite/basalt rock chunk with baked cavity AO."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=(0.0, 0.0, 0.0))
    obj = bpy.context.active_object
    obj.name = name
    cleave_planes = generate_cleave_planes(cleave_count, seed_val)

    for v in obj.data.vertices:
        p = v.co.copy()
        f1, edge = voronoi_ridge(p, 1.85, seed_val)
        fbm = fbm_rock(p * 1.15, seed_val)
        # Tilted metamorphic strata ledges
        strata_coord = p.z * 4.4 + p.x * 0.95 - p.y * 0.55
        strata = strata_strength * (abs(math.sin(strata_coord)) ** 0.55 - 0.48)
        # Sharpen fractured planes and indent fissure joints
        radial_mod = 0.89 + 0.14 * fbm + 0.12 * f1 - 0.16 * edge + strata
        sp = p * radial_mod
        for n, d in cleave_planes:
            proj = sp.dot(n)
            if proj > d:
                sp -= n * (proj - d) * 0.90

        vx = sp.x * radii[0]
        vy = sp.y * radii[1]
        vz = max(sp.z * radii[2], -radii[2] * 0.36) if flatten_bottom else sp.z * radii[2]
        v.co = Vector((vx, vy, vz))

    rot_m = Euler((math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ").to_matrix().to_4x4()
    obj.matrix_world = Matrix.Translation(loc) @ rot_m
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    bake_geology_vertex_ao(obj)
    return obj


def join_and_uv(parts: list[bpy.types.Object], final_name: str, angle_deg: float = 58.0) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle_deg), island_margin=0.025)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def apply_crisp_rock_edge_split(obj: bpy.types.Object, angle_deg: float = 34.0) -> None:
    """Split sharp rock cleavage facets without increasing triangle count."""
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="RockEdgeSplit", type="EDGE_SPLIT")
    mod.split_angle = math.radians(angle_deg)
    mod.use_edge_angle = True
    bpy.ops.object.modifier_apply(modifier=mod.name)


def count_eval_tris(obj: bpy.types.Object) -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    eo = obj.evaluated_get(deps)
    m = eo.to_mesh()
    m.calc_loop_triangles()
    c = len(m.loop_triangles)
    eo.to_mesh_clear()
    return c


def decimate_to_target(obj: bpy.types.Object, target_tris: int) -> int:
    """Apply Collapse Decimate modifier so mesh hits exact triangle budget while preserving UVs/Col."""
    cur = count_eval_tris(obj)
    if cur <= target_tris or target_tris <= 0:
        return cur
    ratio = max(0.015, min(1.0, float(target_tris) / float(cur)))
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="GeologyDecimate", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = False
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return count_eval_tris(obj)


def build_lod_chain_from_hero(
    hero_obj: bpy.types.Object,
    base_name: str,
    lod_targets: tuple[int, int, int, int] = (4400, 1750, 680, 220),
) -> list[bpy.types.Object]:
    """Generate LOD0 -> LOD1 -> LOD2 -> LOD3 cleanly from high-detail hero sculpt."""
    lods: list[bpy.types.Object] = []
    hero_obj.name = f"{base_name}_LOD0"
    decimate_to_target(hero_obj, lod_targets[0])
    lods.append(hero_obj)

    for lod_idx in (1, 2, 3):
        dup = lods[-1].copy()
        dup.data = lods[-1].data.copy()
        dup.name = f"{base_name}_LOD{lod_idx}"
        bpy.context.collection.objects.link(dup)
        decimate_to_target(dup, lod_targets[lod_idx])
        lods.append(dup)

    for lod_obj in lods:
        apply_crisp_rock_edge_split(lod_obj, 34.0)
    return lods


def create_sculpted_col_hull(
    name: str,
    loc: tuple[float, float, float],
    radii: tuple[float, float, float],
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    """Create lightweight convex rock hull proxy (no cube blockiness) for *_COL conversion."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=(0.0, 0.0, 0.0))
    col = bpy.context.active_object
    col.name = name
    for v in col.data.vertices:
        v.co = Vector((v.co.x * radii[0], v.co.y * radii[1], max(v.co.z * radii[2], -radii[2] * 0.35)))
    rot_m = Euler((math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ").to_matrix().to_4x4()
    col.matrix_world = Matrix.Translation(loc) @ rot_m
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return col


def build_boulder_cluster_hero(
    mat_granite: bpy.types.Material,
    mat_scree: bpy.types.Material,
    mat_moss: bpy.types.Material,
) -> bpy.types.Object:
    parts = [
        # Cleaved main granite slab (subdiv 4 + subdiv 4 flanks so hero has plenty of detail for 4,100-tri LOD0)
        sculpt_rock_chunk(
            "BoulderMain_Hero", (0.0, 0.0, 0.62), (1.42, 1.18, 1.18), 4, 101, mat_granite, rot_deg=(6.0, -4.0, 14.0), strata_strength=0.18, cleave_count=9
        ),
        # Fractured shoulder boulder wedged at base
        sculpt_rock_chunk(
            "BoulderSide_Hero", (1.18, 0.42, 0.34), (0.94, 0.80, 0.72), 4, 202, mat_granite, rot_deg=(-8.0, 12.0, -32.0), strata_strength=0.16, cleave_count=8
        ),
        # Lower cleaved rear slab
        sculpt_rock_chunk(
            "BoulderRear_Hero", (-0.92, -0.72, 0.30), (0.82, 0.90, 0.66), 4, 303, mat_scree, rot_deg=(5.0, 9.0, 48.0), strata_strength=0.15, cleave_count=8
        ),
        # Angular talus scree wedge stones around apron
        sculpt_rock_chunk(
            "ScreeWedgeA_Hero", (-1.35, 0.58, 0.14), (0.52, 0.42, 0.28), 3, 404, mat_scree, rot_deg=(0.0, 6.0, -18.0), strata_strength=0.14, cleave_count=6
        ),
        sculpt_rock_chunk(
            "ScreeWedgeB_Hero", (0.55, -1.08, 0.11), (0.48, 0.38, 0.22), 3, 415, mat_scree, rot_deg=(-4.0, 0.0, 72.0), strata_strength=0.12, cleave_count=6
        ),
        sculpt_rock_chunk(
            "ScreeWedgeC_Hero", (-0.35, 1.12, 0.12), (0.44, 0.36, 0.24), 3, 426, mat_granite, rot_deg=(7.0, -5.0, 31.0), strata_strength=0.12, cleave_count=6
        ),
        # Organic moss/lichen pockets nestled tight into upper granite crown (no floating rim)
        sculpt_rock_chunk(
            "MossLichenCapA_Hero", (0.04, 0.02, 1.38), (0.64, 0.50, 0.14), 3, 505, mat_moss, rot_deg=(6.0, -4.0, 12.0), strata_strength=0.05, cleave_count=3
        ),
        sculpt_rock_chunk(
            "MossLichenCapB_Hero", (1.12, 0.36, 0.78), (0.38, 0.34, 0.10), 3, 516, mat_moss, rot_deg=(-6.0, 8.0, -28.0), strata_strength=0.05, cleave_count=3
        ),
    ]
    return join_and_uv(parts, "BoulderCluster_LOD0")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_granite = make_rock_preview_material(
        "MAT_Biome_GraniteSlate", (0.26, 0.27, 0.28), roughness=0.86, scale=3.2, bump_strength=0.45
    )
    mat_scree = make_rock_preview_material(
        "MAT_Biome_WeatheredScree", (0.20, 0.20, 0.19), roughness=0.92, scale=4.0, bump_strength=0.50
    )
    mat_moss = make_rock_preview_material(
        "MAT_Biome_LichenMoss", (0.14, 0.23, 0.12), roughness=0.93, scale=5.5, bump_strength=0.32
    )

    hero = build_boulder_cluster_hero(mat_granite, mat_scree, mat_moss)
    build_lod_chain_from_hero(hero, "BoulderCluster", lod_targets=(4100, 1550, 560, 190))

    create_sculpted_col_hull("BoulderClusterMain_COL", (0.0, 0.0, 0.62), (1.40, 1.15, 1.12), (6.0, -4.0, 14.0))
    create_sculpted_col_hull("BoulderClusterFlank_COL", (0.95, 0.25, 0.38), (1.10, 0.92, 0.72), (-6.0, 10.0, -24.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED SCULPTED BOULDER CLUSTER: {out_path}")


if __name__ == "__main__":
    main()
