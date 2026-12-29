extends Reference
class_name ChunkManager

# Procedural six-district city generator. It places one fitted building per
# block, groups buildings in 3x3 chunks and gives every chunk three LODs:
#   0 = full imported City Kit buildings
#   1 = merged facade-textured proxy boxes (one draw per building style)
#   2 = billboard impostor sprites
# PerformanceManager culls these chunks by frustum, occlusion and distance.

const CHUNK_ORIGIN := -144.0
const CHUNK_SIZE := 96.0
const CHUNK_COUNT := 3
const LAMP_OFFSET := 8.1
# Buildings fill the block between sidewalks (28.8 m) and stay clear of roads.
const FRONTAGE_LIMIT := 28.8
const LOT_GAP := 0.6

var city: Spatial
var _building_scenes: Array = []
var _chunks: Dictionary = {}
var _performance: Node = null
var _facade_textures: Dictionary = {}
var _proxy_materials: Dictionary = {}
var _stats: Dictionary = {}
var _world_seed: int = GameConstants.DEFAULT_WORLD_SEED

var _districts = [
	{"name": "DOWNTOWN", "center": Vector3(-72.0, 0.0, -72.0), "radius": 42.0, "kind": "tower"},
	{"name": "OLD QUARTER", "center": Vector3(72.0, 0.0, -72.0), "radius": 38.0, "kind": "low"},
	{"name": "CREATIVE DISTRICT", "center": Vector3(-72.0, 0.0, 72.0), "radius": 38.0, "kind": "mixed"},
	{"name": "HARBOR POINT", "center": Vector3(120.0, 0.0, 24.0), "radius": 34.0, "kind": "coast"},
	{"name": "CENTRAL PARK", "center": Vector3(-120.0, 0.0, 120.0), "radius": 34.0, "kind": "park"},
	{"name": "METRO DISTRICT", "center": Vector3(-24.0, 0.0, -24.0), "radius": 30.0, "kind": "transit"}
]


func _init(owner: Spatial) -> void:
	city = owner
	_stats = {
		"buildings": 0,
		"source_surfaces": 0,
		"merged_proxy_meshes": 0,
		"impostor_textures": 0,
		"impostors": 0,
		"chunks": 0,
		"lamp_fixtures": 0,
		"lamp_lights": 0,
		"colliders": 0,
		"park_trees": 0,
	}


func build() -> void:
	_world_seed = int(WorldSeedUtil.world_seed())
	_performance = city.get_node_or_null("/root/PerformanceManager")
	if is_instance_valid(_performance):
		_performance.clear_chunks()
	_load_building_scenes()
	_build_city_blocks()
	_build_kit_sidewalks()
	_build_district_landmarks()
	_build_street_furniture()
	_build_outer_greenbelt()
	if is_instance_valid(_performance):
		_performance.force_update()


func get_generation_stats() -> Dictionary:
	return _stats.duplicate()


func _load_building_scenes() -> void:
	_building_scenes.clear()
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
			var resource = load(path)
			if resource is PackedScene and _building_scenes.size() < 3:
				_building_scenes.append(resource as PackedScene)


func _chunk_key(cell_x: int, cell_z: int) -> int:
	return cell_x * CHUNK_COUNT + cell_z


func _get_chunk_for(world_x: float, world_z: float) -> Dictionary:
	var cell_x: int = clamp(int(floor((world_x - CHUNK_ORIGIN) / CHUNK_SIZE)), 0, CHUNK_COUNT - 1)
	var cell_z: int = clamp(int(floor((world_z - CHUNK_ORIGIN) / CHUNK_SIZE)), 0, CHUNK_COUNT - 1)
	var key := _chunk_key(cell_x, cell_z)
	if _chunks.has(key):
		return _chunks[key]
	var origin := Vector3(CHUNK_ORIGIN + (float(cell_x) + 0.5) * CHUNK_SIZE, 0.0, CHUNK_ORIGIN + (float(cell_z) + 0.5) * CHUNK_SIZE)
	var root := Spatial.new()
	root.name = "CityChunk_%d_%d" % [cell_x, cell_z]
	root.translation = origin
	city.add_child(root)
	var near_root := Spatial.new()
	near_root.name = "LOD0_Full"
	root.add_child(near_root)
	var mid_root := Spatial.new()
	mid_root.name = "LOD1_Proxy"
	root.add_child(mid_root)
	var far_root := Spatial.new()
	far_root.name = "LOD2_Impostors"
	root.add_child(far_root)
	var chunk := {
		"key": key,
		"cell_x": cell_x,
		"cell_z": cell_z,
		"origin": origin,
		"root": root,
		"lod_near": near_root,
		"lod_mid": mid_root,
		"far_root": far_root,
		"lod_far": [],
		"buildings": [],
		"has_bounds": false,
		"aabb": AABB(),
		"occluder": null,
	}
	_chunks[key] = chunk
	return chunk


func _build_city_blocks() -> void:
	var block_centers: Array = GameConstants.BLOCK_CENTERS
	var index := 0
	for bx in range(block_centers.size()):
		for bz in range(block_centers.size()):
			var block_center := Vector3(float(block_centers[bx]), 0.0, float(block_centers[bz]))
			if _is_park_block(block_center) or _is_station_block(block_center):
				continue
			var district := _district_for_position(block_center)
			var kind := str(district.get("kind", "mixed"))
			# Each block is split into 1-3 attached lots along the street.
			var block_seed: int = WorldSeedUtil.hash_int(bx, bz, 11)
			var lots := _make_block_lots(kind, block_seed, (bx + bz) % 2 == 0)
			for lot in lots:
				var lot_offset: Vector3 = lot["offset"]
				var lot_size: Vector2 = lot["size"]
				var world_position: Vector3 = block_center + lot_offset
				var scene_index := _scene_index_for(kind, index, _building_scenes.size())
				if _building_scenes.empty():
					_place_fallback_building(world_position, kind, index, lot_size)
				else:
					_place_building(_building_scenes[scene_index], world_position, kind, index, lot_size)
				index += 1
	for key in _chunks.keys():
		_finalize_chunk(_chunks[key])


func _make_block_lots(kind: String, seed_value: int, along_x: bool) -> Array:
	var lots: Array = []
	var widths: Array = []
	var max_depth := 27.0
	match kind:
		"tower":
			if seed_value % 3 == 0:
				widths = [FRONTAGE_LIMIT]
			else:
				widths = [14.6, 13.8]
		"low":
			if seed_value % 2 == 0:
				widths = [9.6, 9.0, 9.8]
			else:
				widths = [14.4, 14.0]
		"coast":
			widths = [18.0, 10.4] if seed_value % 2 == 0 else [14.2, 14.2]
		"park":
			widths = [18.0]
		_:
			if seed_value % 3 == 0:
				widths = [9.8, 8.8, 9.8]
			elif seed_value % 3 == 1:
				widths = [15.0, 13.4]
			else:
				widths = [10.4, 18.0]
	# Fit all lots inside FRONTAGE_LIMIT. Only narrow service gaps remain.
	var gap_total := LOT_GAP * float(widths.size() - 1)
	var raw_total := 0.0
	for width in widths:
		raw_total += float(width)
	var width_scale := (FRONTAGE_LIMIT - gap_total) / max(raw_total, 0.01)
	var cursor := -FRONTAGE_LIMIT * 0.5
	for i in range(widths.size()):
		var frontage: float = float(widths[i]) * width_scale
		var depth := max_depth
		if widths.size() > 1:
			depth = 21.0 + float((seed_value + i * 7) % 7)
		elif kind == "park":
			depth = 17.0
		var center_along: float = cursor + frontage * 0.5
		cursor += frontage + LOT_GAP
		var offset := Vector3(center_along, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, center_along)
		var size := Vector2(frontage, depth) if along_x else Vector2(depth, frontage)
		lots.append({"offset": offset, "size": size})
	return lots


func _is_park_block(position: Vector3) -> bool:
	return Vector2(position.x - GameConstants.PARK_BLOCK_CENTER.x, position.z - GameConstants.PARK_BLOCK_CENTER.z).length() < 2.0


func _is_station_block(position: Vector3) -> bool:
	return Vector2(position.x - GameConstants.STATION_BLOCK_CENTER.x, position.z - GameConstants.STATION_BLOCK_CENTER.z).length() < 2.0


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


func _scene_index_for(kind: String, seed_value: int, scene_count: int) -> int:
	if scene_count <= 0:
		return 0
	match kind:
		"tower":
			return 2 if seed_value % 3 != 0 else 1
		"low":
			return 0 if seed_value % 3 != 0 else 1
		"coast", "park":
			return 0
		_:
			return ((seed_value % scene_count) + scene_count) % scene_count


func _place_building(scene: PackedScene, world_position: Vector3, kind: String, seed_value: int, target_size: Vector2) -> void:
	var building := scene.instance() as Spatial
	if not is_instance_valid(building):
		return
	var chunk := _get_chunk_for(world_position.x, world_position.z)
	var chunk_origin: Vector3 = chunk["origin"]
	var near_root: Spatial = chunk["lod_near"]
	building.name = "CityBuilding_%03d" % seed_value
	building.translation = world_position - chunk_origin
	# Keep imported buildings axis aligned so the fitted footprint matches
	# the lot on both axes.
	building.rotation.y = 0.0
	building.add_to_group("city_building")
	near_root.add_child(building)

	var bounds := _compute_building_bounds(building)
	if bounds.size.length() < 0.05:
		near_root.remove_child(building)
		building.queue_free()
		return

	# Fit the imported building inside its city lot. Lots are tall, narrow
	# street lots, so the footprint fills the lot and rows of houses touch.
	var fit_x: float = clamp(target_size.x / max(bounds.size.x, 0.01), 0.02, 8.0)
	var fit_z: float = clamp(target_size.y / max(bounds.size.z, 0.01), 0.02, 8.0)
	var height_scale := 1.0
	match kind:
		"tower":
			height_scale = 1.45 + float(seed_value % 4) * 0.15
		"low":
			height_scale = 0.80 + float(seed_value % 3) * 0.12
		"coast":
			height_scale = 0.85 + float(seed_value % 2) * 0.15
		"park":
			height_scale = 0.70
		_:
			height_scale = 1.0 + float(seed_value % 3) * 0.15
	var fit_y: float = sqrt(fit_x * fit_z) * height_scale
	building.scale = Vector3(fit_x, fit_y, fit_z)
	var center := bounds.position + bounds.size * 0.5
	# Scaling happens around the building origin, so offset the origin by the
	# scaled distance from the origin to the mesh center. The Y offset puts
	# the bottom of the mesh on y = 0 so no building sinks into the ground.
	var local_center := center - world_position
	var final_origin := Vector3(
		world_position.x - local_center.x * fit_x,
		-bounds.position.y * fit_y,
		world_position.z - local_center.z * fit_z
	)
	building.translation = final_origin - chunk_origin

	# Restore the imported textures and fix their Godot 3 material settings.
	var texture_library := city.get_node_or_null("/root/TextureLibrary")
	if texture_library != null:
		texture_library.apply_building_materials(building)

	var footprint_width := bounds.size.x * fit_x
	var footprint_depth := bounds.size.z * fit_z
	var height := bounds.size.y * fit_y
	var box := AABB(
		Vector3(world_position.x - footprint_width * 0.5, 0.0, world_position.z - footprint_depth * 0.5),
		Vector3(footprint_width, height, footprint_depth)
	)
	_record_building(chunk, box, kind, seed_value, Vector3(footprint_width, height, footprint_depth))
	for child in _collect_mesh_instances(building, []):
		var mesh_instance := child as MeshInstance
		if mesh_instance != null and mesh_instance.mesh != null:
			_stats["source_surfaces"] += mesh_instance.mesh.get_surface_count()


func _place_fallback_building(world_position: Vector3, kind: String, seed_value: int, target_size: Vector2) -> void:
	var chunk := _get_chunk_for(world_position.x, world_position.z)
	var chunk_origin: Vector3 = chunk["origin"]
	var near_root: Spatial = chunk["lod_near"]
	var height := 24.0
	if kind == "tower":
		height = 42.0 + float(seed_value % 3) * 8.0
	elif kind == "low":
		height = 15.0 + float(seed_value % 3) * 3.0
	var mesh_instance := MeshInstance.new()
	mesh_instance.name = "CityBuilding_%03d" % seed_value
	var cube := CubeMesh.new()
	cube.size = Vector3(target_size.x, height, target_size.y)
	mesh_instance.mesh = cube
	mesh_instance.material_override = _get_proxy_material(kind)
	mesh_instance.translation = world_position - chunk_origin + Vector3.UP * height * 0.5
	mesh_instance.add_to_group("city_building")
	near_root.add_child(mesh_instance)
	var box := AABB(
		Vector3(world_position.x - target_size.x * 0.5, 0.0, world_position.z - target_size.y * 0.5),
		Vector3(target_size.x, height, target_size.y)
	)
	_record_building(chunk, box, kind, seed_value, Vector3(target_size.x, height, target_size.y))


func _record_building(chunk: Dictionary, world_box: AABB, kind: String, seed_value: int, size: Vector3) -> void:
	var buildings: Array = chunk["buildings"]
	var center := Vector3(world_box.position.x + size.x * 0.5, 0.0, world_box.position.z + size.z * 0.5)
	buildings.append({
		"center": center,
		"size": size,
		"height": size.y,
		"kind": kind,
		"seed": seed_value,
	})
	_add_building_collider(chunk, center, size)
	if not chunk["has_bounds"]:
		chunk["aabb"] = world_box
		chunk["has_bounds"] = true
	else:
		chunk["aabb"] = _merge_aabb(chunk["aabb"], world_box)
	_stats["buildings"] += 1


func _add_building_collider(chunk: Dictionary, center: Vector3, size: Vector3) -> void:
	if size.x < 0.5 or size.z < 0.5 or size.y < 0.5:
		return
	var chunk_origin: Vector3 = chunk["origin"]
	var body := StaticBody.new()
	body.name = "BuildingCollider"
	var shape := CollisionShape.new()
	var box_shape := BoxShape.new()
	box_shape.extents = Vector3(size.x * 0.5, size.y * 0.5, size.z * 0.5)
	shape.shape = box_shape
	body.add_child(shape)
	body.translation = center - chunk_origin + Vector3(0.0, size.y * 0.5, 0.0)
	body.add_to_group("city_building")
	(chunk["root"] as Spatial).add_child(body)
	_stats["colliders"] += 1


func _merge_aabb(a: AABB, b: AABB) -> AABB:
	var minimum := Vector3(min(a.position.x, b.position.x), min(a.position.y, b.position.y), min(a.position.z, b.position.z))
	var end_a := a.position + a.size
	var end_b := b.position + b.size
	var maximum := Vector3(max(end_a.x, end_b.x), max(end_a.y, end_b.y), max(end_a.z, end_b.z))
	return AABB(minimum, maximum - minimum)


func _compute_building_bounds(root_node: Spatial) -> AABB:
	var merged := AABB()
	var has_bounds := false
	for child in _collect_mesh_instances(root_node, []):
		var mesh_instance := child as MeshInstance
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var box: AABB = mesh_instance.global_transform.xform(mesh_instance.get_aabb())
		if not has_bounds:
			merged = box
			has_bounds = true
		else:
			merged = _merge_aabb(merged, box)
	return merged


func _finalize_chunk(chunk: Dictionary) -> void:
	if not chunk["has_bounds"]:
		return
	var chunk_origin: Vector3 = chunk["origin"]
	var near_root: Spatial = chunk["lod_near"]
	var mid_root: Spatial = chunk["lod_mid"]
	var far_root: Spatial = chunk["far_root"]
	var buildings: Array = chunk["buildings"]

	# LOD1: merge proxy boxes by building style into one draw per style.
	var proxy_tools: Dictionary = {}
	for building in buildings:
		var kind := str(building["kind"])
		if not proxy_tools.has(kind):
			proxy_tools[kind] = MeshUtils.new_surface_tool()
		var size: Vector3 = building["size"]
		var center: Vector3 = building["center"] - chunk_origin + Vector3(0.0, size.y * 0.5, 0.0)
		MeshUtils.add_box(proxy_tools[kind], Vector3(size.x * 0.985, size.y, size.z * 0.985), Transform(Basis.IDENTITY, center), Color(1, 1, 1, 1))
	for kind in proxy_tools.keys():
		var material := _get_proxy_material(str(kind))
		var mesh := MeshUtils.finish(proxy_tools[kind], material, true)
		if mesh == null:
			continue
		var proxy_instance := MeshInstance.new()
		proxy_instance.name = "Proxy_" + str(kind)
		proxy_instance.mesh = mesh
		proxy_instance.material_override = material
		proxy_instance.cast_shadow = 0
		mid_root.add_child(proxy_instance)
		_stats["merged_proxy_meshes"] += 1

	# LOD2: billboard impostors with generated facade textures.
	var far_nodes: Array = []
	for building in buildings:
		var size: Vector3 = building["size"]
		var kind := str(building["kind"])
		var variant: int = int(building["seed"]) % 4
		var sprite := Sprite3D.new()
		sprite.name = "Impostor_%03d" % int(building["seed"])
		sprite.texture = _get_facade_texture(kind, variant)
		sprite.billboard = SpatialMaterial.BILLBOARD_ENABLED
		sprite.shaded = true
		sprite.double_sided = true
		sprite.pixel_size = 1.0 / 64.0
		sprite.scale = Vector3(size.x, size.y * 0.5, 1.0)
		sprite.translation = building["center"] - chunk_origin + Vector3(0.0, size.y * 0.5, 0.0)
		sprite.visible = false
		far_root.add_child(sprite)
		far_nodes.append(sprite)
		_stats["impostors"] += 1

	mid_root.visible = false
	chunk["lod_far"] = far_nodes
	chunk["occluder"] = chunk["aabb"]
	chunk["lod_near"] = near_root
	chunk["lod_mid"] = mid_root
	chunk["root"] = chunk["root"]
	_stats["chunks"] += 1
	if is_instance_valid(_performance):
		_performance.register_chunk(chunk)


func _facade_base_color(kind: String) -> Color:
	match kind:
		"tower":
			return Color(0.36, 0.42, 0.52)
		"low":
			return Color(0.48, 0.30, 0.22)
		"coast":
			return Color(0.58, 0.54, 0.46)
		"park":
			return Color(0.42, 0.48, 0.38)
		"transit":
			return Color(0.38, 0.44, 0.50)
		_:
			return Color(0.46, 0.40, 0.34)


func _facade_accent_color(kind: String, variant: int) -> Color:
	var accents := [
		Color(0.62, 0.20, 0.16),
		Color(0.16, 0.38, 0.46),
		Color(0.72, 0.52, 0.18),
		Color(0.22, 0.42, 0.26)
	]
	var base: Color = accents[(variant + kind.length()) % accents.size()]
	return base


func _hash01(x: int, y: int, seed_value: int) -> float:
	var value: int = (x * 374761393 + y * 668265263 + seed_value * 1442695041) & 0x7fffffff
	value = (value ^ (value >> 13)) * 1274126177
	value = (value ^ (value >> 16)) & 0x7fffffff
	return float(value % 10000) / 10000.0


func _get_facade_texture(kind: String, variant: int) -> ImageTexture:
	# Procedural facade texture: masonry base, window frames, lit windows,
	# ground-floor shop fronts and a roof parapet. Used by LOD1 proxies and
	# LOD2 billboard impostors.
	var key := kind + "|" + str(variant)
	if _facade_textures.has(key):
		return _facade_textures[key]
	var base := _facade_base_color(kind)
	base = base.lightened(float(variant) * 0.06)
	var accent := _facade_accent_color(kind, variant)
	var seed_value: int = kind.length() * 131 + variant * 977 + 17
	var wide := 64
	var tall := 128
	var image := Image.new()
	image.create(wide, tall, false, Image.FORMAT_RGB8)
	image.lock()

	# 1. Masonry base: staggered brick courses with colour noise.
	for y in range(tall):
		for x in range(wide):
			var row := int(y / 4)
			var shifted_x := x + (row % 2) * 4
			var mortar := (y % 4 == 0) or (shifted_x % 8 == 0)
			var shade := 0.93 + (_hash01(x, y, seed_value) - 0.5) * 0.16
			if mortar:
				shade -= 0.20
			var brick := _hash01(int(shifted_x / 8), row, seed_value + 5)
			shade *= 0.94 + brick * 0.12
			image.set_pixel(x, y, Color(base.r * shade, base.g * shade, base.b * shade))

	# 2. Roof parapet band.
	var trim := base.darkened(0.34)
	image.fill_rect(Rect2(0, 0, wide, 5), trim)
	image.fill_rect(Rect2(0, 5, wide, 1), base.lightened(0.16))

	# 3. Window grid: 13 floors, 5 windows per floor.
	var frame := base.lightened(0.20)
	var glass_dark := Color(0.07, 0.10, 0.16)
	var glass_sky := Color(0.24, 0.36, 0.52)
	var lit_warm := Color(1.0, 0.82, 0.50)
	var lit_cool := Color(0.74, 0.86, 0.96)
	var floors := 13
	for floor_index in range(floors):
		var floor_y := 8 + floor_index * 8
		# Floor separation ledge.
		image.fill_rect(Rect2(0, floor_y - 1, wide, 1), base.darkened(0.22))
		for column in range(5):
			var window_x := 5 + column * 12
			var window_y := floor_y + 2
			# Frame and sill.
			image.fill_rect(Rect2(window_x - 1, window_y - 1, 9, 7), frame)
			image.fill_rect(Rect2(window_x - 1, window_y + 5, 9, 1), base.darkened(0.38))
			# Glass. Some windows are lit, some reflect the sky.
			var roll := _hash01(column, floor_index, seed_value + 9)
			var shade := 0.75 + _hash01(column, floor_index, seed_value + 13) * 0.35
			var glass := glass_dark
			if roll < 0.24:
				glass = lit_warm
			elif roll < 0.36:
				glass = lit_cool
			elif roll < 0.62:
				glass = glass_sky
			glass = Color(min(glass.r * shade, 1.0), min(glass.g * shade, 1.0), min(glass.b * shade, 1.0))
			image.fill_rect(Rect2(window_x, window_y, 7, 5), glass)
			# Window mullion and lower reflection.
			image.fill_rect(Rect2(window_x + 3, window_y, 1, 5), frame.darkened(0.25))
			image.fill_rect(Rect2(window_x, window_y + 1, 7, 1), glass.lightened(0.18))

	# 4. Ground floor: shop awning, storefront glass and door.
	image.fill_rect(Rect2(0, 115, wide, 1), base.darkened(0.30))
	image.fill_rect(Rect2(2, 114, wide - 4, 4), accent)
	for stripe in range(2, wide - 2, 8):
		image.fill_rect(Rect2(stripe, 114, 4, 4), accent.lightened(0.28))
	image.fill_rect(Rect2(4, 120, 24, 6), glass_sky.darkened(0.25))
	image.fill_rect(Rect2(36, 120, 24, 6), glass_sky.darkened(0.25))
	image.fill_rect(Rect2(29, 119, 7, 8), base.darkened(0.45))
	image.fill_rect(Rect2(31, 120, 3, 4), glass_dark)
	image.fill_rect(Rect2(0, 127, wide, 1), base.darkened(0.45))
	image.unlock()

	var texture := ImageTexture.new()
	texture.create_from_image(image)
	_facade_textures[key] = texture
	_stats["impostor_textures"] += 1
	return texture


func _get_proxy_material(kind: String) -> SpatialMaterial:
	if _proxy_materials.has(kind):
		return _proxy_materials[kind]
	var material := SpatialMaterial.new()
	material.albedo_color = Color(1, 1, 1)
	material.albedo_texture = _get_facade_texture(kind, 0)
	material.flags_albedo_tex_force_srgb = true
	material.roughness = 0.92
	material.metallic = 0.0
	material.emission_enabled = false
	_proxy_materials[kind] = material
	return material


func _build_kit_sidewalks() -> void:
	var path := "res://assets/city_kit/Sidewalk_Straight_3m.gltf"
	if not ResourceLoader.exists(path):
		return
	var resource = load(path)
	if not (resource is PackedScene):
		return
	var sidewalk_scene := resource as PackedScene
	for district in _districts:
		var center: Vector3 = district["center"]
		for offset in [
			Vector3(-12.0, 0.0, -9.0),
			Vector3(12.0, 0.0, -9.0),
			Vector3(-12.0, 0.0, 9.0),
			Vector3(12.0, 0.0, 9.0)
		]:
			var sidewalk := sidewalk_scene.instance() as Spatial
			if is_instance_valid(sidewalk):
				sidewalk.translation = center + offset
				sidewalk.add_to_group("city_sidewalk")
				city.add_child(sidewalk)


func _build_district_landmarks() -> void:
	for district in _districts:
		var center: Vector3 = district["center"]
		var label := WorldLabel.create(
			str(district["name"]),
			44,
			Color(0.66, 0.93, 1.0, 0.78),
			Color(0.02, 0.05, 0.08, 0.65),
			0.014,
			8,
			false,
			0.0
		)
		label.name = "District_" + str(district["name"]).replace(" ", "_")
		label.translation = center + Vector3(0.0, 38.0, 0.0)
		city.add_child(label)
		_add_district_marker(center, str(district["kind"]))


func _add_district_marker(center: Vector3, kind: String) -> void:
	var base := MeshInstance.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.8
	mesh.bottom_radius = 2.2
	mesh.height = 0.35
	mesh.radial_segments = 14
	mesh.rings = 1
	base.mesh = mesh
	base.translation = center + Vector3(0.0, 0.2, 0.0)
	var color := Color(0.08, 0.55, 0.72) if kind == "coast" else Color(0.16, 0.42, 0.3)
	base.material_override = MeshUtils.make_standard_material(color, 0.65, 0.25)
	city.add_child(base)


func _build_street_furniture() -> void:
	# Lamps sit on the sidewalks of every road. Four MultiMesh draws hold all
	# fixtures; only every third lamp gets a light node to keep the light
	# count low on low-end GPUs.
	var base_transforms: Array = []
	var pole_transforms: Array = []
	var arm_transforms: Array = []
	var head_transforms: Array = []
	var lamp_index := 0
	for road_coordinate in GameConstants.ROAD_COORDS:
		for along in GameConstants.BLOCK_CENTERS:
			for side in [-1.0, 1.0]:
				var lamp_position := Vector3(float(road_coordinate) + LAMP_OFFSET * side, 0.0, float(along))
				base_transforms.append(Transform(Basis.IDENTITY, lamp_position + Vector3(0.0, 0.25, 0.0)))
				pole_transforms.append(Transform(Basis.IDENTITY, lamp_position + Vector3(0.0, 3.2, 0.0)))
				arm_transforms.append(Transform(Basis.IDENTITY, lamp_position + Vector3(0.85 * side, 6.15, 0.0)))
				head_transforms.append(Transform(Basis.IDENTITY, lamp_position + Vector3(1.6 * side, 6.04, 0.0)))
				if lamp_index % 3 == 0:
					_add_lamp_light(lamp_position + Vector3(1.6 * side, 5.8, 0.0))
					_stats["lamp_lights"] += 1
				_stats["lamp_fixtures"] += 1
				lamp_index += 1
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.22
	base_mesh.bottom_radius = 0.30
	base_mesh.height = 0.5
	base_mesh.radial_segments = 8
	base_mesh.rings = 1
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.075
	pole_mesh.bottom_radius = 0.11
	pole_mesh.height = 6.0
	pole_mesh.radial_segments = 8
	pole_mesh.rings = 1
	var arm_mesh := CubeMesh.new()
	arm_mesh.size = Vector3(1.8, 0.10, 0.10)
	var head_mesh := CubeMesh.new()
	head_mesh.size = Vector3(0.7, 0.12, 0.34)
	var pole_material := MeshUtils.make_standard_material(Color(0.12, 0.13, 0.15), 0.35, 0.65)
	var head_material := MeshUtils.make_standard_material(Color(1.0, 0.9, 0.72), 0.4, 0.0)
	head_material.emission_enabled = true
	head_material.emission = Color(1.0, 0.78, 0.48)
	head_material.emission_energy = 4.5
	_add_multimesh_mesh(base_transforms, base_mesh, pole_material, "StreetLampBases")
	_add_multimesh_mesh(pole_transforms, pole_mesh, pole_material, "StreetLampPoles")
	_add_multimesh_mesh(arm_transforms, arm_mesh, pole_material, "StreetLampArms")
	_add_multimesh_mesh(head_transforms, head_mesh, head_material, "StreetLampHeads")

	# 10 palms stand inside Central Park, clear of the paths and roads.
	var palm_offsets = [
		Vector3(-11.0, 0.0, -11.0), Vector3(-11.0, 0.0, -5.0),
		Vector3(11.0, 0.0, -11.0), Vector3(11.0, 0.0, -5.0),
		Vector3(-11.0, 0.0, 5.0), Vector3(-11.0, 0.0, 11.0),
		Vector3(11.0, 0.0, 5.0), Vector3(11.0, 0.0, 11.0),
		Vector3(-5.0, 0.0, -11.0), Vector3(5.0, 0.0, 11.0)
	]
	var trunk_transforms: Array = []
	var leaf_transforms: Array = []
	for offset in palm_offsets:
		var palm_position: Vector3 = GameConstants.PARK_BLOCK_CENTER + offset
		trunk_transforms.append(Transform(Basis.IDENTITY, palm_position + Vector3.UP * 2.0))
		for leaf_index in range(5):
			var angle := TAU * float(leaf_index) / 5.0
			var leaf_basis := Basis(Vector3(0, 1, 0), angle) * Basis(Vector3(0, 0, 1), -0.25)
			leaf_transforms.append(Transform(leaf_basis, palm_position + Vector3(cos(angle) * 1.1, 4.0, sin(angle) * 1.1)))
	var trunk_mesh := CubeMesh.new()
	trunk_mesh.size = Vector3(0.35, 4.0, 0.35)
	var leaf_mesh := CubeMesh.new()
	leaf_mesh.size = Vector3(0.35, 0.12, 2.8)
	var trunk_material := MeshUtils.make_standard_material(Color(0.38, 0.25, 0.13), 0.95, 0.0)
	var leaf_material := MeshUtils.make_standard_material(Color(0.12, 0.34, 0.16), 0.9, 0.0)
	_add_multimesh_mesh(trunk_transforms, trunk_mesh, trunk_material, "PalmTrunks")
	_add_multimesh_mesh(leaf_transforms, leaf_mesh, leaf_material, "PalmLeaves")
	_stats["park_trees"] = palm_offsets.size() + 16

func _add_lamp_light(light_position: Vector3) -> void:
	var bulb := OmniLight.new()
	bulb.translation = light_position
	bulb.light_color = Color(1.0, 0.78, 0.52)
	bulb.light_energy = 1.6
	bulb.light_specular = 0.6
	bulb.omni_range = 13.0
	bulb.omni_attenuation = 1.4
	bulb.shadow_enabled = false
	bulb.add_to_group("cullable_light")
	city.add_child(bulb)
	_stats["lamp_lights"] += 1


func _build_outer_greenbelt() -> void:
	# Tree belt on the grass north of the city. X positions use block centres,
	# so no tree stands on a road.
	var trunk_transforms: Array = []
	var crown_transforms: Array = []
	for row in range(3):
		for block_x in GameConstants.BLOCK_CENTERS:
			var base_position := Vector3(float(block_x), 0.0, 162.0 + float(row) * 15.0)
			for offset in [Vector3.ZERO, Vector3(4.0, 0.0, 2.0), Vector3(-3.0, 0.0, 4.0)]:
				var p: Vector3 = base_position + offset
				trunk_transforms.append(Transform(Basis.IDENTITY, p + Vector3.UP * 1.8))
				crown_transforms.append(Transform(Basis.IDENTITY, p + Vector3.UP * 4.0))
	var trunk_mesh := CubeMesh.new()
	trunk_mesh.size = Vector3(0.35, 3.6, 0.35)
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.0
	crown_mesh.height = 3.5
	crown_mesh.radial_segments = 10
	crown_mesh.rings = 5
	_add_multimesh_mesh(trunk_transforms, trunk_mesh, MeshUtils.make_standard_material(Color(0.34, 0.22, 0.12), 0.95, 0.0), "GreenbeltTrunks")
	_add_multimesh_mesh(crown_transforms, crown_mesh, MeshUtils.make_standard_material(Color(0.12, 0.32, 0.16), 0.95, 0.0), "GreenbeltCrowns")

func _add_multimesh_mesh(transforms: Array, mesh: Mesh, material: Material, node_name: String) -> void:
	if transforms.empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = material
	var placed_positions: Array = []
	for xform in transforms:
		placed_positions.append(xform.origin)
	instance.set_meta("world_positions", placed_positions)
	city.add_child(instance)

func _collect_mesh_instances(node: Node, result: Array) -> Array:
	for child in node.get_children():
		if child is MeshInstance:
			result.append(child)
		_collect_mesh_instances(child, result)
	return result
