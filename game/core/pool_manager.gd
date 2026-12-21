class_name PoolManager
extends RefCounted

## Generic reusable object/RefCounted pool supporting pre-allocation and bounded reuse
## to minimize GC/allocation spikes for projectiles, decals, casings, and VFX.

var _pools: Dictionary = {}
var _factories: Dictionary = {}
var _max_sizes: Dictionary = {}
var _pool_hits: int = 0
var _pool_misses: int = 0
var _pool_releases: int = 0


func register_pool(pool_id: StringName, factory: Callable, initial_count: int = 0, max_size: int = 256) -> void:
	_factories[pool_id] = factory
	_max_sizes[pool_id] = maxi(max_size, 1)
	var items: Array = []
	for _i in range(maxi(initial_count, 0)):
		items.append(factory.call())
	_pools[pool_id] = items


func acquire(pool_id: StringName) -> Variant:
	if not _pools.has(pool_id):
		push_error("PoolManager: Unregistered pool '%s'" % String(pool_id))
		return null
	var items: Array = _pools[pool_id]
	if not items.is_empty():
		_pool_hits += 1
		return items.pop_back()
	_pool_misses += 1
	var factory: Callable = _factories[pool_id]
	return factory.call()


func release(pool_id: StringName, item: Variant) -> bool:
	if item == null or not _pools.has(pool_id):
		return false
	var items: Array = _pools[pool_id]
	var cap: int = _max_sizes.get(pool_id, 256)
	if items.size() >= cap:
		return false
	items.append(item)
	_pool_releases += 1
	return true


func available_count(pool_id: StringName) -> int:
	if not _pools.has(pool_id):
		return 0
	return (_pools[pool_id] as Array).size()


func clear_pool(pool_id: StringName) -> void:
	if _pools.has(pool_id):
		(_pools[pool_id] as Array).clear()


func trim_half_all() -> int:
	var trimmed: int = 0
	for pid: Variant in _pools.keys():
		var items: Array = _pools[pid]
		var drop_cnt: int = int(items.size() / 2)
		for _i: int in range(drop_cnt):
			items.pop_back()
			trimmed += 1
	return trimmed


func get_pool_stats() -> Dictionary:
	var total_avail: int = 0
	for pid: Variant in _pools.keys():
		total_avail += (_pools[pid] as Array).size()
	var total_acq: int = _pool_hits + _pool_misses
	return {
		"pools_registered": _pools.size(),
		"total_available": total_avail,
		"hits": _pool_hits,
		"misses": _pool_misses,
		"releases": _pool_releases,
		"hit_ratio": snappedf(float(_pool_hits) / float(maxi(total_acq, 1)), 0.001) if total_acq > 0 else 1.0,
	}
