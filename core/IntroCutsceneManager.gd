extends Node

class_name IntroCutsceneManager

signal cutscene_finished

var ui: CanvasLayer
var overlay: ColorRect
var presenter_label: Label
var title_label: Label
var subtitle_label: Label
var active_tween: Tween


func _ready() -> void:
	ui = CanvasLayer.new()
	ui.name = "CutsceneUI"
	ui.layer = 100
	add_child(ui)

	overlay = ColorRect.new()
	overlay.color = Color(0.01, 0.01, 0.015, 1)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)

	presenter_label = _create_label(0.12)
	title_label = _create_label(0.42)
	subtitle_label = _create_label(0.56)
	_set_visible(false)


func _create_label(vertical_position: float) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 720.0 * vertical_position
	label.offset_bottom = label.offset_top + 100.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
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
	if active_tween:
		active_tween.kill()

	presenter_label.text = presenter_text
	title_label.text = title_text
	subtitle_label.text = subtitle_text
	presenter_label.modulate.a = 0.0
	title_label.modulate.a = 0.0
	subtitle_label.modulate.a = 0.0
	overlay.modulate.a = 1.0
	_set_visible(true)

	active_tween = create_tween()
	active_tween.set_parallel(false)
	active_tween.tween_property(presenter_label, "modulate:a", 1.0, 0.55)
	active_tween.tween_property(title_label, "modulate:a", 1.0, 0.65)
	active_tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.45)
	active_tween.tween_interval(1.4)
	active_tween.tween_property(subtitle_label, "modulate:a", 0.0, 0.35)
	active_tween.tween_property(title_label, "modulate:a", 0.0, 0.45)
	active_tween.tween_property(presenter_label, "modulate:a", 0.0, 0.35)
	active_tween.tween_property(overlay, "modulate:a", 0.0, 0.45)
	active_tween.finished.connect(_finish_cutscene)


func _unhandled_input(event: InputEvent) -> void:
	if ui.visible and event.is_action_pressed("ui_cancel"):
		_finish_cutscene()


func _finish_cutscene() -> void:
	if active_tween:
		active_tween.kill()
	active_tween = null
	presenter_label.modulate.a = 0.0
	title_label.modulate.a = 0.0
	subtitle_label.modulate.a = 0.0
	_set_visible(false)
	cutscene_finished.emit()
