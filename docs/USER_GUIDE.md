# ZERO LINE — User Guide (Baseline)

- **Document ID:** `DOC-USR-001`
- **Version:** `1.0.0` (`Stage 10 Release Candidate`)
- **Last Updated:** 2026-12-08

---

## 1. Supported Platforms & Target Hardware

*Zero Line* is designed for native parity across five platforms:
- **Windows (x64):** Windows 10/11, Vulkan 1.2+ capable GPU (including integrated Intel Arc graphics), 16 GB RAM recommended (8 GB minimum at Medium/Low).
- **Linux (x64 / ARM64):** Modern 64-bit distribution with Vulkan 1.2+ drivers (Mesa / proprietary).
- **macOS (Universal — Apple Silicon & Intel):** macOS 13+ with Metal support.
- **Android (ARM64):** Android 11+ with Vulkan Mobile support, 4 GB+ RAM (adaptive `Low` / `Mobile-Battery` tiers).
- **iOS (ARM64):** iOS 16+ on Metal-capable iPhone and iPad devices.

---

## 2. Controls Overview (Multi-Device)

All bindings are fully remappable in Settings (`REQ-UIX-002`):

| Action | Desktop (KB+M Default) | Gamepad Default | Mobile / Tablet Touch |
| --- | --- | --- | --- |
| **Move / Strafe** | `W / A / S / D` | Left Stick | Left Virtual Stick |
| **Aim / Look** | Mouse | Right Stick | Right Touch Pad + Optional Gyro (ADS) |
| **Aim Down Sights (Optic)** | `RMB` (Hold/Toggle) | `LT` / `L2` | Dedicated ADS Button |
| **Fire** | `LMB` | `RT` / `R2` | Floating Fire Button |
| **Hold Breath / Stabilize** | `Left Shift` (while ADS) | `L3` | Breath Button (Thumb Zone) |
| **Optic Magnification** | Mouse Wheel / `Z` | `D-Pad Up/Down` | Pinch Gesture or Zoom Slider |
| **Elevation Zeroing** | `Q / E` | `LB / RB` (while ADS) | Zero `- / +` Touch Buttons |
| **Stance (Crouch / Prone)** | `C` / `Ctrl` (or Hold `C`) | `B` / `Circle` | Stance Toggle |
| **Lean Left / Right** | `Alt+A / Alt+D` (or `Q/E` hip) | Context Cover Peek | Context Lean Triggers |
| **Binoculars / Rangefinder** | `B` | `D-Pad Right` | Recon Tool Button |

---

## 3. Ballistics & Fieldcraft Primer

- **Gravity & Zeroing:** Bullets drop over distance. Dial your scope turret (`100 m`–`1000 m+`) to match ranged distance, or use First-Focal-Plane (FFP) MIL hash marks for rapid holdovers.
- **Reading Wind:** Observe foliage sway, dust/snow drift, and heat mirage inside your scope. Wind velocity and direction can shift across valleys and ridgelines.
- **Acoustics:** Supersonic rounds crack near the target *before* the muzzle report arrives. Relocate after firing to avoid enemy acoustic triangulation and counter-sniper sweeps.
- **Subsonic & Suppressors:** Pairing a suppressor with subsonic ammo eliminates the sonic crack at the cost of steeper bullet drop and shorter effective range.

---

## 4. Accessibility & Comfort Options

- Colorblind-safe HUD and reticle palettes (Deuteranopia, Protanopia, Tritanopia, High-Contrast).
- Scalable HUD/subtitle text with directional visual sound cues.
- Hold vs. Toggle options for ADS, Crouch, Prone, and Breath-Hold.
- Camera-shake, motion-blur, and bullet-follow camera frequency toggles (*Cinematic / Critical Only / Off*).
- Granular ballistic assist presets (*Simulation 1.0x*, *Tactical Assist*, *Story Focus*).

---

## 5. Tactical Overlays, Release Validation & Modding Hotkeys

| Shortcut | Feature |
| --- | --- |
| `Tab` | Tactical Telemetry & HUD Overlay |
| `F1` | Accessibility, Colorblind Palette & Assist Settings (`AccessibilityPanel`) |
| `M` | Open-World Free-Roam Sector Operations & FOB Fast Travel (`FreeRoamOpsOverlay`) |
| `B` | Firing Range Ballistic Challenges & Ghost Telemetry (`RangeChallengePanel`) |
| `P` | Bounded Photo Mode Camera (`PhotoModeController`) |
| `F10` | Sandboxed Declarative Scenario Editor & Mod Playtest (`ScenarioEditorPanel`) |
