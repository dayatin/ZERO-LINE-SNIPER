# ZERO LINE — Asset Provenance, SBOM & License Audit Report

- **Document ID:** `DOC-LIC-001`
- **Version:** `0.10.4`
- **Last Updated:** `2026-12-08`
- **Subphase:** `10.4 — Complete Asset Provenance, Dependency & License Audit`
- **Traceability:** `REQ-ART-001`–`005`, `REQ-GOV-005`, `RISK-009`

---

## 1. Software Bill of Materials (SBOM) & License Classification

| Component / Layer | Scope | Count / Version | License | Shipped in Game Binary? | Audit Status |
| --- | --- | --- | --- | --- | --- |
| **Zero Line Core (`game/`)** | GDScript + UI JSON + `.gdshader` | All `.gd` / `3` shaders | `MIT` / `Project-Original` | Yes | **PASS** |
| **3D Geometry & Rigs (`assets/{characters,environments,props,weapons}/`)** | glTF 2.0 `.glb` | `17` `.glb` (`100%` tracked) | `Project-Original` | Yes | **PASS (SHA-256 Verified)** |
| **PBR Texture Maps (`assets/textures/`)** | Albedo, Normal, ORM `.png` | `18` `.png` (`100%` tracked) | `Project-Original` | Yes | **PASS (SHA-256 Verified)** |
| **Procedural Audio (`game/audio/`)** | `AudioStreamGenerator` PCM | Native DSP | `MIT` | Yes | **PASS** |
| **Godot Engine Runtime** | `4.7.2-stable` templates | 5 platforms | `MIT` + permissive BSD/Apache/Zlib | Yes | **PASS** |
| **Third-Party `game/addons/`** | Editor / runtime plugins | `0` addons | N/A | No | **PASS (Zero unvetted plugins)** |
| **Python Automation (`tools/`, `scripts/`)** | Pipeline, export & audits | Python 3.11 stdlib only | `PSF` / `MIT` | No (Dev/CI only) | **PASS** |
| **Blender Authoring (`tools/blender/`, `art-source/`)** | `.blend` + preview renders | `4.5.10 LTS` | `GPLv3` (tool only; outputs `Project-Original`) | No | **PASS** |

---

## 2. Automated Cryptographic & Pipeline Enforcement

1. **Manifest ([`assets/PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json)):** Stores exact `asset_sha256`, `size_bytes`, `source_file` (`.blend` in `art-source/`), `generator_script` (`tools/blender/*.py`), `preview_render`, `qa_report` (`"status": "PASS"`), and `license` for all **`35`** assets.
2. **Asset Pipeline Test ([`test_asset_pipeline.py`](file:///h:/sniper/tests/asset/test_asset_pipeline.py)):** Verifies glTF 2.0 / PNG headers, `asset_sha256`, 1:1 `game/assets/` sync parity, zero unregistered files, and clean headless import under Godot `4.7.2-stable`.
3. **Provenance & SBOM Auditor ([`audit_provenance_and_deps.py`](file:///h:/sniper/tools/audit_provenance_and_deps.py)):** Enforced in both [`.github/workflows/ci.yml`](file:///h:/sniper/.github/workflows/ci.yml) and [`.github/workflows/build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml), blocking unregistered assets, hash mismatches, unvetted `game/addons/`, missing [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), or unpinned CI action refs.
