extends Spatial
class_name CityVehicleController

export var max_speed: float = GameConstants.VEHICLE_MAX_SPEED
export var acceleration: float = GameConstants.VEHICLE_ACCELERATION
export var braking: float = GameConstants.VEHICLE_BRAKING
export var handbrake_drag: float = GameConstants.VEHICLE_HANDBRAKE_DRAG
export var steering_speed: float = GameConstants.VEHICLE_STEERING_SPEED

var driver: KinematicBody = null
var is_driving: bool = false
var speed: float = 0.0
var heading: float = 0.0
var accelerator: float = 0.0
var brake: float = 0.0
var handbrake_active: bool = false
var boost_active: bool = false
var steering: float = 0.0
var _vehicle_camera: Camera
var _driver_camera: Camera = null


func _ready() -> void:
	add_to_group("traffic_vehicle")
	if not has_meta(GameConstants.TRAFFIC_SPEED_KEY):
		set_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0)
	if not has_meta(GameConstants.TRAFFIC_DIRECTION_KEY):
		set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0)
	heading = rotation.y
	_vehicle_camera = Camera.new()
	_vehicle_camera.name = "VehicleFollowCamera"
	_vehicle_camera.translation = Vector3(0.0, 3.2, 7.5)
	_vehicle_camera.rotation_degrees.x = -12.0
	_vehicle_camera.fov = 70.0
	_vehicle_camera.current = false
	add_child(_vehicle_camera)


func _sfx() -> Node:
	return get_node_or_null("/root/SfxManager")


func enter(player: KinematicBody) -> bool:
	if is_instance_valid(driver):
		return false
	driver = player
	is_driving = true
	_driver_camera = driver.find_node("FollowCamera", true, false) as Camera
	driver.set_process(false)
	driver.set_physics_process(false)
	driver.set_process_unhandled_input(false)
	driver.set_process_input(false)
	if is_instance_valid(_vehicle_camera):
		_vehicle_camera.current = true
	speed = abs(float(get_meta(GameConstants.TRAFFIC_SPEED_KEY, speed)))
	set_meta(GameConstants.TRAFFIC_SPEED_KEY, abs(speed))
	var sfx := _sfx()
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "enter_vehicle", -3.0)
		sfx.call("start_engine")
	return true


func exit() -> void:
	if not is_instance_valid(driver):
		return
	driver.set_process(true)
	driver.set_physics_process(true)
	driver.set_process_unhandled_input(true)
	driver.set_process_input(true)
	driver.global_position = global_position + global_transform.basis.x * 2.5 + Vector3.UP * 0.1
	if is_instance_valid(_driver_camera):
		_driver_camera.current = true
	if is_instance_valid(_vehicle_camera):
		_vehicle_camera.current = false
	_driver_camera = null
	driver = null
	is_driving = false
	accelerator = 0.0
	brake = 0.0
	var sfx := _sfx()
	if is_instance_valid(sfx):
		sfx.call("stop_engine")


func set_accelerator(amount: float) -> void:
	accelerator = clamp(amount, -1.0, 1.0)


func set_brake(amount: float) -> void:
	brake = clamp(amount, 0.0, 1.0)


func set_handbrake(active: bool) -> void:
	handbrake_active = active


func set_boost(active: bool) -> void:
	boost_active = active


func set_steering(amount: float) -> void:
	steering = clamp(amount, -1.0, 1.0)


func _process(delta: float) -> void:
	if not is_driving:
		return

	var target_max_speed := max_speed * (1.28 if boost_active else 1.0)
	if accelerator > 0.0:
		speed = move_toward(speed, target_max_speed, acceleration * accelerator * delta)
	elif brake > 0.0:
		speed = move_toward(speed, -target_max_speed * 0.45, braking * brake * delta)
	else:
		var drag := handbrake_drag if handbrake_active else 2.0
		speed = move_toward(speed, 0.0, drag * delta)

	if is_instance_valid(driver) and abs(speed) > 0.5:
		heading += steering * steering_speed * delta * sign(speed)
		rotation.y = heading
		position += -global_transform.basis.z * speed * delta
	set_meta(GameConstants.TRAFFIC_SPEED_KEY, abs(speed))
	var sfx := _sfx()
	if is_instance_valid(sfx):
		sfx.call("update_engine", abs(speed) / max(max_speed, 0.1))
