extends Node3D

const ROAD_WIDTH := 14.0
const BLOCK_SIZE := 34.0
const CITY_EXTENT := 170.0

var district_label: Label3D

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var camera_yaw := 0.0
var camera_pitch := -20.0
var traffic_vehicles: Array[Dictionary] = []
var mobile_move: Vector2 = Vector2.ZERO
var mobile_look_delta: Vector2 = Vector2.ZERO
var mobile_sprinting: bool = false
var mobile_camera_distance: float = 8.5
var mobile_controls: MobileControlsManager
var input_router: InputRouter
var _context_prompt: String = ""


func _ready() -> void:
	_create_environment()
	_create_ground()
	_create_roads()
	_create_buildings()
	_create_districts()
	_create_waterfront()
	_create_park()
	_create_transit()
	_create_street_life()
	_create_player()
	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	_connect_input_router()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _create_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.34, 0.68, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.72, 0.82, 1.0)
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.58, 0.74, 0.84)
	environment.fog_density = 0.0018
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -38.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)


func _create_ground() -> void:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := WorldBoundaryShape3D.new()
	collision.shape = shape
	ground.add_child(collision)
	add_child(ground)

	var mesh_instance := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(CITY_EXTENT * 2.0, CITY_EXTENT * 2.0)
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.32, 0.20)
	mesh_instance.material_override = material
	add_child(mesh_instance)


func _create_roads() -> void:
	for coordinate in range(-140, 141, 48):
		_add_box(Vector3(coordinate, 0.012, 0.0), Vector3(ROAD_WIDTH, 0.02, CITY_EXTENT * 2.0),
			Color(0.12, 0.13, 0.15))
		_add_box(Vector3(0.0, 0.014, coordinate), Vector3(CITY_EXTENT * 2.0, 0.02, ROAD_WIDTH),
			Color(0.12, 0.13, 0.15))
		_add_box(Vector3(coordinate - 8.2, 0.018, 0.0), Vector3(2.2, 0.025, CITY_EXTENT * 2.0),
			Color(0.48, 0.49, 0.46))
		_add_box(Vector3(coordinate + 8.2, 0.018, 0.0), Vector3(2.2, 0.025, CITY_EXTENT * 2.0),
			Color(0.48, 0.49, 0.46))
		_add_box(Vector3(0.0, 0.018, coordinate - 8.2), Vector3(CITY_EXTENT * 2.0, 0.025, 2.2),
			Color(0.48, 0.49, 0.46))
		_add_box(Vector3(0.0, 0.018, coordinate + 8.2), Vector3(CITY_EXTENT * 2.0, 0.025, 2.2),
			Color(0.48, 0.49, 0.46))
		_create_lane_markers(coordinate, true)
		_create_lane_markers(coordinate, false)


func _create_lane_markers(coordinate: float, vertical: bool) -> void:
	for position in range(-168, 169, 12):
		if vertical:
			_add_box(Vector3(coordinate, 0.025, position), Vector3(0.10, 0.018, 5.0),
				Color(0.88, 0.78, 0.30))
		else:
			_add_box(Vector3(position, 0.025, coordinate), Vector3(5.0, 0.018, 0.10),
				Color(0.88, 0.78, 0.30))


func _create_buildings() -> void:
	var building_paths := [
		"res://Building_Small_1.plain.glb",
		"res://Building_Medium_2_001.plain.glb",
		"res://Building_Large_2.plain.glb"
	]
	var block_centers := [-120.0, -72.0, -24.0, 24.0, 72.0, 120.0]
	var index := 0
	for x in block_centers:
		for z in block_centers:
			if absf(x) < 40.0 and absf(z) < 40.0:
				continue
			var building_path: String = building_paths[index % building_paths.size()]
			var building_resource := load(building_path)
			if building_resource is PackedScene:
				var building := (building_resource as PackedScene).instantiate()
				building.name = "Building_%d" % index
				building.position = Vector3(
					x + ((index % 3) - 1) * 7.0,
					0.0,
					z + (((index / 3) % 3) - 1) * 7.0
				)
				building.scale = Vector3(
					1.8 + float(index % 3) * 0.35,
					1.8 + float((index / 2) % 4) * 0.28,
					1.8 + float((index / 5) % 3) * 0.35
				)
				building.rotation.y = deg_to_rad(float(index % 4) * 90.0)
				add_child(building)
				var building_collision := StaticBody3D.new()
				var collision_shape := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = Vector3(16.0, 18.0, 16.0)
				collision_shape.shape = shape
				collision_shape.position = building.position + Vector3.UP * 9.0
				building_collision.add_child(collision_shape)
				add_child(building_collision)
			index += 1


func _create_districts() -> void:
	_create_district_sign("DOWNTOWN", Vector3(0.0, 0.0, 34.0), 0.0)
	_create_district_sign("OLD QUARTER", Vector3(-118.0, 0.0, -118.0), deg_to_rad(45.0))
	_create_district_sign("CREATIVE DISTRICT", Vector3(118.0, 0.0, -118.0), deg_to_rad(-45.0))
	_create_district_sign("HARBOR POINT", Vector3(118.0, 0.0, 118.0), deg_to_rad(180.0))

	# Downtown skyline: varied heights create a dense central business district.
	var tower_positions := [
		Vector3(-18.0, 0.0, -18.0),
		Vector3(18.0, 0.0, -18.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(18.0, 0.0, 18.0)
	]
	for i in range(tower_positions.size()):
		var position: Vector3 = tower_positions[i]
		var height := 38.0 + float(i) * 8.0
		_add_box(position + Vector3.UP * (height * 0.5), Vector3(18.0, height, 18.0),
			[Color(0.22, 0.30, 0.38), Color(0.42, 0.48, 0.52),
				Color(0.18, 0.26, 0.34), Color(0.36, 0.42, 0.46)][i])
		_add_window_grid(position, height)

	# A non-specific observatory tower for the skyline.
	_add_box(Vector3(44.0, 28.0, 44.0), Vector3(12.0, 56.0, 12.0),
		Color(0.54, 0.58, 0.62))
	var antenna := CylinderMesh.new()
	antenna.top_radius = 0.18
	antenna.bottom_radius = 0.18
	antenna.height = 12.0
	var antenna_instance := MeshInstance3D.new()
	antenna_instance.mesh = antenna
	antenna_instance.position = Vector3(44.0, 62.0, 44.0)
	add_child(antenna_instance)


func _create_district_sign(text: String, position: Vector3, rotation_y: float) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.font_size = 44
	sign.modulate = Color(0.96, 0.98, 1.0)
	sign.outline_size = 8
	sign.outline_modulate = Color(0.08, 0.12, 0.16)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = position + Vector3.UP * 5.0
	sign.rotation.y = rotation_y
	add_child(sign)


func _add_window_grid(position: Vector3, height: float) -> void:
	for y in range(8, int(height), 7):
		for side_x in [-9.1, 9.1]:
			_add_box(
				position + Vector3(side_x, float(y), 0.0),
				Vector3(0.12, 2.2, 14.0),
				Color(0.65, 0.82, 0.92)
			)


func _create_park() -> void:
	var park_position := Vector3(-96.0, 0.0, 96.0)
	_add_box(park_position + Vector3.UP * 0.03, Vector3(38.0, 0.08, 38.0),
		Color(0.18, 0.48, 0.23))
	_add_box(park_position + Vector3(0.0, 0.09, 0.0), Vector3(4.0, 0.10, 34.0),
		Color(0.72, 0.68, 0.56))
	_add_box(park_position + Vector3(0.0, 0.10, 0.0), Vector3(34.0, 0.10, 4.0),
		Color(0.72, 0.68, 0.56))
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var position := park_position + Vector3(cos(angle) * 14.0, 0.0, sin(angle) * 14.0)
		_add_tree(position)
	var fountain := CylinderMesh.new()
	fountain.top_radius = 4.0
	fountain.bottom_radius = 4.0
	fountain.height = 0.8
	var fountain_instance := MeshInstance3D.new()
	fountain_instance.mesh = fountain
	fountain_instance.position = park_position + Vector3.UP * 0.45
	var fountain_material := StandardMaterial3D.new()
	fountain_material.albedo_color = Color(0.36, 0.68, 0.78)
	fountain_instance.material_override = fountain_material
	add_child(fountain_instance)


func _add_tree(position: Vector3) -> void:
	_add_box(position + Vector3.UP * 2.2, Vector3(0.55, 4.4, 0.55),
		Color(0.38, 0.22, 0.12))
	var crown := SphereMesh.new()
	crown.radius = 2.0
	crown.height = 4.0
	var crown_instance := MeshInstance3D.new()
	crown_instance.mesh = crown
	crown_instance.position = position + Vector3.UP * 5.2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.38, 0.18)
	crown_instance.material_override = material
	add_child(crown_instance)


func _create_waterfront() -> void:
	_add_box(Vector3(154.0, -1.0, 0.0), Vector3(52.0, 1.8, 330.0),
		Color(0.08, 0.38, 0.58))
	_add_box(Vector3(128.0, 0.1, 0.0), Vector3(4.0, 1.0, 330.0),
		Color(0.58, 0.57, 0.51))

	for z in range(-140, 141, 40):
		_add_box(Vector3(126.0, 1.0, z), Vector3(12.0, 1.2, 8.0),
			Color(0.30, 0.31, 0.32))

	# Road bridge crossing the harbor edge.
	_add_box(Vector3(144.0, 3.0, 38.0), Vector3(72.0, 0.8, 16.0),
		Color(0.24, 0.25, 0.27))
	for x in [112.0, 176.0]:
		_add_box(Vector3(x, 5.0, 38.0), Vector3(1.0, 4.0, 18.0),
			Color(0.40, 0.41, 0.42))


func _create_transit() -> void:
	var station_position := Vector3(-24.0, 0.0, -24.0)
	_add_box(station_position + Vector3.UP * 2.0, Vector3(22.0, 4.0, 12.0),
		Color(0.22, 0.26, 0.29))
	_add_box(station_position + Vector3.UP * 4.2, Vector3(26.0, 0.8, 16.0),
		Color(0.72, 0.74, 0.72))
	var sign := Label3D.new()
	sign.text = "METRO"
	sign.font_size = 48
	sign.modulate = Color(0.94, 0.76, 0.20)
	sign.outline_size = 6
	sign.outline_modulate = Color(0.05, 0.08, 0.10)
	sign.position = station_position + Vector3.UP * 5.8
	add_child(sign)


func _create_street_life() -> void:
	for i in range(18):
		var along := -156.0 + i * 18.0
		_add_car(Vector3(along, 0.65, -140.0 + float(i % 3) * 48.0), i)


func _add_npc_box(position: Vector3, index: int) -> void:
	var npc := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	npc.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(float(index % 10) / 10.0, 0.55, 0.85)
	npc.material_override = material
	npc.position = position + Vector3.UP * 0.9
	add_child(npc)


func _add_car(position: Vector3, index: int) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "TrafficVehicle_%02d" % index
	vehicle.set_script(load("res://vehicles/CityVehicleController.gd"))
	vehicle.add_to_group("traffic_vehicle")
	vehicle.position = position
	vehicle.set_meta("traffic_speed", randf_range(5.5, 10.5))
	var axis := "x" if index % 2 == 0 else "z"
	vehicle.set_meta("traffic_axis", axis)
	vehicle.set_meta("traffic_direction", 1.0 if index % 4 < 2 else -1.0)

	var car := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(4.0, 1.3, 7.5)
	car.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = [
		Color(0.65, 0.12, 0.12),
		Color(0.10, 0.28, 0.58),
		Color(0.82, 0.82, 0.84),
		Color(0.12, 0.55, 0.28)
	][index % 4]
	car.material_override = material
	car.rotation.y = deg_to_rad(90.0 if index % 2 == 0 else 0.0)
	vehicle.add_child(car)
	add_child(vehicle)
	traffic_vehicles.append({
		"node": vehicle,
		"axis": axis,
		"speed": float(vehicle.get_meta("traffic_speed")),
	})


func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.add_to_group("player")
	player.position = Vector3(0.0, 1.0, 0.0)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	player.add_child(collision)

	var model := MeshInstance3D.new()
	model.name = "PlayerModel"
	var model_mesh := CapsuleMesh.new()
	model_mesh.radius = 0.45
	model_mesh.height = 1.8
	model.mesh = model_mesh
	var model_material := StandardMaterial3D.new()
	model_material.albedo_color = Color(0.18, 0.42, 0.78)
	model.material_override = model_material
	model.position.y = 0.9
	player.add_child(model)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, 1.7, 0.0)
	player.add_child(camera_pivot)

	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera_pivot.add_child(camera)
	camera.position = Vector3(0.0, 0.0, 8.5)
	camera.current = true
	add_child(player)


func _process(delta: float) -> void:
	if player == null:
		return

	_update_traffic(delta)
	_update_mobile_context()
	if mobile_look_delta != Vector2.ZERO:
		camera_yaw -= mobile_look_delta.x * 0.004
		camera_pitch = clampf(camera_pitch - mobile_look_delta.y * 0.003, -65.0, 20.0)
		mobile_camera_distance = clampf(
			mobile_camera_distance - mobile_look_delta.y * 0.012,
			4.5,
			14.0
		)
		mobile_look_delta = Vector2.ZERO
	camera.position.z = mobile_camera_distance

	if Input.is_action_just_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED
			if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
			else Input.MOUSE_MODE_VISIBLE
		)

	camera_pivot.rotation_degrees = Vector3(camera_pitch, camera_yaw, 0.0)


func _update_traffic(delta: float) -> void:
	for vehicle_data in traffic_vehicles:
		var vehicle := vehicle_data["node"] as Node3D
		if not is_instance_valid(vehicle):
			continue
		if "is_driving" in vehicle and vehicle.is_driving:
			continue
		var axis := str(vehicle_data["axis"])
		var speed := float(vehicle_data["speed"])
		var direction := float(vehicle.get_meta("traffic_direction", 1.0))
		if axis == "x":
			vehicle.position.x += speed * direction * delta
			vehicle.set_meta("traffic_speed", speed)
			if absf(vehicle.position.x) > 168.0:
				direction *= -1.0
				vehicle.set_meta("traffic_direction", direction)
		else:
			vehicle.position.z += speed * direction * delta
			vehicle.set_meta("traffic_speed", speed)
			if absf(vehicle.position.z) > 168.0:
				direction *= -1.0
				vehicle.set_meta("traffic_direction", direction)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.004
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -65.0, 20.0)


func _connect_input_router() -> void:
	if not is_instance_valid(input_router):
		return
	input_router.register_player(player)
	input_router.look.connect(_on_mobile_look)
	input_router.interact.connect(_on_mobile_interact)
	input_router.exit_vehicle.connect(_on_mobile_exit_vehicle)
	input_router.accelerate.connect(_on_mobile_accelerate)
	input_router.brake.connect(_on_mobile_brake)
	input_router.handbrake.connect(_on_mobile_handbrake)
	input_router.boost.connect(_on_mobile_boost)


func _on_mobile_move(direction: Vector2) -> void:
	mobile_move = direction
	mobile_sprinting = direction.length() >= 0.82


func _on_mobile_look(delta: Vector2) -> void:
	mobile_look_delta += delta
	if is_instance_valid(_near_vehicle) and _near_vehicle.has_method("set_steering"):
		_near_vehicle.set_steering(clampf(-delta.x / 40.0, -1.0, 1.0))


func _on_mobile_jump() -> void:
	if player and player.is_on_floor():
		player.velocity.y = 9.5


func _on_mobile_dash() -> void:
	mobile_sprinting = true


func _on_mobile_brace() -> void:
	if player:
		player.velocity *= 0.82
		player.velocity.y += 1.2


var _near_vehicle: Node3D


func _on_mobile_interact() -> void:
	if is_instance_valid(_near_vehicle):
		if _near_vehicle.has_method("enter"):
			var entered: bool = _near_vehicle.enter(player)
			if entered:
				input_router.register_vehicle(_near_vehicle)
				input_router.set_mode("driving")
		return
	var npc_manager := get_node_or_null("/root/NPCManager")
	if npc_manager and npc_manager.has_method("interact_nearest"):
		npc_manager.interact_nearest(player.global_position)


func _on_mobile_exit_vehicle() -> void:
	if is_instance_valid(_near_vehicle):
		if _near_vehicle.has_method("exit"):
			_near_vehicle.exit()
			_near_vehicle = null
			input_router.register_vehicle(null)
			input_router.set_mode("on_foot")


func _on_mobile_accelerate(amount: float) -> void:
	if is_instance_valid(_near_vehicle) and _near_vehicle.has_method("set_accelerator"):
		_near_vehicle.set_accelerator(amount)


func _on_mobile_brake(amount: float) -> void:
	if is_instance_valid(_near_vehicle) and _near_vehicle.has_method("set_brake"):
		_near_vehicle.set_brake(amount)


func _on_mobile_handbrake(active: bool) -> void:
	if is_instance_valid(_near_vehicle) and _near_vehicle.has_method("set_handbrake"):
		_near_vehicle.set_handbrake(active)


func _on_mobile_boost(active: bool) -> void:
	if is_instance_valid(_near_vehicle) and _near_vehicle.has_method("set_boost"):
		_near_vehicle.set_boost(active)


func _update_mobile_context() -> void:
	var prompt := ""
	_near_vehicle = null
	for vehicle in get_tree().get_nodes_in_group("traffic_vehicle"):
		if is_instance_valid(vehicle) and vehicle.global_position.distance_to(player.global_position) <= 4.0:
			_near_vehicle = vehicle
			prompt = "ENTER VEHICLE"
			break
	if prompt.is_empty():
		var npc_manager := get_node_or_null("/root/NPCManager")
		if npc_manager and npc_manager.has_method("get_nearest_interaction"):
			prompt = str(npc_manager.get_nearest_interaction(player.global_position))
	_context_prompt = prompt


func get_active_player() -> CharacterBody3D:
	return player


func get_near_vehicle() -> Node3D:
	return _near_vehicle


func get_context_prompt() -> String:
	return _context_prompt


func _add_box(position: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	mesh_instance.position = position
	add_child(mesh_instance)
