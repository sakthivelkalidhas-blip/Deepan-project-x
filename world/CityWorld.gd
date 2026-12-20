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
		"res://Building_Small_1.gltf",
		"res://Building_Medium_2_001.gltf",
		"res://Building_Large_2.gltf"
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
		var position := tower_positions[i]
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
	var character_paths: Array[String] = []
	var directory := DirAccess.open("res://assets/glb")
	if directory:
		directory.list_dir_begin()
		var file_name := directory.get_next()
		while file_name != "":
			if (
				not directory.current_is_dir()
				and file_name.ends_with(".glb")
				and file_name.begins_with("q-")
			):
				character_paths.append("res://assets/glb/" + file_name)
			file_name = directory.get_next()
		directory.list_dir_end()
	character_paths.sort()

	for i in range(24):
		var angle := TAU * float(i) / 24.0
		var radius := 58.0 + float(i % 4) * 17.0
		var position := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if character_paths.is_empty():
			_add_npc_box(position, i)
			continue
		var resource := load(character_paths[i % character_paths.size()])
		if resource is PackedScene:
			var npc := (resource as PackedScene).instantiate()
			npc.name = "Citizen_%02d" % i
			npc.position = position
			npc.scale = Vector3.ONE * (0.9 + float(i % 5) * 0.025)
			npc.rotation.y = angle + PI * 0.5
			add_child(npc)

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
	car.position = position
	car.rotation.y = deg_to_rad(90.0 if index % 2 == 0 else 0.0)
	add_child(car)


func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 1.0, 0.0)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	player.add_child(collision)

	var player_resource := load("res://assets/glb/q-animated-characters-Casual_Male-custom.glb")
	if player_resource is PackedScene:
		var model := (player_resource as PackedScene).instantiate()
		model.name = "PlayerModel"
		model.scale = Vector3.ONE * 1.05
		player.add_child(model)
	else:
		_add_npc_box(Vector3.ZERO, 0)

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

	if Input.is_action_just_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED
			if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
			else Input.MOUSE_MODE_VISIBLE
		)

	var input_direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var movement := (forward * input_direction.y + right * input_direction.x)
	if movement.length() > 1.0:
		movement = movement.normalized()

	var speed := 12.0 if Input.is_action_pressed("sprint") else 7.0
	player.velocity.x = movement.x * speed
	player.velocity.z = movement.z * speed

	if not player.is_on_floor():
		player.velocity.y -= 24.0 * delta
	else:
		player.velocity.y = -0.1
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 9.5

	player.move_and_slide()
	camera_pivot.rotation_degrees = Vector3(camera_pitch, camera_yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.004
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -65.0, 20.0)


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
