extends CharacterBody3D

@export var walk_speed: float = GameConstants.PLAYER_WALK_SPEED
@export var sprint_speed: float = GameConstants.PLAYER_SPRINT_SPEED
@export var jump_force: float = GameConstants.PLAYER_JUMP_FORCE
@export var gravity: float = GameConstants.PLAYER_GRAVITY

var left_hand: Node3D
var right_hand: Node3D
var left_ray: RayCast3D
var right_ray: RayCast3D
var camera_pivot: Node3D
var camera: Camera3D
var carried_body: RigidBody3D
var carried_joint: PinJoint3D
var _carried_hand: Node3D
var mobile_move: Vector2 = Vector2.ZERO
var mobile_sprinting: bool = false
var camera_yaw: float = 0.0
var camera_pitch: float = GameConstants.CAMERA_PITCH_MIN

var mobile_controls: MobileControlsManager
var input_router: InputRouter
const DEFAULT_PLAYER_MODEL_PATH: String = "res://assets/glb/q-animated-characters-Casual_Male-default.glb"
var _player_animation_player: AnimationPlayer
var _player_current_animation: String = ""


func _ready() -> void:
	_create_fallback_model()
	_cache_player_animation_player()
	left_hand = get_node_or_null("LeftHand") as Node3D
	right_hand = get_node_or_null("RightHand") as Node3D
	left_ray = get_node_or_null("LeftHand/RayCast3D") as RayCast3D
	right_ray = get_node_or_null("RightHand/RayCast3D") as RayCast3D
	for ray in [left_ray, right_ray]:
		if is_instance_valid(ray):
			ray.enabled = true
	_create_camera()

	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.register_player(self)
		input_router.move.connect(_on_move)
		input_router.look.connect(_on_mobile_look)
		input_router.jump.connect(_on_jump)
		input_router.dash.connect(_on_dash)
		input_router.grab_left.connect(_on_grab_left)
		input_router.grab_right.connect(_on_grab_right)
		input_router.drop_or_throw.connect(release_carry)
		input_router.brace.connect(_on_brace)
		mobile_controls = input_router.mobile_controls as MobileControlsManager


func _create_fallback_model() -> void:
	var existing := get_node_or_null("PlayerModel") as Node3D
	if is_instance_valid(existing):
		return

	var model_resource := load(DEFAULT_PLAYER_MODEL_PATH)
	if model_resource is PackedScene:
		var player_model := (model_resource as PackedScene).instantiate()
		if player_model is Node3D:
			player_model.name = "PlayerModel"
			add_child(player_model)
			return

	var gltf_document := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var gltf_error := gltf_document.append_from_file(
		ProjectSettings.globalize_path(DEFAULT_PLAYER_MODEL_PATH),
		gltf_state
	)
	if gltf_error == OK:
		var gltf_root := gltf_document.generate_scene(gltf_state)
		if gltf_root is Node3D:
			gltf_root.name = "PlayerModel"
			add_child(gltf_root)
			return

	var model := MeshInstance3D.new()
	model.name = "PlayerModel"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	model.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.42, 0.78)
	model.material_override = material
	model.position.y = 0.9
	add_child(model)


func _create_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3.UP * 1.7
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0.0, 0.0, GameConstants.CAMERA_DISTANCE_DEFAULT)
	camera.fov = 65.0
	camera.current = true
	camera_pivot.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw = wrapf(
			camera_yaw - event.relative.x * GameConstants.CAMERA_MOUSE_SENSITIVITY,
			GameConstants.CAMERA_YAW_MIN,
			GameConstants.CAMERA_YAW_MAX
		)
		camera_pitch = clampf(
			camera_pitch - event.relative.y * GameConstants.CAMERA_MOUSE_SENSITIVITY,
			GameConstants.CAMERA_PITCH_MIN,
			GameConstants.CAMERA_PITCH_MAX
		)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED
			if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
			else Input.MOUSE_MODE_VISIBLE
		)


func _physics_process(delta: float) -> void:
	var input_dir := mobile_move
	if input_dir.length_squared() > 1.0:
		input_dir = input_dir.normalized()

	if is_instance_valid(input_router) and not input_router.profile.is_touchscreen:
		input_dir = Vector2(
			Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
		)
		if input_dir.length_squared() > 1.0:
			input_dir = input_dir.normalized()
		mobile_sprinting = Input.is_action_pressed("sprint")

	var local_direction := Vector3(input_dir.x, 0.0, input_dir.y)
	var horizontal := Basis(Vector3.UP, camera_yaw) * local_direction
	var speed := sprint_speed if mobile_sprinting else walk_speed
	velocity.x = horizontal.x * speed
	velocity.z = horizontal.z * speed
	if not is_on_floor():
		velocity.y -= gravity * maxf(delta, GameConstants.PHYSICS_MIN_DELTA)
	elif velocity.y <= 0.0:
		velocity.y = -0.1
	move_and_slide()
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	if horizontal.length_squared() > 0.01:
		var model := get_node_or_null("PlayerModel") as Node3D
		if is_instance_valid(model):
			model.rotation.y = lerp_angle(model.rotation.y, atan2(horizontal.x, horizontal.z), 0.18)
	if is_instance_valid(carried_body) and is_instance_valid(_carried_hand):
		carried_body.global_position = _carried_hand.global_position + _carried_hand.global_transform.basis.z * -0.45
	_update_player_animation(horizontal)

	handle_grab(left_ray, left_hand, "grab_left")
	handle_grab(right_ray, right_hand, "grab_right")
	_update_carry_feedback()


func _cache_player_animation_player() -> void:
	var model := get_node_or_null("PlayerModel") as Node3D
	if is_instance_valid(model):
		_player_animation_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _update_player_animation(horizontal: Vector3) -> void:
	if not is_instance_valid(_player_animation_player):
		return
	var moving := horizontal.length_squared() > 0.01
	var carrying := is_instance_valid(carried_body)
	var hint := "idle"
	if moving:
		hint = "walk_carry" if carrying else ("run" if mobile_sprinting else "walk")
	var target_name := _resolve_player_animation(hint)
	if target_name.is_empty() and moving and carrying:
		target_name = _resolve_player_animation("walk")
	if target_name.is_empty() and moving and mobile_sprinting:
		target_name = _resolve_player_animation("walk")
	if target_name.is_empty():
		return
	if target_name != _player_current_animation or not _player_animation_player.is_playing():
		var animation := _player_animation_player.get_animation(target_name)
		if animation:
			animation.loop_mode = Animation.LOOP_LINEAR
		_player_animation_player.play(target_name)
		_player_current_animation = target_name


func _resolve_player_animation(hint: String) -> String:
	if not is_instance_valid(_player_animation_player):
		return ""
	var keywords: Array[String] = []
	match hint:
		"idle":
			keywords = ["idle", "stand", "breath"]
		"walk_carry":
			keywords = ["walk_carry", "carry_walk", "carry", "walk"]
		"run":
			keywords = ["run", "sprint", "jog"]
		"walk":
			keywords = ["walk", "locomotion", "move"]
	for animation_name in _player_animation_player.get_animation_list():
		var normalized := animation_name.to_lower().replace(" ", "_")
		for keyword in keywords:
			if normalized.contains(keyword):
				return animation_name
	return ""


func handle_grab(ray: RayCast3D, hand: Node3D, action: String) -> void:
	if not is_instance_valid(ray) or not is_instance_valid(hand):
		return
	ray.force_raycast_update()
	if Input.is_action_just_pressed(action) and carried_body == null and ray.is_colliding():
		var collider := ray.get_collider()
		if collider is RigidBody3D:
			carry_body(collider as RigidBody3D, hand)
	elif Input.is_action_just_released(action) and is_instance_valid(carried_body):
		release_carry()


func carry_body(body: RigidBody3D, hand: Node3D) -> void:
	if body == null:
		return
	body.freeze = true
	body.global_position = hand.global_position + hand.global_transform.basis.z * -0.45
	carried_body = body
	_carried_hand = hand
	if is_instance_valid(input_router):
		input_router.set_mode("carrying")


func release_carry() -> void:
	if is_instance_valid(carried_joint):
		carried_joint.queue_free()
	carried_joint = null
	if is_instance_valid(carried_body):
		carried_body.freeze = false
	carried_body = null
	_carried_hand = null
	if is_instance_valid(input_router):
		input_router.set_mode("on_foot")


func _update_carry_feedback() -> void:
	if not is_instance_valid(mobile_controls):
		return
	var ratio := clampf(
		1.0 - velocity.length() / maxf(sprint_speed, GameConstants.PHYSICS_MIN_DELTA),
		0.0,
		1.0
	)
	mobile_controls.set_stamina_ratio(ratio, mobile_sprinting or is_instance_valid(carried_body))


func _on_move(direction: Vector2) -> void:
	mobile_move = direction.limit_length(1.0)
	mobile_sprinting = mobile_move.length() >= GameConstants.PLAYER_SPRINT_THRESHOLD


func _on_mobile_look(delta: Vector2) -> void:
	camera_yaw = wrapf(
		camera_yaw - delta.x * 0.003,
		GameConstants.CAMERA_YAW_MIN,
		GameConstants.CAMERA_YAW_MAX
	)
	camera_pitch = clampf(
		camera_pitch - delta.y * 0.003,
		GameConstants.CAMERA_PITCH_MIN,
		GameConstants.CAMERA_PITCH_MAX
	)


func _on_jump() -> void:
	if is_on_floor():
		velocity.y = jump_force


func _on_dash() -> void:
	mobile_sprinting = true


func _try_grab(ray: RayCast3D, hand: Node3D) -> void:
	if is_instance_valid(carried_body) or not is_instance_valid(ray) or not is_instance_valid(hand):
		return
	ray.force_raycast_update()
	if ray.is_colliding():
		var collider := ray.get_collider()
		if collider is RigidBody3D:
			carry_body(collider as RigidBody3D, hand)


func _on_grab_left() -> void:
	_try_grab(left_ray, left_hand)


func _on_grab_right() -> void:
	_try_grab(right_ray, right_hand)


func _on_brace() -> void:
	if is_instance_valid(carried_body):
		carried_body.apply_central_impulse(
			Vector3.UP * clampf(carried_body.mass, GameConstants.CARGO_MASS_DEFAULT, GameConstants.CARGO_MASS_MAX) * 2.0
		)
