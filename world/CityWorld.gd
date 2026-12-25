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
	# Lightweight lane-aware traffic: vehicles follow one another and slow down
	# before reaching a car in the same lane instead of passing through it.
	for vehicle in vehicle_manager.vehicles:
		if not is_instance_valid(vehicle):
			continue
		if "is_driving" in vehicle and vehicle.is_driving:
			continue

		var axis := str(vehicle.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "x"))
		var speed := clampf(
			float(vehicle.get_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0)),
			0.0,
			GameConstants.VEHICLE_TRAFFIC_SPEED_MAX
		)
		var direction := clampf(
			float(vehicle.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0)),
			-1.0,
			1.0
		)
		if absf(direction) < 0.01:
			direction = 1.0

		var lane_coordinate := vehicle.position.z if axis == "x" else vehicle.position.x
		var desired_speed := GameConstants.VEHICLE_TRAFFIC_SPEED_MAX
		for other in vehicle_manager.vehicles:
			if other == vehicle or not is_instance_valid(other):
				continue
			if str(other.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "x")) != axis:
				continue
			var other_direction := float(other.get_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0))
			if signf(other_direction) != signf(direction):
				continue
			var other_lane := other.position.z if axis == "x" else other.position.x
			if absf(other_lane - lane_coordinate) > 3.0:
				continue

			var gap := (
				other.position.x - vehicle.position.x
				if axis == "x"
				else other.position.z - vehicle.position.z
			) * direction
			if gap > 0.0 and gap < 18.0:
				desired_speed = minf(desired_speed, maxf(0.0, (gap - 8.0) * 0.75))

		# Accelerate and brake smoothly to avoid abrupt traffic speed changes.
		var acceleration := 3.5 if desired_speed > speed else 7.0
		speed = move_toward(speed, desired_speed, acceleration * delta)
		if axis == "x":
			vehicle.position.x += speed * direction * delta
			if absf(vehicle.position.x) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.x = clampf(vehicle.position.x, -GameConstants.ROAD_BOUNDARY, GameConstants.ROAD_BOUNDARY)
				direction = -direction
		else:
			vehicle.position.z += speed * direction * delta
			if absf(vehicle.position.z) > GameConstants.ROAD_BOUNDARY:
				vehicle.position.z = clampf(vehicle.position.z, -GameConstants.ROAD_BOUNDARY, GameConstants.ROAD_BOUNDARY)
				direction = -direction

		vehicle.set_meta(GameConstants.TRAFFIC_SPEED_KEY, speed)
		vehicle.set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, direction)
		vehicle.rotation.y = (-PI * 0.5 if direction > 0.0 else PI * 0.5) if axis == "x" else (PI if direction > 0.0 else 0.0)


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
