extends SceneTree

# Checks the procedural world systems:
#  - seeded generation is repeatable and seed-sensitive
#  - buildings stand on the ground and stay inside blocks (clear of roads)
#  - park trees, palms and greenbelt trees stay off roads
#  - road grid symmetry and building colliders
#  - two-island terrain area and streamed tiles
#  - three graphics levels Low / Medium / High and their targets

var _failures: Array = []
var _world_seed: Node


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		push_error("World check failed: " + message)


func _finish() -> void:
	if _failures.empty():
		print("Godot 3.6.3 world check passed")
		quit(0)
	else:
		print("Godot 3.6.3 world check FAILED: ", _failures.size(), " problem(s)")
		for message in _failures:
			print("  - ", message)
		quit(1)


func _wait(frames: int) -> void:
	for _i in range(frames):
		yield(self, "idle_frame")


func _find_named(node: Node, wanted_name: String) -> Node:
	if node.name == wanted_name:
		return node
	for child in node.get_children():
		var found := _find_named(child, wanted_name)
		if found != null:
			return found
	return null


func _collect_mesh_instances(node: Node, result: Array) -> void:
	if node is MeshInstance:
		result.append(node)
	for child in node.get_children():
		_collect_mesh_instances(child, result)


func _build_city(seed_value: int) -> Dictionary:
	_world_seed.set_seed(seed_value)
	var owner := Spatial.new()
	owner.name = "TestCity"
	root.add_child(owner)
	var environment_manager = EnvironmentManager.new(owner)
	environment_manager.build()
	var manager = ChunkManager.new(owner)
	manager.build()
	var stats: Dictionary = manager.get_generation_stats()
	var records: Array = []
	for key in manager._chunks.keys():
		var chunk: Dictionary = manager._chunks[key]
		for building in chunk["buildings"]:
			var center: Vector3 = building["center"]
			var size: Vector3 = building["size"]
			records.append("%.2f,%.2f,%.2f,%.2f,%.2f,%s" % [center.x, center.z, size.x, size.z, size.y, str(building["kind"])])
	records.sort()
	var geometry_errors: Array = []
	var mesh_bottom_min := INF
	var mesh_bottom_max := -INF
	for key in manager._chunks.keys():
		var chunk: Dictionary = manager._chunks[key]
		for building in chunk["buildings"]:
			var center: Vector3 = building["center"]
			var size: Vector3 = building["size"]
			var footprint := Vector2(size.x, size.z)
			if RoadGraph.is_blocked_for_box(center, footprint, 0.0):
				geometry_errors.append("Building at %.1f,%.1f overlaps a road" % [center.x, center.z])
			if not RoadGraph.is_inside_block(center, footprint, 0.0):
				geometry_errors.append("Building at %.1f,%.1f leaves its block" % [center.x, center.z])
		var near_root = chunk.get("lod_near")
		if near_root != null and is_instance_valid(near_root):
			var meshes: Array = []
			_collect_mesh_instances(near_root, meshes)
			for mesh_node in meshes:
				var mesh_instance := mesh_node as MeshInstance
				if mesh_instance.mesh == null:
					continue
				var world_box: AABB = mesh_instance.global_transform.xform(mesh_instance.get_aabb())
				mesh_bottom_min = min(mesh_bottom_min, world_box.position.y)
				mesh_bottom_max = max(mesh_bottom_max, world_box.position.y)
	# Park trees, palms and greenbelt trees must not stand on a road.
	var tree_groups := ["ParkTreeTrunks", "PalmTrunks", "GreenbeltTrunks"]
	for group_name in tree_groups:
		var multimesh_node = _find_named(owner, group_name)
		if multimesh_node == null:
			geometry_errors.append("Missing tree batch " + group_name)
			continue
		var placed_positions: Array = multimesh_node.get_meta("world_positions", [])
		if placed_positions.empty():
			geometry_errors.append("Tree batch %s has no placement record" % group_name)
		for placed in placed_positions:
			var tree_position: Vector3 = placed
			if RoadGraph.is_on_road(tree_position.x, tree_position.z, 0.5):
				geometry_errors.append("Tree in %s stands on a road at %.1f,%.1f" % [group_name, tree_position.x, tree_position.z])
	# Park trees and palms must stay inside the park block.
	for group_name in ["ParkTreeTrunks", "PalmTrunks"]:
		var multimesh_node = _find_named(owner, group_name)
		if multimesh_node == null:
			continue
		var placed_positions: Array = multimesh_node.get_meta("world_positions", [])
		for placed in placed_positions:
			var tree_position: Vector3 = placed
			var offset_x: float = abs(tree_position.x - GameConstants.PARK_BLOCK_CENTER.x)
			var offset_z: float = abs(tree_position.z - GameConstants.PARK_BLOCK_CENTER.z)
			if offset_x > 14.4 or offset_z > 14.4:
				geometry_errors.append("Park tree in %s leaves the park at %.1f,%.1f" % [group_name, tree_position.x, tree_position.z])
	var result := {
		"snapshot": records,
		"stats": stats,
		"geometry_errors": geometry_errors,
		"mesh_bottom_min": mesh_bottom_min,
		"mesh_bottom_max": mesh_bottom_max,
	}
	root.remove_child(owner)
	owner.free()
	var performance := root.get_node_or_null("PerformanceManager")
	if is_instance_valid(performance):
		performance.clear_chunks()
	return result


func _build_traffic(seed_value: int) -> Array:
	_world_seed.set_seed(seed_value)
	var owner := Spatial.new()
	owner.name = "TestTraffic"
	root.add_child(owner)
	var manager = VehicleManager.new(owner)
	manager.build()
	var records: Array = []
	for vehicle in manager.vehicles:
		if not is_instance_valid(vehicle):
			continue
		var p: Vector3 = vehicle.global_position
		records.append("%.2f,%.2f,%.3f" % [p.x, p.z, float(vehicle.get_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0))])
	root.remove_child(owner)
	owner.free()
	return records


func _run() -> void:
	_world_seed = root.get_node_or_null("WorldSeed")
	_check(_world_seed != null, "WorldSeed autoload is missing")
	if _world_seed == null:
		_finish()
		return

	# --- Seeded city generation --------------------------------------------
	var first: Dictionary = _build_city(4242)
	var second: Dictionary = _build_city(4242)
	var other: Dictionary = _build_city(7777)
	_check(first["snapshot"] == second["snapshot"], "Same seed must generate the same city buildings")
	_check(first["snapshot"] != other["snapshot"], "Different seed must change the generated city")
	var stats: Dictionary = first["stats"]
	_check(int(stats.get("buildings", 0)) >= 20, "Expected at least 20 buildings")
	_check(int(stats.get("colliders", 0)) == int(stats.get("buildings", -1)), "Every building needs one box collider")
	_check(int(stats.get("park_trees", 0)) >= 20, "Expected park trees and palms")

	# --- Building and tree geometry ----------------------------------------
	var geometry_errors: Array = first["geometry_errors"]
	for message in geometry_errors:
		_check(false, message)
	_check(geometry_errors.empty(), "Geometry check reported problems")
	var bottom_min: float = float(first["mesh_bottom_min"])
	var bottom_max: float = float(first["mesh_bottom_max"])
	print("  building mesh bottom range: %.3f .. %.3f" % [bottom_min, bottom_max])
	_check(bottom_min > -0.25, "A building mesh sinks below the ground (min y %.3f)" % bottom_min)
	_check(bottom_max < 0.6, "A building mesh floats above the ground (max y %.3f)" % bottom_max)

	# --- Road layout --------------------------------------------------------
	_check(GameConstants.ROAD_COORDS.size() == 7, "Expected 7 roads per axis")
	_check(abs(float(GameConstants.ROAD_COORDS[0]) + float(GameConstants.ROAD_COORDS[6])) < 0.01, "Road grid must be symmetric")
	for block_value in GameConstants.BLOCK_CENTERS:
		var block_point := Vector3(float(block_value), 0.0, float(block_value))
		_check(not RoadGraph.is_on_road(block_point.x, block_point.z), "Block centre %.1f must not be on a road" % float(block_value))
	_check(abs(RoadGraph.nearest_road_coordinate(20.0) - 0.0) < 0.01, "20 must map to the road at 0")
	_check(abs(RoadGraph.nearest_road_coordinate(30.0) - 48.0) < 0.01, "30 must map to the road at 48")

	# --- Seeded traffic -----------------------------------------------------
	var traffic_a: Array = _build_traffic(4242)
	var traffic_b: Array = _build_traffic(4242)
	_check(traffic_a == traffic_b, "Same seed must generate the same traffic")
	_check(traffic_a.size() == 18, "Expected 18 traffic vehicles")
	_world_seed.set_seed(GameConstants.DEFAULT_WORLD_SEED)

	# --- Two-island terrain -------------------------------------------------
	var terrain := IslandTerrain.new()
	terrain.name = "TestIslandTerrain"
	root.add_child(terrain)
	yield(_wait(8), "completed")
	var terrain_stats: Dictionary = terrain.get_stats()
	_check(int(terrain_stats.get("islands", 0)) == 2, "Terrain must have two islands")
	var area_km2: float = float(terrain_stats.get("land_area_km2", 0.0))
	_check(area_km2 >= 34.0 and area_km2 <= 38.0, "Land area must be about 36 km2 (got %.2f)" % area_km2)
	_check(int(terrain_stats.get("tiles_active", 0)) > 0, "Terrain streamer must build tiles near the camera")
	_check(int(terrain_stats.get("tiles_active", 0)) < int(terrain_stats.get("tiles_total", 0)), "Terrain streamer must not build every tile")
	_check(terrain.get_height(0.0, 0.0) < 0.2 and terrain.get_height(0.0, 0.0) > -1.0, "City plateau must be flat")
	_check(terrain.get_height(GameConstants.ISLAND_B_CENTER.x, GameConstants.ISLAND_B_CENTER.z) > 1.0, "Second island must rise above the sea")
	_check(terrain.get_height(2400.0, 0.0) <= -5.0, "Sea channel must lie between the islands")
	terrain.queue_free()
	yield(_wait(2), "completed")

	# --- Graphics levels ----------------------------------------------------
	var graphics := root.get_node_or_null("GraphicsManager")
	_check(graphics != null, "GraphicsManager autoload is missing")
	if graphics != null:
		var original_preset: String = str(graphics.preset)
		_check(graphics.PRESETS == ["Low", "Medium", "High"], "Graphics presets must be Low, Medium, High")
		_check(str(graphics.call("normalize_preset", "Balanced")) == "Medium", "Balanced must map to Medium")
		_check(str(graphics.call("normalize_preset", "Ultra")) == "High", "Ultra must map to High")
		var low_profile: Dictionary = graphics.get_profile("Low")
		var medium_profile: Dictionary = graphics.get_profile("Medium")
		var high_profile: Dictionary = graphics.get_profile("High")
		_check(float(low_profile["scale"]) < float(medium_profile["scale"]) and float(medium_profile["scale"]) < float(high_profile["scale"]), "Resolution scale must rise from Low to Medium to High")
		_check(bool(low_profile["shadows"]) == false and bool(medium_profile["shadows"]) and bool(high_profile["shadows"]), "Shadows: off on Low, on for Medium and High")
		_check(int(low_profile["msaa"]) == 0 and int(medium_profile["msaa"]) == 1 and int(high_profile["msaa"]) == 2, "MSAA must be 0 / 1 / 2")
		var low_text: String = str(graphics.call("get_preset_description", "Low")).to_lower()
		_check(low_text.find("redmi 10") >= 0 and low_text.find("vostro 1540") >= 0, "Low description must name Redmi 10 and Vostro 1540")
		var medium_text: String = str(graphics.call("get_preset_description", "Medium")).to_lower()
		_check(medium_text.find("medium") >= 0 and medium_text.find("laptops") >= 0, "Medium description must name mid-range hardware")
		var high_text: String = str(graphics.call("get_preset_description", "High")).to_lower()
		_check(high_text.find("high") >= 0 and (high_text.find("ultra") >= 0 or high_text.find("flagship") >= 0), "High description must name high-end hardware")
		graphics.set_preset("Low")
		var performance := root.get_node_or_null("PerformanceManager")
		var low_far: float = float(performance.lod_distances[1])
		_check(str(graphics.preset) == "Low", "Graphics preset must switch to Low")
		graphics.set_preset("Medium")
		var medium_far: float = float(performance.lod_distances[1])
		_check(str(graphics.preset) == "Medium", "Graphics preset must switch to Medium")
		graphics.set_preset("High")
		var high_far: float = float(performance.lod_distances[1])
		_check(str(graphics.preset) == "High", "Graphics preset must switch to High")
		_check(low_far < medium_far and medium_far < high_far, "Far LOD distance must rise from Low to Medium to High")
		graphics.set_preset(original_preset)
		_check(str(graphics.preset) == original_preset, "Graphics preset must be restored")

	print("  city buildings: ", stats.get("buildings"), ", chunks: ", stats.get("chunks"), ", colliders: ", stats.get("colliders"))
	print("  terrain: ", terrain_stats)
	_finish()
