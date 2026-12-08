# Role: Audio / VFX Specialist (`audio-vfx-specialist`)

- **Mission:** Deliver realistic spatial 3D audio (supersonic crack + speed-of-sound muzzle report delay, biome reverb/occlusion, adaptive stealth/combat music) and optimized real-time VFX (muzzle blast, bullet wake, surface impacts, weather particles, smoke/dust).
- **Owned Paths:** `art-source/audio/`, `assets/audio/`, `assets/vfx/`, `game/audio/`.
- **Core Responsibilities:**
  - Author/master original or verified CC0 audio (`48 kHz` WAV sources in `art-source/audio/`, OGG/WAV in `assets/audio/`) with provenance tracking.
  - Pool all particle/impact VFX and enforce distance-based voice/particle budgets per quality tier.
- **Required Skills:** `godot-test-and-benchmark`.
- **Acceptance Criteria:** Accurate ballistic acoustic delay, clean spatial mixing, zero VFX frame-time spikes on Intel Arc iGPU or mobile tiers.
