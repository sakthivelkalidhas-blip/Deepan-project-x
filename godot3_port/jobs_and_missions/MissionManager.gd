extends Node

signal mission_started(mission)
signal mission_progress_updated(progress)
signal mission_completed
signal mission_failed

var current_mission: Job = null
var stage_index: int = 0
var time_remaining: int = 0
var progress: int = 0
var timer: Timer


func _ready() -> void:
	timer = Timer.new()
	timer.one_shot = false
	timer.wait_time = 1.0
	timer.connect("timeout", self, "check_time_expired")
	add_child(timer)


func start_mission(job: Job) -> void:
	if job == null:
		push_warning("Cannot start a null mission")
		return
	if current_mission != null:
		push_warning("A mission is already active")
		return
	current_mission = job
	stage_index = 0
	progress = 0
	time_remaining = get_stage_time_limit()
	GameManager.set_mission_progress(0)
	emit_signal("mission_started", job)
	if is_instance_valid(timer) and timer.is_inside_tree():
		timer.start()


func advance_stage() -> void:
	if current_mission == null:
		return
	stage_index += 1
	if stage_index >= current_mission.stage_count:
		complete_mission()
		return
	progress = 0
	time_remaining = get_stage_time_limit()
	GameManager.set_mission_progress(0)
	emit_signal("mission_progress_updated", 0)


func update_progress(amount: int) -> void:
	if current_mission == null:
		return
	progress = clamp(progress + amount, 0, 100)
	GameManager.set_mission_progress(progress)
	emit_signal("mission_progress_updated", progress)
	if progress >= 100:
		advance_stage()


func check_time_expired() -> void:
	if current_mission == null:
		timer.stop()
		return
	time_remaining -= 1
	if time_remaining <= 0:
		fail_mission()


func complete_mission() -> void:
	if current_mission == null:
		return
	var completed_job := current_mission
	if is_instance_valid(timer):
		timer.stop()
	GameManager.add_cash(completed_job.reward_cash)
	GameManager.add_reputation(completed_job.difficulty * 5)
	GameManager.set_active_job(completed_job.job_name)
	current_mission = null
	stage_index = 0
	progress = 0
	emit_signal("mission_completed")
	GameManager.set_active_job("")
	var sfx := get_node_or_null("/root/SfxManager")
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "job_complete", -2.0)


func fail_mission() -> void:
	if is_instance_valid(timer):
		timer.stop()
	current_mission = null
	stage_index = 0
	progress = 0
	GameManager.set_mission_progress(0)
	emit_signal("mission_failed")
	GameManager.set_active_job("")
	var sfx := get_node_or_null("/root/SfxManager")
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "job_failed", -2.0)


func get_current_stage() -> Dictionary:
	if current_mission == null:
		return {}
	return current_mission.stages.get("stage_%d" % (stage_index + 1), {})


func get_stage_time_limit() -> int:
	if current_mission == null:
		return 0
	var stage := get_current_stage()
	return int(stage.get("time_limit", current_mission.time_limit_seconds))


func get_time_remaining() -> int:
	return time_remaining


func get_progress() -> int:
	return progress
