---
name: blender-asset-pipeline
description: >-
  Use this skill when creating, rigging, rendering, validating, or exporting
  3D characters, weapons, environments, props, or PBR materials using Blender
  and the Zero Line 10-step production pipeline.
---

# Blender-First 3D Asset Production Runbook

## Local Tool Path (Windows Workstation)
- Blender 4.5.10 LTS: `$env:LOCALAPPDATA\Programs\Blender\blender-4.5.10-windows-x64\blender.exe`

## Mandatory 10-Step Loop
1. Confirm art direction, metric scale (`1 unit = 1 m`), and LOD0–LOD3 triangle/texture caps in `docs/ART_BIBLE.md`.
2. Author editable source files in `art-source/<category>/` (`.blend`, `.kra`, `.ptex`, `.arm`) using Blender Python (`bpy`) scripts where automatable.
3. Enforce clean quad-dominant topology, applied transforms, non-overlapping UVs (`<5%` stretch), ACES-calibrated ORM/Normal/Albedo PBR maps, and `SkeletonProfileHumanoid` (`<=4` normalized weights/vertex) for characters.
4. Render headless multi-angle beauty + wireframe turntable previews via `blender -b <file.blend> -P tools/blender/render_preview.py`.
5. Run automated geometry/UV/rig/budget validation (`tests/asset/`) and visually inspect rendered previews.
6. Fix every anatomical, clipping, seam, normal, weight, or LOD defect before export.
7. Export production `.glb` (Y-up, applied transforms, LODs + collision primitives) into `assets/<category>/`.
8. Import into Godot `4.7.2-stable` and verify lighting, animation blending, IK, and collision in actual gameplay.
9. Profile draw calls, VRAM, and frame times on the Intel Arc 130T workstation.
10. Register source path, tool version, export preset, preview render, and verified license in `assets/PROVENANCE.json`, then run `python tools/validate_repo.py`.
