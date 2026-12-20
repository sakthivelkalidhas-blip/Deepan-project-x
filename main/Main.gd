extends Node

class_name Main

@onready var job_board: JobBoard = $UI/JobBoard
@onready var open_button: Button = $UI/HUD/OpenJobBoard
@onready var mission_label: Label = $UI/HUD/MissionStatus
@onready var progress_bar: ProgressBar = $UI/HUD/ProgressBar
@onready var timer_label: Label = $UI/HUD/Timer
@onready var complete_button: Button = $UI/HUD/CompleteObjective
@onready var district_label: Label = $UI/HUD/DistrictLabel
@onready var cutscene: IntroCutsceneManager = $IntroCutsceneManager
var city_world: Node3D


func _ready() -> void:
	$World.visible = false
	var city_script := load("res://world/CityWorld.gd")
	city_world = Node3D.new()
	city_world.set_script(city_script)
	city_world.name = "OpenWorldCity"
	add_child(city_world)
	open_button.pressed.connect(_open_job_board)
	complete_button.pressed.connect(_complete_objective)
	job_board.job_selected.connect(_on_job_selected)
	MissionManager.mission_started.connect(_on_mission_started)
	MissionManager.mission_progress_updated.connect(_on_mission_progress)
	MissionManager.mission_completed.connect(_on_mission_completed)
	MissionManager.mission_failed.connect(_on_mission_failed)
	cutscene.cutscene_finished.connect(_on_cutscene_finished)
	set_process(true)
	complete_button.disabled = true
	cutscene.start_opening_cutscene()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("open_job_board"):
		_open_job_board()
	if is_instance_valid(city_world):
		var player_node := city_world.find_child("Player", true, false) as CharacterBody3D
		if player_node:
			district_label.text = _get_district_name(player_node.global_position)
	if MissionManager.current_mission:
		var stage := MissionManager.get_current_stage()
		timer_label.text = "Time: %ds" % MissionManager.get_time_remaining()
		mission_label.text = (
			"Stage %d: %s"
			% [MissionManager.stage_index + 1, stage.get("objective", "Complete the mission")]
		)
	else:
		timer_label.text = ""


func _get_district_name(position: Vector3) -> String:
	if position.x > 105.0:
		return "HARBOR POINT"
	if position.x < -60.0 and position.z < -60.0:
		return "OLD QUARTER"
	if position.x > 60.0 and position.z < -60.0:
		return "CREATIVE DISTRICT"
	if absf(position.x) < 55.0 and absf(position.z) < 55.0:
		return "DOWNTOWN"
	if position.z > 60.0:
		return "CENTRAL PARK"
	return "METRO DISTRICT"


func _open_job_board() -> void:
	job_board.open_job_board()


func _on_job_selected(job_name: String) -> void:
	mission_label.text = "Mission: %s" % job_name


func _complete_objective() -> void:
	if MissionManager.current_mission:
		MissionManager.update_progress(25)


func _on_mission_started(job: Job) -> void:
	progress_bar.value = 0
	mission_label.text = "Mission: %s" % job.job_name
	complete_button.disabled = false
	var stage := MissionManager.get_current_stage()
	cutscene.start_mission_cutscene(job.job_name, stage.get("objective", "Complete the mission"))


func _on_mission_progress(progress: int) -> void:
	progress_bar.value = progress
	if progress >= 100:
		progress_bar.value = 0
	complete_button.disabled = MissionManager.current_mission == null


func _on_mission_completed() -> void:
	progress_bar.value = 100
	mission_label.text = "Mission complete — reward added!"
	timer_label.text = ""
	complete_button.disabled = true
	job_board.refresh()
	cutscene.start_completion_cutscene(GameManager.get_active_job())


func _on_mission_failed() -> void:
	progress_bar.value = 0
	mission_label.text = "Mission failed — try again"
	timer_label.text = ""
	complete_button.disabled = true
	cutscene.start_failure_cutscene()


func _on_cutscene_finished() -> void:
	if MissionManager.current_mission == null:
		job_board.open_job_board()
