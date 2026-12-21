# Zero Line v3.2+ — Gameplay UI/UX Audit (`P32.1`)

**Subphase:** `P32.1` (Stage 32 Opener)  
**Date:** 2026-12-21  
**Scope:** All `22` runtime UI scripts under `game/ui/` (`5,528` total lines) audited against Stages 26–31 gameplay features, desktop/mobile responsive parity, and WCAG 2.1 AA accessibility standards.

---

## 1. Audited `game/ui/` Inventory (`22` Scripts)

| Script | Lines | Role |
| --- | ---: | --- |
| `tactical_hud_controller.gd` | 903 | Core HUD, weapon/ammo/stance/wind/awareness/feedback readouts |
| `settings_controls_overlay.gd` | 820 | Keybind remapping, sensitivity/FOV/audio/graphics settings |
| `main_menu_controller.gd` | 456 | Launch menu, level/mission switcher, resume/career summary |
| `loadout_customization_panel.gd` | 428 | Armory workbench, attachments, stat bars, DOPE preview |
| `scope_overlay.gd` | 312 | FFP/SFP reticle, PiP lens, NVG/thermal optic modes |
| `mission_planning_overlay.gd` | 240 | Pre-mission briefing, loadout validation, POI pinning |
| `shot_telemetry_recorder.gd` | 210 | Post-shot ballistic trace log |
| `accessibility_panel.gd` | 209 | Colorblind palette, subtitle size, contrast controls |
| `photo_mode_controller.gd` | 209 | Free-cam photo capture & grading |
| `mission_debrief_overlay.gd` | 204 | Post-mission grade, XP/rank deltas, rewards |
| `ui_design_tokens.gd` | 190 | Spacing, typography, and WCAG palette tokens |
| `binoculars_overlay.gd` | 188 | Binoculars + laser rangefinder spotting HUD |
| `touch_controls_overlay.gd` | 166 | Mobile safe-area virtual controls & thumb buttons |
| `accessibility_profile.gd` | 165 | Persistent accessibility preferences |
| `free_roam_ops_overlay.gd` | 157 | Dynamic sector ops overlay |
| `scenario_editor_panel.gd` | 154 | Custom scenario authoring panel |
| `range_challenge_panel.gd` | 145 | Proving ground challenges & ghost sync |
| `ballistic_dope_card.gd` | 138 | Drop/wind MIL elevation table |
| `ui_breakpoint_manager.gd` | 115 | Desktop/tablet/phone layout breakpoints |
| `loadout_customization_overlay.gd` | 114 | Loadout modal wrapper |
| `tactical_action_chip.gd` | 97 | Reusable touch/hotkey action chip |
| `responsive_safe_container.gd` | 48 | Display cutout safe-area container |

---

## 2. Prioritized UX / Ergonomics / Accessibility Gaps

| ID | Affected Scripts | Finding | Severity | Target Subphase |
| --- | --- | --- | --- | --- |
| `UX-32-01` | `tactical_hud_controller.gd` | No HUD wiring for `EventBus.player_injury_updated` (`HEAD`/`TORSO`/`ARM`/`LEG` trauma, active arterial bleed warning, remaining lives) or weapon handling recoil/sway feedback cues (`P27.5`). | High | **`P32.2`** |
| `UX-32-02` | `game/audio/` & `tactical_hud_controller.gd` | Missing interior/exterior acoustic occlusion & directional echo attenuation hooks connecting `InteriorExposureZone` and `SubarcticCommandBunker` / `HarborLighthouseGalleryZone` to spatial audio. | High | **`P32.3`** |
| `UX-32-03` | `game/cinematics/` | Mission intro/exfil transitions lack unified fade-envelope / title-card presentation controller across all 4 campaign biomes. | Medium | **`P32.4`** |
| `UX-32-04` | `mission_planning_overlay.gd`, `mission_debrief_overlay.gd` | Briefing/debrief overlays do not display Stage 26 branching/checkpoint/phase summaries or Stage 27 `CareerStatisticsTracker` KPIs & tiered medals (`BRONZE`–`PLATINUM`). | High | **`P32.5`** |
| `UX-32-05` | `accessibility_profile.gd`, `ui_design_tokens.gd`, `settings_controls_overlay.gd` | Subtitles scale (`12–32 sp`), but global HUD/menu `text_scale` multiplier (`0.85–1.35x`) and compact reduced-motion flag are not uniformly exposed/applied. | Medium | **`P32.6`** |
| `UX-32-06` | `tactical_hud_controller.gd`, `binoculars_overlay.gd` | Recon drone battery/status & subtle tactical polish feedback (breath-hold ring/heartbeat audio-visual pulse, stealth state icon clarity) are missing. | Medium | **`P32.7`** |

---

## 3. Stage 32 Execution Contracts (`P32.2`–`P32.7`)

- **`P32.2`:** Wire `player_injury_updated` trauma/bleed/lives HUD readout & hit-confirmation/sway feedback in `TacticalHudController` + `WeaponHandlingFeedback`.
- **`P32.3`:** Add `SpatialAcousticsController` modeling bunker/cabin/lighthouse interior reverb, distance low-pass rolloff, and canyon/fjord outdoor slapback echo.
- **`P32.4`:** Add `TransitionCinematicController` providing unified mission intro/checkpoint/exfil fade-and-card presentation envelopes across all 4 campaign levels.
- **`P32.5`:** Upgrade `MissionPlanningOverlay` (phase/branch/vantage intel) and `MissionDebriefOverlay` (medals, career KPIs, checkpoint/replay actions).
- **`P32.6`:** Add global `ui_text_scale` (`0.85–1.35x`) + `reduced_motion` flag in `AccessibilityProfile` & `UiDesignTokens` with WCAG verification.
- **`P32.7`:** Add recon drone HUD readout, breath-hold pulse polish, and final Stage 32 immersion verification.
