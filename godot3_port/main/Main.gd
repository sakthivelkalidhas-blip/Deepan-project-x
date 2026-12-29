extends Node

class_name Main

onready var job_board: JobBoard = $UI/JobBoard
onready var open_button: Button = $UI/HUD/OpenJobBoard
onready var mission_label: Label = $UI/HUD/MissionStatus
onready var progress_bar: ProgressBar = $UI/HUD/ProgressBar
onready var timer_label: Label = $UI/HUD/Timer
onready var complete_button: Button = $UI/HUD/CompleteObjective
onready var district_label: Label = $UI/HUD/DistrictLabel
onready var cutscene: Node = $IntroCutsceneManager
var city_world: Spatial
var active_player: KinematicBody
var mobile_controls: MobileControlsManager
var mobile_hud: MobileHUD
var input_router: InputRouter


func _ready() -> void:
	$World.visible = false
	$UI/HUD.visible = false

	mobile_controls = MobileControlsManager.new()
	mobile_controls.name = "MobileControlsManager"
	add_child(mobile_controls)

	mobile_hud = MobileHUD.new()
	mobile_hud.name = "MobileHUD"
	add_child(mobile_hud)

	var graphics_menu_script = load("res://ui/GraphicsMenu.gd")
	if graphics_menu_script != null:
		var graphics_menu = CanvasLayer.new()
		graphics_menu.set_script(graphics_menu_script)
		graphics_menu.name = "GraphicsMenu"
		add_child(graphics_menu)

	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.configure()
		input_router.register_mobile_controls(mobile_controls)
		mobile_controls.apply_profile(input_router.profile)
		input_router.connect("mode_changed", mobile_hud, "set_control_mode")

	var city_script = load("res://world/CityWorld.gd")
	city_world = Spatial.new()
	city_world.set_script(city_script)
	city_world.name = "OpenWorldCity"
	add_child(city_world)
	if city_world.has_method("get_active_player"):
		active_player = city_world.call("get_active_player") as KinematicBody
	if is_instance_valid(input_router) and is_instance_valid(active_player):
		input_router.register_player(active_player)
	open_button.connect("pressed", self, "_open_job_board")
	complete_button.connect("pressed", self, "_complete_objective")
	job_board.connect("job_selected", self, "_on_job_selected")
	MissionManager.connect("mission_started", self, "_on_mission_started")
	MissionManager.connect("mission_progress_updated", self, "_on_mission_progress")
	MissionManager.connect("mission_completed", self, "_on_mission_completed")
	MissionManager.connect("mission_failed", self, "_on_mission_failed")
	cutscene.connect("cutscene_finished", self, "_on_cutscene_finished")
	set_process(true)
	complete_button.disabled = true
	cutscene.start_opening_cutscene()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("open_job_board"):
		_open_job_board()
	if is_instance_valid(active_player):
		district_label.text = _get_district_name(active_player.global_position)
		if is_instance_valid(mobile_controls):
			if city_world.has_method("get_context_prompt"):
				mobile_controls.set_context(str(city_world.call("get_context_prompt")))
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
	if abs(position.x) < 55.0 and abs(position.z) < 55.0:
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
	var sfx := get_node_or_null("/root/SfxManager")
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "ui_confirm", -3.0)


func _on_mission_progress(progress: int) -> void:
	progress_bar.value = progress
	if progress >= 100:
		progress_bar.value = 0
	complete_button.disabled = MissionManager.current_mission == null


func _on_mission_completed() -> void:
	progress_bar.value = 100
	mission_label.text = "Mission complete - reward added!"
	timer_label.text = ""
	complete_button.disabled = true
	job_board.refresh()
	cutscene.start_completion_cutscene(GameManager.get_active_job())


func _on_mission_failed() -> void:
	progress_bar.value = 0
	mission_label.text = "Mission failed - try again"
	timer_label.text = ""
	complete_button.disabled = true
	cutscene.start_failure_cutscene()


func _on_cutscene_finished() -> void:
	if MissionManager.current_mission == null:
		job_board.open_job_board()
