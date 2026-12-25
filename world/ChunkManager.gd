extends RefCounted
class_name ChunkManager

# Six-district city layout. The existing CityWorld, player, NPC, traffic and
# mission systems remain the owners of gameplay; this class only builds scenery.
var city: Node3D
var _building_scenes: Array[PackedScene] = []
var _districts := [
	{"name": "DOWNTOWN", "center": Vector3(-72.0, 0.0, -72.0), "radius": 42.0, "kind": "tower"},
	{"name": "OLD QUARTER", "center": Vector3(72.0, 0.0, -72.0), "radius": 38.0, "kind": "low"},
	{"name": "CREATIVE DISTRICT", "center": Vector3(-72.0, 0.0, 72.0), "radius": 38.0, "kind": "mixed"},
	{"name": "HARBOR POINT", "center": Vector3(112.0, 0.0, 24.0), "radius": 34.0, "kind": "coast"},
	{"name": "CENTRAL PARK", "center": Vector3(-112.0, 0.0, 112.0), "radius": 34.0, "kind": "park"},
	{"name": "METRO DISTRICT", "center": Vector3(-24.0, 0.0, -24.0), "radius": 30.0, "kind": "transit"}
]


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	_load_building_scenes()
	_build_city_blocks()
	_build_kit_sidewalks()
	_build_district_landmarks()
	_build_street_furniture()
	_build_outer_greenbelt()


func _load_building_scenes() -> void:
	_building_scenes.clear()
	# Prefer the user's modular City Kit assets. The legacy GLBs remain a safe
	# fallback until the City Kit pack is copied into assets/city_kit.
	var paths := [
		"res://assets/city_kit/Building_Small_1.gltf",
		"res://assets/city_kit/Building_Medium_2_001.gltf",
		"res://assets/city_kit/Building_Large_2.gltf",
		"res://assets/world/Building_Small_1.plain.glb",
		"res://assets/world/Building_Medium_2_001.plain.glb",
		"res://assets/world/Building_Large_2.plain.glb"
	]
	for path in paths:
		if ResourceLoader.exists(path):
			var resource := load(path)
			if resource is PackedScene and _building_scenes.size() < 3:
				_building_scenes.append(resource as PackedScene)


func _build_city_blocks() -> void:
	# Existing road grid runs on 48 m spacing. Buildings are placed inside blocks,
	# leaving the 14 m carriageways and junctions clear for traffic.
	var block_centers := [-120.0, -72.0, -24.0, 24.0, 72.0, 120.0]
	var index := 0
	for x in block_centers:
		for z in block_centers:
			var position := Vector3(x, 0.0, z)
			if _is_road_block(position):
				continue
			if _is_park_block(position):
				continue
			var district := _district_for_position(position)
			var kind := str(district.get("kind", "mixed"))
			var offsets := [
				Vector3(-9.0, 0.0, -8.0),
				Vector3(9.0, 0.0, -8.0),
				Vector3(-9.0, 0.0, 8.0),
				Vector3(9.0, 0.0, 8.0)
			]
			var count := 2 if kind == "tower" else 3
			for slot in range(count):
				var scene_index := _scene_index_for(kind, index + slot)
				if _building_scenes.is_empty():
					_add_fallback_building(position + offsets[slot], 10.0, 18.0, 9.0, index + slot)
				else:
					_place_building(_building_scenes[scene_index], position + offsets[slot], kind, index + slot)
			index += 1


func _is_road_block(_position: Vector3) -> bool:
	# The selected block centres sit midway between the existing road grid lines.
	return false


func _is_park_block(position: Vector3) -> bool:
	return position.x < -90.0 and position.z > 90.0


func _district_for_position(position: Vector3) -> Dictionary:
	var best: Dictionary = _districts[0]
	var best_distance := INF
	for district in _districts:
		var center: Vector3 = district["center"]
		var distance := Vector2(position.x - center.x, position.z - center.z).length()
		if distance < best_distance:
			best_distance = distance
			best = district
	return best


func _scene_index_for(kind: String, seed: int) -> int:
	match kind:
		"tower":
			return 2 if seed % 3 != 0 else 1
		"low":
			return 0 if seed % 3 != 0 else 1
		"coast", "park":
			return 0
		_:
			return posmod(seed, _building_scenes.size())


func _place_building(scene: PackedScene, position: Vector3, kind: String, seed: int) -> void:
	var building := scene.instantiate() as Node3D
	if not is_instance_valid(building):
		return
	building.name = "CityBuilding_%03d" % seed
	building.position = position
	var height_scale := 1.0
	match kind:
		"tower":
			height_scale = 1.7 + float(seed % 4) * 0.22
		"low":
			height_scale = 0.82 + float(seed % 3) * 0.12
		"coast":
			height_scale = 0.85 + float(seed % 2) * 0.18
		"park":
			height_scale = 0.75
		_:
			height_scale = 1.0 + float(seed % 3) * 0.18
	var base_scale := 1.35 + float(seed % 3) * 0.12
	building.scale = Vector3(base_scale, base_scale * height_scale, base_scale)
	building.rotation.y = deg_to_rad(float((seed * 73) % 4) * 90.0)
	building.add_to_group("city_building")
	city.add_child(building)


func _build_kit_sidewalks() -> void:
	var path := "res://assets/city_kit/Sidewalk_Straight_3m.gltf"
	if not ResourceLoader.exists(path):
		return
	var resource := load(path)
	if not resource is PackedScene:
		return
	var sidewalk_scene := resource as PackedScene
	# The City Kit sidewalk module is 3 m square. Tile it beside the existing
	# carriageways without changing the road or ground collision setup.
	var coordinates := range(-132, 133, 3)
	for road in range(-140, 141, 48):
		for side in [-1.0, 1.0]:
			for along in coordinates:
				var vertical := sidewalk_scene.instantiate() as Node3D
				if is_instance_valid(vertical):
					vertical.position = Vector3(float(road) + side * 9.0, 0.0, float(along))
					vertical.add_to_group("city_sidewalk")
					city.add_child(vertical)
				var horizontal := sidewalk_scene.instantiate() as Node3D
				if is_instance_valid(horizontal):
					horizontal.position = Vector3(float(along), 0.0, float(road) + side * 9.0)
					horizontal.rotation.y = PI * 0.5
					horizontal.add_to_group("city_sidewalk")
					city.add_child(horizontal)


func _build_district_landmarks() -> void:
	for district in _districts:
		var center: Vector3 = district["center"]
		var label := Label3D.new()
		label.name = "District_" + str(district["name"]).replace(" ", "_")
		label.text = str(district["name"])
		label.font_size = 36
		label.pixel_size = 0.012
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.55, 0.9, 1.0)
		label.position = center + Vector3(0.0, 13.0, 0.0)
		city.add_child(label)
		_add_district_marker(center, str(district["kind"]))


func _add_district_marker(center: Vector3, kind: String) -> void:
	var base := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.8
	mesh.bottom_radius = 2.2
	mesh.height = 0.35
	base.mesh = mesh
	base.position = center + Vector3(0.0, 0.2, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.55, 0.72) if kind == "coast" else Color(0.16, 0.42, 0.3)
	material.metallic = 0.25
	base.material_override = material
	city.add_child(base)


func _build_street_furniture() -> void:
	# Repeated modular lamps are kept well off the road surface.
	var lamp_positions: Array[Vector3] = []
	for coordinate in range(-120, 121, 48):
		for side in [-1.0, 1.0]:
			lamp_positions.append(Vector3(float(coordinate) + 9.0 * side, 0.0, -120.0))
			lamp_positions.append(Vector3(float(coordinate) + 9.0 * side, 0.0, 120.0))
	for position in lamp_positions:
		_add_street_lamp(position)
	for i in range(10):
		var x := -105.0 + float(i % 5) * 12.0
		var z := -6.0 + float(i / 5) * 12.0
		_add_palm(Vector3(x, 0.0, z))


func _add_street_lamp(position: Vector3) -> void:
	_add_box(position + Vector3(0.0, 3.0, 0.0), Vector3(0.18, 6.0, 0.18), Color(0.16, 0.18, 0.2))
	_add_box(position + Vector3(0.9, 5.8, 0.0), Vector3(1.8, 0.12, 0.12), Color(0.16, 0.18, 0.2))
	var bulb := OmniLight3D.new()
	bulb.position = position + Vector3(1.65, 5.55, 0.0)
	bulb.light_color = Color(1.0, 0.82, 0.58)
	bulb.light_energy = 0.45
	bulb.omni_range = 7.0
	bulb.visible = false
	city.add_child(bulb)


func _add_palm(position: Vector3) -> void:
	_add_box(position + Vector3.UP * 2.0, Vector3(0.35, 4.0, 0.35), Color(0.38, 0.25, 0.13))
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var leaf := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.35, 0.12, 2.8)
		leaf.mesh = mesh
		leaf.position = position + Vector3(cos(angle) * 1.1, 4.0, sin(angle) * 1.1)
		leaf.rotation.y = angle
		leaf.rotation.z = -0.25
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.12, 0.34, 0.16)
		leaf.material_override = material
		city.add_child(leaf)


func _build_outer_greenbelt() -> void:
	# A light rural fringe gives the city a transition into countryside.
	for i in range(18):
		var x := -150.0 + float(i % 6) * 58.0
		var z := 145.0 + float(i / 6) * 18.0
		_add_tree_cluster(Vector3(x, 0.0, z))


func _add_tree_cluster(position: Vector3) -> void:
	for offset in [Vector3.ZERO, Vector3(4.0, 0.0, 2.0), Vector3(-3.0, 0.0, 4.0)]:
		var p: Vector3 = position + offset
		_add_box(p + Vector3.UP * 1.8, Vector3(0.35, 3.6, 0.35), Color(0.34, 0.22, 0.12))
		var crown := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 2.0
		mesh.height = 3.5
		crown.mesh = mesh
		crown.position = p + Vector3.UP * 4.0
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.12, 0.32, 0.16)
		crown.material_override = material
		city.add_child(crown)


func _add_fallback_building(position: Vector3, width: float, height: float, depth: float, seed: int) -> void:
	var colors := [Color(0.34, 0.38, 0.42), Color(0.48, 0.42, 0.34), Color(0.28, 0.36, 0.42)]
	_add_box(position + Vector3.UP * height * 0.5, Vector3(width, height, depth), colors[seed % colors.size()])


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
