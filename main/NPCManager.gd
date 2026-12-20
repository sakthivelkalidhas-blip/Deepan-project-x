extends Node

signal npc_spawned(npc_id: int)
signal npc_despawned(npc_id: int)
signal npc_state_changed(npc_id: int, state: int)

@export var spawn_radius: float = GameConstants.NPC_SPAWN_RADIUS
@export var despawn_distance: float = GameConstants.NPC_DESPAWN_DISTANCE
@export var max_npcs: int = GameConstants.NPC_MAX_ACTIVE
@export var initial_pool_size: int = clampi(GameConstants.NPC_INITIAL_POOL_SIZE, 1, GameConstants.NPC_POOL_MAX)
@export var update_interval: float = GameConstants.NPC_UPDATE_INTERVAL

var _player: Node3D
var _active_npcs: Dictionary = {}
var _pool: Array[NPCController] = []
var _model_paths: Array[String] = []
var _next_npc_id: int = 1
var _update_timer: Timer
var _road_coordinates: Array[float] = []


func _ready() -> void:
	randomize()
	max_npcs = clampi(max_npcs, 1, GameConstants.NPC_POOL_MAX)
	initial_pool_size = clampi(initial_pool_size, max_npcs, GameConstants.NPC_POOL_MAX)
	for coordinate in range(-140, 141, 48):
		_road_coordinates.append(float(coordinate))
	_collect_model_paths()
	_create_pool(initial_pool_size)

	_update_timer = Timer.new()
	_update_timer.wait_time = update_interval
	_update_timer.one_shot = false
	_update_timer.autostart = true
	add_child(_update_timer)
	_update_timer.timeout.connect(_update_population)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D

	if not is_instance_valid(_player):
		return

	var player_velocity := Vector3.ZERO
	if _player is CharacterBody3D:
		player_velocity = (_player as CharacterBody3D).velocity
	var moving_fast := player_velocity.length() > 9.0
	var carrying_cargo := false
	if "carried_body" in _player:
		carrying_cargo = (_player.carried_body is RigidBody3D)
	if moving_fast:
		for npc in _active_npcs.values():
			var npc_controller := npc as NPCController
			if is_instance_valid(npc_controller):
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
			if is_instance_valid(npc_controller):
				var distance := npc_controller.global_position.distance_to(_player.global_position)
				if distance < 5.0:
					npc_controller.react_to_player("cargo", _player.global_position)

	for vehicle in get_tree().get_nodes_in_group("traffic_vehicle"):
		var vehicle_node := vehicle as Node3D
		if not is_instance_valid(vehicle_node):
			continue
		var vehicle_position: Vector3 = vehicle_node.global_position
		var vehicle_speed := float(vehicle_node.get_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0))
		if vehicle_position.distance_to(_player.global_position) < 18.0 and vehicle_speed >= 6.0:
			for npc in _active_npcs.values():
				var npc_controller := npc as NPCController
				if is_instance_valid(npc_controller):
					if npc_controller.global_position.distance_to(vehicle_position) < 8.0:
						npc_controller.react_to_player("reckless_vehicle", vehicle_position)


func get_player_position() -> Vector3:
	if is_instance_valid(_player):
		return _player.global_position
	return Vector3.ZERO


func report_danger(source_position: Vector3, intensity: float = 1.0) -> void:
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if is_instance_valid(npc_controller):
			if npc_controller.global_position.distance_to(source_position) <= spawn_radius:
				npc_controller.react_to_danger(source_position, intensity)


func report_impulse(source_position: Vector3, impulse_strength: float = 7.0) -> void:
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if is_instance_valid(npc_controller):
			if npc_controller.global_position.distance_to(source_position) <= 18.0:
				npc_controller.trigger_ragdoll(source_position, impulse_strength)


func get_new_waypoint(origin: Vector3) -> Vector3:
	for attempt in range(8):
		var candidate := _random_sidewalk_position(origin, 18.0)
		if candidate.distance_squared_to(origin) > 9.0:
			return candidate
	return origin


func get_nearest_interaction(origin: Vector3) -> String:
	var nearest_distance := 3.2
	var prompt := ""
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if not is_instance_valid(npc_controller) or npc_controller.offered_job_name().is_empty():
			continue
		var distance := npc_controller.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest_distance = distance
			prompt = "JOB / TURN IN"
	return prompt


func interact_nearest(origin: Vector3) -> void:
	var nearest: NPCController = null
	var nearest_distance := 3.2
	for npc in _active_npcs.values():
		var npc_controller := npc as NPCController
		if not is_instance_valid(npc_controller) or npc_controller.offered_job_name().is_empty():
			continue
		var distance := npc_controller.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest = npc_controller
			nearest_distance = distance
	if is_instance_valid(nearest):
		nearest.interact_with_job_giver()


func _collect_model_paths() -> void:
	var directory := DirAccess.open("res://assets/glb")
	if not directory:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not directory.current_is_dir() and file_name.ends_with(".glb") and file_name.begins_with("q-"):
			var model_path := "res://assets/glb/" + file_name
			if _model_import_is_valid(model_path):
				_model_paths.append(model_path)
		file_name = directory.get_next()
	directory.list_dir_end()
	_model_paths.sort()


func _model_import_is_valid(model_path: String) -> bool:
	var import_file := ConfigFile.new()
	if import_file.load(model_path + ".import") != OK:
		return false
	return bool(import_file.get_value("remap", "valid", true))


func _create_pool(pool_size: int) -> void:
	var bounded_size := clampi(pool_size, 1, GameConstants.NPC_POOL_MAX)
	for _index in range(bounded_size):
		var npc := NPCController.new()
		npc.name = "NPC_Pooled"
		npc.process_mode = Node.PROCESS_MODE_DISABLED
		npc.visible = false
		add_child(npc)
		npc.npc_state_changed.connect(_on_npc_state_changed)
		_pool.append(npc)


func _update_population() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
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

	var spawn_count := mini(max_npcs - _active_npcs.size(), 4)
	for _attempt in range(spawn_count):
		_spawn_npc()


func _spawn_npc() -> void:
	var npc := _take_from_pool()
	if not is_instance_valid(npc):
		return

	var position: Vector3 = _random_sidewalk_position(_player.global_position, spawn_radius)
	var personality_values := NPCController.Personality.values()
	var personality := personality_values[randi() % personality_values.size()] as NPCController.Personality
	var model_path := ""
	if not _model_paths.is_empty():
		model_path = _model_paths[randi() % _model_paths.size()]
	var scale := randf_range(0.88, 1.08)
	var walk_speed := randf_range(1.15, 2.25)
	var job_name := ""
	var job_giver_roll := randi() % 12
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
		"scale": scale,
		"waypoint": get_new_waypoint(position),
		"work_point": _random_sidewalk_position(position, 12.0),
		"job_name": job_name,
	})
	npc.activate()

	var npc_id := _next_npc_id
	_next_npc_id += 1
	_active_npcs[npc_id] = npc
	npc_spawned.emit(npc_id)


func _take_from_pool() -> NPCController:
	for npc in _pool:
		if not _active_npcs.values().has(npc):
			return npc
	return null


func _despawn_npc(npc_id: int) -> void:
	if not _active_npcs.has(npc_id):
		return
	var npc := _active_npcs[npc_id] as NPCController
	if is_instance_valid(npc):
		npc.deactivate()
		npc.reset_state()
	_active_npcs.erase(npc_id)
	npc_despawned.emit(npc_id)


func _on_npc_state_changed(npc: NPCController, state: NPCController.State) -> void:
	npc_state_changed.emit(npc.npc_id, int(state))


func _random_sidewalk_position(origin: Vector3, radius: float) -> Vector3:
	var candidate := Vector3.ZERO
	for _attempt in range(12):
		var angle := randf() * TAU
		var distance := randf_range(maxf(radius * 0.28, 12.0), radius)
		candidate = origin + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		candidate.x = clampf(candidate.x, -160.0, 160.0)
		candidate.z = clampf(candidate.z, -160.0, 160.0)

		var use_vertical_road := randf() > 0.5
		if use_vertical_road:
			var road_x := _nearest_road_coordinate(candidate.x)
			candidate.x = road_x + (10.0 if randf() > 0.5 else -10.0)
		else:
			var road_z := _nearest_road_coordinate(candidate.z)
			candidate.z = road_z + (10.0 if randf() > 0.5 else -10.0)

		if candidate.distance_to(origin) >= 8.0:
			return candidate
	return origin


func _nearest_road_coordinate(value: float) -> float:
	if _road_coordinates.is_empty():
		return 0.0
	var nearest := _road_coordinates[0]
	for coordinate in _road_coordinates:
		if absf(coordinate - value) < absf(nearest - value):
			nearest = coordinate
	return nearest