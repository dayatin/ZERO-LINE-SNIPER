# ZERO LINE — Third-Party Software Notices & Distribution Attributions

This distribution notice file accompanies **Zero Line** across **Windows, Linux, macOS, Android, and iOS** builds (`REQ-GOV-005`).

---

## 1. Project-Authored Components (`MIT` / `Project-Original`)

- **Gameplay, Simulation, UI & Shaders (`game/`):** Authored original GDScript (`4.7.2-stable` typed) and `.gdshader` files (`foliage_wind_sway.gdshader`, `scope_lens.gdshader`, `terrain_biome_splat.gdshader`), licensed under the root [`LICENSE`](file:///h:/sniper/LICENSE) (`MIT License`).
- **3D Models, Rigs, Animations & PBR Textures (`assets/`):** All `35` registered assets (`17` glTF 2.0 `.glb` files and `18` PBR `.png` texture maps) are original works generated via `Blender 4.5.10 LTS` (authoring tool only; exported outputs carry `Project-Original` license) and verified in [`assets/PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json).
- **Audio DSP:** Weapon impulse, sonic crack, subsonic whiz, brass clink, UI clicks, and adaptive ambient soundscapes are synthesized procedurally at runtime via native `AudioStreamGenerator` PCM synthesis with zero unverified external audio recordings.

---

## 2. Game Engine Runtime (`MIT` & App Store–Compatible Components)

- **Godot Engine `4.7.2-stable`**
  - **License:** MIT License (`Copyright (c) 2014-present Godot Engine contributors`, `Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur`).
  - **Bundled Permissive Subcomponents Inside Official Godot Export Templates:** Uses Godot's official permissive third-party modules (e.g., `mbedtls` / Apache-2.0, `vulkan` / Apache-2.0, `zstd` / BSD-3-Clause, `libpng` / Zlib, `zlib`, `freetype` / FTL-BSD, `harfbuzz` / MIT, `msdfgen` / MIT, `openxr` / Apache-2.0, `basis_universal` / Apache-2.0, `etcpak` / BSD-3-Clause) with zero GPL/AGPL runtime code, making exported binaries compliant with Microsoft Store, macOS Notarization, Google Play, and Apple App Store terms.

---

## 3. Build & Authoring Toolchain (Non-Distributed Development Tools Only)

The following tools run **only at development/CI build time** and are **not linked into or redistributed with shipped game binaries**:
- **Blender `4.5.10 LTS`** (`GPLv3` — authoring tool only; `.glb`/`.png` outputs unrestricted)
- **Python `3.11` Standard Library** (`PSF` license — pipeline, provenance, security & CI scripts; zero third-party PyPI runtime dependencies)
- **GitHub Actions Runner Actions (`actions/checkout@v4`, `actions/setup-python@v5`, `actions/setup-java@v4`, `actions/upload-artifact@v4`)** (`MIT` — CI orchestration only)
