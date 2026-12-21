# ZERO LINE — Subphase `P28.1` Human AI & Tactical Combat Architecture Audit

- **Subphase:** `P28.1` (Stage 28 — Advanced Human AI & Tactical Combat)
- **Date:** `2026-12-21`
- **Baseline:** `v3.2-dev` (`Passed=819 Failed=0`, Stages `26`–`27` complete)
- **Scope Inspected:** All `14` scripts in [game/ai/](file:///h:/sniper/game/ai/tactical_npc_agent.gd) + [character_damage_reactor.gd](file:///h:/sniper/game/characters/character_damage_reactor.gd), [full_body_ik_solver.gd](file:///h:/sniper/game/characters/full_body_ik_solver.gd), [locomotion_anim_controller.gd](file:///h:/sniper/game/characters/locomotion_anim_controller.gd), and [motion_warper.gd](file:///h:/sniper/game/characters/motion_warper.gd).

---

## 1. Verified Working AI Systems (Preserve Intact)

| Module | Lines | Preserved Strengths |
| --- | --- | --- |
| [ai_memory_blackboard.gd](file:///h:/sniper/game/ai/ai_memory_blackboard.gd) | `168` | Non-omniscient decaying episodic memory (`belief_confidence`, `suspicion`, `suppression_level`, `morale`, forensic clues, missing allies). |
| [acoustic_perception_sensor.gd](file:///h:/sniper/game/ai/acoustic_perception_sensor.gd) | `193` | `343 m/s` gunshot arrival delay, supersonic crack vs. muzzle report, weather masking, decoy lure & wildlife alarm queues. |
| [vision_perception_sensor.gd](file:///h:/sniper/game/ai/vision_perception_sensor.gd) | `136` | Smoke-volume LOS blocking, physics raycast occlusion, stance/glint awareness accumulation. |
| [squad_coordinator.gd](file:///h:/sniper/game/ai/squad_coordinator.gd) | `351` | Vocal (`28 m`) vs. disruptable radio (`220 m`) relays, casualty discovery, smoke deployment, initial overwatch/flank role split. |
| [ai_lod_scheduler.gd](file:///h:/sniper/game/ai/ai_lod_scheduler.gd) | `179` | Distance-tiered scheduling (`Close`/`Mid`/`Far`) holding 12 NPCs to `0.33–0.84 ms` avg CPU. |
| [tactical_cover_graph.gd](file:///h:/sniper/game/ai/tactical_cover_graph.gd) & [tactical_nav_manager.gd](file:///h:/sniper/game/ai/tactical_nav_manager.gd) | `267` | Cover reservation mutexes, dynamic `NavigationObstacle3D`, `NavigationServer3D` sync guard. |

---

## 2. Concrete Code-Level Gaps & Remediation Contracts (`P28.2`–`P28.7`)

### Gap 1 — Flat 122-Line FSM Without Modular Behavior Trees (`P28.2`)
- **Finding:** [ai_cognitive_state_machine.gd](file:///h:/sniper/game/ai/ai_cognitive_state_machine.gd) (`122` lines) uses hardcoded scalar thresholds with zero composite decision trees, no priority selectors/sequences, no utility scoring for tactical actions, and no clean extensibility for counter-sniper, medic, or drone-response behaviors.
- **Contract (`P28.2`):** Implement `AiBehaviorTree` (`game/ai/ai_behavior_tree.gd`) with deterministic `Selector`, `Sequence`, `Condition`, `Action`, and `CooldownDecorator` nodes reading `AiMemoryBlackboard` + `AiCognitiveStateMachine` without replacing existing FSM states (preserving 100% of existing AI tests).

### Gap 2 — Missing Gadget, Drone & Adaptive Patrol Perception (`P28.3`)
- **Finding:** `VisionPerceptionSensor` and `AcousticPerceptionSensor` do not detect low-altitude `ReconDroneController` hovers (`< 18 m` noise radius) or visible optical laser tripwire beams, and patrols do not adapt sweep patterns after discovering forensic traces or missing allies.
- **Contract (`P28.3`):** Add `queue_drone_noise()` to `AcousticPerceptionSensor`, `evaluate_gadget_beam_detection()` to `VisionPerceptionSensor`, and adaptive sweep waypoint generation in `TacticalPatrolInvestigator` (`game/ai/tactical_patrol_investigator.gd`).

### Gap 3 — Basic Static Flank Geometry & Cover Scoring (`P28.4`)
- **Finding:** `SquadCoordinator.assign_squad_tactics()` computes a fixed `22 m` perpendicular offset without querying `TacticalCoverGraph` for threat-shielded cover nodes, bounding-overwatch alternation, or pin-and-flank synchronization.
- **Contract (`P28.4`):** Upgrade `SquadCoordinator` + `TacticalCoverGraph` with threat-vector cover scoring, bounding-overwatch pairs (suppressor pins while flanker advances cover-to-cover), and coordinated smoke-cover pushes.

### Gap 4 — Static 84-Line Counter-Sniper Without Relocation or Optic Counterplay (`P28.5`)
- **Finding:** [counter_sniper_controller.gd](file:///h:/sniper/game/ai/counter_sniper_controller.gd) (`84` lines) only computes single-shot gravity/wind lead from a static position. It never relocates after firing/exposure, never triangulates repeat sniper shots across nests, never deploys anti-NVG flares, and has no thermal-baffled cloak counterplay.
- **Contract (`P28.5`):** Upgrade `CounterSniperController` with multi-shot acoustic triangulation narrowing, post-shot tactical relocation between cover nests, anti-NVG illumination flare deployment, and `thermal_baffled_cloak` signature attenuation.

### Gap 5 — Zero `PhysicalBone3D` Ragdolls & Limited Motion Warping (`P28.6`)
- **Finding:** [character_damage_reactor.gd](file:///h:/sniper/game/characters/character_damage_reactor.gd) (`119` lines) rotates skeleton bones via Euler angles on death — zero `PhysicalBone3D` ragdoll physics, zero hit-zone directional impulse transfer, and `motion_warper.gd` (`83` lines) only handles basic vaulting.
- **Contract (`P28.6`):** Implement `RagdollPhysicsController` (`game/characters/ragdoll_physics_controller.gd`) driving impulse-weighted `PhysicalBone3D` ragdoll transitions (with mobile/LOD settling timeout to prevent CPU drain) plus directional cover/mantle warping extensions in `MotionWarper` and `FullBodyIkSolver`.

### Gap 6 — Navigation Obstacle Avoidance & AI LOD Budget Validation (`P28.7`)
- **Finding:** `AiLodScheduler` needs explicit CPU budget telemetry (`<= 1.0 ms` avg under 12+ BT-driven agents) and dynamic obstacle avoidance verification when vehicles/barriers block patrol lanes.
- **Contract (`P28.7`):** Add dynamic obstacle rerouting verification and BT-aware LOD tick throttling inside `AiLodScheduler` + automated 16-agent performance benchmark test.
