extends Node

signal graphics_changed(preset: String)

const SETTINGS_PATH := "user://graphics_settings.json"
const PRESETS := ["Smooth", "Standard", "High", "Ultra"]
const FPS_CAPS := [30, 45, 60, 90]

var preset: String = "Standard"
var fps_cap: int = 45
var resolution_scale: float = 1.0
var thermal_guard: bool = true


func _ready() -> void:
	load_settings()
	apply_settings()


func load_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			var data := parsed as Dictionary
			preset = str(data.get("preset", "Standard")).strip_edges()
			fps_cap = int(data.get("fps_cap", 45))
			resolution_scale = float(data.get("resolution_scale", 1.0))
			thermal_guard = bool(data.get("thermal_guard", true))
	validate_settings()


func validate_settings() -> void:
	if not preset in PRESETS:
		preset = "Standard"
	if not fps_cap in FPS_CAPS:
		fps_cap = 45
	resolution_scale = clampf(resolution_scale, 0.6, 1.0)


func set_preset(next_preset: String) -> void:
	validate_settings()
	if next_preset in PRESETS:
		preset = next_preset
	match preset:
		"Smooth":
			resolution_scale = minf(resolution_scale, 0.75)
			fps_cap = mini(fps_cap, 45)
		"Standard":
			resolution_scale = minf(resolution_scale, 1.0)
			fps_cap = mini(fps_cap, 45)
	apply_settings()
	save_settings()


func set_fps_cap(next_fps: int) -> void:
	if next_fps in FPS_CAPS:
		fps_cap = next_fps
		apply_settings()
		save_settings()


func set_resolution_scale(next_scale: float) -> void:
	resolution_scale = clampf(next_scale, 0.6, 1.0)
	apply_settings()
	save_settings()


func set_thermal_guard(enabled: bool) -> void:
	thermal_guard = enabled
	apply_settings()
	save_settings()


func apply_settings() -> void:
	validate_settings()
	Engine.max_fps = fps_cap
	ProjectSettings.set_setting("rendering/scaling_3d/scale", resolution_scale)
	ProjectSettings.set_setting("rendering/renderer/rendering_method", "gl_compatibility")

	match preset:
		"Smooth":
			_apply_render_budget(0.75, false, false)
		"Standard":
			_apply_render_budget(1.0, false, true)
		"High":
			_apply_render_budget(1.0, true, true)
		"Ultra":
			_apply_render_budget(1.0, true, true)
	graphics_changed.emit(preset)


func _apply_render_budget(scale: float, ssao: bool, shadows: bool) -> void:
	ProjectSettings.set_setting("rendering/scaling_3d/scale", minf(resolution_scale, scale))
	ProjectSettings.set_setting("rendering/environment/ssao/quality", ssao)
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 2048 if shadows else 1024)
	ProjectSettings.set_setting("rendering/driver/development_driver", 1)

	if OS.has_feature("mobile") and thermal_guard:
		Engine.max_fps = mini(fps_cap, 45)


func save_settings() -> bool:
	validate_settings()
	var data := {
		"preset": preset,
		"fps_cap": fps_cap,
		"resolution_scale": resolution_scale,
		"thermal_guard": thermal_guard,
		"target": "normal_6gb_android",
		"schema_version": 1,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Graphics settings could not be saved: " + SETTINGS_PATH)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	return true
