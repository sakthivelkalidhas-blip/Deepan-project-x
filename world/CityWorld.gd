extends Node3D

var bootstrap: CityBootstrap
var environment_manager: EnvironmentManager
var chunk_manager: ChunkManager
var rural_world_manager: RuralWorldManager
var vehicle_manager: VehicleManager
var player: CharacterBody3D
var input_router: InputRouter
var _near_vehicle: Node3D
var _context_prompt: String = ""


func _ready() -> void:
	bootstrap = CityBootstrap.new(self)
	environment_manager = EnvironmentManager.new(self)
	chunk_manager = ChunkManager.new(self)
	rural_world_manager = RuralWorldManager.new(self)
	vehicle_manager = VehicleManager.new(self)

	environment_manager.build()
	chunk_manager.build()
	rural_world_manager.build()
	vehicle_manager.build()
	player = bootstrap.create_player()

	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.register_player(player)
		input_router.interact.connect(_on_interact)
		input_router.exit_vehicle.connect(_on_exit_vehicle)
		input_router.accelerate.connect(_on_accelerate)
		input_router.brake.connect(_on_brake)
		input_router.steer.connect(_on_steer)
		input_router.handbrake.connect(_on_handbrake)
		input_router.boost.connect(_on_boost)


func _process(delta: float) -> void:
	if delta < GameConstants.PHYSICS_MIN_DELTA:
		return
	_update_traffic(delta)
	_update_context()


func _update_traffic(delta: float) -> void:
	for vehicle in vehicle_manager.vehicles:
		if not is_instance_valid(vehicle):
			continue
		if "is_driving" in vehicle and vehicle.is_driving:
			continue

		var axis := str(vehicle.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "x"))
		var direction := clampf(float(vehicle.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0)), -1.0, 1.0)
		if absf(direction) < 0.01:
			direction = 1.0
		var base_speed := clampf(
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
			if absf(vehicle.position.x) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.x = -signf(vehicle.position.x) * GameConstants.ROAD_BOUNDARY
		else:
			vehicle.position.z += speed * direction * delta
			if absf(vehicle.position.z) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.z = -signf(vehicle.position.z) * GameConstants.ROAD_BOUNDARY
		vehicle.rotation.y = (-PI * 0.5 if direction > 0.0 else PI * 0.5) if axis == "x" else (PI if direction > 0.0 else 0.0)


func _get_traffic_following_gap(vehicle: Node3D, axis: String, direction: float) -> float:
	var nearest_gap := INF
	for other in vehicle_manager.vehicles:
		if other == vehicle or not is_instance_valid(other):
			continue
		if "is_driving" in other and other.is_driving:
			continue
		if str(other.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "")) != axis:
			continue
		var other_direction := float(other.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0))
		if signf(other_direction) != signf(direction):
			continue
		var lane_distance := absf(
			other.global_position.z - vehicle.global_position.z
			if axis == "x"
			else other.global_position.x - vehicle.global_position.x
		)
		if lane_distance > 2.0:
			continue
		var forward_gap := (
			(other.global_position.x - vehicle.global_position.x) * direction
			if axis == "x"
			else (other.global_position.z - vehicle.global_position.z) * direction
		)
		if forward_gap <= 0.0:
			continue
		nearest_gap = minf(nearest_gap, forward_gap)
	return nearest_gap


func _on_interact() -> void:
	if is_instance_valid(_near_vehicle):
		if _near_vehicle.has_method("enter") and is_instance_valid(player):
			if _near_vehicle.enter(player):
				input_router.register_vehicle(_near_vehicle)
				input_router.set_mode("driving")
		return
	var npc_manager := get_node_or_null("/root/NPCManager")
	if is_instance_valid(npc_manager) and npc_manager.has_method("interact_nearest"):
		npc_manager.interact_nearest(player.global_position)


func _on_exit_vehicle() -> void:
	var active_vehicle: Node3D = null
	if is_instance_valid(input_router):
		active_vehicle = input_router.vehicle as Node3D
	if is_instance_valid(active_vehicle) and active_vehicle.has_method("exit"):
		active_vehicle.exit()
	_near_vehicle = null
	if is_instance_valid(input_router):
		input_router.register_vehicle(null)
		input_router.set_mode("on_foot")


func _on_accelerate(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_accelerator"):
		input_router.vehicle.set_accelerator(amount)


func _on_brake(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_brake"):
		input_router.vehicle.set_brake(amount)


func _on_steer(amount: float) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_steering"):
		input_router.vehicle.set_steering(amount)


func _on_handbrake(active: bool) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_handbrake"):
		input_router.vehicle.set_handbrake(active)


func _on_boost(active: bool) -> void:
	if is_instance_valid(input_router) and is_instance_valid(input_router.vehicle) and input_router.vehicle.has_method("set_boost"):
		input_router.vehicle.set_boost(active)


func _update_context() -> void:
	_context_prompt = ""
	_near_vehicle = null
	if is_instance_valid(input_router) and input_router.mode == "driving":
		return
	if not is_instance_valid(player):
		return
	for vehicle in get_tree().get_nodes_in_group("traffic_vehicle"):
		if is_instance_valid(vehicle) and vehicle.global_position.distance_to(player.global_position) <= 4.0:
			_near_vehicle = vehicle
			_context_prompt = "ENTER VEHICLE"
			return
	var npc_manager := get_node_or_null("/root/NPCManager")
	if is_instance_valid(npc_manager) and npc_manager.has_method("get_nearest_interaction"):
		_context_prompt = str(npc_manager.get_nearest_interaction(player.global_position))


func get_active_player() -> CharacterBody3D:
	return player


func get_near_vehicle() -> Node3D:
	return _near_vehicle


func get_context_prompt() -> String:
	return _context_prompt
