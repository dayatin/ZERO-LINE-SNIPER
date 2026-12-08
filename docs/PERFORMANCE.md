# ZERO LINE — Performance Budgets, Profiling & Optimization Plan

- **Document ID:** `DOC-PRF-001`
- **Version:** `0.4.0`
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-PRF-001`–`005`, `ADR-004`, `ADR-006`, `ADR-007`

---

## 1. Verified Workstation Baseline (Stage 0, Subphase 0.2)

- **Host:** Windows 11 Home (Build 26300), Intel Core Ultra 5 225H (14 cores), 16 GB RAM, Intel Arc 130T integrated GPU (8 GB, Vulkan 1.4.325).
- **Godot `4.7.2-stable` Unoptimized POC Baseline (`poc/godot4-sniper-slice/`):**
  - `Forward+` Editor: `30.5 FPS` (`32.84 ms` avg, `38.96 ms` p95, `141.03 ms` p99 first-frame shader compile, `60.2 MB` peak RAM).
  - `Forward Mobile` Editor: `31.9 FPS` (`31.30 ms` avg, `38.78 ms` p95, `132.96 ms` p99, `52.6 MB` peak RAM).
  - Standalone Release EXE (`Forward+`): `32.0 FPS` (`31.24 ms` avg, `31.91 ms` p95, `135.29 ms` p99).
- **Key Takeaway:** Integrated GPU performance requires explicit optimization from Stage 1 onward (shader pre-warming, shadow cascade budgets, FXAA/TAA vs. 4x MSAA, dynamic resolution scaling, and FOV-zoom optic shaders on Medium/Low tiers) to reliably hit 60 FPS on Intel Arc 130T.

---

## 2. Measurable Target Budgets by Platform & Tier

| Target Class | Quality Tier | Target FPS | Avg Frame Budget | p99 Frame Budget | Peak RAM Budget | Max Draw Calls |
| --- | --- | --- | --- | --- | --- | --- |
| **High-End Desktop** | `Ultra` / `High` | `60–120 FPS` | `<= 16.6 ms` (`8.3 ms` @ 120) | `<= 20.0 ms` | `<= 6.0 GB` | `<= 1,800` / `1,200` |
| **Integrated GPU Desktop (Intel Arc 130T)** | `Medium` (Balanced) | **60 FPS** | `<= 16.6 ms` | `<= 22.0 ms` | `<= 3.5 GB` | `<= 800` |
| **High-End Mobile (Android/iOS)** | `Low` | `45–60 FPS` | `<= 22.2 ms` | `<= 28.0 ms` | `<= 2.5 GB` | `<= 450` |
| **Mid-Tier Mobile / Battery** | `Mobile-Battery` | `30–45 FPS` | `<= 33.3 ms` | `<= 40.0 ms` | `<= 1.8 GB` | `<= 250` |

*All targets are measurable engineering goals validated via automated telemetry, never unverified marketing promises.*

---

## 3. Core Optimization Systems

1. **Shader Pre-Warming:** Compile all PBR, foliage, scope, weather, and VFX shaders on mission load screens to eliminate the `~135 ms` p99 cold-compile stutter seen in 0.2.
2. **Hysteresis Dynamic Resolution (`IQualityAdapter`):** Step down 3D render scale after `> 3 s` of p95 budget overrun; step up only after `> 10 s` of headroom.
3. **Asset & World Budgets:** Mandatory `LOD0`–`LOD3` meshes, HLODs, frustum + occlusion culling, ORM channel packing, `S3TC/BPTC` (desktop) and `ETC2/ASTC` (macOS/Android/iOS) VRAM compression, and async background sector streaming.
4. **Simulation & AI LOD:** Distance-tiered AI perception/animation tick rates (`60 Hz` close, `15 Hz` mid, `4 Hz` far), pooled projectiles/casings/decals/VFX, and distance-culled audio voices.
5. **Profiling-Gated C++ GDExtension:** Offload hot loops to C++ only when profiler traces show `> 2.5 ms/frame` sustained CPU cost after algorithmic optimization.
