---
name: godot-test-and-benchmark
description: >-
  Use this skill when running Godot 4.7.2-stable headless unit/integration tests
  or capturing real Vulkan Forward+/Mobile GPU and RAM benchmarks on the local workstation.
---

# Godot 4 Test & Benchmark Runbook

## Tool Paths (Windows Workstation)
- Godot Console Binary: `$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe`

## Steps
1. **Cold Import (if resources changed):**
   `& $godot --headless --import --path <project_dir>`
2. **Run Headless Unit / Integration Tests:**
   `& $godot --headless --path <project_dir> -- --run-tests`
   Verify exit code `0` and zero `SCRIPT ERROR` lines.
3. **Run Automated GPU Benchmark (`Forward+` & `Mobile`):**
   - Desktop Forward+: `& $godot --path <project_dir> -- --benchmark`
   - Mobile Renderer: `& $godot --rendering-method mobile --path <project_dir> -- --benchmark --benchmark-out=res://benchmark_results_mobile.json`
4. **Compare Against Budgets:**
   Check `avg_fps`, `avg_frame_ms`, `p95_frame_ms`, `p99_frame_ms`, `peak_ram_mb`, and `draw_calls` against `docs/PERFORMANCE.md`. Flag any regression before closing a subphase.
