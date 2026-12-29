extends Node

# Runtime visibility and level-of-detail manager (autoload).
# - Frustum culling: hides building chunks outside the camera frustum.
# - Occlusion culling: hides chunks whose sample points are all blocked by
#   nearer building volumes on the segment from the camera.
# - LOD: chunks switch between merged full meshes, proxy boxes and billboards.
# - Dynamic helpers: NPCs, traffic vehicles and street lights ask this manager
#   whether their position is in view before they draw or simulate.

var chunks: Array = []
var culling_enabled: bool = true
var occlusion_enabled: bool = true
var lod_distances: Array = [62.0, 150.0]
var render_distance: float = 320.0
var occlusion_min_distance: float = 52.0
var light_cull_distance: float = 58.0
var update_interval: float = 0.08

var _update_timer: float = 0.0
var _frustum: Array = []
var _camera_pos: Vector3 = Vector3.ZERO
var _has_camera: bool = false
var _stats: Dictionary = {}


func _ready() -> void:
	set_process(true)
	_reset_stats()


func _reset_stats() -> void:
	_stats = {
		"chunks": chunks.size(),
		"visible_chunks": 0,
		"frustum_culled": 0,
		"occlusion_culled": 0,
		"distance_culled": 0,
		"lod_near": 0,
		"lod_mid": 0,
		"lod_far": 0,
		"lights_total": 0,
		"lights_hidden": 0,
		"culling_enabled": culling_enabled,
		"occlusion_enabled": occlusion_enabled,
	}


func clear_chunks() -> void:
	chunks.clear()
	_reset_stats()


func register_chunk(record: Dictionary) -> int:
	chunks.append(record)
	_stats["chunks"] = chunks.size()
	return chunks.size() - 1


func _process(delta: float) -> void:
	_update_timer -= delta
	if _update_timer <= 0.0:
		_update_timer = update_interval
		force_update()


func force_update() -> void:
	_reset_stats()
	if chunks.empty():
		_update_cullable_lights()
		return
	if not culling_enabled:
		for chunk in chunks:
			_show_chunk(chunk, 0)
			_stats["visible_chunks"] += 1
			_stats["lod_near"] += 1
		_update_cullable_lights()
		return
	var camera: Camera = get_viewport().get_camera() if is_inside_tree() else null
	if camera == null or not is_instance_valid(camera):
		_has_camera = false
		_frustum = []
		for chunk in chunks:
			_show_chunk(chunk, 0)
			_stats["visible_chunks"] += 1
			_stats["lod_near"] += 1
		_update_cullable_lights()
		return
	_camera_pos = camera.global_transform.origin
	_frustum = camera.get_frustum()
	_has_camera = _frustum.size() >= 6
	var near_limit: float = float(lod_distances[0])
	var far_limit: float = float(lod_distances[1])

	for index in range(chunks.size()):
		var chunk: Dictionary = chunks[index]
		var aabb: AABB = chunk["aabb"]
		var center: Vector3 = aabb.position + aabb.size * 0.5
		var radius: float = aabb.size.length() * 0.5
		var center_distance: float = _camera_pos.distance_to(center)

		if center_distance - radius > render_distance:
			_hide_chunk(chunk)
			_stats["distance_culled"] += 1
			continue
		if _has_camera and not _is_aabb_in_frustum(aabb, _frustum):
			_hide_chunk(chunk)
			_stats["frustum_culled"] += 1
			continue

		var surface_distance: float = _distance_to_aabb(_camera_pos, aabb)
		if _has_camera and occlusion_enabled and surface_distance > occlusion_min_distance:
			if _is_chunk_occluded(_camera_pos, aabb, index):
				_hide_chunk(chunk)
				_stats["occlusion_culled"] += 1
				continue

		_show_chunk(chunk, 0)
		var lod: int = 0
		if surface_distance >= far_limit:
			lod = 2
		elif surface_distance >= near_limit:
			lod = 1
		_set_chunk_lod(chunk, lod)
		_stats["visible_chunks"] += 1
		if lod == 0:
			_stats["lod_near"] += 1
		elif lod == 1:
			_stats["lod_mid"] += 1
		else:
			_stats["lod_far"] += 1

	_update_cullable_lights()


func _show_chunk(chunk: Dictionary, _lod: int) -> void:
	var root = chunk.get("root")
	if root != null and is_instance_valid(root):
		root.visible = true


func _hide_chunk(chunk: Dictionary) -> void:
	var root = chunk.get("root")
	if root != null and is_instance_valid(root):
		root.visible = false
	var near_root = chunk.get("lod_near")
	if near_root != null and is_instance_valid(near_root):
		near_root.visible = false
	var mid_root = chunk.get("lod_mid")
	if mid_root != null and is_instance_valid(mid_root):
		mid_root.visible = false
	var far_nodes: Array = chunk.get("lod_far", [])
	for node in far_nodes:
		if node != null and is_instance_valid(node):
			node.visible = false


func _set_chunk_lod(chunk: Dictionary, lod: int) -> void:
	var near_root = chunk.get("lod_near")
	if near_root != null and is_instance_valid(near_root):
		near_root.visible = lod == 0
	var mid_root = chunk.get("lod_mid")
	if mid_root != null and is_instance_valid(mid_root):
		mid_root.visible = lod == 1
	var far_nodes: Array = chunk.get("lod_far", [])
	for node in far_nodes:
		if node != null and is_instance_valid(node):
			node.visible = lod == 2


func _update_cullable_lights() -> void:
	if not is_inside_tree():
		return
	var hidden := 0
	var total := 0
	for light in get_tree().get_nodes_in_group("cullable_light"):
		if not is_instance_valid(light):
			continue
		total += 1
		var visible_now := true
		if culling_enabled and _has_camera:
			visible_now = is_position_visible(light.global_transform.origin, 1.0, light_cull_distance)
		light.visible = visible_now
		if not visible_now:
			hidden += 1
	_stats["lights_total"] = total
	_stats["lights_hidden"] = hidden


func _is_aabb_in_frustum(aabb: AABB, planes: Array) -> bool:
	# Camera.get_frustum() planes point toward the inside of the frustum in
	# this engine build. A positive distance means outside.
	var center: Vector3 = aabb.position + aabb.size * 0.5
	var extents: Vector3 = aabb.size * 0.5
	for plane in planes:
		if not (plane is Plane):
			continue
		var normal: Vector3 = plane.normal
		var projected_radius: float = abs(normal.x) * extents.x + abs(normal.y) * extents.y + abs(normal.z) * extents.z
		if plane.distance_to(center) - projected_radius > 0.0:
			return false
	return true


func _distance_to_aabb(point: Vector3, aabb: AABB) -> float:
	var closest := Vector3(
		clamp(point.x, aabb.position.x, aabb.position.x + aabb.size.x),
		clamp(point.y, aabb.position.y, aabb.position.y + aabb.size.y),
		clamp(point.z, aabb.position.z, aabb.position.z + aabb.size.z)
	)
	return point.distance_to(closest)


func _is_chunk_occluded(from: Vector3, target_aabb: AABB, own_index: int) -> bool:
	var center := target_aabb.position + target_aabb.size * 0.5
	var half_x := target_aabb.size.x * 0.32
	var half_z := target_aabb.size.z * 0.32
	# Test the centre and four inset points of the target building volume.
	var low_y: float = target_aabb.position.y + target_aabb.size.y * 0.25
	var high_y: float = target_aabb.position.y + target_aabb.size.y * 0.72
	var samples: Array = [
		Vector3(center.x, low_y, center.z),
		Vector3(center.x, high_y, center.z),
		Vector3(center.x - half_x, high_y, center.z - half_z),
		Vector3(center.x + half_x, high_y, center.z - half_z),
		Vector3(center.x - half_x, high_y, center.z + half_z),
		Vector3(center.x + half_x, high_y, center.z + half_z),
	]
	for sample in samples:
		if not _point_blocked_by_other_chunk(from, sample, own_index):
			return false
	return true


func _point_blocked_by_other_chunk(from: Vector3, to: Vector3, own_index: int) -> bool:
	for other_index in range(chunks.size()):
		if other_index == own_index:
			continue
		var other: Dictionary = chunks[other_index]
		var occluder = other.get("occluder")
		if occluder == null:
			continue
		if not (occluder is AABB):
			continue
		var box: AABB = occluder
		if box.size.y < 6.0 or box.size.x < 2.0 or box.size.z < 2.0:
			continue
		# Shrink a little so edge touches do not count as full occlusion.
		var shrunk := AABB(box.position + Vector3(0.8, 0.0, 0.8), Vector3(max(box.size.x - 1.6, 0.5), box.size.y, max(box.size.z - 1.6, 0.5)))
		if _segment_intersects_aabb(from, to, shrunk):
			return true
	return false


func _segment_intersects_aabb(from: Vector3, to: Vector3, box: AABB) -> bool:
	var direction: Vector3 = to - from
	var t_min := 0.0
	var t_max := 1.0
	for axis in range(3):
		var start_axis: float = from.x if axis == 0 else (from.y if axis == 1 else from.z)
		var dir_axis: float = direction.x if axis == 0 else (direction.y if axis == 1 else direction.z)
		var box_min: float = box.position.x if axis == 0 else (box.position.y if axis == 1 else box.position.z)
		var box_max: float = box_min + (box.size.x if axis == 0 else (box.size.y if axis == 1 else box.size.z))
		if abs(dir_axis) < 0.00001:
			if start_axis < box_min or start_axis > box_max:
				return false
		else:
			var inv: float = 1.0 / dir_axis
			var t1: float = (box_min - start_axis) * inv
			var t2: float = (box_max - start_axis) * inv
			if t1 > t2:
				var swap: float = t1
				t1 = t2
				t2 = swap
			t_min = max(t_min, t1)
			t_max = min(t_max, t2)
			if t_min > t_max:
				return false
	if t_min > 0.02 and t_min < 0.985:
		return true
	return false


func is_position_visible(world_position: Vector3, radius: float = 1.5, max_distance: float = -1.0) -> bool:
	if not culling_enabled or not _has_camera:
		return true
	if max_distance > 0.0 and _camera_pos.distance_to(world_position) - radius > max_distance:
		return false
	for plane in _frustum:
		if not (plane is Plane):
			continue
		if plane.distance_to(world_position) - radius > 0.0:
			return false
	return true


func get_stats() -> Dictionary:
	return _stats.duplicate()
