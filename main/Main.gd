extends Node

class_name Main

@onready var job_board: JobBoard = $UI/JobBoard
@onready var open_button: Button = $UI/HUD/OpenJobBoard
@onready var mission_label: Label = $UI/HUD/MissionStatus
@onready var progress_bar: ProgressBar = $UI/HUD/ProgressBar
@onready var timer_label: Label = $UI/HUD/Timer
@onready var complete_button: Button = $UI/HUD/CompleteObjective
@onready var cutscene: IntroCutsceneManager = $IntroCutsceneManager


func _ready() -> void:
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
	if MissionManager.current_mission:
		var stage := MissionManager.get_current_stage()
		timer_label.text = "Time: %ds" % MissionManager.get_time_remaining()
		mission_label.text = (
			"Stage %d: %s"
			% [MissionManager.stage_index + 1, stage.get("objective", "Complete the mission")]
		)
	else:
		timer_label.text = ""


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
