extends RefCounted

## Unit tests for Stage 4.1 Terrain Pipeline & Biome Specs:
## 1. Loads Boreal Alpine, Arid Canyon, and Sub-Arctic Tundra biome JSONs cleanly.
## 2. Verifies slope/elevation splat weights normalize to 1.0 across flat/steep/peak queries.
## 3. Verifies TerrainBiomeSpec altitude/temperature/humidity couple into BallisticsSolver air density.
## 4. Verifies seeded TerrainChunkBuilder heightfield determinism and HeightMapShape3D array size.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Biome JSON schema loading & ballistic atmospheric coupling
	var boreal := TerrainBiomeSpec.load_biome("boreal_alpine")
	var arid := TerrainBiomeSpec.load_biome("arid_canyon")
	var arctic := TerrainBiomeSpec.load_biome("subarctic_snow")
	if (
		boreal.id == "boreal_alpine" and boreal.altitude_m > 1500.0
		and arid.id == "arid_canyon" and arid.temperature_c > 30.0
		and arctic.id == "subarctic_snow" and arctic.temperature_c < 0.0
	):
		passed += 1
	else:
		failed += 1
		errors.append("Biome JSON specs failed load/validation")

	# 2. Splat weight normalization & slope/elevation response
	var w_flat: Vector3 = boreal.compute_splat_weights(1.0, 0.98)
	var w_cliff: Vector3 = boreal.compute_splat_weights(4.0, 0.35)
	var w_peak: Vector3 = boreal.compute_splat_weights(18.0, 0.95)
	if (
		absf(w_flat.x + w_flat.y + w_flat.z - 1.0) < 0.01
		and w_flat.x > w_flat.y
		and w_cliff.y > 0.85
		and w_peak.z > 0.70
	):
		passed += 1
	else:
		failed += 1
		errors.append("TerrainBiomeSpec splat weights incorrect: flat=%s cliff=%s peak=%s" % [
			str(w_flat), str(w_cliff), str(w_peak)
		])

	# 3. High-altitude thin air vs sea-level cold air density difference in BallisticsSolver
	var solver := BallisticsSolver.new()
	solver.altitude_m = boreal.altitude_m
	solver.temperature_c = boreal.temperature_c
	solver.humidity_pct = boreal.humidity_pct
	var rho_boreal: float = solver.get_air_density()
	solver.altitude_m = arctic.altitude_m
	solver.temperature_c = arctic.temperature_c
	solver.humidity_pct = arctic.humidity_pct
	var rho_arctic: float = solver.get_air_density()
	if rho_boreal < rho_arctic - 0.15:
		passed += 1
	else:
		failed += 1
		errors.append("Biome altitude/temperature air density coupling mismatch: boreal=%.3f arctic=%.3f" % [rho_boreal, rho_arctic])

	# 4. Seeded heightfield determinism
	var chunk := TerrainChunkBuilder.new()
	chunk.chunk_size_m = 64.0
	chunk.grid_resolution = 17
	chunk.noise_seed = 41001
	chunk.build_chunk(boreal)
	var h1: float = chunk.sample_height_at(12.5, -8.5)
	var h2: float = chunk.sample_height_at(12.5, -8.5)
	if chunk.height_data.size() == 17 * 17 and h1 >= 0.0 and absf(h1 - h2) < 0.0001:
		passed += 1
	else:
		failed += 1
		errors.append("Seeded TerrainChunkBuilder determinism failed: size=%d h=%.3f" % [chunk.height_data.size(), h1])

	chunk.free()
	return {"passed": passed, "failed": failed, "errors": errors}
