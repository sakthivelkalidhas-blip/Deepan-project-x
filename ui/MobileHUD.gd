extends CanvasLayer
class_name MobileHUD

var _radar: Control
var _cash_label: Label
var _reputation_label: Label
var _job_label: Label
var _top_buttons: Control
var control_mode: String = "on_foot"


func _ready() -> void:
	layer = 35
	_build_radar()
	_build_status()
	_build_top_icons()
	GameManager.cash_changed.connect(_refresh_status)
	GameManager.reputation_changed.connect(_refresh_status)
	MissionManager.mission_started.connect(_on_mission_started)
	MissionManager.mission_progress_updated.connect(_on_mission_progress)
	MissionManager.mission_completed.connect(_on_mission_completed)
	MissionManager.mission_failed.connect(_on_mission_failed)
	_refresh_status()
	set_process(true)


func set_context(prompt: String) -> void:
	if prompt.is_empty() and is_instance_valid(_job_label):
		_job_label.modulate.a = 0.94


func set_control_mode(mode: String) -> void:
	control_mode = mode
	if is_instance_valid(_job_label):
		_job_label.modulate.a = 0.78 if mode == "driving" else 0.94


func _process(_delta: float) -> void:
	if is_instance_valid(_job_label):
		if MissionManager.current_mission:
			var stage := MissionManager.get_current_stage()
			_job_label.text = "%s\n%s %ds" % [
				MissionManager.current_mission.job_name,
				str(stage.get("objective", "")),
				MissionManager.get_time_remaining(),
			]
			_job_label.visible = true
		else:
			_job_label.visible = false
	if is_instance_valid(_radar):
		_radar.queue_redraw()


func _build_radar() -> void:
	_radar = Control.new()
	_radar.name = "Radar"
	_radar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_radar.position = Vector2(24.0, 24.0)
	_radar.size = Vector2(112.0, 112.0)
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.draw.connect(_draw_radar)
	add_child(_radar)


func _draw_radar() -> void:
	var center := _radar.size * 0.5
	_radar.draw_circle(center, 56.0, Color(0.08, 0.12, 0.16, 0.46))
	_radar.draw_arc(center, 54.0, 0.0, TAU, 48, Color(0.82, 0.94, 1.0, 0.48), 2.0)
	_radar.draw_circle(center, 4.0, Color(0.92, 0.98, 1.0, 0.92))

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(player):
		return
	for npc in get_tree().get_nodes_in_group("npc"):
		if not is_instance_valid(npc):
			continue
		var offset: Vector3 = npc.global_position - player.global_position
		if absf(offset.x) > 110.0 or absf(offset.z) > 110.0:
			continue
		var point := center + Vector2(offset.x, offset.z).normalized() * minf(
			46.0,
			Vector2(offset.x, offset.z).length() * 0.42
		)
		_radar.draw_circle(point, 2.5, Color(0.96, 0.82, 0.36, 0.82))


func _build_status() -> void:
	var status := VBoxContainer.new()
	status.name = "CompactStatus"
	status.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status.position = Vector2(148.0, 24.0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cash_panel := _status_chip()
	_cash_label = Label.new()
	cash_panel.add_child(_cash_label)
	status.add_child(cash_panel)

	var reputation_panel := _status_chip()
	_reputation_label = Label.new()
	reputation_panel.add_child(_reputation_label)
	status.add_child(reputation_panel)

	_job_label = Label.new()
	_job_label.name = "ActiveJob"
	_job_label.visible = false
	_job_label.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0, 0.94))
	status.add_child(_job_label)

	add_child(status)


func _status_chip() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.14, 0.18, 0.46)
	style.border_width_bottom = 1
	style.border_color = Color(0.82, 0.94, 1.0, 0.24)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _build_top_icons() -> void:
	_top_buttons = HBoxContainer.new()
	_top_buttons.name = "TopIcons"
	_top_buttons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_buttons.position = Vector2(-166.0, 24.0)
	_top_buttons.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_top_buttons)

	_add_icon_button("phone_jobs", _open_job_board)
	_add_icon_button("missions", _toggle_mission_complete)
	_add_icon_button("pause", _toggle_pause)


func _add_icon_button(_name: String, callback: Callable) -> void:
	var button := Button.new()
	button.name = _name
	button.custom_minimum_size = Vector2(42.0, 42.0)
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	var style_normal := StyleBoxFlat.new()
	style_normal.bg_color = Color(0.16, 0.22, 0.28, 0.38)
	style_normal.border_width_left = 1
	style_normal.border_width_top = 1
	style_normal.border_width_right = 1
	style_normal.border_width_bottom = 1
	style_normal.border_color = Color(0.82, 0.94, 1.0, 0.34)
	style_normal.corner_radius_top_left = 999
	style_normal.corner_radius_top_right = 999
	style_normal.corner_radius_bottom_left = 999
	style_normal.corner_radius_bottom_right = 999
	style_normal.shadow_size = 6
	style_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.18)
	button.add_theme_stylebox_override("normal", style_normal)
	var style_hover := style_normal.duplicate()
	style_hover.bg_color = Color(0.28, 0.38, 0.48, 0.68)
	button.add_theme_stylebox_override("hover", style_hover)
	button.modulate.a = 0.25
	button.mouse_entered.connect(func() -> void: button.modulate.a = 0.78)
	button.mouse_exited.connect(func() -> void: button.modulate.a = 0.25)
	_top_buttons.add_child(button)


func _refresh_status(_value: int = 0) -> void:
	if is_instance_valid(_cash_label):
		_cash_label.text = "$%d" % GameManager.get_cash()
	if is_instance_valid(_reputation_label):
		_reputation_label.text = "REP %d" % GameManager.get_reputation()


func _on_mission_started(_job: Job) -> void:
	_refresh_status()


func _on_mission_progress(_progress: int) -> void:
	pass


func _on_mission_completed() -> void:
	_refresh_status()


func _on_mission_failed() -> void:
	_refresh_status()


func _open_job_board() -> void:
	var main := get_parent() as Main
	if is_instance_valid(main):
		main._open_job_board()


func _toggle_mission_complete() -> void:
	var main := get_parent() as Main
	if is_instance_valid(main):
		main._complete_objective()


func _toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
