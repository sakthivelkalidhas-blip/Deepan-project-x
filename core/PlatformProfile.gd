extends RefCounted
class_name PlatformProfile

var is_touchscreen: bool = false
var safe_area_insets: Vector4 = Vector4.ZERO
var control_scale: float = 1.0
var idle_opacity: float = 0.25
var active_opacity: float = 0.78


func refresh(force_touch: bool = false) -> void:
	is_touchscreen = force_touch or DisplayServer.is_touchscreen_available()
	control_scale = 0.85 if is_touchscreen else 1.0
	idle_opacity = 0.25
	active_opacity = 0.78
	safe_area_insets = _read_safe_area()


func _read_safe_area() -> Vector4:
	if not is_touchscreen:
		return Vector4(18.0, 18.0, 18.0, 18.0)
	var safe_rect := DisplayServer.get_display_safe_area()
	var window_size := DisplayServer.window_get_size()
	return Vector4(
		maxf(18.0, safe_rect.position.x),
		maxf(18.0, safe_rect.position.y),
		maxf(18.0, window_size.x - safe_rect.end.x),
		maxf(18.0, window_size.y - safe_rect.end.y)
	)
