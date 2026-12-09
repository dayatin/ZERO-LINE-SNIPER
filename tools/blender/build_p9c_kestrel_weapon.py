"""Zero Line — Hero P-9C Kestrel Suppressed Tactical Sidearm Generator (wpn_p9c_kestrel_v1).

Target: 4,500–6,500 tris LOD0 across articulated components:
  - Kestrel_Frame_LOD0    (Picatinny dustcover rail, stippled grip, trigger, baffled suppressor)
  - Kestrel_Slide_LOD0    (beveled slide, milled front/rear serrations, ejection port & tritium sights)
  - Kestrel_Magazine_LOD0 (15-round steel tube + witness pad + flared basepad)
  - Kestrel_Frame_LOD1    (simplified LOD1)
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_mr762_talon_weapon as wpn_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate hero wpn_p9c_kestrel_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_frame = wpn_lib.make_pbr_material("MAT_Kestrel_PolymerFrame", (0.065, 0.070, 0.075), metallic=0.05, roughness=0.72)
    mat_grip = wpn_lib.make_pbr_material("MAT_Kestrel_StippledGrip", (0.045, 0.048, 0.052), metallic=0.0, roughness=0.90)
    mat_slide = wpn_lib.make_pbr_material("MAT_Kestrel_NitrideSteel", (0.095, 0.105, 0.115), metallic=0.86, roughness=0.34)
    mat_barrel = wpn_lib.make_pbr_material("MAT_Kestrel_MatchBarrel", (0.28, 0.28, 0.27), metallic=0.92, roughness=0.24)
    mat_sight = wpn_lib.make_pbr_material("MAT_Kestrel_TritiumSight", (0.20, 0.72, 0.24), metallic=0.0, roughness=0.35)

    # 1. Hero Pistol Frame + Picatinny Rail + Textured Grip Panels + Baffled Suppressor (Kestrel_Frame_LOD0)
    frame_parts: list[bpy.types.Object] = []
    frame_parts.append(wpn_lib.add_beveled_box("Frame_Dustcover", (0.0, 0.015, -0.001), (0.028, 0.175, 0.022), mat_frame, bevel_m=0.003, bevel_segs=2))
    frame_parts.extend(wpn_lib.add_picatinny_rail("Frame_UnderRail", 0.042, 0.095, -0.013, 3, mat_frame, width=0.021))
    frame_parts.append(wpn_lib.add_beveled_box("Frame_GripCore", (0.0, -0.052, -0.054), (0.030, 0.046, 0.102), mat_frame, (-16.0, 0.0, 0.0), 0.005, 2))
    for sx in (-0.0145, 0.0145):
        frame_parts.append(wpn_lib.add_beveled_box(f"Frame_GripTexture_{sx}", (sx, -0.052, -0.054), (0.004, 0.034, 0.072), mat_grip, (-16.0, 0.0, 0.0), 0.0015, 1))
    for fi in range(3):
        frame_parts.append(wpn_lib.add_beveled_box(f"Grip_FingerGroove{fi}", (0.0, -0.024 - fi * 0.008, -0.030 - fi * 0.024), (0.028, 0.006, 0.008), mat_grip, (-16.0, 0.0, 0.0), 0.002, 1))
    frame_parts.append(wpn_lib.add_beveled_box("Frame_TriggerGuard", (0.0, 0.005, -0.023), (0.015, 0.048, 0.026), mat_frame, bevel_m=0.003, bevel_segs=2))
    frame_parts.append(wpn_lib.add_beveled_box("Frame_TriggerBlade", (0.0, 0.003, -0.019), (0.005, 0.009, 0.018), mat_slide, (-18.0, 0.0, 0.0), 0.001, 1))
    frame_parts.append(wpn_lib.add_beveled_box("Frame_Beavertail", (0.0, -0.076, 0.002), (0.024, 0.026, 0.014), mat_frame, bevel_m=0.003, bevel_segs=2))
    # Threaded match barrel + knurled multi-section suppressor
    frame_parts.append(wpn_lib.add_cyl_y("Barrel_Threaded", (0.0, 0.095, 0.017), 0.0078, 0.036, 18, mat_barrel))
    frame_parts.append(wpn_lib.add_fluted_cylinder_y("Suppressor_Booster", (0.0, 0.118, 0.017), 0.0155, 0.022, 24, 0.0012, mat_slide, flutes=12))
    frame_parts.append(wpn_lib.add_fluted_cylinder_y("Suppressor_Tube", (0.0, 0.188, 0.017), 0.0165, 0.124, 28, 0.0008, mat_slide, flutes=16))
    frame_parts.append(wpn_lib.add_cyl_y("Suppressor_Endcap", (0.0, 0.251, 0.017), 0.0155, 0.008, 20, mat_grip))
    wpn_lib.join_parts(frame_parts, "Kestrel_Frame_LOD0", (0.0, 0.0, 0.0))

    # 2. Chamfered Reciprocating Slide + Milled Cocking Serrations + 3-Dot Tritium Iron Sights (Kestrel_Slide_LOD0)
    slide_parts: list[bpy.types.Object] = []
    slide_parts.append(wpn_lib.add_beveled_box("Slide_MainBody", (0.0, 0.010, 0.020), (0.028, 0.186, 0.026), mat_slide, bevel_m=0.004, bevel_segs=2))
    slide_parts.append(wpn_lib.add_beveled_box("Slide_BarrelHood", (0.0, 0.018, 0.031), (0.016, 0.036, 0.006), mat_barrel, bevel_m=0.001, bevel_segs=1))
    # Front & rear slide cocking serration ribs
    for si in range(7):
        sy = -0.070 + si * 0.0065
        for sx in (-0.0145, 0.0145):
            slide_parts.append(wpn_lib.add_beveled_box(f"Slide_RearSerr_{si}_{sx}", (sx, sy, 0.020), (0.002, 0.0032, 0.018), mat_grip, bevel_m=0.0005, bevel_segs=1))
    for si in range(4):
        sy = 0.064 + si * 0.0065
        for sx in (-0.0145, 0.0145):
            slide_parts.append(wpn_lib.add_beveled_box(f"Slide_FrontSerr_{si}_{sx}", (sx, sy, 0.020), (0.002, 0.0032, 0.016), mat_grip, bevel_m=0.0005, bevel_segs=1))
    # Suppressor-height iron sights + glowing tritium 3-dot inserts
    slide_parts.append(wpn_lib.add_beveled_box("Slide_RearBase", (0.0, -0.072, 0.036), (0.018, 0.011, 0.009), mat_slide, bevel_m=0.001, bevel_segs=1))
    for tx in (-0.005, 0.005):
        slide_parts.append(wpn_lib.add_cyl_y(f"TritiumRear_{tx}", (tx, -0.076, 0.037), 0.0018, 0.004, 8, mat_sight))
    slide_parts.append(wpn_lib.add_beveled_box("Slide_FrontPost", (0.0, 0.092, 0.036), (0.005, 0.009, 0.009), mat_slide, bevel_m=0.001, bevel_segs=1))
    slide_parts.append(wpn_lib.add_cyl_y("TritiumFront", (0.0, 0.090, 0.038), 0.0018, 0.005, 8, mat_sight))
    wpn_lib.join_parts(slide_parts, "Kestrel_Slide_LOD0", (0.0, 0.010, 0.020))

    # 3. Detachable 15-Round Steel Magazine with Basepad (Kestrel_Magazine_LOD0)
    mag_parts: list[bpy.types.Object] = []
    mag_parts.append(wpn_lib.add_beveled_box("Mag_Tube", (0.0, -0.052, -0.056), (0.022, 0.036, 0.096), mat_slide, (-16.0, 0.0, 0.0), 0.002, 2))
    mag_parts.append(wpn_lib.add_beveled_box("Mag_Basepad", (0.0, -0.068, -0.108), (0.029, 0.046, 0.014), mat_frame, (-16.0, 0.0, 0.0), 0.003, 2))
    wpn_lib.join_parts(mag_parts, "Kestrel_Magazine_LOD0", (0.0, -0.052, -0.035))

    # 4. Simplified LOD1 mesh
    lod1_parts = [
        wpn_lib.add_box("Kestrel_LOD1_Body", (0.0, 0.012, 0.010), (0.028, 0.19, 0.044), mat_slide),
        wpn_lib.add_box("Kestrel_LOD1_Grip", (0.0, -0.052, -0.054), (0.028, 0.042, 0.10), mat_frame, (-16.0, 0.0, 0.0)),
        wpn_lib.add_cyl_y("Kestrel_LOD1_Supp", (0.0, 0.175, 0.016), 0.016, 0.145, 10, mat_slide),
    ]
    wpn_lib.join_parts(lod1_parts, "Kestrel_Frame_LOD1", (0.0, 0.0, 0.0))

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED HERO P-9C KESTREL: {out_path}")


if __name__ == "__main__":
    main()
