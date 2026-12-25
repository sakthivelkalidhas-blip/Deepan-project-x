extends Node3D
class_name CityVehicleController

@export var max_speed: float = GameConstants.VEHICLE_MAX_SPEED
@export var acceleration: float = GameConstants.VEHICLE_ACCELERATION
@export var braking: float = GameConstants.VEHICLE_BRAKING
@export var handbrake_drag: float = GameConstants.VEHICLE_HANDBRAKE_DRAG
@export var steering_speed: float = GameConstants.VEHICLE_STEERING_SPEED

var driver: CharacterBody3D
var is_driving: bool = false
var speed: float = 0.0
var heading: float = 0.0
var accelerator: float = 0.0
var brake: float = 0.0
var handbrake_active: bool = false
var boost_active: bool = false
var steering: float = 0.0
var _vehicle_camera: Camera3D
var _driver_camera: Camera3D


func _ready() -> void:
	add_to_group("traffic_vehicle")
	if not has_meta(GameConstants.TRAFFIC_SPEED_KEY):
		set_meta(GameConstants.TRAFFIC_SPEED_KEY, 0.0)
	if not has_meta(GameConstants.TRAFFIC_DIRECTION_KEY):
		set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, 1.0)
	heading = rotation.y
	_vehicle_camera = Camera3D.new()
	_vehicle_camera.name = "VehicleFollowCamera"
	_vehicle_camera.position = Vector3(0.0, 3.2, 7.5)
	_vehicle_camera.rotation_degrees.x = -12.0
	_vehicle_camera.fov = 70.0
	_vehicle_camera.current = false
	add_child(_vehicle_camera)


func enter(player: CharacterBody3D) -> bool:
	if is_instance_valid(driver):
		return false
	driver = player
	is_driving = true
	_driver_camera = driver.find_child("FollowCamera", true, false) as Camera3D
	driver.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(_vehicle_camera):
		_vehicle_camera.current = true
	speed = float(get_meta(GameConstants.TRAFFIC_SPEED_KEY, speed))
	set_meta(GameConstants.TRAFFIC_SPEED_KEY, absf(speed))
	return true


func exit() -> void:
	if not is_instance_valid(driver):
		return
	driver.process_mode = Node.PROCESS_MODE_INHERIT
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


func set_accelerator(amount: float) -> void:
	accelerator = clampf(amount, -1.0, 1.0)


func set_brake(amount: float) -> void:
	brake = clampf(amount, 0.0, 1.0)


func set_handbrake(active: bool) -> void:
	handbrake_active = active


func set_boost(active: bool) -> void:
	boost_active = active


func set_steering(amount: float) -> void:
	steering = clampf(amount, -1.0, 1.0)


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

	if is_instance_valid(driver) and absf(speed) > 0.5:
		heading += steering * steering_speed * delta * signf(speed)
		rotation.y = heading
	position += -global_transform.basis.z * speed * delta
	set_meta(GameConstants.TRAFFIC_SPEED_KEY, absf(speed))
