extends Node

## Lightweight typed dependency injection registry decoupling game/ modules
## from concrete platform adapters (ADR-007).

var _services: Dictionary = {}


func register_service(service_name: StringName, instance: Object) -> void:
	assert(instance != null, "Cannot register null service: %s" % String(service_name))
	_services[service_name] = instance


func get_service(service_name: StringName) -> Object:
	if not _services.has(service_name):
		return null
	var inst: Variant = _services[service_name]
	if not is_instance_valid(inst):
		_services.erase(service_name)
		return null
	return inst


func has_service(service_name: StringName) -> bool:
	if not _services.has(service_name):
		return false
	var inst: Variant = _services[service_name]
	if not is_instance_valid(inst):
		_services.erase(service_name)
		return false
	return true


func unregister_service(service_name: StringName) -> void:
	_services.erase(service_name)


func clear() -> void:
	_services.clear()
