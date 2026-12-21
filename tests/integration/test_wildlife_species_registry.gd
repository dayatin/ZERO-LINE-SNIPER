extends RefCounted

## Subphase P29.1 Integration & Unit Suite — Multi-Biome Wildlife Species Architecture.
## Verifies:
##   1. wildlife_species.json loads 13 biome-specific species and passes strict schema/trophic validation.
##   2. All 4 playable biomes (boreal_alpine, arid_canyon, subarctic_snow, coastal_harbor) return contextual species.
##   3. Predator-prey trophic queries resolve accurately across all biomes.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_errors.append(msg)


func run_tests() -> Dictionary:
	var reg := WildlifeSpeciesRegistry.new()
	_check(reg.species_list.size() == 13, "wildlife_species.json loads all 13 biome-specific species")
	_check(reg.validate().is_empty(), "WildlifeSpeciesRegistry.validate() passes with zero errors")

	_check(reg.get_species_for_biome("boreal_alpine").size() == 4, "Boreal Alpine has 4 contextual species")
	_check(reg.get_species_for_biome("arid_canyon").size() == 3, "Arid Canyon has 3 contextual species")
	_check(reg.get_species_for_biome("subarctic_snow").size() == 3, "Sub-Arctic Tundra has 3 contextual species")
	_check(reg.get_species_for_biome("coastal_harbor").size() == 3, "Coastal Harbor has 3 contextual species")
	_check(reg.get_species_for_biome("subarctic_snow", "PREDATOR").size() == 1, "Role filtering returns tundra_wolf for subarctic PREDATOR")

	_check(reg.is_predator_of("boreal_gray_wolf", "boreal_red_deer"), "Gray wolf hunts boreal red deer")
	_check(reg.is_predator_of("tundra_wolf", "arctic_caribou"), "Tundra wolf hunts arctic caribou")
	_check(reg.is_predator_of("harbor_seal", "fjord_herring"), "Harbor seal hunts fjord herring")
	_check(not reg.is_predator_of("boreal_red_deer", "boreal_gray_wolf"), "Herbivore red deer does not hunt wolves")

	return {"passed": _passed, "failed": _failed, "errors": _errors}
