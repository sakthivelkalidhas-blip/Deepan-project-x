extends Node

signal move(direction: Vector2)
signal look(delta: Vector2)
signal interact
signal grab_left
signal grab_right
signal drop_or_throw
signal jump
signal dash
signal brace
signal accelerate(amount: float)
signal brake(amount: float)
signal steer(amount: float)
signal handbrake(active: bool)
signal boost(active: bool)
signal exit_vehicle
signal mode_changed(mode: String)

var profile: PlatformProfile = PlatformProfile.new()
var mode: String = "on_foot"
var player: Node
var vehicle: Node
var mobile_controls: Node


func _ready() -> void:
	profile.refresh()
	set_process(true)


func configure(profile_override: PlatformProfile = null) -> void:
	if profile_override:
		profile = profile_override
	else:
		profile.refresh()


func register_mobile_controls(controls: Node) -> void:
	if not is_instance_valid(controls):
		return
	mobile_controls = controls
	controls.move.connect(_on_mobile_move)
	controls.look.connect(look.emit)
	controls.interact.connect(interact.emit)
	controls.grab_left.connect(grab_left.emit)
	controls.grab_right.connect(grab_right.emit)
	controls.drop_or_throw.connect(drop_or_throw.emit)
	controls.jump.connect(jump.emit)
	controls.dash.connect(dash.emit)
	controls.brace.connect(brace.emit)
	controls.accelerate.connect(accelerate.emit)
	controls.brake.connect(brake.emit)
	controls.handbrake.connect(handbrake.emit)
	controls.boost.connect(boost.emit)
	controls.exit_vehicle.connect(exit_vehicle.emit)


func _on_mobile_move(direction: Vector2) -> void:
	move.emit(direction)
	if mode == "driving":
		steer.emit(direction.x)


func register_player(active_player: Node) -> void:
	player = active_player


func register_vehicle(active_vehicle: Node) -> void:
	vehicle = active_vehicle


func set_mode(next_mode: String) -> void:
	if mode == next_mode:
		return
	mode = next_mode
	mode_changed.emit(mode)
	if is_instance_valid(mobile_controls) and mobile_controls.has_method("set_control_mode"):
		match mode:
			"on_foot":
				mobile_controls.set_control_mode(MobileControlsManager.ControlMode.ON_FOOT)
			"carrying":
				mobile_controls.set_control_mode(MobileControlsManager.ControlMode.CARRYING)
			"driving":
				mobile_controls.set_control_mode(MobileControlsManager.ControlMode.DRIVING)


func _process(_delta: float) -> void:
	if profile.is_touchscreen:
		return
	if mode == "driving":
		accelerate.emit(Input.get_action_strength("move_forward"))
		brake.emit(Input.get_action_strength("move_back"))
		steer.emit(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"))
		if Input.is_action_just_pressed("interact"):
			exit_vehicle.emit()
		return
	var direction := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	move.emit(direction)
	if Input.is_action_just_pressed("jump"):
		jump.emit()
	if Input.is_action_just_pressed("interact"):
		interact.emit()
	if Input.is_action_just_pressed("grab_left"):
		grab_left.emit()
	if Input.is_action_just_pressed("grab_right"):
		grab_right.emit()
	if Input.is_action_pressed("sprint"):
		dash.emit()
