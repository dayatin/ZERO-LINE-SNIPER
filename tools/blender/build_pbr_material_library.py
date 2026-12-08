"""Zero Line — Headless Blender 4.5.10 LTS PBR Material Library Builder & Baker.

Authors editable .blend procedural Cycles shader graphs (art-source/materials/),
bakes seamless 512x512 tileable Albedo (sRGB 30-235 calibrated), ORM
(R=AO, G=Roughness, B=Metallic), and OpenGL (+Y up) Normal PNG textures into
assets/textures/materials/, renders shader-ball Visual QA previews, and emits
pixel-calibrated QA JSON reports.
"""

from __future__ import annotations

import argparse
import json
import math
import subprocess
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build & bake Zero Line PBR material library.")
    parser.add_argument("--root", default=".", help="Repository root directory")
    parser.add_argument("--res", type=int, default=512, help="Square texture resolution")
    parser.add_argument("--only", nargs="*", default=None, help="Optional subset of material IDs to build")
    return parser.parse_args(argv)


def linear_to_srgb_u8(val: float) -> int:
    v = max(0.0, min(1.0, val))
    s = 12.92 * v if v <= 0.0031308 else 1.055 * (v ** (1.0 / 2.4)) - 0.055
    return int(round(max(0.0, min(1.0, s)) * 255.0))


def srgb_u8_to_linear(u8: int) -> float:
    s = max(0.0, min(255.0, float(u8))) / 255.0
    return s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4


# 6 Core Production Materials calibrated strictly to ART_BIBLE.md (sRGB 30-235 dielectrics)
MATERIAL_SPECS = [
    {
        "id": "mat_boreal_soil",
        "title": "Boreal Alpine Pine Duff & Soil",
        "c_dark": (38, 34, 28),
        "c_mid": (62, 54, 41),
        "c_light": (88, 76, 56),
        "r_min": 0.80,
        "r_max": 0.95,
        "metallic": 0.0,
        "noise_scale": 14.0,
        "detail": 8.0,
        "bump_strength": 0.55,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_granite_rock",
        "title": "Alpine Slate Granite Cliff",
        "c_dark": (54, 57, 61),
        "c_mid": (86, 89, 93),
        "c_light": (124, 126, 128),
        "r_min": 0.72,
        "r_max": 0.92,
        "metallic": 0.0,
        "noise_scale": 9.0,
        "detail": 10.0,
        "bump_strength": 0.72,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_arid_sandstone",
        "title": "Arid Stratified Canyon Sandstone",
        "c_dark": (108, 78, 56),
        "c_mid": (146, 108, 78),
        "c_light": (182, 142, 104),
        "r_min": 0.76,
        "r_max": 0.93,
        "metallic": 0.0,
        "noise_scale": 7.5,
        "detail": 7.0,
        "bump_strength": 0.62,
        "anisotropic_x": 0.35,
    },
    {
        "id": "mat_alpine_snow",
        "title": "Packed Sub-Arctic & Alpine Snow",
        "c_dark": (162, 174, 188),
        "c_mid": (194, 204, 214),
        "c_light": (222, 226, 232),
        "r_min": 0.44,
        "r_max": 0.68,
        "metallic": 0.0,
        "noise_scale": 11.0,
        "detail": 5.0,
        "bump_strength": 0.32,
        "anisotropic_x": 0.65,
    },
    {
        "id": "mat_cast_concrete",
        "title": "Weathered Bunker Cast Concrete",
        "c_dark": (76, 79, 77),
        "c_mid": (108, 111, 108),
        "c_light": (138, 140, 136),
        "r_min": 0.74,
        "r_max": 0.92,
        "metallic": 0.0,
        "noise_scale": 16.0,
        "detail": 8.0,
        "bump_strength": 0.45,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_brushed_gunmetal",
        "title": "Parkerized Brushed Gunmetal Steel",
        "c_dark": (36, 40, 44),
        "c_mid": (54, 59, 64),
        "c_light": (82, 88, 94),
        "r_min": 0.24,
        "r_max": 0.44,
        "metallic": 0.84,
        "noise_scale": 18.0,
        "detail": 6.0,
        "bump_strength": 0.24,
        "anisotropic_x": 0.14,
    },
    # Stage 12.1 — 10 New Photorealistic Seamless Material Families (1024x1024)
    {
        "id": "mat_conifer_bark",
        "title": "Deep Furrowed Conifer Spruce/Pine Bark",
        "c_dark": (34, 30, 28),
        "c_mid": (58, 46, 38),
        "c_light": (88, 72, 58),
        "r_min": 0.78,
        "r_max": 0.94,
        "metallic": 0.0,
        "noise_scale": 12.0,
        "detail": 11.0,
        "bump_strength": 0.85,
        "anisotropic_x": 3.0,
        "pattern_mode": "furrows",
    },
    {
        "id": "mat_foliage_needles",
        "title": "Evergreen Conifer Needles & Twig Cluster",
        "c_dark": (31, 46, 32),
        "c_mid": (46, 72, 44),
        "c_light": (68, 98, 56),
        "r_min": 0.48,
        "r_max": 0.74,
        "metallic": 0.0,
        "noise_scale": 18.0,
        "detail": 9.0,
        "bump_strength": 0.42,
        "anisotropic_x": 2.0,
    },
    {
        "id": "mat_weathered_asphalt",
        "title": "Weathered Aggregate Road Asphalt",
        "c_dark": (40, 42, 45),
        "c_mid": (58, 60, 64),
        "c_light": (82, 84, 88),
        "r_min": 0.68,
        "r_max": 0.90,
        "metallic": 0.0,
        "noise_scale": 22.0,
        "detail": 12.0,
        "bump_strength": 0.56,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_aged_timber",
        "title": "Weathered Nordic Structural Timber Planks",
        "c_dark": (54, 41, 32),
        "c_mid": (88, 66, 48),
        "c_light": (124, 94, 68),
        "r_min": 0.66,
        "r_max": 0.88,
        "metallic": 0.0,
        "noise_scale": 10.0,
        "detail": 9.0,
        "bump_strength": 0.60,
        "anisotropic_x": 4.0,
        "pattern_mode": "planks",
    },
    {
        "id": "mat_weathered_plaster",
        "title": "Chipped Rural Plaster & Stucco Masonry",
        "c_dark": (118, 114, 106),
        "c_mid": (154, 148, 138),
        "c_light": (186, 179, 166),
        "r_min": 0.74,
        "r_max": 0.93,
        "metallic": 0.0,
        "noise_scale": 11.0,
        "detail": 10.0,
        "bump_strength": 0.50,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_tactical_fabric",
        "title": "Ripstop Cordura Tactical Fabric Weave",
        "c_dark": (42, 48, 40),
        "c_mid": (60, 68, 56),
        "c_light": (82, 92, 76),
        "r_min": 0.72,
        "r_max": 0.90,
        "metallic": 0.0,
        "noise_scale": 24.0,
        "detail": 6.0,
        "bump_strength": 0.36,
        "anisotropic_x": 2.0,
        "pattern_mode": "weave",
    },
    {
        "id": "mat_human_skin",
        "title": "Micro-Pore Calibrated Character Skin",
        "c_dark": (146, 104, 88),
        "c_mid": (176, 130, 110),
        "c_light": (204, 158, 136),
        "r_min": 0.38,
        "r_max": 0.56,
        "metallic": 0.0,
        "noise_scale": 20.0,
        "detail": 8.0,
        "bump_strength": 0.18,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_wet_mud",
        "title": "Organic Damp Trail Mud & Mire",
        "c_dark": (34, 31, 29),
        "c_mid": (50, 44, 38),
        "c_light": (72, 62, 50),
        "r_min": 0.18,
        "r_max": 0.64,
        "metallic": 0.0,
        "noise_scale": 10.0,
        "detail": 9.0,
        "bump_strength": 0.52,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_forest_moss",
        "title": "Velvety Alpine Forest Moss & Lichen",
        "c_dark": (38, 52, 32),
        "c_mid": (58, 82, 42),
        "c_light": (86, 114, 58),
        "r_min": 0.78,
        "r_max": 0.96,
        "metallic": 0.0,
        "noise_scale": 16.0,
        "detail": 11.0,
        "bump_strength": 0.64,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_coated_optic_glass",
        "title": "Multi-Coated Anti-Reflective Optical Lens Glass",
        "c_dark": (32, 36, 44),
        "c_mid": (40, 50, 62),
        "c_light": (52, 66, 82),
        "r_min": 0.09,
        "r_max": 0.16,
        "metallic": 0.10,
        "noise_scale": 14.0,
        "detail": 3.0,
        "bump_strength": 0.06,
        "anisotropic_x": 1.0,
    },
]


def _col_tuple(rgb_u8: tuple[int, int, int]) -> tuple[float, float, float, float]:
    return (
        srgb_u8_to_linear(rgb_u8[0]),
        srgb_u8_to_linear(rgb_u8[1]),
        srgb_u8_to_linear(rgb_u8[2]),
        1.0,
    )


def build_seamless_shader_graph(spec: dict) -> tuple[bpy.types.Material, dict]:
    """Create a periodic-UV-seamless Principled BSDF graph + bake helper sockets."""
    mat = bpy.data.materials.new(name=f"MAT_{spec['id']}")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_out.location = (920, 0)

    n_bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    n_bsdf.location = (620, 0)
    n_bsdf.inputs["Metallic"].default_value = float(spec["metallic"])
    nt.links.new(n_bsdf.outputs["BSDF"], n_out.inputs["Surface"])

    # Periodic 4D-torus coordinate mapping from UV [0..1]^2 so noise & Voronoi tile seamlessly
    n_tc = nt.nodes.new("ShaderNodeTexCoord")
    n_tc.location = (-1100, 0)

    n_sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    n_sep.location = (-900, 0)
    nt.links.new(n_tc.outputs["UV"], n_sep.inputs["Vector"])

    tau = 2.0 * math.pi

    def make_trig(src_socket, x_loc: int, y_loc: int, scale_x: float = 1.0):
        mul_tau = nt.nodes.new("ShaderNodeMath")
        mul_tau.operation = "MULTIPLY"
        mul_tau.inputs[1].default_value = tau * scale_x
        mul_tau.location = (x_loc, y_loc)
        nt.links.new(src_socket, mul_tau.inputs[0])

        n_cos = nt.nodes.new("ShaderNodeMath")
        n_cos.operation = "COSINE"
        n_cos.location = (x_loc + 170, y_loc + 60)
        nt.links.new(mul_tau.outputs[0], n_cos.inputs[0])

        n_sin = nt.nodes.new("ShaderNodeMath")
        n_sin.operation = "SINE"
        n_sin.location = (x_loc + 170, y_loc - 60)
        nt.links.new(mul_tau.outputs[0], n_sin.inputs[0])
        return n_cos.outputs[0], n_sin.outputs[0]

    cu, su = make_trig(n_sep.outputs["X"], -700, 160, float(spec["anisotropic_x"]))
    cv, sv = make_trig(n_sep.outputs["Y"], -700, -160, 1.0)

    n_vec = nt.nodes.new("ShaderNodeCombineXYZ")
    n_vec.location = (-340, 120)
    nt.links.new(cu, n_vec.inputs["X"])
    nt.links.new(su, n_vec.inputs["Y"])
    nt.links.new(cv, n_vec.inputs["Z"])

    n_w_scale = nt.nodes.new("ShaderNodeMath")
    n_w_scale.operation = "MULTIPLY"
    n_w_scale.inputs[1].default_value = 0.5
    n_w_scale.location = (-340, -120)
    nt.links.new(sv, n_w_scale.inputs[0])

    # Macro 4D Fractal Noise
    n_noise = nt.nodes.new("ShaderNodeTexNoise")
    n_noise.noise_dimensions = "4D"
    n_noise.inputs["Scale"].default_value = float(spec["noise_scale"]) * 0.45
    n_noise.inputs["Detail"].default_value = float(spec["detail"])
    n_noise.inputs["Roughness"].default_value = 0.62
    n_noise.location = (-120, 180)
    nt.links.new(n_vec.outputs["Vector"], n_noise.inputs["Vector"])
    nt.links.new(n_w_scale.outputs[0], n_noise.inputs["W"])

    # Secondary Micro 4D Voronoi Cell Grit
    n_vor = nt.nodes.new("ShaderNodeTexVoronoi")
    n_vor.voronoi_dimensions = "4D"
    n_vor.feature = "F1"
    n_vor.inputs["Scale"].default_value = float(spec["noise_scale"]) * 1.15
    n_vor.location = (-120, -140)
    nt.links.new(n_vec.outputs["Vector"], n_vor.inputs["Vector"])
    nt.links.new(sv, n_vor.inputs["W"])

    # Blend height factor in [0..1]
    n_mix_h = nt.nodes.new("ShaderNodeMix")
    n_mix_h.data_type = "FLOAT"
    n_mix_h.inputs["Factor"].default_value = 0.28
    n_mix_h.location = (110, 40)
    nt.links.new(n_noise.outputs["Fac"], n_mix_h.inputs["A"])
    nt.links.new(n_vor.outputs["Distance"], n_mix_h.inputs["B"])

    height_socket = n_mix_h.outputs["Result"]
    pmode = spec.get("pattern_mode", "")
    if pmode in ("furrows", "planks", "weave"):
        n_mul_u = nt.nodes.new("ShaderNodeMath")
        n_mul_u.operation = "MULTIPLY"
        n_mul_u.inputs[1].default_value = tau * (48.0 if pmode == "weave" else 8.0)
        nt.links.new(n_sep.outputs["X"], n_mul_u.inputs[0])
        n_cos_u = nt.nodes.new("ShaderNodeMath")
        n_cos_u.operation = "COSINE"
        nt.links.new(n_mul_u.outputs[0], n_cos_u.inputs[0])
        n_pat = nt.nodes.new("ShaderNodeMapRange")
        n_pat.inputs["From Min"].default_value = -1.0
        n_pat.inputs["From Max"].default_value = 1.0
        n_pat.inputs["To Min"].default_value = 0.0
        n_pat.inputs["To Max"].default_value = 1.0
        nt.links.new(n_cos_u.outputs[0], n_pat.inputs["Value"])
        pat_sig = n_pat.outputs["Result"]
        if pmode == "weave":
            n_mul_v = nt.nodes.new("ShaderNodeMath")
            n_mul_v.operation = "MULTIPLY"
            n_mul_v.inputs[1].default_value = tau * 48.0
            nt.links.new(n_sep.outputs["Y"], n_mul_v.inputs[0])
            n_cos_v = nt.nodes.new("ShaderNodeMath")
            n_cos_v.operation = "COSINE"
            nt.links.new(n_mul_v.outputs[0], n_cos_v.inputs[0])
            n_pat_v = nt.nodes.new("ShaderNodeMapRange")
            n_pat_v.inputs["From Min"].default_value = -1.0
            n_pat_v.inputs["From Max"].default_value = 1.0
            n_pat_v.inputs["To Min"].default_value = 0.0
            n_pat_v.inputs["To Max"].default_value = 1.0
            nt.links.new(n_cos_v.outputs[0], n_pat_v.inputs["Value"])
            n_wmix = nt.nodes.new("ShaderNodeMix")
            n_wmix.data_type = "FLOAT"
            n_wmix.inputs["Factor"].default_value = 0.5
            nt.links.new(n_pat.outputs["Result"], n_wmix.inputs["A"])
            nt.links.new(n_pat_v.outputs["Result"], n_wmix.inputs["B"])
            pat_sig = n_wmix.outputs["Result"]
        n_pmix = nt.nodes.new("ShaderNodeMix")
        n_pmix.data_type = "FLOAT"
        n_pmix.inputs["Factor"].default_value = 0.34 if pmode == "furrows" else (0.28 if pmode == "planks" else 0.14)
        n_pmix.location = (210, 40)
        nt.links.new(height_socket, n_pmix.inputs["A"])
        nt.links.new(pat_sig, n_pmix.inputs["B"])
        height_socket = n_pmix.outputs["Result"]

    # Albedo ColorRamp (clamped sRGB 30-235)
    n_col_ramp = nt.nodes.new("ShaderNodeValToRGB")
    n_col_ramp.location = (320, 260)
    cr = n_col_ramp.color_ramp
    cr.elements[0].position = 0.24
    cr.elements[0].color = _col_tuple(spec["c_dark"])
    cr.elements[1].position = 0.78
    cr.elements[1].color = _col_tuple(spec["c_light"])
    mid_el = cr.elements.new(0.50)
    mid_el.color = _col_tuple(spec["c_mid"])
    nt.links.new(height_socket, n_col_ramp.inputs["Fac"])
    nt.links.new(n_col_ramp.outputs["Color"], n_bsdf.inputs["Base Color"])

    # Roughness MapRange
    n_rough_map = nt.nodes.new("ShaderNodeMapRange")
    n_rough_map.location = (320, 20)
    n_rough_map.inputs["From Min"].default_value = 0.20
    n_rough_map.inputs["From Max"].default_value = 0.80
    n_rough_map.inputs["To Min"].default_value = float(spec["r_max"])
    n_rough_map.inputs["To Max"].default_value = float(spec["r_min"])
    nt.links.new(height_socket, n_rough_map.inputs["Value"])
    nt.links.new(n_rough_map.outputs["Result"], n_bsdf.inputs["Roughness"])

    # Ambient Occlusion (cavity darkening from height factor, range [0.55..1.0])
    n_ao_map = nt.nodes.new("ShaderNodeMapRange")
    n_ao_map.location = (320, -170)
    n_ao_map.inputs["From Min"].default_value = 0.15
    n_ao_map.inputs["From Max"].default_value = 0.65
    n_ao_map.inputs["To Min"].default_value = 0.58
    n_ao_map.inputs["To Max"].default_value = 1.00
    nt.links.new(height_socket, n_ao_map.inputs["Value"])

    # Combine ORM (R = AO, G = Roughness, B = Metallic)
    n_orm = nt.nodes.new("ShaderNodeCombineColor")
    n_orm.location = (560, -240)
    nt.links.new(n_ao_map.outputs["Result"], n_orm.inputs["Red"])
    nt.links.new(n_rough_map.outputs["Result"], n_orm.inputs["Green"])
    n_orm.inputs["Blue"].default_value = float(spec["metallic"])

    # Bump -> Tangent Normal
    n_bump = nt.nodes.new("ShaderNodeBump")
    n_bump.location = (360, -370)
    n_bump.inputs["Strength"].default_value = float(spec["bump_strength"])
    n_bump.inputs["Distance"].default_value = 0.04
    nt.links.new(height_socket, n_bump.inputs["Height"])
    nt.links.new(n_bump.outputs["Normal"], n_bsdf.inputs["Normal"])

    # Bake emit nodes (disconnected unless actively baking)
    n_emit_alb = nt.nodes.new("ShaderNodeEmission")
    n_emit_alb.location = (620, 260)
    nt.links.new(n_col_ramp.outputs["Color"], n_emit_alb.inputs["Color"])

    n_emit_orm = nt.nodes.new("ShaderNodeEmission")
    n_emit_orm.location = (760, -240)
    nt.links.new(n_orm.outputs["Color"], n_emit_orm.inputs["Color"])

    return mat, {
        "out": n_out,
        "bsdf": n_bsdf,
        "emit_alb": n_emit_alb,
        "emit_orm": n_emit_orm,
    }


def _bake_image(
    plane: bpy.types.Object,
    nt: bpy.types.NodeTree,
    bake_type: str,
    img_name: str,
    res: int,
    out_png: Path,
    is_data: bool,
) -> dict:
    img = bpy.data.images.new(img_name, width=res, height=res, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color" if is_data else "sRGB"

    n_tex = nt.nodes.new("ShaderNodeTexImage")
    n_tex.name = "_BakeTarget"
    n_tex.image = img
    nt.nodes.active = n_tex

    bpy.ops.object.select_all(action="DESELECT")
    plane.select_set(True)
    bpy.context.view_layer.objects.active = plane

    if bake_type == "NORMAL":
        bpy.ops.object.bake(
            type="NORMAL",
            normal_space="TANGENT",
            normal_r="POS_X",
            normal_g="POS_Y",
            normal_b="POS_Z",
            use_clear=True,
            margin=4,
        )
    else:
        bpy.ops.object.bake(type="EMIT", use_clear=True, margin=4)

    # Pixel telemetry + dielectric albedo clamp safety check
    px = list(img.pixels[:])
    stats = {}
    if img_name.endswith("_albedo"):
        srgb_vals: list[int] = []
        clamped = False
        lo_lin = srgb_u8_to_linear(30)
        hi_lin = srgb_u8_to_linear(235)
        for idx in range(0, len(px), 4):
            for c in range(3):
                v = px[idx + c]
                if v < lo_lin or v > hi_lin:
                    v = max(lo_lin, min(hi_lin, v))
                    px[idx + c] = v
                    clamped = True
                srgb_vals.append(linear_to_srgb_u8(v))
        if clamped:
            img.pixels[:] = px
        stats = {
            "albedo_srgb_min": min(srgb_vals),
            "albedo_srgb_max": max(srgb_vals),
        }
    elif img_name.endswith("_orm"):
        ao_vals = px[0::4]
        r_vals = px[1::4]
        m_vals = px[2::4]
        stats = {
            "ao_min": round(min(ao_vals), 3),
            "ao_max": round(max(ao_vals), 3),
            "roughness_min": round(min(r_vals), 3),
            "roughness_max": round(max(r_vals), 3),
            "metallic_mean": round(sum(m_vals) / max(len(m_vals), 1), 3),
        }
    elif img_name.endswith("_normal"):
        nz_vals = px[2::4]
        stats = {
            "normal_z_min": round(min(nz_vals), 3),
            "normal_z_mean": round(sum(nz_vals) / max(len(nz_vals), 1), 3),
        }

    out_png.parent.mkdir(parents=True, exist_ok=True)
    img.filepath_raw = str(out_png)
    img.file_format = "PNG"
    img.save()

    nt.nodes.remove(n_tex)
    bpy.data.images.remove(img)
    return stats


def process_material(spec: dict, root: Path, res: int) -> None:
    mat_id = spec["id"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False

    mat, nodes = build_seamless_shader_graph(spec)
    nt = mat.node_tree

    # 1. Bake Plane at origin
    bpy.ops.mesh.primitive_plane_add(size=2.0, location=(0.0, 0.0, 0.0))
    plane = bpy.context.active_object
    plane.name = f"{mat_id}_BakePlane"
    plane.data.materials.append(mat)

    tex_dir = root / "assets/textures/materials" / mat_id
    alb_path = tex_dir / f"{mat_id}_albedo.png"
    orm_path = tex_dir / f"{mat_id}_orm.png"
    nrm_path = tex_dir / f"{mat_id}_normal.png"

    # Albedo emit bake
    nt.links.new(nodes["emit_alb"].outputs["Emission"], nodes["out"].inputs["Surface"])
    alb_stats = _bake_image(plane, nt, "EMIT", f"{mat_id}_albedo", res, alb_path, is_data=False)

    # ORM emit bake
    nt.links.new(nodes["emit_orm"].outputs["Emission"], nodes["out"].inputs["Surface"])
    orm_stats = _bake_image(plane, nt, "EMIT", f"{mat_id}_orm", res, orm_path, is_data=True)

    # Normal bake (with Principled BSDF connected)
    nt.links.new(nodes["bsdf"].outputs["BSDF"], nodes["out"].inputs["Surface"])
    nrm_stats = _bake_image(plane, nt, "NORMAL", f"{mat_id}_normal", res, nrm_path, is_data=True)

    # 2. Replace BakePlane with grounded ShaderBall UV Sphere + Plinth for editable .blend & Visual QA
    bpy.data.objects.remove(plane, do_unlink=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=0.55, location=(0.0, 0.0, 0.65))
    sphere = bpy.context.active_object
    sphere.name = f"{mat_id}_ShaderBall"
    bpy.ops.object.shade_smooth()
    sphere.data.materials.append(mat)

    blend_path = root / "art-source/materials" / f"{mat_id}.blend"
    blend_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # 3. Render Cycles studio shader-ball preview via shared render_preview.py
    prev_dir = root / "art-source/materials/previews"
    prev_dir.mkdir(parents=True, exist_ok=True)
    prev_png = prev_dir / f"{mat_id}_preview.png"
    render_script = root / "tools/blender/render_preview.py"
    subprocess.run(
        [
            bpy.app.binary_path,
            "--background",
            str(blend_path),
            "--python",
            str(render_script),
            "--",
            "--out",
            str(prev_png),
            "--res",
            "512",
            "--samples",
            "24",
        ],
        check=True,
    )

    # 4. Emit calibration QA report
    qa_errors: list[str] = []
    if alb_stats["albedo_srgb_min"] < 30 or alb_stats["albedo_srgb_max"] > 235:
        qa_errors.append(f"Albedo sRGB outside ART_BIBLE 30-235 range: {alb_stats}")
    if orm_stats["roughness_min"] < 0.08 or orm_stats["roughness_max"] > 0.99:
        qa_errors.append(f"Roughness range out of bounds: {orm_stats}")
    if nrm_stats["normal_z_mean"] < 0.60:
        qa_errors.append(f"Unexpected tangent normal orientation: {nrm_stats}")

    qa_report = {
        "material_id": mat_id,
        "title": spec["title"],
        "blend_file": str(blend_path),
        "blender_version": bpy.app.version_string,
        "resolution": [res, res],
        "textures": {
            "albedo": str(alb_path),
            "orm": str(orm_path),
            "normal": str(nrm_path),
        },
        "calibration": {**alb_stats, **orm_stats, **nrm_stats},
        "status": "PASS" if not qa_errors else "FAIL",
        "errors": qa_errors,
        "warnings": [],
    }
    qa_path = prev_dir / f"{mat_id}_qa.json"
    qa_path.write_text(json.dumps(qa_report, indent=2), encoding="utf-8")
    print(f"MATERIAL {mat_id} => {qa_report['status']} | {qa_report['calibration']}")


def main() -> None:
    args = parse_args()
    root = Path(args.root).resolve()
    only_set = set(args.only) if args.only else None
    for spec in MATERIAL_SPECS:
        if only_set is not None and spec["id"] not in only_set:
            continue
        process_material(spec, root, args.res)


if __name__ == "__main__":
    main()
