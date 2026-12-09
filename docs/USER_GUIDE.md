# ZERO LINE — User Guide (`v3.0.0`)

- **Document ID:** `DOC-USR-001`
- **Version:** `3.0.0` (`Stage 23 Production Candidate`)
- **Last Updated:** 2026-12-09

---

## 1. Supported Platforms & Target Hardware

*Zero Line* is built on **Godot `4.7.2-stable`** for five-platform parity:
- **Windows (x64):** Windows 10/11, Vulkan 1.2+ capable GPU (validated on integrated Intel Core Ultra 5 225H + Intel Arc `130T` GPU, 16 GB RAM).
- **Linux (x64 / ARM64):** Modern 64-bit distribution with Vulkan 1.2+ drivers (Mesa / proprietary).
- **macOS (Universal — Apple Silicon & Intel):** macOS 13+ with Metal support.
- **Android (ARM64):** Android 11+ with Vulkan Mobile (`<= 250` draw calls) and adaptive `Low` / battery presets.
- **iOS (ARM64):** iOS 16+ on Metal-capable iPhone and iPad devices.

---

## 2. Campaign Operations & Proving Ground

1. **Proving Ground Firing Range (`proving_ground.tscn`):** Instrumented ballistic range (`100 m`–`500 m` AR500 steel targets), live wind flags, shooting bench console, drill leaderboard (`F7`), and **Guided 6-Stage Sniper Tutorial** (launchable from Main/Pause Menu).
2. **Operation Frostline Relay (`boreal_outpost.tscn`):** High-altitude boreal conifer valley with dynamic weather/time-of-day, coastal patrol/radar sabotage, flanking routes, counter-sniper garrison, and extraction.
3. **Operation Glass Watchtower (`arid_canyon.tscn`):** Sun-baked arid sandstone canyon (`480 m` sightline), crosswind corridors, sector floodlight grid control, towering cliffs, soaring wildlife, and elevated watchtower insertion.

---

## 3. Controls Overview (Multi-Device, Fully Remappable via `F5`)

All desktop/mouse/gamepad bindings, sensitivities, ADS multiplier, Invert-Y, Gyro ADS, Base FOV (`60°–95°`), and audio mix buses are customizable and conflict-checked inside **Settings & Keybinds (`F5`)**:

| Action | Desktop Default | Gamepad Default | Touch HUD |
| --- | --- | --- | --- |
| **Move / Strafe** | `W / A / S / D` | Left Stick | Left Virtual Stick |
| **Aim / Look** | Mouse | Right Stick | Touch Aim Pad + ADS Gyro |
| **Aim Down Sights (ADS)** | `RMB` (Hold or Toggle) | `LT / LB` | Dedicated ADS Button |
| **Fire** | `LMB` | `RT / RB` | Floating Fire Button |
| **Hold Breath / Sprint** | `Left Shift` | `L3` | Breath / Sprint Button |
| **Optic Magnification** | Mouse Wheel / `Z` / `X` | `D-Pad Up / Down` | Pinch or Zoom Buttons |
| **Elevation Zeroing (`100–1000 m`)** | `PageUp / PageDown` | `RB / LB` (ADS) | Zero `- / +` Touch Controls |
| **Windage Adjustment** | `[ / ]` | Contextual | Windage Controls |
| **Crouch / Prone** | `C` / `Ctrl` | `B` | Stance Cycle Button |
| **Lean Left / Right** | `Q / E` | Cover Peek | Lean Context Buttons |
| **Jump / Vault / Climb** | `Space` | `A` | Vault Button |
| **Interact / Binocular Tag** | `F` (or `LMB` in Binos) | `X` | Interact / Spot Button |
| **Binoculars / Laser Rangefinder** | `B` | `D-Pad Right` | Recon Button |
| **Switch Weapon / Direct Slot** | `Tab` / `1 / 2 / 3` | Swap Button | Hotbar Slots |
| **Cycle Ammo / Bipod / Suppressor** | `T` / `G` / `Y` | Radial / Quick | Equipment Bar |
| **Reset Camera / Camera View** | `Home` / `V` | `R3` | Camera Reset |

---

## 4. Ballistics, Armory, Contracts & Progression

- **Armory Workbench (`F8`) & Recon Planning (`L`):** Equip and preview Optics, Muzzle brakes/suppressors, Heavy Bipods, Subsonic/AP/Match ammunition (`T`), Difficulty Tiers (*Marksman*, *Veteran*, *Zero Line Realism*), and Tactical Contracts prior to deployment.
- **Wind, Drop & Acoustics:** Observe 3D wind flags and mirage; dial elevation zero (`PageUp`/`PageDown`) and windage (`[`/`]`) or hold MIL hash marks. Pair suppressors (`Y`) with `762_SUBSONIC` ammo to avoid supersonic sonic cracks and AI acoustic triangulation.
- **Cinematics & Bullet Cam:** Long-range qualifying shots engage `BulletFollowCamera` (`F6` cycles `CINEMATIC` / `CRITICAL ONLY` / `OFF`). Press `Space` or `Esc` at any time to skip a bullet camera or mission establishing sweep.
- **Career Economy:** XP, operator ranks (`Recruit` to `Zero Line Operative`), 12 tactical achievements, armor/equipment unlocks, and atomic SHA-256 save recovery persist automatically across runs.

---

## 5. Tactical Overlays & Shortcuts

| Shortcut | Feature |
| --- | --- |
| `Esc` | Tactical Main Menu / Pause Menu |
| `F5` | **Settings, Display/Audio & Conflict-Safe Keybind Remapping (`SettingsControlsOverlay`)** |
| `F6` | Cycle `BulletFollowCamera` Policy (`CINEMATIC` / `CRITICAL ONLY` / `OFF`) |
| `F7` | Proving Ground Precision Drills & Leaderboard (`RangeChallengePanel`) |
| `F8` | Interactive Armory & Loadout Workbench (`LoadoutCustomizationOverlay`) |
| `F9` | Force Mobile Touch Controls Preview (`TouchControlsOverlay`) |
| `F10` | Declarative Scenario Editor & Mod Playtest (`ScenarioEditorPanel`) |
| `K` | Toggle Ballistic DOPE Card |
| `L` | Reconnaissance & Mission Planning Board (`MissionPlanningOverlay`) |
| `M` | Free-Roam Sector Map & Fast Travel (`FreeRoamOpsOverlay`) |
| `P` | Bounded Photo Mode (`PhotoModeController`) |
| `U` | Shot Telemetry Replay & Forensic Debrief (`ShotTelemetryRecorder`) |
