extends Spatial

var bootstrap: CityBootstrap
var environment_manager: EnvironmentManager
var chunk_manager: ChunkManager
var rural_world_manager: RuralWorldManager
var island_terrain: IslandTerrain
var vehicle_manager: VehicleManager
var player: KinematicBody
var input_router: InputRouter
var _near_vehicle: Spatial
var _context_prompt: String = ""
var _near_vehicle_check_timer: float = 0.0
var _near_vehicle_cache: Spatial


func _ready() -> void:
	bootstrap = CityBootstrap.new(self)
	environment_manager = EnvironmentManager.new(self)
	chunk_manager = ChunkManager.new(self)
	rural_world_manager = RuralWorldManager.new(self)
	island_terrain = IslandTerrain.new()
	island_terrain.name = "IslandTerrain"
	vehicle_manager = VehicleManager.new(self)

	environment_manager.build()
	chunk_manager.build()
	rural_world_manager.build()
	add_child(island_terrain)
	vehicle_manager.build()
	player = bootstrap.create_player()

	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.register_player(player)
		input_router.connect("interact", self, "_on_interact")
		input_router.connect("exit_vehicle", self, "_on_exit_vehicle")
		input_router.connect("accelerate", self, "_on_accelerate")
		input_router.connect("brake", self, "_on_brake")
		input_router.connect("steer", self, "_on_steer")
		input_router.connect("handbrake", self, "_on_handbrake")
		input_router.connect("boost", self, "_on_boost")


func _process(delta: float) -> void:
	if delta < GameConstants.PHYSICS_MIN_DELTA:
		return
	_update_traffic(delta)
	_near_vehicle_check_timer -= delta
	if _near_vehicle_check_timer <= 0.0:
		_near_vehicle_check_timer = 0.15
		_update_context()


func _update_traffic(delta: float) -> void:
	var performance := get_node_or_null("/root/PerformanceManager")
	for vehicle in vehicle_manager.vehicles:
		if not is_instance_valid(vehicle):
			continue
		var driving: bool = ("is_driving" in vehicle) and bool(vehicle.is_driving)
		if not driving and is_instance_valid(performance) and performance.culling_enabled:
			# Traffic cars outside the camera frustum pause and stop drawing.
			var visible_now: bool = performance.is_position_visible(vehicle.global_position, 3.0, 145.0)
			vehicle.visible = visible_now
			if not visible_now:
				continue
		elif not driving:
			vehicle.visible = true
		if "is_driving" in vehicle and vehicle.is_driving:
			continue

		var axis := str(vehicle.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "x"))
		var direction := clamp(float(vehicle.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0)), -1.0, 1.0)
		if abs(direction) < 0.01:
			direction = 1.0
		var base_speed := clamp(
			float(vehicle.get_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0)),
			0.0,
			GameConstants.VEHICLE_TRAFFIC_SPEED_MAX
		)
		var following_gap := _get_traffic_following_gap(vehicle, axis, direction)
		var speed_factor := 1.0
		if following_gap < 7.5:
			speed_factor = 0.0
		elif following_gap < 17.0:
			speed_factor = inverse_lerp(7.5, 17.0, following_gap)
		var speed := base_speed * speed_factor

		if axis == "x":
			vehicle.position.x += speed * direction * delta
			if abs(vehicle.position.x) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.x = -sign(vehicle.position.x) * GameConstants.ROAD_BOUNDARY
		else:
			vehicle.position.z += speed * direction * delta
			if abs(vehicle.position.z) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.z = -sign(vehicle.position.z) * GameConstants.ROAD_BOUNDARY
		vehicle.rotation.y = (-PI * 0.5 if direction > 0.0 else PI * 0.5) if axis == "x" else (PI if direction > 0.0 else 0.0)


func _get_traffic_following_gap(vehicle: Spatial, axis: String, direction: float) -> float:
	var nearest_gap := INF
	var vehicle_position: Vector3 = vehicle.global_position
	for other in vehicle_manager.vehicles:
		if other == vehicle or not is_instance_valid(other):
			continue
		if "is_driving" in other and other.is_driving:
			continue
		if str(other.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "")) != axis:
			continue
		var other_direction := float(other.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0))
		if sign(other_direction) != sign(direction):
			continue
		var other_position: Vector3 = other.global_position
		var lane_distance := abs(
			other_position.z - vehicle_position.z
			if axis == "x"
			else other_position.x - vehicle_position.x
		)
		if lane_distance > 2.0:
			continue
		var forward_gap := (
			(other_position.x - vehicle_position.x) * direction
			if axis == "x"
			else (other_position.z - vehicle_position.z) * direction
		)
		if forward_gap <= 0.0:
			continue
		nearest_gap = min(nearest_gap, forward_gap)
	return nearest_gap


func _on_interact() -> void:
	if is_instance_valid(_near_vehicle):
		if _near_vehicle.has_method("enter") and is_instance_valid(player):
			if _near_vehicle.call("enter", player):
				input_router.register_vehicle(_near_vehicle)
				input_router.set_mode("driving")
		return
	var npc_manager := get_node_or_null("/root/NPCManager")
	if is_instance_valid(npc_manager) and npc_manager.has_method("interact_nearest"):
		npc_manager.call("interact_nearest", player.global_position)


func _on_exit_vehicle() -> void:
	var active_vehicle: Spatial = null
	if is_instance_valid(input_router):
		active_vehicle = input_router.vehicle as Spatial
	if is_instance_valid(active_vehicle) and active_vehicle.has_method("exit"):
		active_vehicle.call("exit")
	_near_vehicle = null
	_near_vehicle_cache = null
	if is_instance_valid(input_router):
		input_router.register_vehicle(null)
		input_router.set_mode("on_foot")


func _on_accelerate(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_accelerator"):
		input_router.vehicle.call("set_accelerator", amount)


func _on_brake(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_brake"):
		input_router.vehicle.call("set_brake", amount)


func _on_steer(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_steering"):
		input_router.vehicle.call("set_steering", amount)


func _on_handbrake(active: bool) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_handbrake"):
		input_router.vehicle.call("set_handbrake", active)


func _on_boost(active: bool) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_boost"):
		input_router.vehicle.call("set_boost", active)


func _update_context() -> void:
	_context_prompt = ""
	_near_vehicle = null
	_near_vehicle_cache = null
	if is_instance_valid(input_router) and input_router.mode == "driving":
		return
	if not is_instance_valid(player):
		return
	var nearest_vehicle_distance := 4.0
	var player_position: Vector3 = player.global_position
	for vehicle in vehicle_manager.vehicles:
		if not is_instance_valid(vehicle):
			continue
		var distance: float = vehicle.global_position.distance_to(player_position)
		if distance <= nearest_vehicle_distance:
			nearest_vehicle_distance = distance
			_near_vehicle = vehicle
	if is_instance_valid(_near_vehicle):
		_context_prompt = "ENTER VEHICLE"
		return
	var npc_manager := get_node_or_null("/root/NPCManager")
	if is_instance_valid(npc_manager) and npc_manager.has_method("get_nearest_interaction"):
		_context_prompt = str(npc_manager.call("get_nearest_interaction", player_position))


func get_active_player() -> KinematicBody:
	return player


func get_near_vehicle() -> Spatial:
	return _near_vehicle


func get_context_prompt() -> String:
	return _context_prompt
