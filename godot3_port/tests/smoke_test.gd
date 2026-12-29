extends SceneTree


func _initialize() -> void:
	var main_scene_path := "res://main/Main.tscn"
	if not ResourceLoader.exists(main_scene_path):
		push_error("Smoke check: main scene is missing: " + main_scene_path)
		quit(1)
		return

	var packed_scene := load(main_scene_path) as PackedScene
	if packed_scene == null:
		push_error("Smoke check: main scene could not be loaded")
		quit(1)
		return

	var main_scene := packed_scene.instance()
	if main_scene == null:
		push_error("Smoke check: main scene could not be instantiated")
		quit(1)
		return
	var main_script: Script = main_scene.get_script()
	if main_script == null:
		push_error("Smoke check: main scene script could not be compiled")
		main_scene.free()
		quit(1)
		return

	root.add_child(main_scene)
	if not main_scene.has_method("_open_job_board") or main_scene.get("city_world") == null:
		push_error("Smoke check: main scene script did not initialise the city")
		main_scene.queue_free()
		quit(1)
		return

	print("Godot 3.6.3 smoke check passed: " + main_scene_path + " (city world ready)")
	main_scene.queue_free()
	quit(0)
