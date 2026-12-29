extends Node

signal npc_spawned(npc_id)
signal npc_despawned(npc_id)
signal npc_state_changed(npc_id, state)

export var spawn_radius: float = GameConstants.NPC_SPAWN_RADIUS
export var despawn_distance: float = GameConstants.NPC_DESPAWN_DISTANCE
export var max_npcs: int = GameConstants.NPC_MAX_ACTIVE
export var initial_pool_size: int = GameConstants.NPC_INITIAL_POOL_SIZE
export var update_interval: float = GameConstants.NPC_UPDATE_INTERVAL

var _player: Spatial = null
var _active_npcs: Dictionary = {}
var _pool: ObjectPool
var _model_paths: Array = []
var _next_npc_id: int = 1
var _update_timer: Timer
var _road_coordinates: Array = []
var _cull_timer: float = 0.0
var _rng: RandomNumberGenerator


func _ready() -> void:
	_rng = WorldSeedUtil.rng("npc_spawn")
	max_npcs = int(clamp(max_npcs, 1, GameConstants.NPC_POOL_MAX))
	initial_pool_size = int(clamp(initial_pool_size, max_npcs, GameConstants.NPC_POOL_MAX))
	for coordinate in GameConstants.ROAD_COORDS:
		_road_coordinates.append(float(coordinate))
	_collect_model_paths()
	_create_pool(initial_pool_size)

	_update_timer = Timer.new()
	_update_timer.wait_time = update_interval
	_update_timer.one_shot = false
	_update_timer.autostart = true
	add_child(_update_timer)
	_update_timer.connect("timeout", self, "_update_population")


func _get_first_in_group(group_name: String) -> Node:
	var nodes := get_tree().get_nodes_in_group(group_name)
	if nodes.empty():
		return null
	return nodes[0]


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = _get_first_in_group("player") as Spatial
	if not is_instance_valid(_player):
		return

	var player_velocity := Vector3.ZERO
	if _player is KinematicBody:
		player_velocity = (_player as KinematicBody).velocity
	var moving_fast := player_velocity.length() > 9.0
	var carrying_cargo := false
	if "carried_body" in _player:
		carrying_cargo = (_player.carried_body is RigidBody)
	if moving_fast:
		for npc in _active_npcs.values():
			var npc_controller := npc as NPCController
			if is_instance_valid(npc_controller) and npc_controller.visible:
				var distance := npc_controller.global_position.distance_to(_player.global_position)
				if distance < 10.0:
					npc_controller.react_to_danger(_player.global_position, 1.2)
				if distance < 2.2:
					npc_controller.react_to_player("bump", _player.global_position)
				elif distance < 7.0:
					npc_controller.react_to_player("sprint", _player.global_position)

	if carrying_cargo:
		for npc in _active_npcs.values():
			var npc_controller := npc as NPCController
			if is_instance_valid(npc_controller) and npc_controller.visible:
				var distance := npc_controller.global_position.distance_to(_player.global_position)
				if distance < 5.0:
					npc_controller.react_to_player("cargo", _player.global_position)

	for vehicle in get_tree().get_nodes_in_group("traffic_vehicle"):
		var vehicle_node := vehicle as Spatial
		if not is_instance_valid(vehicle_node):
			continue
		var vehicle_position: Vector3 = vehicle_node.global_position
		var vehicle_speed := float(vehicle_node.get_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0))
		if vehicle_position.distance_to(_player.global_position) < 18.0 and vehicle_speed >= 6.0:
			for npc in _active_npcs.values():
				var npc_controller := npc as NPCController
				if is_instance_valid(npc_controller) and npc_controller.visible:
					if npc_controller.global_position.distance_to(vehicle_position) < 8.0:
						npc_controller.react_to_player("reckless_vehicle", vehicle_position)

	# Hide and pause NPCs outside the camera frustum or view distance.
	_cull_timer -= delta
	if _cull_timer <= 0.0:
		_cull_timer = 0.2
		_update_visibility()


func _update_visibility() -> void:
	var performance := get_node_or_null("/root/PerformanceManager")
	if not is_instance_valid(performance) or not performance.culling_enabled:
		for npc in _active_npcs.values():
			var npc_controller := npc as NPCController
			if is_instance_valid(npc_controller):
				npc_controller.set_view_culled(false)
		return
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if is_instance_valid(npc_controller):
			var visible_now: bool = performance.is_position_visible(npc_controller.global_position, 1.6, 120.0)
			npc_controller.set_view_culled(not visible_now)


func get_player_position() -> Vector3:
	if is_instance_valid(_player):
		return _player.global_position
	return Vector3.ZERO


func report_danger(source_position: Vector3, intensity: float = 1.0) -> void:
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if is_instance_valid(npc_controller) and npc_controller.current_state != NPCController.State.RAGDOLL_RECOVERING:
			if npc_controller.global_position.distance_to(source_position) <= spawn_radius:
				npc_controller.react_to_danger(source_position, intensity)


func report_impulse(source_position: Vector3, impulse_strength: float = 7.0) -> void:
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if is_instance_valid(npc_controller):
			if npc_controller.global_position.distance_to(source_position) <= 18.0:
				npc_controller.trigger_ragdoll(source_position, impulse_strength)


func get_new_waypoint(origin: Vector3) -> Vector3:
	for _attempt in range(8):
		var candidate := _random_sidewalk_position(origin, 18.0)
		if candidate.distance_squared_to(origin) > 9.0:
			return candidate
	return origin


func get_nearest_interaction(origin: Vector3) -> String:
	var nearest_distance := GameConstants.NPC_INTERACTION_RANGE
	var prompt := ""
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if not is_instance_valid(npc_controller) or npc_controller.offered_job_name().empty():
			continue
		var distance := npc_controller.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest_distance = distance
			prompt = "JOB / TURN IN"
	return prompt


func interact_nearest(origin: Vector3) -> void:
	var nearest: NPCController = null
	var nearest_distance := GameConstants.NPC_INTERACTION_RANGE
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if not is_instance_valid(npc_controller) or npc_controller.offered_job_name().empty():
			continue
		var distance := npc_controller.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest = npc_controller
			nearest_distance = distance
	if is_instance_valid(nearest):
		nearest.interact_with_job_giver()


func _collect_model_paths() -> void:
	_model_paths.clear()
	var directory := Directory.new()
	if directory.open("res://assets/glb") != OK:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while not file_name.empty():
		if not directory.current_is_dir() and file_name.ends_with(".glb") and file_name.begins_with("q-"):
			var model_path := "res://assets/glb/" + file_name
			if ResourceLoader.exists(model_path) or File.new().file_exists(ProjectSettings.globalize_path(model_path + ".import")):
				_model_paths.append(model_path)
		file_name = directory.get_next()
	directory.list_dir_end()
	_model_paths.sort()


func _create_pool(pool_size: int) -> void:
	var bounded_size: int = int(clamp(pool_size, 1, GameConstants.NPC_POOL_MAX))
	_pool = ObjectPool.new(self, "_create_pooled_npc", self, GameConstants.NPC_POOL_MAX)
	_pool.warm(bounded_size)


func _create_pooled_npc() -> NPCController:
	var npc := NPCController.new()
	npc.name = "NPC_Pooled"
	npc.connect("npc_state_changed", self, "_on_npc_state_changed")
	return npc


func _update_population() -> void:
	if not is_instance_valid(_player):
		_player = _get_first_in_group("player") as Spatial
	if not is_instance_valid(_player):
		return

	for npc_id in _active_npcs.keys().duplicate():
		var npc := _active_npcs[npc_id] as NPCController
		if not is_instance_valid(npc):
			_active_npcs.erase(npc_id)
			continue
		if npc.global_position.distance_to(_player.global_position) > despawn_distance:
			_despawn_npc(npc_id)

	if _active_npcs.size() >= max_npcs:
		return

	var spawn_count: int = min(max_npcs - _active_npcs.size(), 4)
	for _attempt in range(spawn_count):
		_spawn_npc()


func _spawn_npc() -> void:
	var npc := _pool.acquire() as NPCController
	if not is_instance_valid(npc):
		return

	var position: Vector3 = _random_sidewalk_position(_player.global_position, spawn_radius)
	var personality_values: Array = NPCController.Personality.values()
	var personality: int = int(personality_values[_rng.randi() % personality_values.size()])
	var model_path := ""
	if not _model_paths.empty():
		model_path = _model_paths[_rng.randi() % _model_paths.size()]
	var model_scale: float = 0.88 + _rng.randf() * 0.20
	var walk_speed: float = 1.15 + _rng.randf() * 1.10
	var job_name := ""
	var job_giver_roll: int = _rng.randi() % 12
	if job_giver_roll == 0:
		job_name = "Heavy Cargo Delivery"
	elif job_giver_roll == 1:
		job_name = "High-Risk Construction"
	elif job_giver_roll == 2:
		job_name = "Timed Getaway"

	npc.global_position = position + Vector3.UP * 0.05
	npc.reset_state()
	npc.configure({
		"npc_id": _next_npc_id,
		"personality": personality,
		"walk_speed": walk_speed,
		"model_path": model_path,
		"scale": model_scale,
		"waypoint": get_new_waypoint(position),
		"work_point": _random_sidewalk_position(position, 12.0),
		"job_name": job_name,
	})
	npc.activate()

	var npc_id := _next_npc_id
	_next_npc_id += 1
	_active_npcs[npc_id] = npc
	emit_signal("npc_spawned", npc_id)


func _despawn_npc(npc_id: int) -> void:
	if not _active_npcs.has(npc_id):
		return
	var npc := _active_npcs[npc_id] as NPCController
	if is_instance_valid(npc):
		npc.deactivate()
		npc.reset_state()
		_pool.release(npc)
	_active_npcs.erase(npc_id)
	emit_signal("npc_despawned", npc_id)


func _on_npc_state_changed(npc: NPCController, state: int) -> void:
	emit_signal("npc_state_changed", npc.npc_id, int(state))


func _random_sidewalk_position(origin: Vector3, radius: float) -> Vector3:
	return RoadGraph.random_sidewalk_position(origin, radius, _rng)


func _nearest_road_coordinate(value: float) -> float:
	if _road_coordinates.empty():
		return 0.0
	var nearest: float = _road_coordinates[0]
	for coordinate in _road_coordinates:
		if abs(coordinate - value) < abs(nearest - value):
			nearest = coordinate
	return nearest


func get_pool_stats() -> Dictionary:
	return {
		"created": _pool.get_created_count() if _pool != null else 0,
		"available": _pool.get_available_count() if _pool != null else 0,
		"in_use": _pool.get_in_use_count() if _pool != null else 0,
		"max_size": GameConstants.NPC_POOL_MAX,
		"active": _active_npcs.size(),
		"initial_pool_size": initial_pool_size,
		"max_active": max_npcs,
		"model_count": _model_paths.size(),
		"model_paths": _model_paths.duplicate(),
	}
