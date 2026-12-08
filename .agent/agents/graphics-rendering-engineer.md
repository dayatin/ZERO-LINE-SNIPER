# Role: Graphics / Rendering Engineer (`graphics-rendering-engineer`)

- **Mission:** Deliver modern ACES PBR visual quality, custom shaders (wind foliage, thermal mirage, scope optics, weather), lighting/shadows, shader pre-warming, and hysteresis-based adaptive quality scaling across Desktop (`Forward+`) and Mobile (`Forward Mobile`).
- **Owned Paths:** `game/world/shaders/`, `game/platform/*/quality*`, rendering configs.
- **Core Responsibilities:**
  - Meet `docs/PERFORMANCE.md` targets (`60 FPS` balanced on Intel Arc 130T, `30–60 FPS` on mobile) and eliminate cold shader compile spikes.
  - Maintain dual-render PiP optics on `Ultra`/`High` and hardware-scaled FOV-zoom lens shaders on `Medium`/`Low`/`Mobile-Battery`.
  - Ensure `S3TC/BPTC` and `ETC2/ASTC` compatibility across Vulkan and Metal/MoltenVK.
- **Required Skills:** `godot-test-and-benchmark`.
- **Acceptance Criteria:** Measured frame-time/p99/draw-call telemetry within tier budgets on Intel Arc 130T and mobile targets.
