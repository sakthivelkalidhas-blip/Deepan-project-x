extends Node

signal graphics_changed(preset: String)

const SETTINGS_PATH := "user://graphics_settings.json"
const PRESETS := ["Low", "Balanced", "Ultra"]
const FPS_CAPS := [30, 45, 60, 90]

# These are scalable quality targets, not guarantees of a fixed frame rate.
# Low is intended for entry-level Android devices such as Redmi 10A.
# Balanced targets mid-range devices such as Galaxy S20 FE.
# Ultra is intended for high-end phones and desktop GPUs.
const QUALITY_PROFILES := {
	"Low": {
		"scale": 0.65,
		"fps": 30,
		"shadows": false,
		"shadow_distance": 45.0,
		"shadow_size": 1024,
		"ssao": false,
		"ssr": false,
		"glow": false,
		"fog": false,
	},
	"Balanced": {
		"scale": 0.85,
		"fps": 45,
		"shadows": true,
		"shadow_distance": 100.0,
		"shadow_size": 2048,
		"ssao": false,
		"ssr": false,
		"glow": false,
		"fog": true,
	},
	"Ultra": {
		"scale": 1.0,
		"fps": 60,
		"shadows": true,
		"shadow_distance": 180.0,
		"shadow_size": 4096,
		"ssao": true,
		"ssr": true,
		"glow": true,
		"fog": true,
	},
}

var preset: String = "Balanced"
var fps_cap: int = 45
var resolution_scale: float = 0.85
var thermal_guard: bool = true


func _ready() -> void:
	# Start conservatively on phones; players can select a higher tier manually.
	if OS.has_feature("mobile"):
		preset = "Low"
		fps_cap = 30
		resolution_scale = 0.65
	load_settings()
	apply_settings()


func load_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			var data := parsed as Dictionary
			preset = str(data.get("preset", preset)).strip_edges()
			fps_cap = int(data.get("fps_cap", fps_cap))
			resolution_scale = float(data.get("resolution_scale", resolution_scale))
			thermal_guard = bool(data.get("thermal_guard", true))
	validate_settings()


func validate_settings() -> void:
	if not preset in PRESETS:
		preset = "Balanced"
	if not fps_cap in FPS_CAPS:
		fps_cap = 30 if preset == "Low" else (60 if preset == "Ultra" else 45)
	resolution_scale = clampf(resolution_scale, 0.5, 1.0)


func set_preset(next_preset: String) -> void:
	if next_preset in PRESETS:
		preset = next_preset
		var profile: Dictionary = QUALITY_PROFILES[preset]
		resolution_scale = float(profile["scale"])
		fps_cap = int(profile["fps"])
	apply_settings()
	save_settings()


func get_profile_description() -> String:
	match preset:
		"Low":
			return "Entry Android • Redmi 10A class • 30 FPS target"
		"Balanced":
			return "Mid-range phones • Galaxy S20 FE class • 45 FPS target"
		"Ultra":
			return "High-end phones and desktop GPUs • maximum available quality"
	return "Balanced graphics"


func set_fps_cap(next_fps: int) -> void:
	if next_fps in FPS_CAPS:
		fps_cap = next_fps
		apply_settings()
		save_settings()


func set_resolution_scale(next_scale: float) -> void:
	resolution_scale = clampf(next_scale, 0.5, 1.0)
	apply_settings()
	save_settings()


func set_thermal_guard(enabled: bool) -> void:
	thermal_guard = enabled
	apply_settings()
	save_settings()


func apply_settings() -> void:
	validate_settings()
	var profile: Dictionary = QUALITY_PROFILES[preset]
	var selected_fps := fps_cap
	if OS.has_feature("mobile") and thermal_guard:
		selected_fps = mini(selected_fps, 45)
	Engine.max_fps = selected_fps

	var viewport := get_viewport()
	if is_instance_valid(viewport):
		viewport.scaling_3d_scale = minf(resolution_scale, float(profile["scale"]))

	_apply_scene_quality(profile)
	graphics_changed.emit(preset)


func _apply_scene_quality(profile: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group("graphics_sun"):
		if node is DirectionalLight3D:
			var sun := node as DirectionalLight3D
			sun.shadow_enabled = bool(profile["shadows"])
			sun.directional_shadow_max_distance = float(profile["shadow_distance"])
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for node in get_tree().get_nodes_in_group("graphics_environment"):
		if node is WorldEnvironment:
			var world := node as WorldEnvironment
			if not is_instance_valid(world.environment):
				continue
			var environment := world.environment
			environment.ssao_enabled = bool(profile["ssao"])
			environment.ssr_enabled = bool(profile["ssr"])
			environment.glow_enabled = bool(profile["glow"])
			environment.fog_enabled = bool(profile["fog"])
	ProjectSettings.set_setting(
		"rendering/lights_and_shadows/directional_shadow/size",
		int(profile["shadow_size"])
	)


func save_settings() -> bool:
	validate_settings()
	var data := {
		"preset": preset,
		"fps_cap": fps_cap,
		"resolution_scale": resolution_scale,
		"thermal_guard": thermal_guard,
		"device_targets": {
			"Low": "Redmi 10A class entry-level Android",
			"Balanced": "Samsung Galaxy S20 FE class mid-range device",
			"Ultra": "High-end Android and desktop GPU",
		},
		"schema_version": 2,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Graphics settings could not be saved: " + SETTINGS_PATH)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	return true
