extends Reference
class_name EnvironmentManager

const TEXTURE_DIR := "res://assets/textures/"
const WATER_SHADER_PATH := "res://world/water.gdshader"

var city: Spatial
var world_environment: WorldEnvironment
var environment: Environment
var sun: DirectionalLight
var _material_cache: Dictionary = {}


func _init(owner: Spatial) -> void:
	city = owner


func build() -> void:
	_create_environment()
	_create_ground()
	_create_roads()
	_create_sidewalks()
	_create_waterfront()
	_create_park()
	_create_transit()
	var graphics := city.get_node_or_null("/root/GraphicsManager")
	if is_instance_valid(graphics) and graphics.has_signal("graphics_changed"):
		if not graphics.is_connected("graphics_changed", self, "_apply_graphics_preset"):
			graphics.connect("graphics_changed", self, "_apply_graphics_preset")
		_apply_graphics_preset(str(graphics.get("preset")))


func _create_environment() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.add_to_group("graphics_environment")

	var sky := ProceduralSky.new()
	sky.sky_top_color = Color(0.11, 0.29, 0.65)
	sky.sky_horizon_color = Color(0.80, 0.64, 0.47)
	sky.sky_curve = 0.10
	sky.sky_energy = 0.9
	sky.ground_bottom_color = Color(0.16, 0.14, 0.13)
	sky.ground_horizon_color = Color(0.76, 0.59, 0.45)
	sky.ground_curve = 0.05
	sky.ground_energy = 0.6
	sky.sun_color = Color(1.0, 0.86, 0.70)
	sky.sun_latitude = 36.0
	sky.sun_longitude = 52.0
	sky.sun_angle_min = 8.0
	sky.sun_angle_max = 16.0
	sky.sun_curve = 0.09
	sky.texture_size = 1

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.background_sky = sky
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.76
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 8.0

	# Cinematic post-processing. GraphicsManager switches these per preset.
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 2.4
	environment.ssao_radius2 = 0.6
	environment.ssao_intensity2 = 1.2
	environment.ssao_bias = 0.05
	environment.ssao_quality = 2
	environment.ssao_blur = 1.5
	environment.ssao_edge_sharpness = 1.0
	environment.ssao_light_affect = 0.25
	environment.ssao_ao_channel_affect = 0.35

	environment.ss_reflections_enabled = true
	environment.ss_reflections_max_steps = 64
	environment.ss_reflections_fade_in = 0.15
	environment.ss_reflections_fade_out = 2.0
	environment.ss_reflections_depth_tolerance = 0.25
	environment.ss_reflections_roughness = true

	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.glow_strength = 0.85
	environment.glow_bloom = 0.04
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.glow_hdr_threshold = 1.3
	environment.glow_hdr_scale = 2.0
	environment.glow_bicubic_upscale = true
	environment.set("glow_levels/1", 1.0)
	environment.set("glow_levels/2", 0.8)
	environment.set("glow_levels/3", 0.6)
	environment.set("glow_levels/4", 0.4)
	environment.set("glow_levels/5", 0.25)
	environment.set("glow_levels/6", 0.0)
	environment.set("glow_levels/7", 0.0)

	environment.fog_enabled = true
	environment.fog_color = Color(0.62, 0.69, 0.82)
	environment.fog_sun_color = Color(1.0, 0.85, 0.68)
	environment.fog_sun_amount = 0.18
	environment.fog_depth_enabled = true
	environment.fog_depth_begin = 95.0
	environment.fog_depth_end = 460.0
	environment.fog_depth_curve = 0.65
	# Height fog is off: in this build it covers the whole street even at 20 m.
	environment.fog_height_enabled = false

	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.08

	world_environment.environment = environment
	city.add_child(world_environment)

	sun = DirectionalLight.new()
	sun.add_to_group("graphics_sun")
	sun.rotation_degrees = Vector3(-40.0, 128.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.84)
	sun.light_energy = 1.0
	sun.light_specular = 0.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.1
	sun.directional_shadow_split_2 = 0.25
	sun.directional_shadow_split_3 = 0.5
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_fade_start = 0.9
	sun.directional_shadow_blend_splits = true
	city.add_child(sun)

	# Soft sky fill from the opposite side lifts shadowed street walls.
	# It casts no shadows, so the cost is one extra light pass.
	var fill := DirectionalLight.new()
	fill.rotation_degrees = Vector3(-24.0, -52.0, 0.0)
	fill.light_color = Color(0.66, 0.76, 0.95)
	fill.light_energy = 0.4
	fill.light_specular = 0.0
	fill.shadow_enabled = false
	city.add_child(fill)


func _apply_graphics_preset(preset: String) -> void:
	if not is_instance_valid(sun):
		return
	var graphics := city.get_node_or_null("/root/GraphicsManager")
	var checked := preset
	if is_instance_valid(graphics) and graphics.has_method("normalize_preset"):
		var normalized: String = str(graphics.call("normalize_preset", preset))
		if not normalized.empty():
			checked = normalized
	match checked:
		"Low":
			sun.shadow_enabled = false
			sun.directional_shadow_max_distance = 45.0
			sun.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
			sun.directional_shadow_blend_splits = false
			if is_instance_valid(environment):
				environment.ssao_enabled = false
				environment.ss_reflections_enabled = false
				environment.glow_enabled = false
				environment.fog_enabled = false
				environment.adjustment_enabled = false
		"Medium":
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 110.0
			sun.directional_shadow_blend_splits = true
			if is_instance_valid(environment):
				environment.ssao_enabled = true
				environment.ss_reflections_enabled = true
				environment.glow_enabled = true
				environment.fog_enabled = true
				environment.adjustment_enabled = true
		"High":
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = 200.0
			sun.directional_shadow_blend_splits = true
			if is_instance_valid(environment):
				environment.ssao_enabled = true
				environment.ss_reflections_enabled = true
				environment.glow_enabled = true
				environment.fog_enabled = true
				environment.adjustment_enabled = true


func _make_material(texture_file: String, tint: Color, world_scale: float, roughness: float = 0.85, metallic: float = 0.0) -> SpatialMaterial:
	var key := "%s|%s|%s|%s|%s" % [texture_file, tint.to_html(), world_scale, roughness, metallic]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := SpatialMaterial.new()
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	if not texture_file.empty():
		var path := TEXTURE_DIR + texture_file
		if ResourceLoader.exists(path):
			var texture = load(path)
			if texture is Texture:
				material.albedo_texture = texture
				material.flags_albedo_tex_force_srgb = true
				material.uv1_triplanar = true
				material.flags_world_triplanar = true
				material.uv1_scale = Vector3.ONE * world_scale
	_material_cache[key] = material
	return material


func _create_ground() -> void:
	var ground := StaticBody.new()
	var collision := CollisionShape.new()
	var shape := BoxShape.new()
	shape.extents = Vector3(450.0, 0.5, 450.0)
	collision.shape = shape
	collision.translation = Vector3(0.0, -0.54, 0.0)
	ground.add_child(collision)
	ground.name = "WorldFloor"
	city.add_child(ground)
	_add_box(
		Vector3(0.0, -0.04, 0.0),
		Vector3(GameConstants.CITY_EXTENT * 2.0, 0.08, GameConstants.CITY_EXTENT * 2.0),
		_make_material("T_Dirt_BaseColor.png", Color(0.30, 0.44, 0.25), 0.035, 1.0)
	)


func _create_roads() -> void:
	var asphalt := _make_material("T_Concrete_Asphalt_BaseColor.png", Color(0.44, 0.46, 0.52), 0.09, 0.82, 0.05)
	var road_length: float = RoadGraph.CORRIDOR_EXTENT * 2.0
	var vertical_roads: Array = []
	var horizontal_roads: Array = []
	for coordinate in GameConstants.ROAD_COORDS:
		vertical_roads.append(Transform(Basis.IDENTITY, Vector3(coordinate, 0.012, 0.0)))
		horizontal_roads.append(Transform(Basis.IDENTITY, Vector3(0.0, 0.014, coordinate)))
	_add_box_multimesh(vertical_roads, Vector3(GameConstants.ROAD_WIDTH, 0.02, road_length), asphalt, "RoadsNorthSouth")
	_add_box_multimesh(horizontal_roads, Vector3(road_length, 0.02, GameConstants.ROAD_WIDTH), asphalt, "RoadsEastWest")

	var marking_material := SpatialMaterial.new()
	marking_material.albedo_color = Color(0.95, 0.82, 0.34)
	marking_material.roughness = 0.65
	marking_material.emission_enabled = true
	marking_material.emission = Color(0.60, 0.48, 0.14)
	marking_material.emission_energy = 0.35
	var vertical_markings: Array = []
	var horizontal_markings: Array = []
	for coordinate in GameConstants.ROAD_COORDS:
		for position in range(-156, 157, 12):
			# Keep lane marks out of intersections.
			if abs(float(position) - RoadGraph.nearest_road_coordinate(float(position))) < 9.0:
				continue
			vertical_markings.append(Transform(Basis.IDENTITY, Vector3(coordinate, 0.025, position)))
			horizontal_markings.append(Transform(Basis.IDENTITY, Vector3(position, 0.025, coordinate)))
	_add_box_multimesh(vertical_markings, Vector3(0.10, 0.018, 5.0), marking_material, "RoadMarkingsNorthSouth")
	_add_box_multimesh(horizontal_markings, Vector3(5.0, 0.018, 0.10), marking_material, "RoadMarkingsEastWest")


func _create_sidewalks() -> void:
	var sidewalk := _make_material("T_Concrete_BaseColor.png", Color(0.80, 0.78, 0.74), 0.12, 0.9)
	var half_width: float = RoadGraph.HALF_WIDTH + 1.1
	var sidewalk_length: float = RoadGraph.CORRIDOR_EXTENT * 2.0
	var vertical_sidewalks: Array = []
	var horizontal_sidewalks: Array = []
	for coordinate in GameConstants.ROAD_COORDS:
		for side in [-1.0, 1.0]:
			vertical_sidewalks.append(Transform(Basis.IDENTITY, Vector3(float(coordinate) + half_width * side, 0.06, 0.0)))
			horizontal_sidewalks.append(Transform(Basis.IDENTITY, Vector3(0.0, 0.06, float(coordinate) + half_width * side)))
	_add_box_multimesh(vertical_sidewalks, Vector3(2.2, 0.12, sidewalk_length), sidewalk, "SidewalksNorthSouth")
	_add_box_multimesh(horizontal_sidewalks, Vector3(sidewalk_length, 0.12, 2.2), sidewalk, "SidewalksEastWest")


func _create_waterfront() -> void:
	# The ocean itself is built by IslandTerrain; this is the harbor quay edge
	# at the east side of the city ground.
	var quay := _make_material("T_Concrete_BaseColor.png", Color(0.70, 0.68, 0.63), 0.14, 0.9)
	_add_box(Vector3(166.0, 0.1, 0.0), Vector3(4.0, 1.0, 332.0), quay)
	_add_box(Vector3(167.7, 0.62, 0.0), Vector3(0.35, 0.9, 332.0), quay)


func _create_park() -> void:
	var park_position: Vector3 = GameConstants.PARK_BLOCK_CENTER
	_add_box(
		park_position + Vector3.UP * 0.03,
		Vector3(28.8, 0.08, 28.8),
		_make_material("T_Dirt_BaseColor.png", Color(0.24, 0.50, 0.24), 0.08, 1.0)
	)
	var path_material := _make_material("T_Concrete_BaseColor.png", Color(0.78, 0.74, 0.66), 0.15, 0.9)
	_add_box(park_position + Vector3(0.0, 0.075, 0.0), Vector3(28.8, 0.03, 2.6), path_material)
	_add_box(park_position + Vector3(0.0, 0.076, 0.0), Vector3(2.6, 0.03, 28.8), path_material)

	# All 16 park trees are batched into three MultiMesh draws. They sit inside
	# the park block, clear of the surrounding roads and sidewalks.
	var trunk_transforms: Array = []
	var lower_transforms: Array = []
	var upper_transforms: Array = []
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		var radius := 11.4 if i % 2 == 0 else 8.4
		var tree_position := park_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var scale_factor := 0.85 + float(i % 3) * 0.12
		trunk_transforms.append(Transform(Basis.IDENTITY.scaled(Vector3(scale_factor, scale_factor, scale_factor)), tree_position + Vector3.UP * 2.2 * scale_factor))
		lower_transforms.append(Transform(Basis.IDENTITY.scaled(Vector3(scale_factor, scale_factor, scale_factor)), tree_position + Vector3(0.0, 4.7 * scale_factor, 0.0)))
		var upper_scale := 0.72 * scale_factor
		upper_transforms.append(Transform(Basis.IDENTITY.scaled(Vector3(upper_scale, upper_scale, upper_scale)), tree_position + Vector3(0.5 * scale_factor, 6.2 * scale_factor, -0.35 * scale_factor)))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 4.4
	trunk_mesh.radial_segments = 8
	trunk_mesh.rings = 2
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.0
	crown_mesh.height = 3.4
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 7
	var leaf_lower := MeshUtils.make_standard_material(Color(0.12, 0.38, 0.18), 0.92, 0.0)
	var leaf_upper := MeshUtils.make_standard_material(Color(0.12, 0.38, 0.18).lightened(0.12), 0.92, 0.0)
	_add_multimesh_mesh(trunk_transforms, trunk_mesh, _make_material("", Color(0.30, 0.20, 0.12), 1.0, 0.95), "ParkTreeTrunks")
	_add_multimesh_mesh(lower_transforms, crown_mesh, leaf_lower, "ParkTreeCrownsLower")
	_add_multimesh_mesh(upper_transforms, crown_mesh, leaf_upper, "ParkTreeCrownsUpper")

	# Central fountain.
	var stone := _make_material("T_Concrete_BaseColor.png", Color(0.72, 0.70, 0.66), 0.2, 0.85)
	var basin := MeshInstance.new()
	var basin_mesh := CylinderMesh.new()
	basin_mesh.top_radius = 2.6
	basin_mesh.bottom_radius = 2.8
	basin_mesh.height = 0.7
	basin_mesh.radial_segments = 20
	basin.mesh = basin_mesh
	basin.translation = park_position + Vector3.UP * 0.4
	basin.material_override = stone
	city.add_child(basin)
	var pool := MeshInstance.new()
	var pool_mesh := CylinderMesh.new()
	pool_mesh.top_radius = 2.35
	pool_mesh.bottom_radius = 2.35
	pool_mesh.height = 0.1
	pool_mesh.radial_segments = 20
	pool.mesh = pool_mesh
	pool.translation = park_position + Vector3.UP * 0.78
	pool.material_override = MeshUtils.make_standard_material(Color(0.06, 0.36, 0.48), 0.05, 0.4)
	city.add_child(pool)


func _create_transit() -> void:
	var station_position: Vector3 = GameConstants.STATION_BLOCK_CENTER
	var facade := _make_material("T_MetalConcrete_BaseColor.png", Color(0.46, 0.49, 0.54), 0.12, 0.55, 0.35)
	var glass := MeshUtils.make_standard_material(Color(0.05, 0.11, 0.15), 0.08, 0.6)
	_add_box(station_position + Vector3.UP * 2.0, Vector3(22.0, 4.0, 12.0), facade)
	_add_box(station_position + Vector3.UP * 2.6, Vector3(22.2, 1.2, 12.2), glass)
	_add_box(station_position + Vector3.UP * 4.25, Vector3(23.0, 0.35, 13.0), facade)
	var metro_sign := WorldLabel.create("METRO", 96, Color(1.0, 0.82, 0.28), Color(0.05, 0.04, 0.02), 0.012, 10, false, 0.0)
	metro_sign.name = "MetroSign"
	metro_sign.translation = station_position + Vector3.UP * 6.2
	city.add_child(metro_sign)


func _add_box_multimesh(transforms: Array, size: Vector3, material: Material, node_name: String = "") -> void:
	if transforms.empty():
		return
	var box_mesh := CubeMesh.new()
	box_mesh.size = size
	_add_multimesh_mesh(transforms, box_mesh, material, node_name)


func _add_multimesh_mesh(transforms: Array, mesh: Mesh, material: Material, node_name: String = "") -> void:
	if transforms.empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance.new()
	if not node_name.empty():
		instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = material
	var placed_positions: Array = []
	for xform in transforms:
		placed_positions.append(xform.origin)
	instance.set_meta("world_positions", placed_positions)
	city.add_child(instance)


func _add_box(position: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance.new()
	var mesh := CubeMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.translation = position
	city.add_child(instance)
