extends SceneTree

# Renders review screenshots of the Godot 3.6.3 game into res://screenshots/.
# Run with the X11 build:
#   godot --path . --resolution 1280x720 --script res://tools/capture_screenshots.gd
# Optional filter after "--": --only=03

const OUTPUT_DIR := "res://screenshots"
var main: Node
var photo_camera: Camera
var _only: String = ""


func _initialize() -> void:
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--only="):
			_only = argument.substr(7)
	call_deferred("_capture_all")


func _capture_all() -> void:
	main = (load("res://main/Main.tscn") as PackedScene).instance()
	root.add_child(main)
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")

	var graphics := root.get_node_or_null("GraphicsManager")
	if is_instance_valid(graphics):
		graphics.set_preset("Medium")

	var cutscene = main.get_node_or_null("IntroCutsceneManager")
	if is_instance_valid(cutscene):
		if is_instance_valid(cutscene.active_tween):
			cutscene.active_tween.stop_all()
			cutscene.active_tween.queue_free()
			cutscene.active_tween = null
		cutscene._set_visible(false)

	photo_camera = Camera.new()
	photo_camera.name = "PhotoCamera"
	photo_camera.fov = 58.0
	photo_camera.far = 700.0
	photo_camera.near = 0.1
	root.add_child(photo_camera)
	photo_camera.make_current()

	var directory := Directory.new()
	directory.make_dir_recursive(ProjectSettings.globalize_path(OUTPUT_DIR))
	# Warm up: let traffic, NPCs and sky radiance settle.
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")

	if _should_capture("01_street_canyon"):
		yield(_shot("01_street_canyon", Vector3(120.0, 2.2, 48.5), Vector3(-100.0, 14.0, 48.5), 58.0), "completed")
	if _should_capture("02_downtown_avenue"):
		yield(_shot("02_downtown_avenue", Vector3(-48.0, 2.2, 120.0), Vector3(-48.0, 14.0, -100.0), 58.0), "completed")
	if _should_capture("03_skyline_hero"):
		yield(_shot("03_skyline_hero", Vector3(110.0, 40.0, 130.0), Vector3(-24.0, 10.0, -24.0), 50.0), "completed")
	if _should_capture("04_harbor_waterfront"):
		yield(_shot("04_harbor_waterfront", Vector3(120.0, 4.0, 4.0), Vector3(190.0, 0.0, 10.0), 62.0), "completed")
	if _should_capture("05_central_park"):
		yield(_shot("05_central_park", Vector3(-90.0, 2.2, 120.0), Vector3(-125.0, 3.0, 118.0), 58.0), "completed")
	if _should_capture("06_traffic_closeup"):
		yield(_shot_vehicle("06_traffic_closeup"), "completed")
	if _should_capture("07_city_wide"):
		yield(_shot("07_city_wide", Vector3(-170.0, 42.0, 158.0), Vector3(0.0, 8.0, 0.0), 52.0), "completed")
	if _only.empty() and is_instance_valid(graphics):
		for preset in ["Low", "Medium", "High"]:
			graphics.set_preset(str(preset))
			yield(_shot("08_graphics_" + str(preset).to_lower(), Vector3(110.0, 40.0, 130.0), Vector3(-24.0, 10.0, -24.0), 50.0), "completed")
		graphics.set_preset("Medium")

	quit(0)


func _should_capture(file_name: String) -> bool:
	return _only.empty() or file_name.begins_with(_only)


func _shot(file_name: String, from: Vector3, target: Vector3, fov: float) -> void:
	photo_camera.fov = fov
	photo_camera.translation = from
	photo_camera.look_at(target, Vector3.UP)
	# Let PerformanceManager and LOD switching settle.
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	var image = root.get_texture().get_data()
	if image != null:
		image.flip_y()
		var path = ProjectSettings.globalize_path(OUTPUT_DIR + "/" + file_name + ".png")
		var error = image.save_png(path)
		print("Screenshot ", file_name, " -> ", path, " (", error, ")")
	var performance := root.get_node_or_null("PerformanceManager")
	if is_instance_valid(performance):
		print("  culling ", performance.get_stats())


func _shot_vehicle(file_name: String) -> void:
	var vehicles: Array = get_nodes_in_group("traffic_vehicle")
	if vehicles.empty():
		return
	var chosen: Spatial = null
	var best_distance := INF
	var road_coords := [-140.0, -92.0, -44.0, 4.0, 52.0, 100.0]
	for vehicle in vehicles:
		var node := vehicle as Spatial
		if not is_instance_valid(node):
			continue
		# Skip cars near intersections: the close camera must stay on the road
		# and not clip into a corner building.
		var axis := str(node.get_meta(GameConstants.TRAFFIC_AXIS_KEY, "x"))
		var along := node.global_position.x if axis == "x" else node.global_position.z
		var nearest_cross := 999.0
		for coordinate in road_coords:
			nearest_cross = min(nearest_cross, abs(along - coordinate))
		if nearest_cross < 11.0:
			continue
		var distance := Vector2(node.global_position.x, node.global_position.z).length()
		if distance < best_distance:
			best_distance = distance
			chosen = node
	if not is_instance_valid(chosen):
		return
	chosen.set_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0)
	chosen.visible = true
	var forward := -chosen.global_transform.basis.z
	var right := chosen.global_transform.basis.x
	var from := chosen.global_position - forward * 4.6 - right * 2.0 + Vector3.UP * 2.3
	var target := chosen.global_position + forward * 1.0 + Vector3.UP * 0.85
	photo_camera.fov = 48.0
	photo_camera.translation = from
	photo_camera.look_at(target, Vector3.UP)
	for _i in range(5):
		yield(self, "idle_frame")
	var image = root.get_texture().get_data()
	if image != null:
		image.flip_y()
		var path = ProjectSettings.globalize_path(OUTPUT_DIR + "/" + file_name + ".png")
		var error = image.save_png(path)
		print("Screenshot ", file_name, " -> ", path, " (", error, ")")
