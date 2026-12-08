---
description: Five-platform parity, adaptive quality tiers, input ergonomics, and honest build validation rules.
---

# Cross-Platform Governance Rule

- **Five Mandatory Targets:** Windows (`x86_64`), Linux (`x86_64`/ARM64), macOS (`universal`), Android (`arm64-v8a`), and iOS (`arm64`).
- **Native Multi-Device UX:** Desktop/laptop, tablet, and mobile phone layouts must be designed natively for their ergonomics, safe areas, DPI, and aspect ratios—never scaled-down desktop menus.
- **Adaptive Quality & Shader Warmup:** Enforce 5 quality tiers (`Ultra`, `High`, `Medium`, `Low`, `Mobile-Battery`) with hysteresis (`>3 s` scale-down, `>10 s` scale-up), shader pre-warming on mission load, and FOV-zoom optic shaders on `Medium`/`Low`/`Mobile-Battery`.
- **Lifecycle & Crash Safety:** Handle suspend/resume, focus loss, memory-pressure trims, and atomic SHA-256 crash-safe saves (`save.tmp -> save.dat` with `.bak` fallback).
- **Honest Validation:** Distinguish unsigned validation/simulator builds from signed distribution releases, and never declare a platform production-ready from compilation alone.
