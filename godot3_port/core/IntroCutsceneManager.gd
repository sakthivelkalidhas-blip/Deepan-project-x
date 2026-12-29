extends Node

class_name IntroCutsceneManager

signal cutscene_finished

var ui: CanvasLayer
var overlay: ColorRect
var presenter_label: Label
var title_label: Label
var subtitle_label: Label
var active_tween: Tween = null


func _ready() -> void:
	ui = CanvasLayer.new()
	ui.name = "CutsceneUI"
	ui.layer = 100
	add_child(ui)

	overlay = ColorRect.new()
	overlay.color = Color(0.01, 0.01, 0.015, 1)
	overlay.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)

	presenter_label = _create_label(0.12)
	title_label = _create_label(0.42)
	subtitle_label = _create_label(0.56)
	_set_visible(false)


func _create_label(vertical_position: float) -> Label:
	var label := Label.new()
	label.set_anchors_and_margins_preset(Control.PRESET_TOP_WIDE)
	label.margin_top = 720.0 * vertical_position
	label.margin_bottom = label.margin_top + 100.0
	label.align = Label.ALIGN_CENTER
	label.valign = Label.VALIGN_CENTER
	label.autowrap = true
	label.modulate.a = 0.0
	ui.add_child(label)
	return label


func _set_visible(is_visible: bool) -> void:
	ui.visible = is_visible


func start_opening_cutscene() -> void:
	_start_card_sequence("DEEPAN STUDIOS", "PRESENTS", "DEEPAN PROJECT X")


func start_mission_cutscene(job_name: String, objective: String) -> void:
	_start_card_sequence("MISSION START", job_name, objective)


func start_completion_cutscene(job_name: String) -> void:
	_start_card_sequence("MISSION COMPLETE", job_name, "REWARD RECEIVED")


func start_failure_cutscene() -> void:
	_start_card_sequence("MISSION FAILED", "Try again", "Job board reloading")


func _start_card_sequence(
	presenter_text: String, title_text: String, subtitle_text: String
) -> void:
	if is_instance_valid(active_tween):
		active_tween.stop_all()
		active_tween.queue_free()
		active_tween = null

	presenter_label.text = presenter_text
	title_label.text = title_text
	subtitle_label.text = subtitle_text
	presenter_label.modulate.a = 0.0
	title_label.modulate.a = 0.0
	subtitle_label.modulate.a = 0.0
	overlay.modulate.a = 1.0
	_set_visible(true)

	var sfx := get_node_or_null("/root/SfxManager")
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "ui_confirm", -6.0, 1.1)

	active_tween = Tween.new()
	add_child(active_tween)
	var time := 0.0
	active_tween.interpolate_property(presenter_label, "modulate:a", 0.0, 1.0, 0.55, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.55
	active_tween.interpolate_property(title_label, "modulate:a", 0.0, 1.0, 0.65, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.65
	active_tween.interpolate_property(subtitle_label, "modulate:a", 0.0, 1.0, 0.45, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.45 + 1.4
	active_tween.interpolate_property(subtitle_label, "modulate:a", 1.0, 0.0, 0.35, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.35
	active_tween.interpolate_property(title_label, "modulate:a", 1.0, 0.0, 0.45, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.45
	active_tween.interpolate_property(presenter_label, "modulate:a", 1.0, 0.0, 0.35, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	time += 0.35
	active_tween.interpolate_property(overlay, "modulate:a", 1.0, 0.0, 0.45, Tween.TRANS_SINE, Tween.EASE_IN_OUT, time)
	active_tween.connect("tween_all_completed", self, "_finish_cutscene")
	active_tween.start()


func _unhandled_input(event: InputEvent) -> void:
	if ui.visible and event.is_action_pressed("ui_cancel"):
		_finish_cutscene()


func _finish_cutscene() -> void:
	if is_instance_valid(active_tween):
		active_tween.stop_all()
		active_tween.queue_free()
	active_tween = null
	presenter_label.modulate.a = 0.0
	title_label.modulate.a = 0.0
	subtitle_label.modulate.a = 0.0
	_set_visible(false)
	emit_signal("cutscene_finished")
