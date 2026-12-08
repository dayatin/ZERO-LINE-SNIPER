# ZERO LINE — Technology Stack & Licensing Specification

- **Document ID:** `DOC-STK-001`
- **Version:** `0.3.0`
- **Stage / Subphase:** Stage 0, Subphase 0.3
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-ENG-001`–`004`, `REQ-ART-001`–`005`, `REQ-GOV-003`–`005`, `ADR-001`, `ADR-006`

---

## 1. Core Engine & Runtime Stack (Locked)

| Layer | Technology | Version / Pin | License | Platforms | Status |
| --- | --- | --- | --- | --- | --- |
| **Game Engine** | **Godot Engine 4** | `4.7.2-stable` (official) | MIT | Win, Linux, macOS, Android, iOS | **Installed & Verified (0.2)** |
| **Primary Scripting** | Typed **GDScript** | Bundled with Godot `4.7.2` | MIT | All 5 | **Locked (ADR-006)** |
| **Native Escape Hatch** | **C++20 + `godot-cpp` (GDExtension)** | Pinned to `4.7` branch (only if profiled) | MIT | All 5 (via SCons/CI) | Profiling-gated (`REQ-ENG-004`) |
| **Rendering Backends** | Vulkan (`Forward+` Desktop, `Forward Mobile` Mobile), Metal/MoltenVK (macOS/iOS), D3D12 fallback | Bundled | MIT / Apache-2.0 | All 5 | **Verified on Intel Arc 130T (0.2)** |
| **Shaders** | Godot Shading Language (`.gdshader`) | Bundled | MIT | All 5 | **Verified (`wind_foliage.gdshader`)** |
| **Texture Compression** | Desktop `S3TC/BPTC`; macOS/Android/iOS `ETC2/ASTC` | Enabled in `project.godot` | Royalty-free | All 5 | **Verified (0.2)** |

---

## 2. Mandatory Open-Source 3D & Visual Production Toolchain (`REQ-ART-001`)

All authoring tools produce project-owned editable source files in `art-source/` and export engine-ready `.glb`/`.gltf`/`.png`/`.ktx` assets to `assets/`. Copyleft authoring licenses (e.g., GPLv3) apply to the tool software only, **not** to exported game assets.

| Domain | Primary Tool | License | Automation / Integration Method | Installation Stage |
| --- | --- | --- | --- | --- |
| **3D Modeling, Sculpting, UVs, Rigging, Animation, Preview Renders** | **Blender** (`4.5.10 LTS` portable) | GPLv3 (tool only; outputs unrestricted) | Headless CLI (`blender -b -P script.py`), Blender Python API (`bpy`), glTF 2.0 exporter | **Installed & Verified (0.7)** |
| **Concept Art & 2D Textures / UI Painting** | **Krita** | GPLv3 (tool only) | Editable `.kra` sources in `art-source/`, exported PNG/TGA textures | Subphase 0.7 / Stage 1+ |
| **Procedural PBR Materials** | **Material Maker** | MIT | Editable `.ptex` graphs in `art-source/`, exported PBR maps (Albedo, Normal, ORM) | Stage 1+ / Stage 4 |
| **3D Texture Painting** | **ArmorPaint** | Zlib / Open-source build | Editable `.arm` projects + PBR map export | Stage 2+ / Stage 3 |
| **Anatomical Human Base Meshes** | **MakeHuman** | AGPLv3 (tool) / **CC0** (exported base meshes) | CC0 human base meshes imported into Blender for retopology, clothing, and custom rigs | Stage 3 |
| **Photogrammetry (Optional Terrain/Props)** | **Meshroom (AliceVision)** | MPL-2.0 | Optional real-world rock/bark/ground scan reconstruction | Stage 4 (optional) |
| **Physics-Assisted Animation (Optional)** | **Cascadeur** (evaluated strictly where licensing & workflow permit) | Commercial / Free Indie tier (audit before adoption) | Optional secondary polish; primary animation stays 100% Blender-native to avoid license lock-in | Stage 3 (conditional) |
| **Audio Authoring & Mastering** | **Audacity** / **Ardour** / **LMMS** + CC0/original Foley | GPL / MIT / CC0 | WAV (`48 kHz`, 16/24-bit) sources in `art-source/`, OGG Vorbis / WAV in `assets/audio/` | Stage 2 / Stage 7 |

---

## 3. Testing, Automation, Build & CI/CD Stack

| Function | Technology | License | Role |
| --- | --- | --- | --- |
| **Unit & Integration Testing (Godot)** | **GUT** (Godot Unit Test) + headless Godot CLI test runner | MIT | Automated GDScript unit, ballistic, AI, save/load, and integration suites (`>90%` core coverage target) |
| **Asset & Pipeline Automation** | **Python 3.11** (`C:\Users\dayan\AppData\Local\Programs\Python\Python311`) | PSF | Automated Blender QA validators, glTF schema/poly/UV/rig checks, license/provenance manifest verification |
| **Static Analysis & Formatting** | `gdtoolkit` (`gdlint`, `gdformat`), `ruff` (Python), `actionlint` (CI YAML) | MIT | Pre-commit and CI code quality gates |
| **Version Control & CLI** | **Git** (`installed`) + **GitHub CLI (`gh`)** (install in 0.6) | GPLv2 / MIT | Branching, PR discipline, release management |
| **CI/CD Pipelines** | **GitHub Actions** (`ubuntu-latest`, `windows-latest`, `macos-latest`) | N/A | Automated lint/test/asset validation + `workflow_dispatch` independent builds for all 5 platforms |
| **Android Packaging Toolchain** | OpenJDK 17 + Android Command-Line Tools / SDK / NDK | GPLv2+CE / Apache-2.0 | APK/AAB packaging in CI (Subphase 0.6) and optional local Android testing |
| **iOS Packaging Toolchain** | macOS runner + Xcode (`xcodebuild`) | Apple SDK License | Unsigned simulator/validation builds in CI (0.6); signed IPA distribution via encrypted GitHub Secrets (Stage 10) |

---

## 4. License Compliance Policy (`REQ-GOV-005`)

1. **Runtime Code & Linked Libraries:** Must be App Store–compatible permissive licenses (**MIT, Apache-2.0, BSD-2/3, Zlib, ISC, CC0**). Zero GPL/AGPL runtime dependencies.
2. **Game Assets (3D, Textures, Audio, Fonts):** Must be 100% original (authored in-repo via Blender/Krita/Material Maker) or verified **CC0 / SIL OFL / CC-BY-4.0** (with mandatory attribution tracked in `assets/PROVENANCE.json`).
3. **Automated Auditing:** CI fails on any unapproved dependency license or unregistered asset file (implemented in Subphases 0.6 & 0.7).
