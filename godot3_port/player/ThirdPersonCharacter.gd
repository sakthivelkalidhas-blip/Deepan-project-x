extends KinematicBody

export var walk_speed: float = GameConstants.PLAYER_WALK_SPEED
export var sprint_speed: float = GameConstants.PLAYER_SPRINT_SPEED
export var jump_force: float = GameConstants.PLAYER_JUMP_FORCE
export var gravity: float = GameConstants.PLAYER_GRAVITY

var left_hand: Spatial
var right_hand: Spatial
var left_ray: RayCast
var right_ray: RayCast
var camera_pivot: Spatial
var camera: Camera
var carried_body: RigidBody = null
var carried_joint: PinJoint = null
var _carried_hand: Spatial = null
var mobile_move: Vector2 = Vector2.ZERO
var mobile_sprinting: bool = false
var camera_yaw: float = 0.0
var camera_pitch: float = GameConstants.CAMERA_PITCH_MIN

var mobile_controls: MobileControlsManager
var input_router: InputRouter
const DEFAULT_PLAYER_MODEL_PATH: String = "res://assets/glb/q-animated-characters-Casual_Male-default.glb"
var _player_animation_player: AnimationPlayer
var _player_current_animation: String = ""
var _footstep_timer: float = 0.0


var velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	_create_fallback_model()
	_cache_player_animation_player()
	left_hand = get_node_or_null("LeftHand") as Spatial
	right_hand = get_node_or_null("RightHand") as Spatial
	left_ray = get_node_or_null("LeftHand/RayCast") as RayCast
	right_ray = get_node_or_null("RightHand/RayCast") as RayCast
	for ray in [left_ray, right_ray]:
		if is_instance_valid(ray):
			ray.enabled = true
	_create_camera()

	input_router = get_node_or_null("/root/InputRouter") as InputRouter
	if is_instance_valid(input_router):
		input_router.register_player(self)
		input_router.connect("move", self, "_on_move")
		input_router.connect("look", self, "_on_mobile_look")
		input_router.connect("jump", self, "_on_jump")
		input_router.connect("dash", self, "_on_dash")
		input_router.connect("grab_left", self, "_on_grab_left")
		input_router.connect("grab_right", self, "_on_grab_right")
		input_router.connect("drop_or_throw", self, "release_carry")
		input_router.connect("brace", self, "_on_brace")
		mobile_controls = input_router.mobile_controls as MobileControlsManager


func _create_fallback_model() -> void:
	var existing := get_node_or_null("PlayerModel") as Spatial
	if is_instance_valid(existing):
		return

	var model_resource = load(DEFAULT_PLAYER_MODEL_PATH)
	if model_resource is PackedScene:
		var player_model = (model_resource as PackedScene).instance()
		if player_model is Spatial:
			player_model.name = "PlayerModel"
			add_child(player_model)
			var texture_library := get_node_or_null("/root/TextureLibrary")
			if texture_library != null:
				texture_library.apply_character_materials(player_model)
			return
		player_model.queue_free()

	var model := MeshInstance.new()
	model.name = "PlayerModel"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.mid_height = 0.9
	mesh.radial_segments = 10
	mesh.rings = 5
	model.mesh = mesh
	model.material_override = MeshUtils.make_standard_material(Color(0.18, 0.42, 0.78), 0.7, 0.0)
	model.translation = Vector3.UP * 0.9
	add_child(model)


func _create_camera() -> void:
	camera_pivot = Spatial.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.translation = Vector3.UP * 1.7
	add_child(camera_pivot)
	camera = Camera.new()
	camera.name = "FollowCamera"
	camera.translation = Vector3(0.0, 0.0, GameConstants.CAMERA_DISTANCE_DEFAULT)
	camera.fov = 65.0
	camera.far = 520.0
	camera.current = true
	camera_pivot.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw = wrapf(
			camera_yaw - event.relative.x * GameConstants.CAMERA_MOUSE_SENSITIVITY,
			GameConstants.CAMERA_YAW_MIN,
			GameConstants.CAMERA_YAW_MAX
		)
		camera_pitch = clamp(
			camera_pitch - event.relative.y * GameConstants.CAMERA_MOUSE_SENSITIVITY,
			GameConstants.CAMERA_PITCH_MIN,
			GameConstants.CAMERA_PITCH_MAX
		)
	if event is InputEventKey and event.pressed and event.scancode == KEY_ESCAPE:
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
		velocity.y -= gravity * max(delta, GameConstants.PHYSICS_MIN_DELTA)
	elif velocity.y <= 0.0:
		velocity.y = -0.1
	velocity = move_and_slide(velocity, Vector3.UP)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	if horizontal.length_squared() > 0.01:
		var model := get_node_or_null("PlayerModel") as Spatial
		if is_instance_valid(model):
			model.rotation.y = lerp_angle(model.rotation.y, atan2(horizontal.x, horizontal.z), 0.18)
	if is_instance_valid(carried_body) and is_instance_valid(_carried_hand):
		carried_body.global_position = _carried_hand.global_position + _carried_hand.global_transform.basis.z * -0.45
	_update_player_animation(horizontal)
	_update_footsteps(delta, horizontal)

	handle_grab(left_ray, left_hand, "grab_left")
	handle_grab(right_ray, right_hand, "grab_right")
	_update_carry_feedback()


func _update_footsteps(delta: float, horizontal: Vector3) -> void:
	_footstep_timer -= delta
	if _footstep_timer > 0.0:
		return
	if horizontal.length_squared() > 0.1 and is_on_floor():
		_footstep_timer = 0.32 if mobile_sprinting else 0.48
		var sfx := get_node_or_null("/root/SfxManager")
		if is_instance_valid(sfx):
			sfx.call("play_sfx", "footstep", -12.0, 0.9 + randf() * 0.2)


func _cache_player_animation_player() -> void:
	var model := get_node_or_null("PlayerModel") as Spatial
	if is_instance_valid(model):
		_player_animation_player = model.find_node("AnimationPlayer", true, false) as AnimationPlayer


func _update_player_animation(horizontal: Vector3) -> void:
	if not is_instance_valid(_player_animation_player):
		return
	var moving := horizontal.length_squared() > 0.01
	var carrying := is_instance_valid(carried_body)
	var hint := "idle"
	if moving:
		hint = "walk_carry" if carrying else ("run" if mobile_sprinting else "walk")
	var target_name := _resolve_player_animation(hint)
	if target_name.empty() and moving and carrying:
		target_name = _resolve_player_animation("walk")
	if target_name.empty() and moving and mobile_sprinting:
		target_name = _resolve_player_animation("walk")
	if target_name.empty():
		return
	if target_name != _player_current_animation or not _player_animation_player.is_playing():
		var animation := _player_animation_player.get_animation(target_name)
		if animation:
			animation.loop = true
		_player_animation_player.play(target_name)
		_player_current_animation = target_name


func _resolve_player_animation(hint: String) -> String:
	if not is_instance_valid(_player_animation_player):
		return ""
	var keywords: Array = []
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
		var normalized := str(animation_name).to_lower().replace(" ", "_")
		for keyword in keywords:
			if normalized.find(keyword) >= 0:
				return str(animation_name)
	return ""


func handle_grab(ray: RayCast, hand: Spatial, action: String) -> void:
	if not is_instance_valid(ray) or not is_instance_valid(hand):
		return
	ray.force_raycast_update()
	if Input.is_action_just_pressed(action) and carried_body == null and ray.is_colliding():
		var collider := ray.get_collider()
		if collider is RigidBody:
			carry_body(collider as RigidBody, hand)
	elif Input.is_action_just_released(action) and is_instance_valid(carried_body):
		release_carry()


func carry_body(body: RigidBody, hand: Spatial) -> void:
	if body == null:
		return
	body.mode = RigidBody.MODE_STATIC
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
		carried_body.mode = RigidBody.MODE_RIGID
		carried_body = null
	_carried_hand = null
	if is_instance_valid(input_router):
		input_router.set_mode("on_foot")


func _update_carry_feedback() -> void:
	if not is_instance_valid(mobile_controls):
		return
	var ratio := clamp(
		1.0 - velocity.length() / max(sprint_speed, GameConstants.PHYSICS_MIN_DELTA),
		0.0,
		1.0
	)
	mobile_controls.set_stamina_ratio(ratio, mobile_sprinting or is_instance_valid(carried_body))


func _on_move(direction: Vector2) -> void:
	mobile_move = direction
	if mobile_move.length() > 1.0:
		mobile_move = mobile_move.normalized()
	mobile_sprinting = mobile_move.length() >= GameConstants.PLAYER_SPRINT_THRESHOLD


func _on_mobile_look(delta: Vector2) -> void:
	camera_yaw = wrapf(
		camera_yaw - delta.x * 0.003,
		GameConstants.CAMERA_YAW_MIN,
		GameConstants.CAMERA_YAW_MAX
	)
	camera_pitch = clamp(
		camera_pitch - delta.y * 0.003,
		GameConstants.CAMERA_PITCH_MIN,
		GameConstants.CAMERA_PITCH_MAX
	)


func _on_jump() -> void:
	if is_on_floor():
		velocity.y = jump_force


func _on_dash() -> void:
	mobile_sprinting = true


func _try_grab(ray: RayCast, hand: Spatial) -> void:
	if is_instance_valid(carried_body) or not is_instance_valid(ray) or not is_instance_valid(hand):
		return
	ray.force_raycast_update()
	if ray.is_colliding():
		var collider := ray.get_collider()
		if collider is RigidBody:
			carry_body(collider as RigidBody, hand)


func _on_grab_left() -> void:
	_try_grab(left_ray, left_hand)


func _on_grab_right() -> void:
	_try_grab(right_ray, right_hand)


func _on_brace() -> void:
	if is_instance_valid(carried_body):
		var impulse := Vector3.UP * clamp(carried_body.mass, GameConstants.CARGO_MASS_DEFAULT, GameConstants.CARGO_MASS_MAX) * 2.0
		carried_body.apply_impulse(Vector3.UP * 0.35, impulse)
