extends Node

signal graphics_changed(preset)

const SETTINGS_PATH := "user://graphics_settings.json"
const PRESETS := ["Low", "Medium", "High"]
const LEGACY_ALIASES := {"Balanced": "Medium", "Ultra": "High"}
const FPS_CAPS := [30, 45, 60, 90]

# Godot 3.6.3 quality profiles.
#   Low    - phones like Redmi 10 and laptops like Dell Vostro 1540 (default)
#   Medium - newer laptops and fast phones
#   High   - ultra high-end PC / flagship phone
# "scale" lowers the 3D viewport resolution, "msaa" uses Viewport.MSAA_*
# values (0 off, 1 = 2x, 2 = 4x), and the lod/visibility values drive the
# runtime performance manager. "terrain_radius" is the island stream radius.
const QUALITY_PROFILES := {
	"Low": {
		"target": "Phone (Redmi 10) and laptop (Dell Vostro 1540)",
		"scale": 0.6,
		"fps": 30,
		"shadows": false,
		"shadow_distance": 45.0,
		"shadow_size": 1024,
		"shadow_splits": 1,
		"ssao": false,
		"ssr": false,
		"glow": false,
		"fog": false,
		"adjustments": false,
		"msaa": 0,
		"fxaa": true,
		"debanding": false,
		"lod_near": 38.0,
		"lod_far": 92.0,
		"render_distance": 150.0,
		"occlusion": true,
		"occlusion_min": 38.0,
		"light_distance": 32.0,
		"terrain_radius": 620.0,
		"terrain_tiles": 1,
		"reflection_steps": 24,
	},
	"Medium": {
		"target": "Newer laptops and fast phones",
		"scale": 0.82,
		"fps": 45,
		"shadows": true,
		"shadow_distance": 110.0,
		"shadow_size": 2048,
		"shadow_splits": 2,
		"ssao": true,
		"ssr": true,
		"glow": true,
		"fog": true,
		"adjustments": true,
		"msaa": 1,
		"fxaa": true,
		"debanding": true,
		"lod_near": 62.0,
		"lod_far": 150.0,
		"render_distance": 270.0,
		"occlusion": true,
		"occlusion_min": 52.0,
		"light_distance": 58.0,
		"terrain_radius": 900.0,
		"terrain_tiles": 2,
		"reflection_steps": 40,
	},
	"High": {
		"target": "Ultra high-end PC or flagship phone",
		"scale": 1.0,
		"fps": 60,
		"shadows": true,
		"shadow_distance": 200.0,
		"shadow_size": 4096,
		"shadow_splits": 4,
		"ssao": true,
		"ssr": true,
		"glow": true,
		"fog": true,
		"adjustments": true,
		"msaa": 2,
		"fxaa": false,
		"debanding": true,
		"lod_near": 82.0,
		"lod_far": 175.0,
		"render_distance": 350.0,
		"occlusion": true,
		"occlusion_min": 64.0,
		"light_distance": 72.0,
		"terrain_radius": 1200.0,
		"terrain_tiles": 3,
		"reflection_steps": 64,
	},
}

var preset: String = "Low"
var fps_cap: int = 30
var resolution_scale: float = 0.6
var thermal_guard: bool = true


func _ready() -> void:
	if OS.has_feature("mobile"):
		preset = "Low"
	load_settings()
	apply_settings()


static func normalize_preset(value: String) -> String:
	var cleaned := value.strip_edges()
	if LEGACY_ALIASES.has(cleaned):
		cleaned = str(LEGACY_ALIASES[cleaned])
	if cleaned in PRESETS:
		return cleaned
	return ""


func load_settings() -> void:
	var file := File.new()
	if not file.file_exists(SETTINGS_PATH):
		return
	if file.open(SETTINGS_PATH, File.READ) != OK:
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse(text)
	if parsed == null or parsed.error != OK:
		return
	if typeof(parsed.result) == TYPE_DICTIONARY:
		var data: Dictionary = parsed.result
		var loaded_preset := normalize_preset(str(data.get("preset", preset)))
		if not loaded_preset.empty():
			preset = loaded_preset
		fps_cap = int(data.get("fps_cap", fps_cap))
		resolution_scale = float(data.get("resolution_scale", resolution_scale))
		thermal_guard = bool(data.get("thermal_guard", true))
	validate_settings()


func validate_settings() -> void:
	var checked := normalize_preset(preset)
	preset = checked if not checked.empty() else "Low"
	if not (fps_cap in FPS_CAPS):
		fps_cap = 30 if preset == "Low" else (60 if preset == "High" else 45)
	resolution_scale = clamp(resolution_scale, 0.5, 1.0)


func set_preset(next_preset: String) -> void:
	var checked := normalize_preset(next_preset)
	if checked.empty():
		return
	preset = checked
	var profile: Dictionary = QUALITY_PROFILES[preset]
	resolution_scale = float(profile["scale"])
	fps_cap = int(profile["fps"])
	apply_settings()
	save_settings()


func cycle_preset() -> String:
	var index: int = PRESETS.find(preset)
	var next_preset: String = str(PRESETS[(index + 1) % PRESETS.size()])
	set_preset(next_preset)
	return preset


func get_profile_description() -> String:
	return get_preset_description(preset)


func get_profile(for_preset: String) -> Dictionary:
	var checked := normalize_preset(for_preset)
	if checked.empty():
		checked = preset
	if not QUALITY_PROFILES.has(checked):
		checked = "Low"
	return QUALITY_PROFILES[checked].duplicate()


func get_preset_description(for_preset: String) -> String:
	var checked := normalize_preset(for_preset)
	if checked.empty():
		checked = "Low"
	var profile: Dictionary = QUALITY_PROFILES[checked]
	var lines := {
		"Low": "Low - phones like Redmi 10 and laptops like Dell Vostro 1540: 60% resolution, no shadows, 30 FPS target",
		"Medium": "Medium - newer laptops and fast phones: 82% resolution, 2 shadow splits, SSAO, SSR, glow, 45 FPS target",
		"High": "High - ultra high-end PC: full resolution, 4 shadow splits, 4x MSAA, SSAO, SSR, glow, 60 FPS target",
	}
	return "%s (%s)" % [str(lines.get(checked, checked)), str(profile.get("target", ""))]


func set_fps_cap(next_fps: int) -> void:
	if next_fps in FPS_CAPS:
		fps_cap = next_fps
		apply_settings()
		save_settings()


func set_resolution_scale(next_scale: float) -> void:
	resolution_scale = clamp(next_scale, 0.5, 1.0)
	apply_settings()
	save_settings()


func set_thermal_guard(enabled: bool) -> void:
	thermal_guard = enabled
	apply_settings()
	save_settings()


func apply_settings() -> void:
	validate_settings()
	var profile: Dictionary = QUALITY_PROFILES[preset]
	var selected_fps: int = fps_cap
	if OS.has_feature("mobile") and thermal_guard:
		selected_fps = min(selected_fps, 45)
	Engine.target_fps = selected_fps

	var viewport := get_viewport()
	if is_instance_valid(viewport):
		var effective_scale: float = min(resolution_scale, float(profile["scale"]))
		var base_width: int = int(ProjectSettings.get_setting("display/window/size/width"))
		var base_height: int = int(ProjectSettings.get_setting("display/window/size/height"))
		if effective_scale < 0.999:
			viewport.size_override_stretch = true
			viewport.set_size_override(true, Vector2(int(round(base_width * effective_scale)), int(round(base_height * effective_scale))))
		else:
			viewport.set_size_override(false, Vector2(base_width, base_height))
			viewport.size_override_stretch = false
		viewport.msaa = int(profile["msaa"])
		viewport.fxaa = bool(profile["fxaa"])
		viewport.debanding = bool(profile["debanding"])

	_apply_scene_quality(profile)
	emit_signal("graphics_changed", preset)


func _apply_scene_quality(profile: Dictionary) -> void:
	var shadow_size: int = int(profile["shadow_size"])
	if VisualServer.has_method("directional_shadow_atlas_set_size"):
		VisualServer.directional_shadow_atlas_set_size(shadow_size, true)
	ProjectSettings.set_setting("rendering/quality/directional_shadow/size", shadow_size)
	ProjectSettings.set_setting(
		"rendering/quality/directional_shadow/soft_shadow_filter_quality",
		3 if int(profile["shadow_splits"]) >= 4 else 2
	)

	for node in get_tree().get_nodes_in_group("graphics_sun"):
		var sun := node as DirectionalLight
		if sun == null:
			continue
		sun.shadow_enabled = bool(profile["shadows"])
		sun.directional_shadow_max_distance = float(profile["shadow_distance"])
		match int(profile["shadow_splits"]):
			4:
				sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_4_SPLITS
				sun.directional_shadow_blend_splits = true
			1:
				sun.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
				sun.directional_shadow_blend_splits = false
			_:
				sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_2_SPLITS
				sun.directional_shadow_blend_splits = true

	for node in get_tree().get_nodes_in_group("graphics_environment"):
		var world := node as WorldEnvironment
		if world == null or not is_instance_valid(world.environment):
			continue
		var environment: Environment = world.environment
		environment.ssao_enabled = bool(profile["ssao"])
		environment.ss_reflections_enabled = bool(profile["ssr"])
		environment.ss_reflections_max_steps = int(profile.get("reflection_steps", 32))
		environment.glow_enabled = bool(profile["glow"])
		environment.fog_enabled = bool(profile["fog"])
		environment.adjustment_enabled = bool(profile["adjustments"])

	for node in get_tree().get_nodes_in_group("graphics_terrain"):
		if node.has_method("apply_graphics_preset"):
			node.call("apply_graphics_preset", preset)

	var performance := get_node_or_null("/root/PerformanceManager")
	if is_instance_valid(performance):
		performance.culling_enabled = true
		performance.occlusion_enabled = bool(profile["occlusion"])
		performance.lod_distances = [float(profile["lod_near"]), float(profile["lod_far"])]
		performance.render_distance = float(profile["render_distance"])
		performance.occlusion_min_distance = float(profile["occlusion_min"])
		performance.light_cull_distance = float(profile["light_distance"])
		performance.update_interval = 0.12 if preset == "Low" else (0.08 if preset == "Medium" else 0.05)


func save_settings() -> bool:
	validate_settings()
	var data := {
		"preset": preset,
		"fps_cap": fps_cap,
		"resolution_scale": resolution_scale,
		"thermal_guard": thermal_guard,
		"engine": "3.6.3",
		"schema_version": 5,
	}
	var file := File.new()
	var error := file.open(SETTINGS_PATH, File.WRITE)
	if error != OK:
		push_error("Graphics settings could not be saved: " + SETTINGS_PATH)
		return false
	file.store_string(JSON.print(data, "\t"))
	file.close()
	return true
