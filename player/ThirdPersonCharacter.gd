extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 12.0
@export var jump_force: float = 10.0
@export var gravity: float = 25.0

@onready var left_hand: Node3D = $LeftHand
@onready var right_hand: Node3D = $RightHand
@onready var left_ray: RayCast3D = $LeftHand/RayCast3D
@onready var right_ray: RayCast3D = $RightHand/RayCast3D

var carried_body: RigidBody3D = null
var carried_joint: PinJoint3D = null


func _ready() -> void:
	left_ray.enabled = true
	right_ray.enabled = true


func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	var horizontal := Vector3(input_dir.x, 0.0, input_dir.y)
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = horizontal.x * speed
	velocity.z = horizontal.z * speed

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_force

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


func handle_grab(ray: RayCast3D, hand: Node3D, action: String) -> void:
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


func release_carry() -> void:
	if carried_joint:
		carried_joint.queue_free()
	carried_joint = null
	if carried_body:
		carried_body.freeze = false
		carried_body = null
