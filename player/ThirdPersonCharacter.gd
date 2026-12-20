extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 12.0
@export var jump_force: float = 10.0
@export var gravity: float = 25.0

var left_hand: Node3D
var right_hand: Node3D
var left_ray: RayCast3D
var right_ray: RayCast3D

var carried_body: RigidBody3D = null
var carried_joint: PinJoint3D = null
var mobile_move: Vector2 = Vector2.ZERO
var mobile_sprinting: bool = false
var mobile_controls: MobileControlsManager
var input_router: InputRouter


func _ready() -> void:
	left_hand = get_node_or_null("LeftHand") as Node3D
	right_hand = get_node_or_null("RightHand") as Node3D
	left_ray = get_node_or_null("LeftHand/RayCast3D") as RayCast3D
	right_ray = get_node_or_null("RightHand/RayCast3D") as RayCast3D
	if is_instance_valid(left_ray):
		left_ray.enabled = true
	if is_instance_valid(right_ray):
		right_ray.enabled = true
	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.register_player(self)
		_connect_input_router(input_router)
		mobile_controls = input_router.mobile_controls as MobileControlsManager


func _connect_input_router(router: InputRouter) -> void:
	router.move.connect(_on_mobile_move)
	router.look.connect(_on_mobile_look)
	router.jump.connect(_on_mobile_jump)
	router.dash.connect(_on_mobile_dash)
	router.grab_left.connect(_on_mobile_grab_left)
	router.grab_right.connect(_on_mobile_grab_right)
	router.drop_or_throw.connect(release_carry)
	router.brace.connect(_on_mobile_brace)


func _physics_process(delta: float) -> void:
	var input_dir := mobile_move
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	if is_instance_valid(input_router) and not input_router.profile.is_touchscreen:
		mobile_sprinting = Input.is_action_pressed("sprint")

	var horizontal := Vector3(input_dir.x, 0.0, input_dir.y)
	var speed := sprint_speed if mobile_sprinting else walk_speed
	velocity.x = horizontal.x * speed
	velocity.z = horizontal.z * speed

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1

	move_and_slide()
	handle_grab(left_ray, left_hand, "grab_left")
	handle_grab(right_ray, right_hand, "grab_right")

	if carried_body:
		carried_body.apply_central_force(
			(
				Vector3(
					randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25)
				)
				* carried_body.mass
			)
		)
	if is_instance_valid(mobile_controls):
		mobile_controls.set_stamina_ratio(
			clampf(1.0 - velocity.length() / sprint_speed, 0.0, 1.0),
			mobile_sprinting or carried_body != null
		)


func handle_grab(ray: RayCast3D, hand: Node3D, action: String) -> void:
	if not is_instance_valid(ray) or not is_instance_valid(hand):
		return
	ray.force_raycast_update()
	if Input.is_action_just_pressed(action) and carried_body == null and ray.is_colliding():
		var collider := ray.get_collider()
		if collider is RigidBody3D:
			carry_body(collider, hand)
	elif Input.is_action_just_released(action) and carried_body:
		release_carry()


func carry_body(body: RigidBody3D, hand: Node3D) -> void:
	body.freeze = true
	carried_joint = PinJoint3D.new()
	carried_joint.name = "CarryJoint"
	hand.add_child(carried_joint)
	carried_joint.global_position = body.global_position
	carried_body = body
	if is_instance_valid(input_router):
		input_router.set_mode("carrying")
	if is_instance_valid(mobile_controls):
		mobile_controls.set_control_mode(MobileControlsManager.ControlMode.CARRYING)
		mobile_controls.set_stamina_ratio(0.65, true)


func release_carry() -> void:
	if carried_joint:
		carried_joint.queue_free()
	carried_joint = null
	if carried_body:
		carried_body.freeze = false
		carried_body = null
	if is_instance_valid(input_router):
		input_router.set_mode("on_foot")
	if is_instance_valid(mobile_controls):
		mobile_controls.set_control_mode(MobileControlsManager.ControlMode.ON_FOOT)
		mobile_controls.set_stamina_ratio(1.0, false)


func _on_mobile_move(direction: Vector2) -> void:
	mobile_move = direction
	mobile_sprinting = direction.length() > 0.82


func _on_mobile_look(_delta: Vector2) -> void:
	pass


func _on_mobile_jump() -> void:
	if is_on_floor():
		velocity.y = jump_force


func _on_mobile_dash() -> void:
	mobile_sprinting = true


func _on_mobile_grab_left() -> void:
	if carried_body == null:
		handle_grab(left_ray, left_hand, "grab_left")


func _on_mobile_grab_right() -> void:
	if carried_body == null:
		handle_grab(right_ray, right_hand, "grab_right")


func _on_mobile_brace() -> void:
	if carried_body:
		carried_body.apply_central_impulse(Vector3.UP * carried_body.mass * 2.0)
