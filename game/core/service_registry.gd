extends Node

## Lightweight typed dependency injection registry decoupling game/ modules
## from concrete platform adapters (ADR-007).

var _services: Dictionary = {}


func register_service(service_name: StringName, instance: Object) -> void:
	assert(instance != null, "Cannot register null service: %s" % String(service_name))
	_services[service_name] = instance


func get_service(service_name: StringName) -> Object:
	return _services.get(service_name, null)


func has_service(service_name: StringName) -> bool:
	return _services.has(service_name) and _services[service_name] != null


func unregister_service(service_name: StringName) -> void:
	_services.erase(service_name)


func clear() -> void:
	_services.clear()
