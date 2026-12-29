extends Node

signal move(direction)
signal look(delta)
signal interact
signal grab_left
signal grab_right
signal drop_or_throw
signal jump
signal dash
signal brace
signal accelerate(amount)
signal brake(amount)
signal steer(amount)
signal handbrake(active)
signal boost(active)
signal exit_vehicle
signal mode_changed(mode)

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
	controls.connect("move", self, "_on_mobile_move")
	controls.connect("look", self, "_forward_look")
	controls.connect("interact", self, "_forward_interact")
	controls.connect("grab_left", self, "_forward_grab_left")
	controls.connect("grab_right", self, "_forward_grab_right")
	controls.connect("drop_or_throw", self, "_forward_drop_or_throw")
	controls.connect("jump", self, "_forward_jump")
	controls.connect("dash", self, "_forward_dash")
	controls.connect("brace", self, "_forward_brace")
	controls.connect("accelerate", self, "_forward_accelerate")
	controls.connect("brake", self, "_forward_brake")
	controls.connect("handbrake", self, "_forward_handbrake")
	controls.connect("boost", self, "_forward_boost")
	controls.connect("exit_vehicle", self, "_forward_exit_vehicle")


func _forward_look(delta: Vector2) -> void:
	emit_signal("look", delta)


func _forward_interact() -> void:
	emit_signal("interact")


func _forward_grab_left() -> void:
	emit_signal("grab_left")


func _forward_grab_right() -> void:
	emit_signal("grab_right")


func _forward_drop_or_throw() -> void:
	emit_signal("drop_or_throw")


func _forward_jump() -> void:
	emit_signal("jump")


func _forward_dash() -> void:
	emit_signal("dash")


func _forward_brace() -> void:
	emit_signal("brace")


func _forward_accelerate(amount: float) -> void:
	emit_signal("accelerate", amount)


func _forward_brake(amount: float) -> void:
	emit_signal("brake", amount)


func _forward_handbrake(active: bool) -> void:
	emit_signal("handbrake", active)


func _forward_boost(active: bool) -> void:
	emit_signal("boost", active)


func _forward_exit_vehicle() -> void:
	emit_signal("exit_vehicle")


func _on_mobile_move(direction: Vector2) -> void:
	emit_signal("move", direction)
	if mode == "driving":
		emit_signal("steer", direction.x)


func register_player(active_player: Node) -> void:
	player = active_player


func register_vehicle(active_vehicle: Node) -> void:
	vehicle = active_vehicle


func set_mode(next_mode: String) -> void:
	if mode == next_mode:
		return
	mode = next_mode
	emit_signal("mode_changed", mode)
	if is_instance_valid(mobile_controls) and mobile_controls.has_method("set_control_mode"):
		match mode:
			"on_foot":
				mobile_controls.call("set_control_mode", MobileControlsManager.ControlMode.ON_FOOT)
			"carrying":
				mobile_controls.call("set_control_mode", MobileControlsManager.ControlMode.CARRYING)
			"driving":
				mobile_controls.call("set_control_mode", MobileControlsManager.ControlMode.DRIVING)


func _process(_delta: float) -> void:
	if profile.is_touchscreen:
		return
	if mode == "driving":
		emit_signal("accelerate", Input.get_action_strength("move_forward"))
		emit_signal("brake", Input.get_action_strength("move_back"))
		emit_signal("steer", Input.get_action_strength("move_right") - Input.get_action_strength("move_left"))
		if Input.is_action_just_pressed("interact"):
			emit_signal("exit_vehicle")
		return
	var direction := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	emit_signal("move", direction)
	if Input.is_action_just_pressed("jump"):
		emit_signal("jump")
	if Input.is_action_just_pressed("interact"):
		emit_signal("interact")
	if Input.is_action_just_pressed("grab_left"):
		emit_signal("grab_left")
	if Input.is_action_just_pressed("grab_right"):
		emit_signal("grab_right")
	if Input.is_action_pressed("sprint"):
		emit_signal("dash")
