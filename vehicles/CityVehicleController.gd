extends Node3D
class_name CityVehicleController

@export var max_speed: float = 22.0
@export var acceleration: float = 14.0
@export var braking: float = 28.0
@export var handbrake_drag: float = 10.0
@export var steering_speed: float = 1.8

var driver: CharacterBody3D
var is_driving: bool = false
var speed: float = 0.0
var heading: float = 0.0
var accelerator: float = 0.0
var brake: float = 0.0
var handbrake_active: bool = false
var boost_active: bool = false
var steering: float = 0.0


func _ready() -> void:
	add_to_group("traffic_vehicle")
	# Preserve metadata initialized by the traffic spawner.  NPC reactions read
	# these values, so runtime controllers must not reset them unconditionally.
	if not has_meta("traffic_speed"):
		set_meta("traffic_speed", 0.0)
	if not has_meta("traffic_direction"):
		set_meta("traffic_direction", 1.0)
	heading = rotation.y


func enter(player: CharacterBody3D) -> bool:
	if is_instance_valid(driver):
		return false
	driver = player
	is_driving = true
	driver.process_mode = Node.PROCESS_MODE_DISABLED
	set_meta("traffic_speed", absf(speed))
	return true


func exit() -> void:
	if not is_instance_valid(driver):
		return
	driver.process_mode = Node.PROCESS_MODE_INHERIT
	driver.global_position = global_position + global_transform.basis.x * 5.0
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
	position += global_transform.basis.z * speed * delta
	set_meta("traffic_speed", absf(speed))
