extends RefCounted
class_name PlatformProfile

var is_touchscreen: bool = false
var safe_area_insets: Vector4 = Vector4.ZERO
var control_scale: float = GameConstants.MOBILE_CONTROL_SCALE
var idle_opacity: float = GameConstants.MOBILE_IDLE_OPACITY
var active_opacity: float = GameConstants.MOBILE_ACTIVE_OPACITY


func refresh(force_touch: bool = false) -> void:
	is_touchscreen = force_touch or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	control_scale = GameConstants.MOBILE_TOUCH_CONTROL_SCALE if is_touchscreen else GameConstants.MOBILE_CONTROL_SCALE
	idle_opacity = GameConstants.MOBILE_IDLE_OPACITY
	active_opacity = GameConstants.MOBILE_ACTIVE_OPACITY
	safe_area_insets = _read_safe_area()


func _read_safe_area() -> Vector4:
	if not is_touchscreen:
		return Vector4(
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN
		)
	var safe_rect := DisplayServer.get_display_safe_area()
	var window_size := DisplayServer.window_get_size()
	return Vector4(
		maxf(GameConstants.MOBILE_SAFE_INSET_MIN, safe_rect.position.x),
		maxf(GameConstants.MOBILE_SAFE_INSET_MIN, safe_rect.position.y),
		maxf(GameConstants.MOBILE_SAFE_INSET_MIN, window_size.x - safe_rect.end.x),
		maxf(GameConstants.MOBILE_SAFE_INSET_MIN, window_size.y - safe_rect.end.y)
	)
