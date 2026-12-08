# ZERO LINE — Technical Architecture Specification

- **Document ID:** `DOC-ARC-001`
- **Version:** `0.3.0`
- **Engine Baseline:** Godot `4.7.2-stable` (Locked per `ADR-006`)
- **Stage / Subphase:** Stage 0, Subphase 0.3
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-XPL-001`–`005`, `REQ-ENG-001`–`004`, `REQ-PRF-001`–`005`, `REQ-SNP-001`–`006`, `REQ-AI-001`–`004`, `REQ-MOD-003`

---

## 1. Architectural Principles

1. **Strict Core vs. Platform Separation (`REQ-XPL-001`):** Simulation, ballistics, AI, missions, progression, and inventory are 100% platform-agnostic typed GDScript modules. OS/hardware differences (rendering presets, input devices, haptics, safe areas, lifecycle suspend/resume, atomic storage) live strictly behind platform adapter interfaces.
2. **Data-Driven Extensibility (`REQ-MOD-003`):** Weapons, cartridges, optics, biomes, weather profiles, AI archetypes, and missions are defined via validated Godot `Resource` / JSON schemas so content scales cleanly and supports a future Stage 9 Scenario Editor & Modding SDK.
3. **Performance-First Modularity (`REQ-PRF-001`–`005`):** Every subsystem exposes deterministic budgets, pooling, LOD hooks, and telemetry counters—directly addressing the ~31–32 FPS unoptimized iGPU baseline and ~135 ms first-frame shader compile spike observed in Subphase 0.2.
4. **Profiling-Gated Native Code (`REQ-ENG-004`):** Typed GDScript is the default. C++ GDExtension modules are introduced only when profiler traces prove a CPU bottleneck that cannot be solved algorithmically, and every GDExtension must build across all 5 platforms in CI.

---

## 2. High-Level System Architecture

```mermaid
flowchart TD
    subgraph CORE["Shared Platform-Agnostic Core (game/core & domain modules)"]
        EVENT["EventBus / Telemetry"]
        BALL["Ballistics & Wind Corridors"]
        WEAP["Weapons, Optics & Recoil"]
        LOCO["Locomotion, Stances & Full-Body IK"]
        AI["NPC AI, Perception, Memory & Squads"]
        WORLD["World Streaming, Weather & Persistence"]
        MISS["Missions, Campaign & Save Manager"]
        CIN["Cinematics, Bullet-Follow & Audio Director"]
        UI["Responsive UI / HUD & Accessibility"]
    end

    subgraph ADAPT["Platform Adapter Layer (game/platform/)"]
        P_IN["Input Adapter (KB+M / Gamepad / Touch+Gyro)"]
        P_REN["Rendering & Adaptive Quality Adapter"]
        P_LIFE["Lifecycle, Thermal & Memory Adapter"]
        P_STOR["Atomic Crash-Safe Storage Adapter"]
        P_HAP["Haptics & Audio Backend Adapter"]
    end

    subgraph TARGETS["Five Target Platforms"]
        WIN["Windows x64 (Vulkan / D3D12)"]
        LIN["Linux x64/ARM64 (Vulkan)"]
        MAC["macOS Universal (Metal / MoltenVK)"]
        AND["Android ARM64 (Vulkan Mobile)"]
        IOS["iOS ARM64 (Metal / MoltenVK)"]
    end

    CORE --> ADAPT
    ADAPT --> TARGETS
```

---

## 3. Canonical `game/` Module Layout

| Directory | Responsibility | Platform-Agnostic? | Key Interfaces / Schemas |
| --- | --- | --- | --- |
| `game/core/` | App bootstrap, `EventBus`, deterministic clock, service locator, telemetry profiler, object pools, config schemas | Yes | `AppState`, `EventBus`, `PoolManager`, `PerfTelemetry` |
| `game/ballistics/` | 6-DOF numerical RK4 solver, G1/G7 drag curves, altitude/temp/humidity air density, layered micro-climate wind fields, terminal penetration/ricochet | Yes | `BallisticsSolver`, `WindField3D`, `ProjectilePool`, `MaterialBallisticTable` |
| `game/weapons/` | Modular rifle/sidearm/optic/attachment assembly, FFP/SFP reticle scaling, turret zeroing, breath/heart-rate sway, bolt/reload state machine | Yes | `WeaponResource`, `OpticResource`, `AmmoResource`, `WeaponController` |
| `game/characters/` | Player & NPC physical character rigs, stamina/weight/noise coupling, camouflage index, hit-zone colliders | Yes | `CharacterStats`, `CamouflageEvaluator`, `HitZoneMap` |
| `game/animation/` | `AnimationTree` state machines, locomotion blending, full-body/foot IK, procedural weapon/recoil layering, motion warping, facial blend shapes | Yes | `LocomotionAnimController`, `WeaponIKRig`, `FacialRigDriver` |
| `game/ai/` | Multi-modal perception (vision/foliage/glint + acoustic delay/triangulation), cognitive FSM/BT, persistent memory, squad tactics, counter-sniper AI, AI LOD | Yes | `PerceptionSensor`, `AcousticBus`, `SquadCoordinator`, `AILodScheduler` |
| `game/world/` | Sector/chunk streaming, HLODs, dynamic weather & day/night controller, interactive foliage, footprints, forensic traces, ambient wildlife | Yes | `WorldStreamer`, `WeatherController`, `TraceRegistry`, `WildlifeDirector` |
| `game/missions/` | Data-driven objectives, stealth/alert rules, regional persistence, narrative briefings, contracts, progression, crash-safe save/load | Yes | `MissionDefinition`, `ObjectiveGraph`, `RegionalState`, `SaveGameSerializer` |
| `game/cinematics/` | Camera rig manager (FP/TP/cover), bullet-follow trajectory camera, slow-motion time dilation, shot transitions, real-time cutscenes | Yes | `CameraDirector`, `BulletCamRig`, `CutsceneTrack` |
| `game/audio/` | 3D spatial audio, speed-of-sound crack vs. muzzle-report delay, biome/interior reverb & occlusion, adaptive stealth/combat music | Yes | `AudioDirector`, `BallisticAcousticEmitter`, `AdaptiveMusicMixer` |
| `game/ui/` | Design tokens, responsive breakpoints (Desktop / Tablet / Mobile), HUD, MIL/MOA reticle renderer, DOPE card, customization, photo/replay UI, accessibility | Yes (layout via adapter) | `UIBreakpointManager`, `HUDController`, `AccessibilityProfile` |
| `game/platform/` | Concrete OS/device adapters (`windows/`, `linux/`, `macos/`, `android/`, `ios/`) implementing abstract contracts | **Adapter Layer** | `IInputAdapter`, `IQualityAdapter`, `ILifecycleAdapter`, `IStorageAdapter`, `IHapticsAdapter` |

---

## 4. Five-Platform Adapter Contracts (`REQ-XPL-001`–`005`)

### 4.1 `IInputAdapter`
- **Unified Action Layer:** Gameplay code consumes semantic actions (`aim_delta`, `fire`, `hold_breath`, `zero_up`, `zero_down`, `zoom_cycle`, `stance_crouch`, `stance_prone`, `lean_left`, `lean_right`, `interact`, `spot`), never raw keycodes or touch indices.
- **Desktop (Windows/Linux/macOS):** Raw mouse delta with configurable ADS sensitivity curve + full keyboard remapping + Xbox/PS/Switch Pro gamepad auto-switching with dynamic button glyphs.
- **Mobile/Tablet (Android/iOS):** Native ergonomic touch zones (left virtual stick, right touch-aim pad, floating fire/hold-breath/zoom/zero controls with customizable positions & opacity), pinch-to-zoom optic gesture, optional gyroscope fine-aiming during ADS, plus seamless Bluetooth controller detection.

### 4.2 `IQualityAdapter` & Adaptive Performance Engine (`REQ-PRF-002`, `REQ-PRF-003`)
Directly solves the Subphase 0.2 finding (Intel Arc 130T ~31–32 FPS at unoptimized High settings and ~135 ms first-frame shader compile spike):
- **Hardware Capability Probe:** Detects OS, GPU adapter/vendor, renderer backend (`Forward+` vs `Forward Mobile`), RAM class, display DPI/safe-area, and battery/thermal hints (via OS APIs where available).
- **Five Quality Tiers:** `Ultra` (discrete desktop GPU), `High` (mid-tier desktop), `Medium` (Intel Arc iGPU 60 FPS balanced), `Low` (high-end mobile / battery-conscious laptop), `Mobile-Battery` (mid-tier Android/iOS 30–45 FPS thermal-safe).
- **Hysteresis Controller:** Measures rolling 3-second p95 frame time. Scales down dynamic 3D resolution (`1.0 -> 0.85 -> 0.75 -> 0.65`) or shadow/foliage tier only after sustained budget overrun (`> 3 s`), and scales back up only after sustained headroom (`> 10 s`) to eliminate jarring visual oscillation.
- **Shader Pre-Warming Pipeline:** Compiles all critical PBR, wind-foliage, scope-refraction, and particle shaders during mission load screens so gameplay p99 frame times remain smooth (`<= 22 ms` desktop).
- **Optic Rendering Strategy:** Dual-render Picture-in-Picture (PiP) scope supported on `Ultra`/`High` desktop tiers; hardware-scaled FOV-zoom + high-craft vignette/aberration/FFP-reticle shader on `Medium`/`Low`/`Mobile-Battery` tiers to prevent 2x scene-render GPU stalls on iGPU and mobile.

### 4.3 `ILifecycleAdapter` & `IStorageAdapter`
- **Lifecycle Events:** Handles `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_RESUMED`, `NOTIFICATION_WM_CLOSE_REQUEST`, and low-memory trims—automatically pausing active missions, muting audio cleanly, flushing telemetry/autosaves, and releasing non-critical caches on mobile backgrounding.
- **Crash-Safe Atomic Saves:** Writes serialized JSON/binary save payloads with SHA-256 integrity header to `save.tmp`, flushes (`fsync`), rotates previous valid save to `save.bak`, and atomically renames `save.tmp -> save.dat`. On load, corrupt primary saves automatically fall back to `save.bak` with user notification.

---

## 5. Core Simulation Data Flows

### 5.1 Ballistics, Wind Corridors & Acoustic Delay Flow
```mermaid
sequenceDiagram
    participant P as Player / WeaponController
    participant B as BallisticsSolver (RK4)
    participant W as WindField3D
    participant A as BallisticAcousticEmitter
    participant AI as NPC Perception & Squads

    P->>B: Spawn pooled projectile (muzzle pos, vel, BC, zero pitch)
    P->>A: Emit muzzle report (suppressed/unsuppressed dB)
    loop Physics Substeps (4x per frame)
        B->>W: Sample wind vector at projectile position/altitude
        B->>B: Step RK4 (gravity + air density drag + wind)
        B->>AI: If supersonic & passes near NPC -> trigger crack event (immediate)
        B->>B: Swept raycast prev_pos -> next_pos
    end
    B-->>P: Impact hit (surface material, penetration, ricochet, hit zone)
    A-->>AI: Muzzle report arrives after dist / speed_of_sound (343 m/s)
    AI->>AI: Triangulate crack + delayed report -> update suspicion/counter-sniper sector
```

### 5.2 Data-Driven Schema & Modding Readiness (`REQ-MOD-003`)
All gameplay content uses versioned schemas (`schema_version: 1`) stored under `game/data/` (JSON + typed Godot `Resource` loaders):
- `weapons/*.json`: Calibers, barrel lengths, muzzle velocity, recoil curves, attachment slots, sound signatures.
- `optics/*.json`: Magnification range, FFP/SFP flag, MIL/MOA reticle spec, turret click increments (`0.1 MIL` / `0.25 MOA`), glint factor.
- `ammunition/*.json`: Bullet mass, G1/G7 BC, subsonic flag, armor penetration curve, terminal energy.
- `missions/*.json`: Biome ref, weather/time schedule, insertion/exfiltration points, patrol graphs, objectives, dynamic outcome triggers.

---

## 6. Profiling-Gated C++ GDExtension Boundary (`REQ-ENG-004`)

C++ GDExtension modules (built via `SCons` + `godot-cpp`, stored under `native/` when needed) are **not** created speculatively. A module qualifies for C++ extraction only if:
1. GDScript profiler trace shows `> 2.5 ms/frame` sustained CPU cost on Intel Arc workstation or target mobile device, AND
2. Algorithmic optimization (spatial hashing, AI LOD throttling, pooling) has already been exhausted.

Primary future candidates if profiling warrants: `WindField3D` batch sampling, `PerceptionSensor` foliage-occlusion ray batching, and OS-native thermal/haptics bridges on Android/iOS.

---

## 7. Security, Integrity & Save Boundaries

- Zero hardcoded secrets, API keys, or signing credentials anywhere in `game/` or `scripts/`.
- Mod/scenario JSON schemas (Stage 9) are strictly data-only (declarative objectives, spawns, weather, weapon params)—arbitrary script execution from untrusted mod packs is disabled by default.
- Exported builds validate `ETC2/ASTC` and `S3TC/BPTC` VRAM texture compression per platform (`ADR-006`).
