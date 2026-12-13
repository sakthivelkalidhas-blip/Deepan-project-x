extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 12.0
@export var jump_force: float = 10.0
@export var gravity: float = 25.0

var velocity: Vector3

# Grab system
@onready var left_hand: Node3D = $LeftHand
@onready var right_hand: Node3D = $RightHand
@onready var left_ray: RayCast3D = $LeftHand/RayCast3D
@onready var right_ray: RayCast3D = $RightHand/RayCast3D

var carried_body: RigidBody3D = null

func _ready() -> void:
    velocity = Vector3.ZERO
    # Ensure raycasts are disabled initially
    left_ray.enabled = false
    right_ray.enabled = false
    set_process_input(true)

func _physics_process(delta: float) -> void:
    # ----- Movement -----
    var input_dir = Vector3.ZERO
    input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    input_dir.z = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    input_dir = input_dir.normalized()
    var speed = walk_speed
    if Input.get_action_strength("sprint"):
        speed = sprint_speed
    velocity.x = input_dir.x * speed
    velocity.z = input_dir.z * speed
    velocity.y = move_and_slide(velocity, Vector3.UP).y  # gravity handled by CharacterBody3D

    # ----- Jump -----
    if is_on_floor() and Input.get_action_just_pressed("jump"):
        velocity.y = jump_force

    # Apply gravity (handled automatically by CharacterBody3D)

    # ----- Grab System -----
    handle_grab()

    # ----- Wobble (if carrying) -----
    if carried_body:
        # Apply a small random force based on carried_body's mass
        var wobble_force = Vector3(
            randf_range(-0.5, 0.5),
            randf_range(-0.5, 0.5),
            randf_range(-0.5, 0.5)
        ) * carried_body.mass * 0.01
        apply_central_force(wobble_force)

func handle_grab():
    # Left hand
    if Input.is_action_just_pressed("grab_left") and not left_ray.is_colliding():
        left_ray.cast_to = Vector3(0, 0, -1)  # forward direction; adjust as needed
        left_ray.enabled = true
        left_ray.force_raycast_update()
        if left_ray.is_colliding():
            var collider = left_ray.get_collider()
            if collider is RigidBody3D and carried_body == null:
                carry_body(collider, left_hand)

    # Release left hand
    if Input.is_action_just_released("grab_left") and carried_body:
        var joint = get_joint_from_hand(left_hand, carried_body)
        if joint:
            joint.queue_free()
        carried_body.mode = RigidBody3D.MODE_RIGID
        carried_body = null

    # Right hand
    if Input.is_action_just_pressed("grab_right") and not right_ray.is_colliding():
        right_ray.cast_to = Vector3(0, 0, -1)
        right_ray.enabled = true
        right_ray.force_raycast_update()
        if right_ray.is_colliding():
            var collider = right_ray.get_collider()
            if collider is RigidBody3D and carried_body == null:
                carry_body(collider, right_hand)

    # Release right hand
    if Input.is_action_just_released("grab_right") and carried_body:
        var joint = get_joint_from_hand(right_hand, carried_body)
        if joint:
            joint.queue_free()
        carried_body.mode = RigidBody3D.MODE_RIGID
        carried_body = null

func carry_body(body: RigidBody3D, hand: Node3D):
    body.mode = RigidBody3D.MODE_KINEMATIC
    var joint = PinJoint3D.new()
    joint.node_a = hand
    joint.node_b = body
    hand.add_child(joint)  # attach to hand
    carried_body = body

func release_carry(hand: Node3D):
    if carried_body:
        var joint = get_joint_from_hand(hand, carried_body)
        if joint:
            joint.queue_free()
        carried_body.mode = RigidBody3D.MODE_RIGID
        carried_body = null

func get_joint_from_hand(hand: Node3D, body: RigidBody3D) -> PinJoint3D:
    for child in hand.get_children():
        if child is PinJoint3D and child.node_b == body:
            return child
    return null

func get_carryed_body_from_hand(hand: Node3D) -> RigidBody3D:
    for child in hand.get_children():
        if child is PinJoint3D:
            return child.node_b
    return null