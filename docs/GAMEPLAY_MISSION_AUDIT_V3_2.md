# ZERO LINE — Subphase `P26.1` Gameplay & Mission Architecture Gap Audit

- **Subphase:** `P26.1` (Stage 26 — Gameplay & Mission Architecture)
- **Date:** `2026-12-21`
- **Baseline:** `v3.1.0` @ `1fb8d62` (`Passed=613 Failed=0`)
- **Scope Inspected:** [game/gameplay/](file:///h:/sniper/game/gameplay/mission_manager.gd), [game/missions/](file:///h:/sniper/game/missions/sniper_tutorial_controller.gd), [game/narrative/](file:///h:/sniper/game/narrative/recon_planner.gd), [game/core/app_root.gd](file:///h:/sniper/game/core/app_root.gd), [game/data/missions/](file:///h:/sniper/game/data/missions/op_frostline_relay.json), [game/data/campaigns/campaign_meridian_arc.json](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json)

---

## 1. Verified Working Systems (Preserve Intact)

| Component | File | Verified Strength |
| --- | --- | --- |
| **Mission & Objective Specs** | [mission_spec.gd](file:///h:/sniper/game/gameplay/mission_spec.gd), [objective_spec.gd](file:///h:/sniper/game/gameplay/objective_spec.gd) | Strict `schema_version: 1` validation, DAG dependency check (`unlocks_on_objectives`), typed enums. |
| **Mission Database** | [mission_database.gd](file:///h:/sniper/game/gameplay/mission_database.gd) | Clean JSON loader across `res://data/missions/`, duplicate-ID protection, zero hardcoding. |
| **Event-Driven Mission Manager** | [mission_manager.gd](file:///h:/sniper/game/gameplay/mission_manager.gd) | Pure `EventBus` listeners (`hit_zone_damaged`, `world_interaction_triggered`, `ai_eliminated`, `ai_state_changed`, `weapon_fired`); non-blocking optional/bonus objectives. |
| **Atomic Storage & Regional State** | [campaign_save_controller.gd](file:///h:/sniper/game/gameplay/campaign_save_controller.gd), [regional_persistence.gd](file:///h:/sniper/game/gameplay/regional_persistence.gd) | SHA-256 atomic save slots + `.bak` recovery, regional consequence flags & alert heat. |
| **Difficulty & Survival Modifiers** | [difficulty_profile.gd](file:///h:/sniper/game/gameplay/difficulty_profile.gd), [survival_ops_modifier.gd](file:///h:/sniper/game/gameplay/survival_ops_modifier.gd) | 3 difficulty tiers (`Marksman`/`Veteran`/`Realism`) + hunter-killer pursuit hooks. |
| **Pre-Mission Recon Planner** | [recon_planner.gd](file:///h:/sniper/game/narrative/recon_planner.gd) | Insertion window selection, loadout validation vs `WeaponDatabase` & `ProgressionManager`, POI pinning. |

---

## 2. Concrete Code-Level Gaps & Remediation Contracts (`P26.2`–`P26.8`)

### Gap A — Flat Mission Schema & No Multi-Phase / Branching Orchestration (`P26.2`, `P26.3`, `P26.5`)
- **Current State:** `ObjectiveSpec.Kind` only supports `5` kinds (`ELIMINATE_TARGET`, `DESTROY_HITZONE`, `INTERACT_OBJECT`, `REACH_EXFIL`, `STEALTH_GHOST`). `MissionSpec` has no `phases`, `branches`, `vantage_points`, `checkpoints`, or `adaptive_triggers` arrays. `MissionManager` evaluates all non-dependent objectives flatly and cannot switch mission phases or activate alternate branches when stealth breaks or secondary goals fail.
- **Target Design (`P26.2`–`P26.5`):**
  - Extend `MissionSpec` (backward-compatible optional fields under `schema_version: 1` or `1..2`) with `phases: Array[Dictionary]`, `vantage_points: Array[Dictionary]`, `checkpoints: Array[Dictionary]`, and `branches: Array[Dictionary]`.
  - Extend `ObjectiveSpec.Kind` with `RECON_SURVEIL`, `HOLD_VANTAGE`, and `EXTRACT_INTEL`.
  - Add `MissionOrchestrator` / `CampaignDirector` layer over `MissionManager` to drive phase transitions, adaptive garrison escalation, and branching consequences without breaking any existing `v3.1.0` mission JSONs.

### Gap B — Unwired Checkpoints, Mission Failure & Recovery Loop (`P26.6`)
- **Current State:** `CampaignSaveController.save_checkpoint()` and `load_checkpoint()` exist ([campaign_save_controller.gd](file:///h:/sniper/game/gameplay/campaign_save_controller.gd#L69-L102)), but:
  1. Payload only stores `{mission_id, elapsed_s, combat_alerts, actor_pos, mag_rounds, objectives}` — omitting player health/stance/weapon/optic/zeroing/gadget counts, eliminated NPC IDs, active phase/branch, and weather/TOD.
  2. `MissionManager` has **no** `restore_from_checkpoint(data: Dictionary)` method.
  3. [app_root.gd](file:///h:/sniper/game/core/app_root.gd#L808) calls `_app_mission_mgr.fail_mission(reason)` and exits straight to debrief with zero auto-checkpoint triggers, zero `Retry from Checkpoint` action, and zero replay-from-start flow.
- **Target Design (`P26.6`):**
  - Auto-save atomic checkpoints on phase/objective completion and designated checkpoint volumes.
  - Add `MissionManager.export_checkpoint_state()` / `restore_from_checkpoint()` and full `AppRoot` / `MissionDebriefOverlay` **Retry Checkpoint** + **Restart Operation** recovery with deterministic unit/integration tests.

### Gap C — Missing Dynamic Vantage Points & Stealth Nest Heat (`P26.4`)
- **Current State:** Players can crouch/prone/climb anywhere, but levels have no data-driven vantage registry modeling elevation advantage, hard-cover concealment, wind-shelter damping, or compromised-nest heat forcing tactical repositioning after repeated shots.
- **Target Design (`P26.4`):**
  - Implement `VantagePointSystem` (`game/gameplay/vantage_point_system.gd`) tracking registered vantage zones per level, applying concealment/sway/wind-shelter bonuses, accumulating `nest_heat` on loud shots, and advising repositioning when compromised.

### Gap D — Campaign Arc Incomplete: Missing Chapter III Scene & Unlinked Chapter IV (`P26.3`, `P26.7`)
- **Current State:** [campaign_meridian_arc.json](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json) defines 3 linear chapters (`op_frostline_relay` -> `op_glass_watchtower` -> `op_iron_blizzard`). `op_iron_blizzard` (`subarctic_snow`) has **no dedicated `.tscn` level**, and `op_cold_tide` (`coastal_harbor`, added in `25.4`) is **not linked** as Chapter IV.
- **Target Design (`P26.3`, `P26.7`):**
  - Extend `CampaignArcSpec` for multi-branch chapter unlocks and world-state consequence propagation (`P26.3`).
  - Build dedicated `SubarcticFortressLevel` (`subarctic_fortress.tscn`) for Chapter III (`op_iron_blizzard`) and link `op_cold_tide` as Chapter IV (`P26.7`).

### Gap E — Zero Reconnaissance Drone, Surveillance & Intelligence Database (`P26.8`)
- **Current State:** `ReconPlanner` is pre-mission only; no deployable reconnaissance drone, aerial tagging, or persistent mission/target intelligence database exists.
- **Target Design (`P26.8`):**
  - Add `ReconDroneController` (battery/range-bounded tactical micro-UAV with thermal/daylight optics, silent altitude threshold, and automatic enemy/objective tagging) and persistent `IntelligenceDatabase` (`game/narrative/intelligence_database.gd`) recording discovered targets, dossiers, and mission history.

---

## 3. Backward-Compatibility & Risk Notes for Stage 26

1. **Preserve all 7 existing mission JSONs** (`op_frostline_relay`, `op_glass_watchtower`, `op_iron_blizzard`, `op_cold_tide`, and 3 contracts) so all `613` baseline tests continue passing without schema breakage.
2. **Avoid `AppRoot` bloat:** Isolate new Stage 26 systems into cohesive classes under `game/gameplay/` and `game/narrative/` wired via `EventBus` and `ServiceRegistry`.
3. **No premature Stage 27/28 scope:** Keep localized injuries/perks in Stage 27 and behavior trees in Stage 28; expose clean `EventBus` signals from Stage 26 for downstream hooks.
