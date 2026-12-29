extends CanvasLayer
class_name MobileControlsManager

signal move(direction)
signal look(delta)
signal interact
signal grab_left
signal grab_right
signal drop_or_throw
signal jump
signal dash
signal brace
signal accelerate(amount)
signal brake(amount)
signal handbrake(active)
signal boost(active)
signal exit_vehicle

enum ControlMode { ON_FOOT, CARRYING, DRIVING }

export var idle_opacity: float = GameConstants.MOBILE_IDLE_OPACITY
export var active_opacity: float = GameConstants.MOBILE_ACTIVE_OPACITY
export var control_scale: float = GameConstants.MOBILE_CONTROL_SCALE
export var force_touch_controls: bool = false
export var move_deadzone: float = GameConstants.PLAYER_MOVE_DEADZONE
export var sprint_rim: float = GameConstants.PLAYER_SPRINT_THRESHOLD

var control_mode: int = ControlMode.ON_FOOT
var move_value: Vector2 = Vector2.ZERO
var mobile_input_active: bool = false

var _root: Control
var _thumbstick: Control
var _thumb_base: Control
var _thumb_knob: Control
var _thumb_pointer: int = -1
var _thumb_radius: float = 72.0
var _camera_pointer: int = -1
var _camera_position: Vector2
var _camera_last_distance: float = 0.0
var _action_buttons: Dictionary = {}
var _hold_buttons: Dictionary = {}
var _action_cluster: Control
var _camera_zone: Control
var _pointer_down: Dictionary = {}
var _camera_touch_positions: Dictionary = {}
var _safe_area_insets: Array = [18.0, 18.0, 18.0, 18.0]


func _ready() -> void:
	layer = 30
	mobile_input_active = force_touch_controls or (OS.has_feature("mobile") or (OS.has_method("has_touchscreen_available") and OS.has_touchscreen_available()))
	_build_ui()
	set_process(true)


func _process(delta: float) -> void:
	_process_holds(delta)
	if is_instance_valid(_thumbstick):
		var target: float = active_opacity if _thumb_pointer >= 0 else idle_opacity
		_lerp_control_opacity(_thumbstick, target, delta)
	emit_signal("move", move_value)


func set_control_mode(mode: int) -> void:
	if control_mode == mode:
		return
	control_mode = mode
	_rebuild_action_cluster()


func apply_profile(profile: PlatformProfile) -> void:
	if not profile:
		return
	control_scale = profile.control_scale
	idle_opacity = profile.idle_opacity
	active_opacity = profile.active_opacity
	_safe_area_insets = profile.safe_area_insets.duplicate()
	_layout_controls()


func set_context(prompt: String = "") -> void:
	if not is_instance_valid(_root):
		return
	var chip := _root.find_node("ContextPrompt", true, false) as PanelContainer
	if is_instance_valid(chip):
		chip.visible = not prompt.empty()
		if chip.visible:
			var label := chip.find_node("Label", true, false) as Label
			if is_instance_valid(label):
				label.text = prompt


func set_stamina_ratio(ratio: float, visible_now: bool = true) -> void:
	if not is_instance_valid(_root):
		return
	var arc := _root.find_node("StaminaArc", true, false) as Control
	if is_instance_valid(arc):
		arc.set_meta("stamina_ratio", clamp(ratio, 0.0, 1.0))
		arc.visible = visible_now
		arc.update()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "MobileControls"
	_root.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.connect("resized", self, "_layout_controls")

	_build_safe_context_chip()
	_build_thumbstick()
	_build_camera_zone()
	_build_action_cluster()
	_build_stamina_arc()
	call_deferred("_layout_controls")


func _layout_controls() -> void:
	if not is_instance_valid(_root) or not is_instance_valid(_thumbstick):
		return
	_thumbstick.rect_position = Vector2(
		float(_safe_area_insets[0]) + 16.0,
		max(float(_safe_area_insets[1]), _root.rect_size.y - float(_safe_area_insets[3]) - 204.0 * control_scale)
	)


func _build_safe_context_chip() -> void:
	var chip := PanelContainer.new()
	chip.name = "ContextPrompt"
	chip.visible = false
	chip.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	chip.rect_position = Vector2(-228.0 * control_scale, -52.0)
	chip.rect_min_size = Vector2(208.0, 44.0) * control_scale
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_panel(chip, 0.68)
	var label := Label.new()
	label.name = "Label"
	label.text = ""
	label.align = Label.ALIGN_CENTER
	label.valign = Label.VALIGN_CENTER
	chip.add_child(label)
	_root.add_child(chip)


func _build_thumbstick() -> void:
	_thumbstick = Control.new()
	_thumbstick.name = "Thumbstick"
	_thumbstick.rect_size = Vector2(170.0, 170.0) * control_scale
	_thumbstick.rect_position = Vector2(34.0, 0.0)
	_thumbstick.mouse_filter = Control.MOUSE_FILTER_STOP
	_thumbstick.modulate.a = idle_opacity
	_thumbstick.connect("gui_input", self, "_on_thumbstick_input")
	_root.add_child(_thumbstick)

	_thumb_base = _make_circle(Vector2(170.0, 170.0) * control_scale, 0.12)
	_thumb_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumbstick.add_child(_thumb_base)

	_thumb_knob = _make_circle(Vector2(68.0, 68.0) * control_scale, 0.38)
	_thumb_knob.rect_position = Vector2(51.0, 51.0) * control_scale
	_thumb_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumbstick.add_child(_thumb_knob)
	_thumb_radius = 72.0 * control_scale


func _build_camera_zone() -> void:
	_camera_zone = Control.new()
	_camera_zone.name = "CameraOrbitZone"
	_camera_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_camera_zone.anchor_left = 0.43
	_camera_zone.anchor_right = 1.0
	_camera_zone.anchor_top = 0.025
	_camera_zone.anchor_bottom = 0.50
	_camera_zone.margin_left = 0.0
	_camera_zone.margin_top = 18.0
	_camera_zone.margin_right = -8.0
	_camera_zone.margin_bottom = -8.0
	_camera_zone.connect("gui_input", self, "_on_camera_input")
	_root.add_child(_camera_zone)


func _build_action_cluster() -> void:
	_action_cluster = Control.new()
	_action_cluster.name = "ActionCluster"
	_action_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_cluster.rect_position = Vector2(-286.0 * control_scale, -286.0 * control_scale)
	_action_cluster.rect_size = Vector2(286.0, 286.0) * control_scale
	_root.add_child(_action_cluster)
	_rebuild_action_cluster()


func _rebuild_action_cluster() -> void:
	if not is_instance_valid(_action_cluster):
		return
	for child in _action_cluster.get_children():
		_action_cluster.remove_child(child)
		child.queue_free()
	_action_buttons.clear()
	_hold_buttons.clear()

	match control_mode:
		ControlMode.ON_FOOT:
			_add_action_button("interact", "O", Vector2(112, 112), 58.0, false)
			_add_action_button("jump", "O", Vector2(186, 54), 44.0, false)
			_add_action_button("dash", "O", Vector2(224, 134), 44.0, true)
			_add_action_button("brace", "O", Vector2(48, 196), 44.0, false)
			_add_action_button("grabLeft", "O", Vector2(48, 54), 40.0, false)
			_add_action_button("grabRight", "O", Vector2(48, 112), 40.0, false)
		ControlMode.CARRYING:
			_add_action_button("dropOrThrow", "O", Vector2(112, 112), 58.0, true)
			_add_action_button("grabLeft", "O", Vector2(34, 104), 44.0, true)
			_add_action_button("grabRight", "O", Vector2(210, 104), 44.0, true)
		ControlMode.DRIVING:
			_add_action_button("accelerate", "O", Vector2(198, 80), 52.0, true)
			_add_action_button("brake", "O", Vector2(198, 188), 52.0, true)
			_add_action_button("handbrake", "O", Vector2(78, 54), 44.0, true)
			_add_action_button("boost", "O", Vector2(48, 188), 44.0, true)
			_add_action_button("exitVehicle", "O", Vector2(112, 112), 44.0, false)


func _add_action_button(action_name: String, _symbol: String, button_position: Vector2, diameter: float, hold: bool) -> void:
	var button := Control.new()
	button.name = action_name
	button.rect_size = Vector2(diameter, diameter) * control_scale
	button.rect_position = button_position * control_scale
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var circle := _make_circle(button.rect_size, 0.32)
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(circle)
	button.modulate.a = idle_opacity
	button.connect("gui_input", self, "_on_action_input", [action_name, hold])
	_action_cluster.add_child(button)
	_action_buttons[action_name] = button


func _make_circle(control_size: Vector2, opacity: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.rect_size = control_size
	panel.rect_min_size = control_size
	_style_panel(panel, opacity)
	return panel


func _style_panel(panel: PanelContainer, opacity: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.22, 0.28, 0.36, opacity)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.82, 0.94, 1.0, 0.38)
	style.corner_radius_top_left = 999
	style.corner_radius_top_right = 999
	style.corner_radius_bottom_left = 999
	style.corner_radius_bottom_right = 999
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	style.shadow_size = 8
	panel.add_stylebox_override("panel", style)


func _on_thumbstick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _thumb_pointer == -1:
			_thumb_pointer = touch.index
			_pointer_down[touch.index] = true
			_update_thumbstick(touch.position)
		elif not touch.pressed and touch.index == _thumb_pointer:
			_thumb_pointer = -1
			_pointer_down.erase(touch.index)
			_reset_thumbstick()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _thumb_pointer:
			_update_thumbstick(drag.position)


func _update_thumbstick(screen_position: Vector2) -> void:
	if not is_instance_valid(_thumbstick):
		return
	var center := _thumbstick.rect_size * 0.5
	var offset: Vector2 = screen_position - center
	if offset.length() > _thumb_radius:
		offset = offset.normalized() * _thumb_radius
	move_value = offset / _thumb_radius
	if move_value.length() < move_deadzone:
		move_value = Vector2.ZERO
	else:
		move_value = move_value.normalized() * ((move_value.length() - move_deadzone) / (1.0 - move_deadzone))
	_thumb_knob.rect_position = center - _thumb_knob.rect_size * 0.5 + offset


func _reset_thumbstick() -> void:
	move_value = Vector2.ZERO
	if is_instance_valid(_thumb_knob):
		_thumb_knob.rect_position = (_thumbstick.rect_size - _thumb_knob.rect_size) * 0.5


func _on_camera_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_camera_touch_positions[touch.index] = touch.position
			if _camera_pointer == -1:
				_camera_pointer = touch.index
				_camera_position = touch.position
				_camera_last_distance = 0.0
			_pointer_down[touch.index] = true
		else:
			_pointer_down.erase(touch.index)
			_camera_touch_positions.erase(touch.index)
			if touch.index == _camera_pointer:
				_camera_pointer = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_camera_touch_positions[drag.index] = drag.position
		if drag.index == _camera_pointer:
			var delta: Vector2 = drag.position - _camera_position
			_camera_position = drag.position
			emit_signal("look", delta)

	var active_positions: Array = []
	for touch_position in _camera_touch_positions.values():
		active_positions.append(touch_position)
	if active_positions.size() >= 2:
		var distance: float = active_positions[0].distance_to(active_positions[1])
		if _camera_last_distance > 0.0:
			emit_signal("look", Vector2(0.0, distance - _camera_last_distance))
		_camera_last_distance = distance


func _on_action_input(event: InputEvent, action_name: String, hold: bool) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_pointer_down[touch.index] = true
			_set_action_pressed(action_name, true)
			if hold:
				_hold_buttons[action_name] = 0.0
			else:
				_emit_action(action_name)
		else:
			_pointer_down.erase(touch.index)
			_set_action_pressed(action_name, false)
			if hold:
				_hold_buttons.erase(action_name)
				match action_name:
					"accelerate":
						emit_signal("accelerate", 0.0)
					"brake":
						emit_signal("brake", 0.0)
					"dropOrThrow":
						emit_signal("drop_or_throw")
					"handbrake":
						emit_signal("handbrake", false)
					"boost":
						emit_signal("boost", false)
					"grabLeft":
						emit_signal("grab_left")
					"grabRight":
						emit_signal("grab_right")


func _process_holds(_delta: float) -> void:
	for action_name in _hold_buttons.keys():
		match action_name:
			"dash":
				emit_signal("dash")
			"accelerate":
				emit_signal("accelerate", 1.0)
			"brake":
				emit_signal("brake", 1.0)
			"handbrake":
				emit_signal("handbrake", true)
			"boost":
				emit_signal("boost", true)


func _emit_action(action_name: String) -> void:
	match action_name:
		"interact":
			emit_signal("interact")
		"jump":
			emit_signal("jump")
		"brace":
			emit_signal("brace")
		"exitVehicle":
			emit_signal("exit_vehicle")
		"grabLeft":
			emit_signal("grab_left")
		"grabRight":
			emit_signal("grab_right")
		"dropOrThrow":
			emit_signal("drop_or_throw")


func _set_action_pressed(action_name: String, pressed: bool) -> void:
	var button := _action_buttons.get(action_name, null) as Control
	if is_instance_valid(button):
		button.modulate.a = active_opacity if pressed else idle_opacity


func _lerp_control_opacity(control: Control, target: float, delta: float) -> void:
	control.modulate.a = lerp(control.modulate.a, target, clamp(delta * 12.0, 0.0, 1.0))


func _build_stamina_arc() -> void:
	var arc := Control.new()
	arc.name = "StaminaArc"
	arc.visible = false
	arc.rect_size = Vector2(150.0, 150.0)
	arc.rect_position = Vector2(-75.0, -75.0)
	arc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	arc.set_meta("stamina_ratio", 1.0)
	arc.connect("draw", self, "_draw_stamina_arc", [arc])
	_root.add_child(arc)


func _draw_stamina_arc(arc: Control) -> void:
	var center := arc.rect_size * 0.5
	var radius := 58.0
	var ratio := float(arc.get_meta("stamina_ratio", 1.0))
	arc.draw_arc(center, radius, PI * 0.65, PI * 2.35, 40, Color(0.82, 0.94, 1.0, 0.18), 5.0)
	arc.draw_arc(
		center,
		radius,
		PI * 0.65,
		PI * 0.65 + PI * 1.7 * ratio,
		40,
		Color(0.72, 0.92, 1.0, 0.78),
		5.0
	)
