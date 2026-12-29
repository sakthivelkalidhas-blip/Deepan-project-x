extends CanvasLayer
class_name MobileHUD

var _radar: Control
var _cash_label: Label
var _reputation_label: Label
var _job_label: Label
var _top_buttons: Control
var _district_banner: PanelContainer
var _district_label: Label
var _distance_label: Label
var _map_overlay: Control
var _map_canvas: Control
var _map_texture: ImageTexture
var _radar_update: float = 0.0
var _district_timer: float = 0.0
var _district_name: String = ""
var _waypoint: Vector3 = Vector3(INF, 0.0, INF)
var _waypoint_world: Vector3 = Vector3(INF, 0.0, INF)
var _map_zoom: float = 1.0
var _map_pan: Vector2 = Vector2.ZERO
var _map_dragging: bool = false
var _map_last_mouse: Vector2 = Vector2.ZERO
var _rotate_radar: bool = true
var control_mode: String = "on_foot"


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	layer = 35
	_build_radar()
	_build_status()
	_build_top_icons()
	_build_district_banner()
	_build_full_map()
	GameManager.connect("cash_changed", self, "_refresh_status")
	GameManager.connect("reputation_changed", self, "_refresh_status")
	MissionManager.connect("mission_started", self, "_on_mission_started")
	MissionManager.connect("mission_progress_updated", self, "_on_mission_progress")
	MissionManager.connect("mission_completed", self, "_on_mission_completed")
	MissionManager.connect("mission_failed", self, "_on_mission_failed")
	_refresh_status()
	set_process(true)


func set_context(prompt: String) -> void:
	if prompt.empty() and is_instance_valid(_job_label):
		_job_label.modulate.a = 0.94


func set_control_mode(mode: String) -> void:
	control_mode = mode
	if is_instance_valid(_job_label):
		_job_label.modulate.a = 0.78 if mode == "driving" else 0.94


func _process(delta: float) -> void:
	_radar_update -= delta
	if _radar_update <= 0.0:
		_radar_update = 0.12
		if is_instance_valid(_radar):
			_radar.update()
	_update_district_banner(delta)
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.is_action_pressed("open_map"):
			_toggle_full_map()
		elif event.is_action_pressed("clear_waypoint"):
			clear_waypoint()


func _build_radar() -> void:
	_radar = Control.new()
	_radar.name = "Radar"
	_radar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_radar.rect_position = Vector2(24.0, 24.0)
	_radar.rect_size = Vector2(132.0, 132.0)
	_radar.mouse_filter = Control.MOUSE_FILTER_STOP
	_radar.connect("gui_input", self, "_on_radar_gui_input")
	_radar.connect("draw", self, "_draw_radar")
	add_child(_radar)


func _on_radar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		_toggle_full_map()


func _first_player() -> Spatial:
	var players := get_tree().get_nodes_in_group("player")
	if players.empty():
		return null
	return players[0] as Spatial


func _draw_radar() -> void:
	var center := _radar.rect_size * 0.5
	var radius := 58.0
	_radar.draw_circle(center, radius + 8.0, Color(0.02, 0.06, 0.09, 0.36))
	_radar.draw_circle(center, radius, Color(0.10, 0.16, 0.20, 0.86))
	_radar.draw_arc(center, radius - 2.0, 0.0, TAU, 48, Color(0.82, 0.94, 1.0, 0.58), 2.0)

	var player := _first_player()
	if not is_instance_valid(player):
		_radar.draw_circle(center, 4.0, Color(1.0, 1.0, 1.0, 0.92))
		return

	var yaw := player.rotation.y
	for coordinate in [-96.0, -48.0, 0.0, 48.0, 96.0]:
		var point := _radar_world_to_point(player, center, radius - 10.0, Vector3(coordinate, 0.0, 0.0))
		if point.distance_to(center) < radius - 8.0:
			_radar.draw_line(center, point, Color(0.70, 0.82, 0.88, 0.10), 1.0)

	var heading := Vector2(sin(yaw), cos(yaw)).normalized() * 8.0
	var points := PoolVector2Array([
		center + heading * 0.9,
		center + Vector2(-heading.y, heading.x) * 4.0,
		center - heading * 0.55,
	])
	_radar.draw_colored_polygon(points, Color(0.96, 0.98, 1.0, 0.96))

	for npc in get_tree().get_nodes_in_group("npc"):
		if not is_instance_valid(npc):
			continue
		var point := _radar_world_to_point(player, center, radius - 10.0, npc.global_position)
		if point.distance_to(center) <= radius - 5.0:
			_radar.draw_circle(point, 2.2, Color(0.96, 0.82, 0.36, 0.82))

	if not is_inf(_waypoint.x):
		var point := _radar_world_to_point(player, center, radius - 10.0, _waypoint)
		if point.distance_to(center) <= radius - 5.0:
			_radar.draw_circle(point, 5.0, Color(0.20, 0.72, 1.0, 0.30))
			_radar.draw_circle(point, 3.0, Color(1.0, 0.78, 0.18, 0.98))


func _radar_world_to_point(player: Spatial, center: Vector2, range_radius: float, world_position: Vector3) -> Vector2:
	var offset := Vector2(world_position.x - player.global_position.x, world_position.z - player.global_position.z)
	var length_limit := 110.0
	if offset.length() > length_limit:
		offset = offset.normalized() * length_limit
	offset *= range_radius / length_limit
	if _rotate_radar:
		var heading_yaw := player.rotation.y
		var cos_yaw := cos(heading_yaw)
		var sin_yaw := sin(heading_yaw)
		offset = Vector2(
			offset.x * cos_yaw - offset.y * sin_yaw,
			offset.x * sin_yaw + offset.y * cos_yaw
		)
	return center + offset


func _build_status() -> void:
	var status := VBoxContainer.new()
	status.name = "CompactStatus"
	status.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status.rect_position = Vector2(168.0, 24.0)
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
	_set_label_font_size(_job_label, 16)
	_job_label.add_color_override("font_color", Color(0.94, 0.98, 1.0, 0.96))
	status.add_child(_job_label)

	_distance_label = Label.new()
	_distance_label.name = "WaypointDistance"
	_distance_label.visible = false
	status.add_child(_distance_label)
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
	panel.add_stylebox_override("panel", style)
	return panel


func _build_top_icons() -> void:
	_top_buttons = HBoxContainer.new()
	_top_buttons.name = "TopIcons"
	_top_buttons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_buttons.rect_position = Vector2(-166.0, 24.0)
	_top_buttons.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_top_buttons)
	_add_icon_button("phone_jobs", "JOB", "_icon_open_job_board")
	_add_icon_button("map", "MAP", "_icon_toggle_full_map")
	_add_icon_button("pause", "II", "_icon_toggle_pause")


func _icon_open_job_board() -> void:
	_open_job_board()


func _icon_toggle_full_map() -> void:
	_toggle_full_map()


func _icon_toggle_pause() -> void:
	_toggle_pause()


func _add_icon_button(button_name: String, text: String, callback_method: String) -> void:
	var button := Button.new()
	button.name = button_name
	button.rect_min_size = Vector2(48.0, 48.0)
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.connect("pressed", self, callback_method)
	var style_normal := StyleBoxFlat.new()
	style_normal.bg_color = Color(0.16, 0.22, 0.28, 0.72)
	style_normal.border_width_left = 1
	style_normal.border_width_top = 1
	style_normal.border_width_right = 1
	style_normal.border_width_bottom = 1
	style_normal.border_color = Color(0.82, 0.94, 1.0, 0.34)
	style_normal.corner_radius_top_left = 10
	style_normal.corner_radius_top_right = 10
	style_normal.corner_radius_bottom_left = 10
	style_normal.corner_radius_bottom_right = 10
	button.add_stylebox_override("normal", style_normal)
	_top_buttons.add_child(button)


func _build_district_banner() -> void:
	_district_banner = PanelContainer.new()
	_district_banner.name = "DistrictBanner"
	_district_banner.set_anchors_and_margins_preset(Control.PRESET_TOP_WIDE)
	_district_banner.margin_top = 18.0
	_district_banner.margin_bottom = 54.0
	_district_banner.visible = false
	_district_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.11, 0.82)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_district_banner.add_stylebox_override("panel", style)
	_district_label = Label.new()
	_district_label.align = Label.ALIGN_CENTER
	_district_label.valign = Label.VALIGN_CENTER
	_set_label_font_size(_district_label, 22)
	_district_label.add_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	_district_banner.add_child(_district_label)
	add_child(_district_banner)


func _update_district_banner(delta: float) -> void:
	var player := _first_player()
	if not is_instance_valid(player):
		return
	var next_name := _get_district_name(player.global_position)
	if next_name != _district_name:
		_district_name = next_name
		_district_label.text = _district_name
		_district_banner.visible = true
		_district_timer = 3.0
	if _district_timer > 0.0:
		_district_timer -= delta
		_district_banner.modulate.a = clamp(_district_timer, 0.0, 1.0)
		if _district_timer <= 0.0:
			_district_banner.visible = false

	if not is_inf(_waypoint.x) and is_instance_valid(_distance_label):
		var distance := player.global_position.distance_to(_waypoint)
		_distance_label.text = "Waypoint  %dm" % int(distance)
		_distance_label.visible = true
	elif is_instance_valid(_distance_label):
		_distance_label.visible = false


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


func _build_full_map() -> void:
	_create_map_texture()
	_map_overlay = Control.new()
	_map_overlay.name = "FullMap"
	_map_overlay.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_overlay.visible = false
	var dim := ColorRect.new()
	dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	dim.color = Color(0.02, 0.04, 0.06, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_overlay.add_child(dim)
	_map_canvas = Control.new()
	_map_canvas.name = "MapCanvas"
	_map_canvas.set_anchors_preset(Control.PRESET_CENTER)
	_map_canvas.rect_position = Vector2(-260.0, -260.0)
	_map_canvas.rect_size = Vector2(520.0, 520.0)
	_map_canvas.connect("draw", self, "_draw_full_map")
	_map_canvas.connect("gui_input", self, "_on_map_input")
	_map_overlay.add_child(_map_canvas)

	var clear_button := Button.new()
	clear_button.text = "CLEAR WAYPOINT"
	clear_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	clear_button.rect_position = Vector2(-220.0, -74.0)
	clear_button.rect_size = Vector2(180.0, 44.0)
	clear_button.connect("pressed", self, "clear_waypoint")
	_map_overlay.add_child(clear_button)

	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_button.rect_position = Vector2(-120.0, 24.0)
	close_button.rect_size = Vector2(96.0, 44.0)
	close_button.connect("pressed", self, "_toggle_full_map")
	_map_overlay.add_child(close_button)
	add_child(_map_overlay)


func _create_map_texture() -> void:
	var image := Image.new()
	image.create(512, 512, false, Image.FORMAT_RGB8)
	image.fill(Color(0.12, 0.18, 0.20))
	for x in range(0, 512, 32):
		for y in range(0, 512, 32):
			image.fill_rect(Rect2(x + 4, y + 4, 24, 24), Color(0.18, 0.25, 0.27))
	for road in range(0, 512, 72):
		image.fill_rect(Rect2(road - 6, 0, 12, 512), Color(0.09, 0.11, 0.13))
		image.fill_rect(Rect2(0, road - 6, 512, 12), Color(0.09, 0.11, 0.13))
	image.fill_rect(Rect2(410, 0, 102, 512), Color(0.08, 0.34, 0.50))
	image.fill_rect(Rect2(20, 20, 100, 100), Color(0.18, 0.42, 0.24))
	_map_texture = ImageTexture.new()
	_map_texture.create_from_image(image)


func _draw_full_map() -> void:
	var map_size := _map_canvas.rect_size
	_map_canvas.draw_texture_rect(_map_texture, Rect2(Vector2.ZERO, map_size), false)
	var scale_value := map_size.x / 340.0 * _map_zoom
	var center := map_size * 0.5 + _map_pan
	var font := _map_canvas.get_font("font", "Label")
	for road_name in [
		{"name": "DOWNTOWN", "pos": Vector2(0.0, 0.0)},
		{"name": "CENTRAL PARK", "pos": Vector2(-96.0, 96.0)},
		{"name": "HARBOR", "pos": Vector2(154.0, 0.0)},
		{"name": "OLD QUARTER", "pos": Vector2(-96.0, -96.0)},
	]:
		var point: Vector2 = center + road_name.pos * scale_value
		_map_canvas.draw_circle(point, 5.0, Color(0.82, 0.94, 1.0, 0.9))
		_map_canvas.draw_string(font, point + Vector2(8.0, 4.0), str(road_name.name), Color(0.86, 0.94, 1.0, 0.95))

	var player := _first_player()
	if is_instance_valid(player):
		var point: Vector2 = center + Vector2(player.global_position.x, player.global_position.z) * scale_value
		_map_canvas.draw_circle(point, 8.0, Color(1.0, 1.0, 1.0, 0.95))

	if not is_inf(_waypoint.x):
		var point: Vector2 = center + Vector2(_waypoint.x, _waypoint.z) * scale_value
		_map_canvas.draw_circle(point, 10.0, Color(1.0, 0.78, 0.18, 0.35))
		_map_canvas.draw_circle(point, 6.0, Color(1.0, 0.78, 0.18, 1.0))


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == BUTTON_LEFT:
			_map_dragging = true
			_map_last_mouse = mouse_button.position
			var map_size := _map_canvas.rect_size
			var scale_value := map_size.x / 340.0 * _map_zoom
			var center := map_size * 0.5 + _map_pan
			var world: Vector2 = (mouse_button.position - center) / scale_value
			_waypoint = Vector3(clamp(world.x, -170.0, 170.0), 0.0, clamp(world.y, -170.0, 170.0))
		elif not mouse_button.pressed and mouse_button.button_index == BUTTON_LEFT:
			_map_dragging = false
		elif mouse_button.pressed and mouse_button.button_index == BUTTON_WHEEL_UP:
			_map_zoom = clamp(_map_zoom * 1.15, 0.75, 2.5)
		elif mouse_button.pressed and mouse_button.button_index == BUTTON_WHEEL_DOWN:
			_map_zoom = clamp(_map_zoom / 1.15, 0.75, 2.5)
	elif event is InputEventMouseMotion and _map_dragging:
		var motion := event as InputEventMouseMotion
		_map_pan += motion.position - _map_last_mouse
		_map_last_mouse = motion.position
	if is_instance_valid(_map_canvas):
		_map_canvas.update()


func _toggle_full_map() -> void:
	if not is_instance_valid(_map_overlay):
		return
	_map_overlay.visible = not _map_overlay.visible
	if _map_overlay.visible:
		_map_canvas.update()


func clear_waypoint() -> void:
	_waypoint = Vector3(INF, 0.0, INF)
	if is_instance_valid(_map_canvas):
		_map_canvas.update()


func set_waypoint(position: Vector3) -> void:
	_waypoint = position
	_waypoint_world = position
	if is_instance_valid(_map_canvas):
		_map_canvas.update()


func _refresh_status(_value = 0) -> void:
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
	var main = get_parent()
	if is_instance_valid(main):
		main._open_job_board()


func _toggle_mission_complete() -> void:
	var main = get_parent()
	if is_instance_valid(main):
		main._complete_objective()


func _toggle_pause() -> void:
	get_tree().paused = not get_tree().paused

func _set_label_font_size(label: Label, size: int) -> void:
	if not is_instance_valid(label):
		return
	var base_font = label.get_font("font", "Label")
	if base_font == null:
		return
	var font = base_font.duplicate()
	if font != null:
		font.set("size", size)
		label.add_font_override("font", font)
