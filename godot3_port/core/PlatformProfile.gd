extends Reference
class_name PlatformProfile

var is_touchscreen: bool = false
# [left, top, right, bottom] safe-area insets.
var safe_area_insets: Array = [18.0, 18.0, 18.0, 18.0]
var control_scale: float = GameConstants.MOBILE_CONTROL_SCALE
var idle_opacity: float = GameConstants.MOBILE_IDLE_OPACITY
var active_opacity: float = GameConstants.MOBILE_ACTIVE_OPACITY


func refresh(force_touch: bool = false) -> void:
	is_touchscreen = force_touch or OS.has_feature("mobile") or (OS.has_feature("mobile") or (OS.has_method("has_touchscreen_available") and OS.has_touchscreen_available()))
	control_scale = GameConstants.MOBILE_TOUCH_CONTROL_SCALE if is_touchscreen else GameConstants.MOBILE_CONTROL_SCALE
	idle_opacity = GameConstants.MOBILE_IDLE_OPACITY
	active_opacity = GameConstants.MOBILE_ACTIVE_OPACITY
	safe_area_insets = _read_safe_area()


func _read_safe_area() -> Array:
	if not is_touchscreen:
		return [
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN,
			GameConstants.MOBILE_SAFE_INSET_MIN,
		]
	var safe_rect: Rect2 = OS.get_window_safe_area()
	var window_size: Vector2 = OS.window_size
	return [
		max(GameConstants.MOBILE_SAFE_INSET_MIN, safe_rect.position.x),
		max(GameConstants.MOBILE_SAFE_INSET_MIN, safe_rect.position.y),
		max(GameConstants.MOBILE_SAFE_INSET_MIN, window_size.x - (safe_rect.position.x + safe_rect.size.x)),
		max(GameConstants.MOBILE_SAFE_INSET_MIN, window_size.y - (safe_rect.position.y + safe_rect.size.y)),
	]
