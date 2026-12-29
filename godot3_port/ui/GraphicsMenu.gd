extends CanvasLayer

# Small always-available graphics selector: Low, Medium, High.
# Press G in the game to cycle the three levels. The chosen level is saved by
# GraphicsManager in user://graphics_settings.json.

var _panel: PanelContainer
var _buttons: Dictionary = {}
var _description: Label
var _fps_label: Label
var _fps_timer: float = 0.0
var _fps_value: float = 0.0


func _ready() -> void:
	layer = 5
	_panel = PanelContainer.new()
	_panel.name = "GraphicsPanel"
	_panel.margin_left = 16.0
	_panel.margin_top = 16.0
	_panel.margin_right = 16.0
	add_child(_panel)
	# Right of the top-left minimap so the panel text stays readable.
	_panel.rect_position = Vector2(360.0, 16.0)
	_panel.rect_min_size = Vector2(270.0, 0.0)

	var column := VBoxContainer.new()
	column.name = "Column"
	_panel.add_child(column)

	var title := Label.new()
	title.text = "GRAPHICS (G to cycle)"
	title.add_color_override("font_color", Color(0.72, 0.94, 1.0))
	column.add_child(title)

	var row := HBoxContainer.new()
	row.name = "Levels"
	column.add_child(row)
	var graphics := get_node_or_null("/root/GraphicsManager")
	if is_instance_valid(graphics):
		for level in graphics.get("PRESETS"):
			var button := Button.new()
			button.text = str(level)
			button.focus_mode = Control.FOCUS_NONE
			button.connect("pressed", self, "_on_level_pressed", [str(level)])
			row.add_child(button)
			_buttons[str(level)] = button
		if not graphics.is_connected("graphics_changed", self, "_on_graphics_changed"):
			graphics.connect("graphics_changed", self, "_on_graphics_changed")

	_description = Label.new()
	_description.name = "Description"
	_description.autowrap = true
	_description.rect_min_size = Vector2(260.0, 0.0)
	_description.add_color_override("font_color", Color(0.88, 0.90, 0.94))
	column.add_child(_description)

	_fps_label = Label.new()
	_fps_label.name = "FPS"
	_fps_label.add_color_override("font_color", Color(0.80, 0.95, 0.80))
	column.add_child(_fps_label)
	_refresh()


func _refresh() -> void:
	var graphics := get_node_or_null("/root/GraphicsManager")
	if not is_instance_valid(graphics):
		return
	var current := str(graphics.get("preset"))
	for level in _buttons.keys():
		var button: Button = _buttons[level]
		button.disabled = level == current
	if is_instance_valid(_description):
		_description.text = str(graphics.call("get_profile_description"))


func _on_level_pressed(level: String) -> void:
	var graphics := get_node_or_null("/root/GraphicsManager")
	if is_instance_valid(graphics):
		graphics.call("set_preset", level)


func _on_graphics_changed(_preset: String) -> void:
	_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.scancode == KEY_G:
			var graphics := get_node_or_null("/root/GraphicsManager")
			if is_instance_valid(graphics):
				graphics.call("cycle_preset")
				var sfx := get_node_or_null("/root/SfxManager")
				if is_instance_valid(sfx):
					sfx.call("play_sfx", "ui_click")
				get_tree().set_input_as_handled()


func _process(delta: float) -> void:
	_fps_timer += delta
	if _fps_timer >= 0.5:
		_fps_timer = 0.0
		_fps_value = Engine.get_frames_per_second()
		var performance := get_node_or_null("/root/PerformanceManager")
		var extra := ""
		if is_instance_valid(performance):
			var stats: Dictionary = performance.get_stats()
			extra = " | chunks %d/%d" % [int(stats.get("visible_chunks", 0)), int(stats.get("chunks", 0))]
		_fps_label.text = "FPS %d%s" % [int(round(_fps_value)), extra]
