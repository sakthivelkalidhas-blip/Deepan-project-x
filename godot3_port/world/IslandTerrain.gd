extends Spatial
class_name IslandTerrain

# Two-island procedural terrain: about 36 km2 of land (two 4.2 km islands)
# separated by a sea channel. Height comes from seeded OpenSimplexNoise and
# the land is split into 420 m streamed tiles: only tiles near the camera are
# built, and far tiles are freed. The main island has a flat plateau that
# holds the city and the rural fields; the second island is natural land.

const TILE_SIZE: float = 420.0
const TILES_PER_SIDE: int = 10
const TILE_SEGMENTS: int = 8
const ISLAND_SIZE: float = 4200.0
const ISLAND_HALF: float = 2100.0
const SEA_DEPTH: float = -6.0
const WATER_Y: float = -0.8
const FLAT_RADIUS: float = 370.0
const FLAT_BLEND_END: float = 700.0

var stream_radius: float = 1100.0
var tiles_per_frame: int = 2

var _noise: OpenSimplexNoise
var _islands: Array = []
var _material: SpatialMaterial
var _ocean_material: ShaderMaterial
var _active_tiles: Dictionary = {}
var _pending: Array = []
var _update_timer: float = 0.0
var _material_cache: Dictionary = {}
var _stats: Dictionary = {}


func _ready() -> void:
	add_to_group("graphics_terrain")
	_noise = OpenSimplexNoise.new()
	_noise.seed = WorldSeedUtil.stream_seed("island_terrain")
	_noise.octaves = 3
	_noise.period = 620.0
	_noise.persistence = 0.5
	_noise.lacunarity = 2.0
	_islands = [
		{"id": "A", "center": GameConstants.ISLAND_A_CENTER, "flat_radius": FLAT_RADIUS},
		{"id": "B", "center": GameConstants.ISLAND_B_CENTER, "flat_radius": 0.0},
	]
	_material = MeshUtils.make_vertex_color_material(1.0, 0.0)
	_material.flags_unshaded = false
	_build_ocean()
	_stats = {
		"islands": 2,
		"land_area_km2": 35.28,
		"tiles_total": 2 * TILES_PER_SIDE * TILES_PER_SIDE,
		"tiles_active": 0,
		"tiles_built": 0,
		"tiles_pending": 0,
		"stream_radius": stream_radius,
	}
	var graphics := get_node_or_null("/root/GraphicsManager")
	if is_instance_valid(graphics) and graphics.has_signal("graphics_changed"):
		if not graphics.is_connected("graphics_changed", self, "apply_graphics_preset"):
			graphics.connect("graphics_changed", self, "apply_graphics_preset")
		apply_graphics_preset(str(graphics.get("preset")))
	_refresh_streaming()


func apply_graphics_preset(preset: String) -> void:
	var graphics := get_node_or_null("/root/GraphicsManager")
	if is_instance_valid(graphics) and graphics.has_method("get_profile"):
		var profile: Dictionary = graphics.call("get_profile", preset)
		stream_radius = float(profile.get("terrain_radius", stream_radius))
		tiles_per_frame = int(profile.get("terrain_tiles", tiles_per_frame))
	if is_instance_valid(_ocean_material):
		var low: bool = preset == "Low"
		_ocean_material.set_shader_param("wave_strength", 0.35 if low else 1.0)
		_ocean_material.set_shader_param("wave_height", 0.06 if low else 0.16)
	_update_timer = 0.0


func get_height(x: float, z: float) -> float:
	for island in _islands:
		var center: Vector3 = island["center"]
		var dx: float = x - center.x
		var dz: float = z - center.z
		if abs(dx) > ISLAND_HALF + 40.0 or abs(dz) > ISLAND_HALF + 40.0:
			continue
		var q: float = max(abs(dx), abs(dz)) / ISLAND_HALF
		q += _noise.get_noise_2d(x * 0.22 + 137.0, z * 0.22 - 71.0) * 0.05
		if q >= 0.97:
			return SEA_DEPTH
		var edge: float = 1.0 - smoothstep(0.68, 0.97, q)
		var hills: float = (_noise.get_noise_2d(x, z) * 0.5 + 0.5) * 32.0 + 2.0
		var height: float = hills * edge - (1.0 - edge) * 5.0
		var flat_radius: float = float(island["flat_radius"])
		if flat_radius > 0.0:
			var distance: float = sqrt(dx * dx + dz * dz)
			var blend: float = smoothstep(flat_radius, FLAT_BLEND_END, distance)
			if hill_noise_muted(distance):
				blend = 0.0
			height = lerp(-0.06, height, blend)
		return height
	return SEA_DEPTH


func hill_noise_muted(distance: float) -> bool:
	return distance <= FLAT_RADIUS


func get_stats() -> Dictionary:
	_stats["tiles_active"] = _active_tiles.size()
	_stats["tiles_pending"] = _pending.size()
	_stats["stream_radius"] = stream_radius
	return _stats.duplicate()


func _process(delta: float) -> void:
	_update_timer -= delta
	if _update_timer <= 0.0:
		_update_timer = 0.25
		_refresh_streaming()
	var built := 0
	while not _pending.empty() and built < max(tiles_per_frame, 1):
		var entry: Dictionary = _pending.pop_front()
		var key := str(entry["key"])
		if _active_tiles.has(key):
			continue
		_build_tile(entry)
		built += 1
	if built > 0:
		_stats["tiles_active"] = _active_tiles.size()
		_stats["tiles_pending"] = _pending.size()


func _get_focus_position() -> Vector3:
	var viewport := get_viewport()
	if viewport != null:
		var camera := viewport.get_camera()
		if camera != null and is_instance_valid(camera):
			return camera.global_transform.origin
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group("player")
		if not players.empty():
			return (players[0] as Spatial).global_transform.origin
	return Vector3.ZERO


func _refresh_streaming() -> void:
	var focus := _get_focus_position()
	var wanted: Dictionary = {}
	for island_index in range(_islands.size()):
		var island: Dictionary = _islands[island_index]
		var center: Vector3 = island["center"]
		for tz in range(TILES_PER_SIDE):
			for tx in range(TILES_PER_SIDE):
				var tile_center := Vector3(
					center.x - ISLAND_HALF + (float(tx) + 0.5) * TILE_SIZE,
					0.0,
					center.z - ISLAND_HALF + (float(tz) + 0.5) * TILE_SIZE
				)
				var distance: float = Vector2(tile_center.x - focus.x, tile_center.z - focus.z).length()
				if distance <= stream_radius + TILE_SIZE * 0.71:
					var key := "%d_%d_%d" % [island_index, tx, tz]
					wanted[key] = true
					if not _active_tiles.has(key) and not _is_pending(key):
						_pending.append({
							"key": key,
							"island": island_index,
							"tx": tx,
							"tz": tz,
						})
	for key in _active_tiles.keys():
		var node = _active_tiles[key]
		if not wanted.has(key):
			if node != null and is_instance_valid(node):
				node.queue_free()
			_active_tiles.erase(key)
	if not _pending.empty():
		_stats["tiles_pending"] = _pending.size()
		_stats["tiles_active"] = _active_tiles.size()


func _is_pending(key: String) -> bool:
	for entry in _pending:
		if str(entry["key"]) == key:
			return true
	return false


func _build_tile(entry: Dictionary) -> void:
	var key := str(entry["key"])
	var island: Dictionary = _islands[int(entry["island"])]
	var center: Vector3 = island["center"]
	var tx: int = int(entry["tx"])
	var tz: int = int(entry["tz"])
	var x0: float = center.x - ISLAND_HALF + float(tx) * TILE_SIZE
	var z0: float = center.z - ISLAND_HALF + float(tz) * TILE_SIZE
	var step: float = TILE_SIZE / float(TILE_SEGMENTS)
	var heights: Array = []
	for iz in range(TILE_SEGMENTS + 1):
		var row: Array = []
		for ix in range(TILE_SEGMENTS + 1):
			row.append(get_height(x0 + float(ix) * step, z0 + float(iz) * step))
		heights.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(TILE_SEGMENTS):
		for ix in range(TILE_SEGMENTS):
			var heights_quad: Array = [
				float(heights[iz][ix]),
				float(heights[iz + 1][ix]),
				float(heights[iz + 1][ix + 1]),
				float(heights[iz][ix + 1]),
			]
			# Skip quads that are fully under the sea and far below the water.
			if heights_quad[0] < SEA_DEPTH + 0.5 and heights_quad[1] < SEA_DEPTH + 0.5 and heights_quad[2] < SEA_DEPTH + 0.5 and heights_quad[3] < SEA_DEPTH + 0.5:
				continue
			var x_a: float = x0 + float(ix) * step
			var x_b: float = x_a + step
			var z_a: float = z0 + float(iz) * step
			var z_b: float = z_a + step
			var p00 := Vector3(x_a, heights_quad[0], z_a)
			var p01 := Vector3(x_a, heights_quad[1], z_b)
			var p11 := Vector3(x_b, heights_quad[2], z_b)
			var p10 := Vector3(x_b, heights_quad[3], z_a)
			_add_terrain_vertex(st, p00, step)
			_add_terrain_vertex(st, p01, step)
			_add_terrain_vertex(st, p11, step)
			_add_terrain_vertex(st, p00, step)
			_add_terrain_vertex(st, p11, step)
			_add_terrain_vertex(st, p10, step)
	var mesh: ArrayMesh = st.commit()
	if mesh == null:
		return
	var instance := MeshInstance.new()
	instance.name = "TerrainTile_" + key
	instance.mesh = mesh
	instance.material_override = _material
	instance.cast_shadow = 0
	add_child(instance)
	_active_tiles[key] = instance
	_stats["tiles_built"] = int(_stats.get("tiles_built", 0)) + 1


func _add_terrain_vertex(st: SurfaceTool, point: Vector3, step: float) -> void:
	var left: float = get_height(point.x - step, point.z)
	var right: float = get_height(point.x + step, point.z)
	var up: float = get_height(point.x, point.z + step)
	var down: float = get_height(point.x, point.z - step)
	var normal := Vector3(left - right, 2.0 * step, up - down).normalized()
	st.add_normal(normal)
	st.add_uv(Vector2(point.x * 0.01, point.z * 0.01))
	st.add_color(_terrain_color(point.y, point.x, point.z))
	st.add_vertex(MeshUtils.quantize_position(point))


func _terrain_color(height: float, x: float, z: float) -> Color:
	var shade: float = 0.9 + _noise.get_noise_2d(x * 2.1 + 400.0, z * 2.1 - 250.0) * 0.1
	if height < 0.8:
		return Color(0.72 * shade, 0.65 * shade, 0.48 * shade)
	if height > 20.0:
		var rock_mix: float = clamp((height - 20.0) / 14.0, 0.0, 1.0)
		var grass := Color(0.20, 0.36, 0.19)
		var rock := Color(0.44, 0.42, 0.39)
		return Color(lerp(grass.r, rock.r, rock_mix) * shade, lerp(grass.g, rock.g, rock_mix) * shade, lerp(grass.b, rock.b, rock_mix) * shade)
	return Color(0.21 * shade, 0.38 * shade, 0.20 * shade)


func _build_ocean() -> void:
	var water := MeshInstance.new()
	water.name = "Ocean"
	water.add_to_group("graphics_water")
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000.0, 5000.0)
	plane.subdivide_width = 48
	plane.subdivide_depth = 24
	water.mesh = plane
	water.translation = Vector3(2375.0, WATER_Y, 300.0)
	water.cast_shadow = 0
	var shader_path := "res://world/water.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader = load(shader_path)
		if shader is Shader:
			_ocean_material = ShaderMaterial.new()
			_ocean_material.shader = shader
			water.material_override = _ocean_material
	if water.material_override == null:
		water.material_override = MeshUtils.make_standard_material(Color(0.04, 0.32, 0.48), 0.08, 0.4)
	add_child(water)
