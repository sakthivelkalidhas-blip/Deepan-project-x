extends RefCounted
class_name EnvironmentManager

var city: Node3D


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	_create_environment()
	_create_ground()
	_create_roads()
	_create_waterfront()
	_create_park()
	_create_transit()
	var graphics: GraphicsManager = city.get_node_or_null("/root/GraphicsManager") as GraphicsManager
	if is_instance_valid(graphics) and graphics.has_signal("graphics_changed"):
		if not graphics.graphics_changed.is_connected(_apply_graphics_preset):
			graphics.graphics_changed.connect(_apply_graphics_preset)
		_apply_graphics_preset(graphics.preset)


func _create_environment() -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.add_to_group("graphics_environment")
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
	environment.glow_enabled = false
	environment.ssao_enabled = false
	environment.ssr_enabled = false
	environment.sdfgi_enabled = false
	world_environment.environment = environment
	city.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.add_to_group("graphics_sun")
	sun.rotation_degrees = Vector3(-42.0, -38.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_fade_start = 0.8
	city.add_child(sun)


func _apply_graphics_preset(preset: String) -> void:
	var sun: DirectionalLight3D
	for child in city.get_children():
		if child is DirectionalLight3D:
			sun = child as DirectionalLight3D
			break
	if not is_instance_valid(sun):
		return
	match preset:
		"Low":
			sun.shadow_enabled = false
			sun.directional_shadow_max_distance = 45.0
		"Balanced":
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 100.0
		"Ultra":
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = 180.0


func _create_ground() -> void:
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = WorldBoundaryShape3D.new()
	ground.add_child(collision)
	city.add_child(ground)
	# Keep visual ground below road height and stop it at the shoreline (x = 128).
	# The world-boundary collision above is intentionally unchanged.
	var ground_width := GameConstants.CITY_EXTENT + 128.0
	var ground_center_x := (128.0 - GameConstants.CITY_EXTENT) * 0.5
	_add_box(
		Vector3(ground_center_x, -0.04, 0.0),
		Vector3(ground_width, 0.08, GameConstants.CITY_EXTENT * 2.0),
		Color(0.20, 0.32, 0.20)
	)


func _create_roads() -> void:
	var start := -140
	var end := 141
	var coordinates := range(start, end, int(GameConstants.ROAD_SPACING))
	for coordinate in coordinates:
		_add_box(Vector3(coordinate, 0.012, 0.0), Vector3(GameConstants.ROAD_WIDTH, 0.02, GameConstants.CITY_EXTENT * 2.0), Color(0.12, 0.13, 0.15))
		# East-west roads stop at the shoreline boundary x = 128.
		_add_box(Vector3(-21.0, 0.014, coordinate), Vector3(298.0, 0.02, GameConstants.ROAD_WIDTH), Color(0.12, 0.13, 0.15))

	var vertical_markings: Array[Transform3D] = []
	var horizontal_markings: Array[Transform3D] = []
	for coordinate in coordinates:
		for position in range(-168, 169, 12):
			vertical_markings.append(Transform3D(Basis.IDENTITY, Vector3(coordinate, 0.025, position)))
				if position <= 128:
				horizontal_markings.append(Transform3D(Basis.IDENTITY, Vector3(position, 0.025, coordinate)))
	_add_box_multimesh(vertical_markings, Vector3(0.10, 0.018, 5.0), Color(0.88, 0.78, 0.30))
	_add_box_multimesh(horizontal_markings, Vector3(5.0, 0.018, 0.10), Color(0.88, 0.78, 0.30))


func _create_waterfront() -> void:
	_add_box(Vector3(154.0, -1.0, 0.0), Vector3(52.0, 1.8, 330.0), Color(0.08, 0.38, 0.58))
	_add_box(Vector3(128.0, 0.1, 0.0), Vector3(4.0, 1.0, 330.0), Color(0.58, 0.57, 0.51))


func _create_park() -> void:
	var park_position := Vector3(-96.0, 0.0, 96.0)
	_add_box(park_position + Vector3.UP * 0.03, Vector3(38.0, 0.08, 38.0), Color(0.18, 0.48, 0.23))
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		_add_tree(park_position + Vector3(cos(angle) * 14.0, 0.0, sin(angle) * 14.0))


func _create_transit() -> void:
	var position := Vector3(-24.0, 0.0, -24.0)
	_add_box(position + Vector3.UP * 2.0, Vector3(22.0, 4.0, 12.0), Color(0.22, 0.26, 0.29))
	var sign := Label3D.new()
	sign.text = "METRO"
	sign.font_size = 48
	sign.modulate = Color(0.94, 0.76, 0.20)
	sign.position = position + Vector3.UP * 5.8
	city.add_child(sign)


func _add_tree(position: Vector3) -> void:
	_add_box(position + Vector3.UP * 2.2, Vector3(0.55, 4.4, 0.55), Color(0.38, 0.22, 0.12))
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 2.0
	mesh.height = 4.0
	crown.mesh = mesh
	crown.position = position + Vector3.UP * 5.2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.38, 0.18)
	crown.material_override = material
	city.add_child(crown)


func _add_box_multimesh(transforms: Array[Transform3D], size: Vector3, color: Color) -> void:
	if transforms.is_empty():
		return
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box_mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	city.add_child(instance)


func _add_box(position: Vector3, size: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	instance.position = position
	city.add_child(instance)
