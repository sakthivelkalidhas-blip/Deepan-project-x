extends SceneTree

# Verifies the Godot 3.6.3 performance systems on the live main scene:
# frustum culling, occlusion culling, LOD switching, billboard impostors,
# MultiMesh/draw-call batching, object pooling, mesh quantization and
# synthesized audio.

var main: Node
var world: Spatial
var performance: Node
var graphics: Node
var npc_manager: Node
var sfx: Node
var _failures: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _wait(frames: int) -> void:
	for _i in range(frames):
		yield(self, "idle_frame")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		push_error("Optimization check failed: " + message)


func _run() -> void:
	performance = root.get_node_or_null("PerformanceManager")
	graphics = root.get_node_or_null("GraphicsManager")
	npc_manager = root.get_node_or_null("NPCManager")
	sfx = root.get_node_or_null("SfxManager")
	_check(performance != null, "PerformanceManager autoload is missing")
	_check(graphics != null, "GraphicsManager autoload is missing")
	_check(npc_manager != null, "NPCManager autoload is missing")
	_check(sfx != null, "SfxManager autoload is missing")
	if not _failures.empty():
		_finish()
		return

	main = (load("res://main/Main.tscn") as PackedScene).instance()
	root.add_child(main)
	yield(_wait(8), "completed")
	world = main.get("city_world") as Spatial
	_check(world != null, "City world was not created")
	if world == null:
		_finish()
		return

	var chunk_manager = world.get("chunk_manager")
	var vehicle_manager = world.get("vehicle_manager")
	_check(chunk_manager != null, "ChunkManager was not created")
	_check(vehicle_manager != null, "VehicleManager was not created")
	if chunk_manager == null or vehicle_manager == null:
		_finish()
		return

	# --- Procedural city + LOD layers ---------------------------------------
	var chunk_stats: Dictionary = chunk_manager.get_generation_stats()
	_check(int(chunk_stats.get("buildings", 0)) >= 20, "Expected at least 20 procedural buildings")
	_check(int(chunk_stats.get("source_surfaces", 0)) > 100, "Expected imported building surfaces to be counted")
	_check(int(chunk_stats.get("merged_proxy_meshes", 0)) > 0, "Expected merged LOD1 proxy meshes")
	_check(int(chunk_stats.get("impostors", 0)) == int(chunk_stats.get("buildings", -1)), "Every building needs a billboard impostor")
	_check(int(chunk_stats.get("impostor_textures", 0)) > 0, "Expected generated impostor facade textures")
	_check(int(chunk_stats.get("chunks", 0)) == 9, "Expected 9 city chunks (3x3 grid)")
	_check(int(chunk_stats.get("lamp_lights", 0)) > 0, "Expected cullable lamp lights")

	var total_far_nodes := 0
	var billboards_ok := true
	var impostor_count := 0
	for chunk in performance.chunks:
		var far_nodes: Array = chunk.get("lod_far", [])
		total_far_nodes += far_nodes.size()
		for node in far_nodes:
			if node is Sprite3D:
				impostor_count += 1
				if node.texture == null or int(node.billboard) == 0:
					billboards_ok = false
			elif node != null:
				billboards_ok = false
	_check(total_far_nodes == int(chunk_stats.get("impostors", -1)), "Chunk LOD2 nodes must match impostor count")
	_check(impostor_count == int(chunk_stats.get("impostors", -1)), "All LOD2 impostors must be Sprite3D nodes")
	_check(billboards_ok, "Every impostor needs a billboard mode and a generated texture")

	# --- MultiMesh batching --------------------------------------------------
	var multimesh_nodes: Array = []
	_collect_multimesh(world, multimesh_nodes)
	var multimesh_instances := 0
	for node in multimesh_nodes:
		if node.multimesh != null:
			multimesh_instances += node.multimesh.instance_count
	_check(multimesh_nodes.size() >= 8, "Expected at least 8 MultiMesh batches for city props")
	_check(multimesh_instances >= 60, "Expected many instances batched into MultiMeshes")

	# --- Vehicle draw-call batching -----------------------------------------
	var vehicles: Array = vehicle_manager.vehicles
	_check(vehicles.size() == 18, "Expected 18 traffic vehicles")
	_check(vehicle_manager.get_draw_calls_per_vehicle() == 8, "Expected 8 material batches per vehicle")
	_check(vehicle_manager.get_template_count() == 4, "Expected 4 shared vehicle templates")
	if vehicles.size() >= 5:
		var car_a: Spatial = vehicles[0]
		var car_b: Spatial = vehicles[4]
		var car_a_parts := _mesh_instances(car_a)
		var car_b_parts := _mesh_instances(car_b)
		_check(car_a_parts.size() == 8, "Vehicle A must have 8 batched mesh parts (got %d)" % car_a_parts.size())
		_check(car_b_parts.size() == 8, "Vehicle B must have 8 batched mesh parts (got %d)" % car_b_parts.size())
		if car_a_parts.size() == 8 and car_b_parts.size() == 8:
			_check(car_a_parts[0].mesh == car_b_parts[0].mesh, "Vehicles of the same kind must share mesh resources")

	# --- Frustum culling, LOD switching, occlusion culling ----------------
	var camera := Camera.new()
	camera.near = 0.1
	camera.far = 800.0
	root.add_child(camera)
	camera.make_current()
	camera.translation = Vector3(76.0, 2.2, 4.0)
	camera.look_at(Vector3(-80.0, 14.0, 4.0), Vector3.UP)
	yield(_wait(2), "completed")

	var saved_enabled: bool = performance.culling_enabled
	var saved_occlusion: bool = performance.occlusion_enabled
	var saved_lod: Array = performance.lod_distances.duplicate()
	var saved_render: float = performance.render_distance
	var saved_min: float = performance.occlusion_min_distance

	performance.culling_enabled = true
	performance.occlusion_enabled = true
	performance.lod_distances = [62.0, 150.0]
	performance.render_distance = 320.0
	performance.occlusion_min_distance = 52.0
	performance.force_update()
	var street_stats: Dictionary = performance.get_stats()
	var street_total: int = (
		int(street_stats.get("visible_chunks", 0))
		+ int(street_stats.get("frustum_culled", 0))
		+ int(street_stats.get("occlusion_culled", 0))
		+ int(street_stats.get("distance_culled", 0))
	)
	_check(street_total == performance.chunks.size(), "Each chunk must be visible or culled exactly once")
	_check(int(street_stats.get("frustum_culled", 0)) > 0, "Frustum culling must reject chunks behind the street camera")
	_check(int(street_stats.get("visible_chunks", 0)) > 0, "Street camera must see at least one chunk")
	_check(int(street_stats.get("lights_total", 0)) > 0, "Expected cullable lights to be tracked")
	_check(int(street_stats.get("lights_hidden", 0)) > 0, "Expected distant cullable lights to be hidden")

	# Force near LOD everywhere.
	performance.occlusion_enabled = false
	performance.lod_distances = [500.0, 900.0]
	performance.render_distance = 1000.0
	performance.force_update()
	var near_stats: Dictionary = performance.get_stats()
	_check(int(near_stats.get("lod_near", 0)) == int(near_stats.get("visible_chunks", 0)), "All visible chunks must use LOD0 when near limits are very large")
	_check(int(near_stats.get("lod_mid", 0)) == 0 and int(near_stats.get("lod_far", 0)) == 0, "No mid/far LOD expected with very large near limits")

	# Force mid/far LOD with small near limits.
	performance.lod_distances = [1.0, 2.0]
	performance.force_update()
	var far_stats: Dictionary = performance.get_stats()
	_check(int(far_stats.get("lod_far", 0)) > 0, "Expected LOD2 impostors at far distances")
	_check(int(far_stats.get("lod_mid", 0)) + int(far_stats.get("lod_far", 0)) >= 1, "Expected LOD switching away from LOD0")
	var lod_visibility_ok := true
	for chunk in performance.chunks:
		var near_root: Spatial = chunk.get("lod_near")
		var mid_root: Spatial = chunk.get("lod_mid")
		if near_root != null and mid_root != null and near_root.visible and mid_root.visible:
			lod_visibility_ok = false
		for node in chunk.get("lod_far", []):
			if node != null and node.visible and near_root != null and near_root.visible:
				lod_visibility_ok = false
	_check(lod_visibility_ok, "Only one LOD layer may be visible per chunk")

	# Turn culling off: every chunk is shown at LOD0.
	performance.culling_enabled = false
	performance.lod_distances = [62.0, 150.0]
	performance.render_distance = 270.0
	performance.force_update()
	var disabled_stats: Dictionary = performance.get_stats()
	_check(int(disabled_stats.get("visible_chunks", 0)) == performance.chunks.size(), "Culling off must show all chunks")
	_check(int(disabled_stats.get("frustum_culled", 0)) == 0, "Culling off must not frustum-cull")

	# Deterministic occlusion test with one blocking chunk between camera and target.
	var saved_chunks: Array = performance.chunks.duplicate()
	performance.chunks = [
		{"occluder": AABB(Vector3(10.0, 0.0, -8.0), Vector3(6.0, 22.0, 16.0))},
		{"occluder": null},
	]
	var blocked_occ: bool = performance._is_chunk_occluded(
		Vector3(0.0, 2.0, 0.0),
		AABB(Vector3(30.0, 0.0, -4.0), Vector3(10.0, 14.0, 8.0)),
		1
	)
	var clear_occ: bool = performance._is_chunk_occluded(
		Vector3(0.0, 2.0, 0.0),
		AABB(Vector3(30.0, 0.0, 40.0), Vector3(10.0, 14.0, 8.0)),
		1
	)
	performance.chunks = saved_chunks
	_check(blocked_occ, "Occlusion test: target behind a blocking chunk must be occluded")
	_check(not clear_occ, "Occlusion test: unblocked target must stay visible")

	# Exercise the live occlusion path with a zero minimum distance.
	performance.culling_enabled = true
	performance.occlusion_enabled = true
	performance.occlusion_min_distance = 0.0
	performance.lod_distances = [62.0, 150.0]
	performance.render_distance = 320.0
	performance.force_update()
	var live_occ_stats: Dictionary = performance.get_stats()
	print("  live street culling stats: ", live_occ_stats)

	performance.culling_enabled = saved_enabled
	performance.occlusion_enabled = saved_occlusion
	performance.lod_distances = saved_lod
	performance.render_distance = saved_render
	performance.occlusion_min_distance = saved_min
	performance.force_update()

	# --- Object pool reuse ---------------------------------------------------
	var pool_before: Dictionary = npc_manager.get_pool_stats()
	_check(int(pool_before.get("created", 0)) == int(pool_before.get("initial_pool_size", -1)), "NPC pool must be pre-warmed to its initial size")
	_check(int(pool_before.get("available", 0)) + int(pool_before.get("in_use", 0)) == int(pool_before.get("created", -1)), "NPC pool accounting must balance")
	for _i in range(3):
		npc_manager._update_population()
	yield(_wait(4), "completed")
	var pool_after: Dictionary = npc_manager.get_pool_stats()
	print("  NPC pool stats: ", pool_after.get("created"), " created, ", pool_after.get("in_use"), " in use, ", pool_after.get("active"), " active")
	_check(int(pool_after.get("active", 0)) > 0, "NPC population should spawn pooled NPCs")
	_check(int(pool_after.get("created", -1)) == int(pool_before.get("created", -2)), "Spawning NPCs must reuse pooled objects, not allocate new ones")
	_check(int(pool_after.get("in_use", 0)) == int(pool_after.get("active", -1)), "Pool in-use count must match active NPC count")
	_check(int(pool_after.get("available", 0)) + int(pool_after.get("in_use", 0)) == int(pool_after.get("created", -1)), "NPC pool accounting must stay balanced after spawning")

	# --- Mesh quantization ---------------------------------------------------
	var surface_tool := MeshUtils.new_surface_tool()
	MeshUtils.add_box(surface_tool, Vector3(1.2, 2.4, 3.6), Transform(Basis.IDENTITY, Vector3(0.013, 0.027, 0.041)))
	MeshUtils.add_box(surface_tool, Vector3(0.8, 1.6, 0.8), Transform(Basis.IDENTITY, Vector3(1.0, 0.5, -0.25)))
	var quantized_mesh: ArrayMesh = MeshUtils.finish(surface_tool, null)
	_check(quantized_mesh != null and quantized_mesh.get_surface_count() == 1, "Mesh quantization must commit one merged surface")
	if quantized_mesh != null and quantized_mesh.get_surface_count() == 1:
		var arrays: Array = quantized_mesh.surface_get_arrays(0)
		var vertices: PoolVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PoolVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PoolVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices = arrays[Mesh.ARRAY_INDEX]
		_check(vertices.size() == 48, "Two quantized boxes should share 48 indexed vertices (got %d)" % vertices.size())
		_check(indices != null and indices.size() == 72, "Two quantized boxes should index 72 triangle vertices")
		var quantized_ok := true
		for vertex in vertices:
			if abs(vertex.x * 64.0 - round(vertex.x * 64.0)) > 0.002 or abs(vertex.y * 64.0 - round(vertex.y * 64.0)) > 0.002 or abs(vertex.z * 64.0 - round(vertex.z * 64.0)) > 0.002:
				quantized_ok = false
				break
		_check(quantized_ok, "Positions must be snapped to 1/64 m")
		var normals_ok := true
		for normal in normals:
			if abs(normal.x * 127.0 - round(normal.x * 127.0)) > 0.002 or abs(normal.y * 127.0 - round(normal.y * 127.0)) > 0.002 or abs(normal.z * 127.0 - round(normal.z * 127.0)) > 0.002:
				normals_ok = false
				break
		_check(normals_ok, "Normals must be snapped to 1/127")
		var uvs_ok := true
		for uv in uvs:
			if abs(uv.x * 1024.0 - round(uv.x * 1024.0)) > 0.002 or abs(uv.y * 1024.0 - round(uv.y * 1024.0)) > 0.002:
				uvs_ok = false
				break
		_check(uvs_ok, "UVs must be snapped to 1/1024")
		print("  quantized mesh: ", vertices.size(), " vertices, ", indices.size(), " indices (72 unindexed)")

	# --- Synthesized audio + pooled voices ---------------------------------
	var sfx_before: Dictionary = sfx.get_sfx_stats()
	_check(int(sfx_before.get("streams", 0)) == 11, "Expected 11 synthesized sound streams")
	_check(float(sfx_before.get("synthesized_seconds", 0.0)) > 5.0, "Expected several seconds of synthesized PCM audio")
	_check(bool(sfx_before.get("ambient_playing", false)), "Synthesized ambient loop must be playing")
	var played_click: bool = sfx.play_sfx("ui_click")
	var played_horn: bool = sfx.play_sfx("horn", -3.0, 0.9)
	_check(played_click and played_horn, "Pooled SFX voices must play synthesized streams")
	var sfx_after: Dictionary = sfx.get_sfx_stats()
	_check(int(sfx_after.get("voices_created", 0)) >= 1, "A pooled voice must start for played SFX")
	_check(int(sfx_after.get("voices_created", 0)) <= 12, "Voice pooling must stay within the 12-voice pool")
	print("  synthesized audio: ", sfx_before.get("streams"), " streams, ", "%.2f" % float(sfx_before.get("synthesized_seconds", 0.0)), " seconds of PCM")
	sfx.start_engine()
	sfx.update_engine(0.5)
	_check(bool(sfx.get_sfx_stats().get("engine_started", false)), "Engine loop should start")
	sfx.stop_engine()
	_check(not bool(sfx.get_sfx_stats().get("engine_started", true)), "Engine loop should stop")
	var ambient_stream = sfx._streams.get("ambient")
	_check(ambient_stream is AudioStreamSample and ambient_stream.data.size() > 30000, "Ambient stream must contain synthesized PCM data")
	if ambient_stream is AudioStreamSample:
		_check(ambient_stream.loop_mode == AudioStreamSample.LOOP_FORWARD, "Ambient stream must loop")

	# --- Graphics preset drives culling/LOD settings -----------------------
	var original_preset: String = str(graphics.preset)
	graphics.set_preset("Low")
	var low_stats: Dictionary = performance.get_stats()
	var low_lod_far: float = float(performance.lod_distances[1])
	var low_render: float = performance.render_distance
	_check(str(graphics.preset) == "Low", "Graphics preset should switch to Low")
	_check(bool(low_stats.get("culling_enabled", false)), "Low preset should keep culling enabled")
	graphics.set_preset("High")
	var ultra_lod_far: float = float(performance.lod_distances[1])
	var ultra_render: float = performance.render_distance
	_check(str(graphics.preset) == "High", "Graphics preset should switch to High")
	_check(ultra_lod_far > low_lod_far, "High preset must push the far LOD limit further than Low")
	_check(ultra_render > low_render, "High preset must increase render distance")
	graphics.set_preset(original_preset)
	_check(str(graphics.preset) == original_preset, "Graphics preset must be restored after the check")

	# --- Summary -------------------------------------------------------------
	print("  city: ", chunk_stats)
	print("  multimesh batches: ", multimesh_nodes.size(), ", batched instances: ", multimesh_instances)
	print("  vehicles: ", vehicles.size(), " x ", vehicle_manager.get_draw_calls_per_vehicle(), " draw calls, ", vehicle_manager.get_template_count(), " shared templates")
	print("  street culling: ", street_stats)
	print("  near LOD check: ", near_stats)
	print("  far LOD check: ", far_stats)
	print("  occlusion synthesis: blocked=", blocked_occ, " clear=", clear_occ, " live=", live_occ_stats)
	_finish()


func _mesh_instances(node: Node) -> Array:
	var result: Array = []
	for child in node.get_children():
		if child is MeshInstance:
			result.append(child)
	return result


func _collect_multimesh(node: Node, result: Array) -> void:
	if node is MultiMeshInstance:
		result.append(node)
	for child in node.get_children():
		_collect_multimesh(child, result)


func _finish() -> void:
	if _failures.empty():
		print("Godot 3.6.3 optimization check passed")
		quit(0)
	else:
		print("Godot 3.6.3 optimization check failed: ", _failures.size(), " problem(s)")
		for message in _failures:
			print("  - ", message)
		quit(1)
