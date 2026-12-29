extends SceneTree


func _initialize() -> void:
	var game_manager: Node = root.get_node_or_null("GameManager")
	var mission_manager: Node = root.get_node_or_null("MissionManager")
	if not is_instance_valid(game_manager):
		push_error("Gameplay check: GameManager autoload is missing")
		quit(1)
		return
	if not is_instance_valid(mission_manager):
		push_error("Gameplay check: MissionManager autoload is missing")
		quit(1)
		return
	if mission_manager.timer == null:
		mission_manager._ready()
	if mission_manager.timer != null:
		mission_manager.remove_child(mission_manager.timer)
		root.add_child(mission_manager.timer)

	game_manager.set_cash(0)
	game_manager.set_reputation(0)
	game_manager.set_mission_progress(0)
	game_manager.job_database = JobDatabase.new()

	var job_database := JobDatabase.new()
	var locked_job := job_database.get_job("High-Risk Construction")
	if locked_job == null:
		push_error("Gameplay check: expected job is missing")
		quit(1)
		return
	if game_manager.select_job_from_board(locked_job.job_name):
		push_error("Gameplay check: reputation-locked job was selectable")
		quit(1)
		return

	game_manager.set_reputation(locked_job.required_reputation)
	mission_manager.start_mission(locked_job)
	if mission_manager.current_mission != locked_job:
		push_error("Gameplay check: mission was not started")
		quit(1)
		return

	mission_manager.update_progress(100)
	if mission_manager.stage_index != 1:
		push_error("Gameplay check: first mission stage did not advance")
		quit(1)
		return
	mission_manager.update_progress(100)
	if mission_manager.stage_index != 2:
		push_error("Gameplay check: second mission stage did not advance")
		quit(1)
		return
	mission_manager.update_progress(100)
	if is_instance_valid(mission_manager.current_mission):
		push_error("Gameplay check: mission did not complete")
		quit(1)
		return
	if game_manager.get_cash() != locked_job.reward_cash:
		push_error("Gameplay check: mission reward was not paid")
		quit(1)
		return

	print("Godot 3.6.3 gameplay check passed")
	quit(0)
