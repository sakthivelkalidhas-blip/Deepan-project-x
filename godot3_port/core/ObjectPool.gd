extends Reference
class_name ObjectPool

# Small generic object pool. One pool owns its objects and reuses them instead
# of allocating and freeing nodes at runtime.

var _factory_object: Object
var _factory_method: String
var _parent: Node
var _available: Array = []
var _in_use: Array = []
var _created: int = 0
var max_size: int = 0


func _init(factory_object: Object, factory_method: String, parent: Node, p_max_size: int = 0) -> void:
	_factory_object = factory_object
	_factory_method = factory_method
	_parent = parent
	max_size = p_max_size


func acquire():
	var item = null
	if _available.size() > 0:
		item = _available.pop_back()
	elif max_size == 0 or _created < max_size:
		item = _factory_object.call(_factory_method)
		if item == null:
			return null
		_parent.add_child(item)
		_created += 1
	else:
		return null
	_in_use.append(item)
	if item.has_method("_on_pool_acquire"):
		item.call("_on_pool_acquire")
	return item


func release(item) -> bool:
	if item == null:
		return false
	var index := _in_use.find(item)
	if index == -1:
		return false
	_in_use.remove(index)
	if item.has_method("_on_pool_release"):
		item.call("_on_pool_release")
	_available.append(item)
	return true


func warm(count: int) -> void:
	for _i in range(count):
		if max_size > 0 and _created >= max_size:
			return
		var item = _factory_object.call(_factory_method)
		if item == null:
			return
		_parent.add_child(item)
		_created += 1
		if item.has_method("_on_pool_release"):
			item.call("_on_pool_release")
		_available.append(item)


func get_available_count() -> int:
	return _available.size()


func get_in_use_count() -> int:
	return _in_use.size()


func get_created_count() -> int:
	return _created


func is_in_use(item) -> bool:
	return _in_use.has(item)


func get_in_use_items() -> Array:
	return _in_use.duplicate()
