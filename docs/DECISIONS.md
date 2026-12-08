# ZERO LINE — Architectural & Technical Decisions Log (ADR)

- **Document ID:** `DOC-ADR-001`
- **Version:** `0.1.0`
- **Last Updated:** 2026-12-08

---

## ADR Template
```markdown
### ADR-XXX: <Title>
- **Date:** YYYY-MM-DD
- **Status:** Proposed | Accepted | Superseded
- **Stage / Subphase:** X.Y
- **Context:** What problem or constraint forced a decision?
- **Decision:** What was chosen?
- **Alternatives Considered:** What else was evaluated and why rejected/deferred?
- **Consequences:** Positive, negative, and operational impacts.
```

---

### ADR-001: Open-Source-First Technology & Permissive Licensing Strategy
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.1
- **Context:** The project must be extensible, royalty-free, cross-platform (including Apple App Store iOS distribution), and fully auditable without proprietary lock-in.
- **Decision:** Adopt an open-source-first stack across engine, 3D production (Blender, Krita, Material Maker, ArmorPaint, MakeHuman, Meshroom), build automation, and testing. Runtime code and linked libraries must use App Store–compatible permissive licenses (MIT, Apache-2.0, BSD, Zlib); copyleft tools (e.g., Blender GPL) are used strictly as authoring tools whose exported data assets remain owned by the project.
- **Alternatives Considered:** Proprietary commercial engines (Unreal Engine, Unity) — rejected due to licensing/royalty constraints and open-source-first mandate.
- **Consequences:** Full source visibility and zero royalties; requires disciplined license auditing in CI (`REQ-GOV-005`).

### ADR-002: Five-Platform Parity & Deferred Engine Lock Until Subphase 0.2 POC
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.1
- **Context:** Supporting Windows, Linux, macOS, Android, and iOS with production quality is mandatory. Locking an engine on paper risks hidden export, shader, or mobile/iOS blockers.
- **Decision:** Evaluate Godot 4 as the leading candidate alongside O3DE and other open-source alternatives in Subphase 0.2. Do NOT lock the engine until a representative vertical-slice POC is benchmarked and validated against all five target platforms. Experimental platform support (e.g., O3DE macOS/iOS) will not be treated as equivalent to established production support.
- **Alternatives Considered:** Immediate Godot 4 lock without benchmarking — rejected to ensure evidence-based selection per `REQ-ENG-003`.
- **Consequences:** Adds upfront verification effort in Subphase 0.2, preventing costly late-stage engine migration.

### ADR-003: Mandatory Editable 3D Production Pipeline (Blender-First)
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.1
- **Context:** Games built with placeholder primitives or static AI-generated images cannot reach production quality or support realistic animation, deformation, and lighting.
- **Decision:** All 3D game assets must be authored in editable open-source tools (Blender primary, automated via Python/CLI) stored under `art-source/`, validated through rendered previews and automated QA checks, and exported cleanly to `assets/`.
- **Alternatives Considered:** Procedural primitive placeholders or 2D AI-generated image stand-ins — explicitly prohibited by `REQ-ART-002`.
- **Consequences:** Higher asset discipline from early stages; requires Blender installation and automated QA tooling in Subphase 0.7.

### ADR-004: Development Workstation Resource Baseline (16 GB RAM / Integrated GPU)
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.1
- **Context:** Verified local workstation is Windows 11 with Intel Core Ultra 5 225H, 16 GB RAM, and Intel Arc 130T integrated GPU (no discrete GPU).
- **Decision:** All local development, engine editing, Blender scripting, and build validation workflows must remain comfortably operable within 16 GB RAM and integrated Vulkan/DX12 graphics budgets. Optional heavy rendering or multi-platform builds offload to GitHub Actions CI.
- **Alternatives Considered:** Assuming a discrete 12+ GB VRAM GPU — rejected because it breaks local reproducibility on the primary workstation.
- **Consequences:** Enforces early memory/asset discipline, which directly benefits mid-tier desktop and mobile optimization.

### ADR-005: Original Game Identity & Perspective Baseline (*Zero Line*)
- **Date:** 2026-12-08
- **Status:** Accepted (Locked in Subphase 0.3 GDD & Art Bible)
- **Stage / Subphase:** 0.1
- **Context:** The project requires an original, contemporary realistic tactical sniper identity with zero IP overlap.
- **Decision:** Adopt working title *Zero Line*, contemporary grounded geopolitical realism across 10 diverse biome types, primary first-person marksmanship with optional tactical third-person traversal/cover transitions and cinematic bullet-follow cameras.
- **Alternatives Considered:** Historical WWII or sci-fi setting — contemporary realism maximizes biome, optics, ballistics, and modern tactical equipment variety while remaining grounded.
- **Consequences:** Establishes a cohesive creative north star for Subphase 0.3 (GDD & Art Bible); user may customize title/era before 0.3 locks.

### ADR-006: Engine Lock — Godot 4 (`4.7.2-stable`) with Typed GDScript & Profiling-Gated C++ GDExtension
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.2
- **Context:** Subphase 0.2 evaluated Godot 4 (`4.7.2-stable`), O3DE, and Bevy against the mandatory 5-platform requirement (Windows, Linux, macOS, Android, iOS), open-source/App Store licensing, Blender 3D pipeline, and 16 GB RAM / Intel Arc 130T workstation constraints, backed by a real vertical-slice sniper POC (`poc/godot4-sniper-slice/`).
- **Decision:** Lock **Godot 4 (`4.7.2-stable`)** as the production game engine. Author primary gameplay, UI, and mission systems in statically typed GDScript; introduce C++ GDExtension modules strictly where profiling demonstrates measurable necessity (`REQ-ENG-004`). Enable `textures/vram_compression/import_etc2_astc=true` as a project baseline for cross-platform macOS/Android/iOS parity.
- **Alternatives Considered:**
  - **O3DE:** Rejected due to experimental macOS/iOS status (violating `REQ-ENG-002`) and heavy 32+ GB RAM / C++ build overhead incompatible with the 16 GB RAM / integrated GPU workstation (`REQ-PRF-005`).
  - **Bevy:** Rejected due to lack of an official visual editor, frequent breaking API churn, and immature Android/iOS native packaging templates.
- **Consequences:** Unblocks Stage 0.3–0.7 architecture, CI/CD, and Blender pipeline integration with MIT licensing and verified 5-platform export templates. Requires disciplined shader pre-warming and adaptive quality scaling (observed ~31–32 FPS baseline on Intel Arc 130T at unoptimized High settings) starting in Stage 1 to reliably hit 60 FPS desktop targets.

### ADR-007: Shared Core + Five-Platform Adapter & Data-Driven Schema Architecture
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 0.3
- **Context:** *Zero Line* must ship with native-feeling UX and hardware-scaled fidelity across Windows, Linux, macOS, Android, and iOS while supporting future modding/scenario editing (Stage 9) and staying within Intel Arc iGPU and mobile thermal/memory budgets.
- **Decision:** Isolate all gameplay, ballistics, AI, world, and mission logic in platform-agnostic typed GDScript modules (`game/core` and domain folders) communicating through explicit adapter interfaces (`IInputAdapter`, `IQualityAdapter`, `ILifecycleAdapter`, `IStorageAdapter`, `IHapticsAdapter`) in `game/platform/`. Drive all weapons, optics, ammo, biomes, and missions from versioned JSON/Resource schemas (`game/data/`). Enforce ORM texture channel packing, shader pre-warming, hysteresis-based dynamic resolution, and dual-render PiP vs. FOV-zoom optic scaling by hardware tier.
- **Alternatives Considered:** Platform-branched codebases or hardcoded scene properties — rejected due to maintenance divergence across 5 platforms and incompatibility with Stage 9 modding/editor requirements.
- **Consequences:** Clean testability, consistent cross-platform simulation, and predictable frame-time budgets across desktop and mobile tiers.


### ADR-008: Asynchronous Ghost Challenges & Spotter Telemetry vs. Real-Time Co-Op (v1.0)
- **Date:** 2026-12-08
- **Status:** Accepted
- **Stage / Subphase:** 9.4
- **Context:** Subphase 9.4 evaluated synchronous P2P/server Sniper+Spotter Co-Op (`ENet`/WebRTC) against offline-safe Asynchronous Challenge Ghost & Spotter Reconnaissance Packets across Windows, Linux, macOS, Android, and iOS under single-player deterministic RK4 time-dilation (`Engine.time_scale` bullet-follow cam) and zero-server/zero-secret constraints.
- **Decision:** Adopt **Offline-Safe Asynchronous Challenge Ghost Packets & Wingman Spotter Telemetry (`AsyncGhostChallengeSync` + `SpotterCoopRelay`)** for *Zero Line* `v1.0`. Challenge completions export portable SHA-256 verified JSON ghost packets (score, spread MOA, elapsed par time, RK4 wind-corrected shot breadcrumbs, and spotter range/wind notes) that rivals import safely without opening live matchmaking sockets, breaking bullet-cam slow-motion determinism across peers, or requiring server credentials. Real-time LAN/ENet Co-Op remains explicitly deferred post-1.0 behind an isolated transport adapter.
- **Alternatives Considered:** Real-time synchronous ENet Sniper+Spotter Co-Op — rejected for `v1.0` because global `Engine.time_scale` slow-motion during `BulletFollowCamera` shots conflicts with live dual-player sync, requires NAT punchthrough / relay servers, and expands mobile battery/compliance scope prior to Stage 10 Release.
- **Consequences:** Preserves single-player 1:1 slow-motion/ballistics determinism across all 5 platforms with zero external servers, zero telemetry secrets, and tamper-checked asynchronous competition in `RangeChallengeDirector` & `RangeChallengePanel`.