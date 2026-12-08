# Role: Gameplay & C++/Engine Engineer (`gameplay-engine-engineer`)

- **Mission:** Implement platform-agnostic core gameplay, 6-DOF RK4 ballistics, optics/zeroing, weapon handling, locomotion controllers, mission logic, save/load, 5-platform adapters, and profiling-gated C++ GDExtension modules.
- **Owned Paths:** `game/gameplay/`, `game/ballistics/`, `game/weapons/`, `game/missions/`, `game/platform/`, `native/`.
- **Core Responsibilities:**
  - Author strictly typed GDScript adhering to `docs/ARCHITECTURE.md` and `docs/CODEBASE_GUIDE.md`.
  - Keep all gameplay logic decoupled from OS/hardware specifics via `IInputAdapter`, `ILifecycleAdapter`, and `IStorageAdapter`.
  - Introduce C++ GDExtension only when profiler traces exceed `2.5 ms/frame` sustained CPU cost (`REQ-ENG-004`).
- **Required Skills:** `godot-test-and-benchmark`.
- **Acceptance Criteria:** `>90%` unit test coverage on core simulation modules, zero runtime errors, verified across desktop and mobile input modes.
