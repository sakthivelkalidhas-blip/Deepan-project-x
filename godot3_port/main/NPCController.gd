extends KinematicBody

class_name NPCController

signal npc_state_changed(npc, new_state)
signal npc_fallen(npc)
signal npc_audio_hook(npc, hook_name)

enum State {
	WANDERING,
	IDLE_SOCIALIZING,
	WORKING,
	FLEEING,
	RAGDOLL_RECOVERING,
}

enum Personality {
	CALM,
	CAUTIOUS,
	AGGRESSIVE,
}

var velocity: Vector3 = Vector3.ZERO

export var gravity: float = 24.0
export var ragdoll_duration: float = GameConstants.TIMER_RAGDOLL
export var recovery_duration: float = GameConstants.TIMER_RECOVERY

var npc_id: int = -1
var personality: int = Personality.CALM
var walk_speed: float = 1.5
var current_state: int = State.WANDERING
var ragdoll_immunity_timer: float = 0.0

var waypoint: Vector3 = Vector3.ZERO
var work_point: Vector3 = Vector3.ZERO
var flee_source: Vector3 = Vector3.ZERO
var state_timer: float = 0.0
var stuck_timer: float = 0.0
var previous_position: Vector3 = Vector3.ZERO

var _body_collision: CollisionShape
var _ragdoll_proxy: RigidBody
var _ragdoll_collision: CollisionShape
var _model: Spatial = null
var _recovery_elapsed: float = 0.0
var _ragdoll_elapsed: float = 0.0
var _recovering: bool = false
var _reaction_bubble: Label3D
var _reaction_timer: float = 0.0
var _interaction_indicator: Label3D
var _interaction_cooldown: float = 0.0
var _offered_job_name: String = ""
var _crosswalk_wait: float = 0.0
var _crosswalk_checked_for_waypoint: bool = false
var _model_path: String = ""
var _model_rest_transform: Transform = Transform()
var _stuck_sample_position: Vector3 = Vector3.ZERO
var _stuck_sample_timer: float = 0.0
var _pool_active: bool = true
var _view_culled: bool = false


func _ready() -> void:
	_create_body_collision()
	_create_ragdoll_proxy()
	_create_reaction_bubble()
	_create_interaction_indicator()


func _on_pool_release() -> void:
	deactivate()


func _on_pool_acquire() -> void:
	_view_culled = false


func configure(config: Dictionary) -> void:
	npc_id = int(config.get("npc_id", npc_id))
	name = "NPC_%03d" % npc_id
	personality = int(config.get("personality", Personality.CALM))
	personality = int(clamp(personality, 0, Personality.size() - 1))
	walk_speed = float(config.get("walk_speed", rand_range(1.2, 2.4)))

	apply_appearance(str(config.get("model_path", "")), float(config.get("scale", 1.0)))
	waypoint = config.get("waypoint", global_position)
	work_point = config.get("work_point", global_position)
	_offered_job_name = str(config.get("job_name", ""))
	_update_interaction_indicator()
	set_state(State.WANDERING)
	_set_walking_animation("walk")


func apply_appearance(model_path: String, model_scale: float) -> void:
	if is_instance_valid(_model) and _model_path == model_path:
		_model.scale = Vector3.ONE * model_scale
		return
	if is_instance_valid(_model):
		_model.get_parent().remove_child(_model)
		_model.queue_free()
		_model = null
	_model_path = model_path

	var resource = null
	if not model_path.empty():
		resource = load(model_path)
	if resource is PackedScene:
		var instance = (resource as PackedScene).instance()
		if instance is Spatial:
			_model = instance as Spatial
			add_child(_model)
			_model.scale = Vector3.ONE * model_scale
			var texture_library := get_node_or_null("/root/TextureLibrary")
			if texture_library != null:
				texture_library.apply_character_materials(_model)
			return
		instance.queue_free()
	# Fallback capsule when the GLB is missing.
	var fallback := MeshInstance.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.38
	mesh.mid_height = 0.79
	mesh.radial_segments = 8
	mesh.rings = 4
	fallback.mesh = mesh
	var material := MeshUtils.make_standard_material(Color.from_hsv(randf(), 0.55, 0.82), 0.8, 0.0)
	fallback.material_override = material
	fallback.translation = Vector3.UP * 0.95
	_model = fallback
	add_child(_model)


func set_view_culled(culled: bool) -> void:
	if not _pool_active:
		return
	if _view_culled == culled:
		return
	_view_culled = culled
	visible = not culled
	set_process(not culled)
	set_physics_process(not culled)


func set_state(next_state: int) -> void:
	if not is_inside_tree():
		return
	if current_state == next_state:
		return

	current_state = next_state
	state_timer = 0.0
	stuck_timer = 0.0

	match next_state:
		State.WANDERING:
			_set_walking_animation("walk")
		State.IDLE_SOCIALIZING:
			_set_walking_animation("idle")
		State.WORKING:
			_set_walking_animation("idle")
		State.FLEEING:
			_set_walking_animation("run")
		State.RAGDOLL_RECOVERING:
			_enter_ragdoll()

	emit_signal("npc_state_changed", self, next_state)


func react_to_danger(source_position: Vector3, intensity: float = 1.0) -> void:
	if ragdoll_immunity_timer > 0.0 or current_state == State.RAGDOLL_RECOVERING:
		return

	var distance := global_position.distance_to(source_position)
	if personality == Personality.CAUTIOUS:
		intensity *= 1.25
	elif personality == Personality.AGGRESSIVE:
		intensity *= 0.75

	if intensity >= 0.9 or distance < 8.0:
		flee_source = source_position
		set_state(State.FLEEING)


func trigger_ragdoll(source_position: Vector3, impulse_strength: float = 7.0) -> void:
	if ragdoll_immunity_timer > 0.0:
		return
	var direction := (global_position - source_position).normalized()
	if direction.length_squared() < 0.1:
		direction = -global_transform.basis.z
	direction.y = clamp(direction.y + 0.45, 0.2, 1.0)
	set_state(State.RAGDOLL_RECOVERING)
	_ragdoll_proxy.linear_velocity = direction * impulse_strength
	_ragdoll_proxy.apply_impulse(Vector3.UP * 0.35, direction * impulse_strength)
	emit_signal("npc_fallen", self)


func reset_state() -> void:
	ragdoll_immunity_timer = 0.0
	_ragdoll_elapsed = 0.0
	_recovery_elapsed = 0.0
	_recovering = false
	velocity = Vector3.ZERO
	current_state = State.WANDERING
	_recover_character()


func react_to_player(context: String, source_position: Vector3) -> void:
	if _reaction_timer > 0.8:
		return
	match context:
		"sprint":
			if personality == Personality.CAUTIOUS:
				_show_reaction("Hey, watch it!")
			elif personality == Personality.AGGRESSIVE:
				_show_reaction("Where's the fire?")
			else:
				_show_reaction("Whoa!")
			react_to_danger(source_position, 0.8)
		"cargo":
			_show_reaction("Careful with that!")
		"bump":
			_show_reaction("Watch where you're going!")
			trigger_ragdoll(source_position, 5.5)
		"reckless_vehicle":
			_show_reaction("Crazy driver!")
			react_to_danger(source_position, 1.4)


func show_reaction(text: String) -> void:
	_show_reaction(text)


func activate() -> void:
	_pool_active = true
	_view_culled = false
	visible = true
	add_to_group("npc")
	set_process(true)
	set_physics_process(true)
	if is_instance_valid(_body_collision):
		_body_collision.disabled = false
	if is_instance_valid(_ragdoll_proxy):
		_ragdoll_proxy.mode = RigidBody.MODE_STATIC
		_ragdoll_proxy.visible = false


func deactivate() -> void:
	_pool_active = false
	_view_culled = false
	visible = false
	if is_in_group("npc"):
		remove_from_group("npc")
	velocity = Vector3.ZERO
	set_process(false)
	set_physics_process(false)
	if is_instance_valid(_body_collision):
		_body_collision.disabled = true
	if is_instance_valid(_reaction_bubble):
		_reaction_bubble.visible = false
	if is_instance_valid(_interaction_indicator):
		_interaction_indicator.visible = false
	if is_instance_valid(_ragdoll_proxy):
		_ragdoll_proxy.mode = RigidBody.MODE_STATIC
		_ragdoll_proxy.linear_velocity = Vector3.ZERO
		_ragdoll_proxy.angular_velocity = Vector3.ZERO
		_ragdoll_proxy.visible = false


func _process(delta: float) -> void:
	_reaction_timer = max(_reaction_timer - delta, 0.0)
	if is_instance_valid(_reaction_bubble) and _reaction_timer <= 0.0:
		_reaction_bubble.visible = false
	_interaction_cooldown = max(_interaction_cooldown - delta, 0.0)
	_update_interaction(delta)


func _physics_process(delta: float) -> void:
	ragdoll_immunity_timer = max(ragdoll_immunity_timer - delta, 0.0)

	match current_state:
		State.WANDERING:
			_update_wandering(delta)
		State.IDLE_SOCIALIZING:
			_update_idle(delta)
		State.WORKING:
			_update_working(delta)
		State.FLEEING:
			_update_fleeing(delta)
		State.RAGDOLL_RECOVERING:
			_update_ragdoll(delta)

	_stuck_sample_timer += delta
	if _stuck_sample_timer >= 1.0:
		if (current_state == State.WANDERING or current_state == State.FLEEING) and global_position.distance_to(_stuck_sample_position) < 0.15:
			waypoint = Vector3.ZERO
			_request_new_waypoint()
		_stuck_sample_position = global_position
		_stuck_sample_timer = 0.0
	previous_position = global_position


func _update_wandering(delta: float) -> void:
	state_timer += delta
	if waypoint == Vector3.ZERO or global_position.distance_to(waypoint) < 1.2:
		if state_timer > 2.0:
			_request_schedule_transition()
		_request_new_waypoint()
		return
	_move_towards(waypoint, walk_speed, delta)


func _update_idle(delta: float) -> void:
	state_timer += delta
	velocity.x = 0.0
	velocity.z = 0.0
	_apply_gravity(delta)
	velocity = move_and_slide(velocity, Vector3.UP)
	if state_timer > rand_range(3.0, 7.0):
		_request_schedule_transition()


func _update_working(delta: float) -> void:
	state_timer += delta
	if work_point != Vector3.ZERO and global_position.distance_to(work_point) > 1.0:
		_move_towards(work_point, walk_speed * 0.8, delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_apply_gravity(delta)
		velocity = move_and_slide(velocity, Vector3.UP)
	if state_timer > rand_range(8.0, 16.0):
		_request_schedule_transition()


func _update_fleeing(delta: float) -> void:
	state_timer += delta
	var away := (global_position - flee_source).normalized()
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -global_transform.basis.z
	velocity.x = away.x * walk_speed * 1.7
	velocity.z = away.z * walk_speed * 1.7
	_apply_gravity(delta)
	_face_direction(away)
	velocity = move_and_slide(velocity, Vector3.UP)
	if state_timer > 5.0:
		_request_schedule_transition()


func _update_ragdoll(delta: float) -> void:
	if _recovering:
		_update_recovery(delta)
		return
	_ragdoll_elapsed += delta
	if is_instance_valid(_ragdoll_proxy) and _ragdoll_proxy.mode != RigidBody.MODE_STATIC:
		if is_instance_valid(_model):
			_model.global_transform = _ragdoll_proxy.global_transform
	if _ragdoll_elapsed >= ragdoll_duration:
		_start_recovery()


func _enter_ragdoll() -> void:
	_ragdoll_elapsed = 0.0
	_recovery_elapsed = 0.0
	_recovering = false
	velocity = Vector3.ZERO
	if is_instance_valid(_model):
		_model_rest_transform = _model.transform
	if is_instance_valid(_body_collision):
		_body_collision.disabled = true
	if is_instance_valid(_ragdoll_proxy):
		_ragdoll_proxy.global_position = global_position
		_ragdoll_proxy.mode = RigidBody.MODE_RIGID
		_ragdoll_proxy.visible = false
		_ragdoll_proxy.linear_velocity = Vector3.ZERO
		_ragdoll_proxy.angular_velocity = Vector3(
			rand_range(-2.0, 2.0),
			rand_range(-1.0, 1.0),
			rand_range(-2.0, 2.0)
		)


func _start_recovery() -> void:
	_recovering = true
	ragdoll_immunity_timer = 1.5
	_recovery_elapsed = 0.0
	if is_instance_valid(_ragdoll_proxy):
		_ragdoll_proxy.mode = RigidBody.MODE_STATIC
		_ragdoll_proxy.linear_velocity = Vector3.ZERO
		_ragdoll_proxy.angular_velocity = Vector3.ZERO


func _update_recovery(delta: float) -> void:
	_recovery_elapsed += delta
	var target: Transform = global_transform
	target.origin = _ragdoll_proxy.global_position
	target.basis = Basis()
	global_position = global_position.linear_interpolate(
		Vector3(target.origin.x, max(target.origin.y, 0.95), target.origin.z),
		delta * 5.0
	)
	var safe_recovery_duration: float = max(recovery_duration, 0.1)
	rotation.z = sin(_recovery_elapsed * 18.0) * 0.12 * (1.0 - _recovery_elapsed / safe_recovery_duration)
	if _recovery_elapsed >= safe_recovery_duration:
		_recover_character()


func _recover_character() -> void:
	_recovering = false
	if is_instance_valid(_ragdoll_proxy):
		_ragdoll_proxy.mode = RigidBody.MODE_STATIC
		_ragdoll_proxy.linear_velocity = Vector3.ZERO
		_ragdoll_proxy.angular_velocity = Vector3.ZERO
		_ragdoll_proxy.visible = false
	rotation = Vector3.ZERO
	if is_instance_valid(_model):
		_model.transform = _model_rest_transform
	if is_instance_valid(_body_collision) and _pool_active:
		_body_collision.disabled = false
	velocity = Vector3.ZERO
	set_state(State.WANDERING)
	_request_new_waypoint()


func _request_new_waypoint() -> void:
	_crosswalk_checked_for_waypoint = false
	var manager := get_node_or_null("/root/NPCManager")
	if manager and manager.has_method("get_new_waypoint"):
		waypoint = manager.call("get_new_waypoint", global_position)
	else:
		var angle := randf() * TAU
		waypoint = global_position + Vector3(cos(angle) * rand_range(8.0, 18.0), 0.0, sin(angle) * rand_range(8.0, 18.0))


func _request_schedule_transition() -> void:
	var roll := randf()
	if roll < 0.45:
		set_state(State.WANDERING)
	elif roll < 0.72:
		set_state(State.IDLE_SOCIALIZING)
	elif roll < 0.88:
		set_state(State.WORKING)
	else:
		set_state(State.FLEEING)
		var manager := get_node_or_null("/root/NPCManager")
		if manager and manager.has_method("get_player_position"):
			flee_source = manager.call("get_player_position")


func _move_towards(target: Vector3, speed: float, delta: float) -> void:
	var direction := (target - global_position)
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity = move_and_slide(velocity, Vector3.UP)
		return

	if _crossing_road(global_position, target) and not _crosswalk_checked_for_waypoint:
		_crosswalk_wait = rand_range(0.8, 2.2)
		_crosswalk_checked_for_waypoint = true
	if _crosswalk_wait > 0.0:
		_crosswalk_wait -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		velocity = move_and_slide(velocity, Vector3.UP)
		return

	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_apply_gravity(delta)
	_face_direction(direction)
	velocity = move_and_slide(velocity, Vector3.UP)
	for index in range(get_slide_count()):
		var collision: KinematicCollision = get_slide_collision(index)
		if collision and collision.get_collider() and collision.get_normal().dot(Vector3.UP) < 0.5:
			_request_new_waypoint()
			break


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1


func _face_direction(direction: Vector3) -> void:
	if direction.length_squared() > 0.01:
		var target_yaw := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 0.12)


func _crossing_road(from: Vector3, to: Vector3) -> bool:
	var road_coordinates := [-140.0, -92.0, -44.0, 4.0, 52.0, 100.0, 148.0]
	for coordinate in road_coordinates:
		if (
			min(from.x, to.x) <= coordinate + 7.0
			and max(from.x, to.x) >= coordinate - 7.0
		):
			if abs(from.z - coordinate) < 18.0 or abs(to.z - coordinate) < 18.0:
				return true
		if (
			min(from.z, to.z) <= coordinate + 7.0
			and max(from.z, to.z) >= coordinate - 7.0
		):
			if abs(from.x - coordinate) < 18.0 or abs(to.x - coordinate) < 18.0:
				return true
	return false


func _create_reaction_bubble() -> void:
	_reaction_bubble = WorldLabel.create("", 40, Color(1.0, 0.96, 0.88, 1.0), Color(0.02, 0.02, 0.03, 0.9), 0.0045, 6, true, 0.0)
	_reaction_bubble.name = "ReactionBubble"
	_reaction_bubble.translation = Vector3.UP * 2.35
	_reaction_bubble.visible = false
	add_child(_reaction_bubble)


func _create_interaction_indicator() -> void:
	_interaction_indicator = WorldLabel.create("", 42, Color(1.0, 0.82, 0.2, 1.0), Color(0.02, 0.02, 0.03, 0.9), 0.0055, 6, true, 0.0)
	_interaction_indicator.name = "JobIndicator"
	_interaction_indicator.translation = Vector3.UP * 2.7
	_interaction_indicator.visible = false
	add_child(_interaction_indicator)


func _show_reaction(text: String) -> void:
	if not is_instance_valid(_reaction_bubble):
		return
	_reaction_bubble.text = text
	_reaction_bubble.visible = true
	_reaction_timer = 2.2
	emit_signal("npc_audio_hook", self, "npc_reaction:" + text.to_lower().replace(" ", "_"))
	var sfx := get_node_or_null("/root/SfxManager")
	if is_instance_valid(sfx):
		sfx.call("play_sfx", "reaction", -10.0, 0.9 + randf() * 0.25)


func _update_interaction_indicator() -> void:
	if not is_instance_valid(_interaction_indicator):
		return
	if _offered_job_name.empty():
		_interaction_indicator.visible = false
		return
	var mission_manager := get_node_or_null("/root/MissionManager")
	if not is_instance_valid(mission_manager):
		_interaction_indicator.text = "[E] Job: " + _offered_job_name
		return
	var current_mission = mission_manager.get("current_mission")
	if current_mission == null:
		_interaction_indicator.text = "[E] Job: " + _offered_job_name
	elif str(current_mission.get("job_name")) == _offered_job_name:
		_interaction_indicator.text = "[E] Turn in: " + _offered_job_name
	else:
		_interaction_indicator.text = "[E] Mission in progress"


func _update_interaction(_delta: float) -> void:
	if _offered_job_name.empty():
		if is_instance_valid(_interaction_indicator):
			_interaction_indicator.visible = false
		return

	_update_interaction_indicator()
	var player = null
	var players := get_tree().get_nodes_in_group("player")
	if not players.empty():
		player = players[0] as Spatial
	if not is_instance_valid(player):
		return
	var in_range := global_position.distance_to(player.global_position) <= 3.2
	if is_instance_valid(_interaction_indicator) and not _view_culled:
		_interaction_indicator.visible = in_range
	if in_range and Input.is_action_just_pressed("interact") and _interaction_cooldown <= 0.0:
		_interaction_cooldown = 0.75
		interact_with_job_giver()


func offered_job_name() -> String:
	return _offered_job_name


func interact_with_job_giver() -> void:
	if _interaction_cooldown > 0.0:
		return
	_interaction_cooldown = 0.75
	_interact_with_job_giver()


func _interact_with_job_giver() -> void:
	var mission_manager := get_node_or_null("/root/MissionManager")
	var game_manager := get_node_or_null("/root/GameManager")
	if not is_instance_valid(mission_manager) or not is_instance_valid(game_manager):
		_show_reaction("Jobs are temporarily unavailable.")
		return

	var current_mission = mission_manager.get("current_mission")
	if current_mission == null:
		if bool(game_manager.call("select_job_from_board", _offered_job_name)):
			_show_reaction("Thanks. The job is on.")
	elif str(current_mission.get("job_name")) == _offered_job_name:
		if int(mission_manager.call("get_progress")) >= 100:
			mission_manager.call("complete_mission")
			_show_reaction("Good work!")
		else:
			_show_reaction("Complete the objective first.")
	else:
		_show_reaction("Finish your current job first.")


func _create_body_collision() -> void:
	_body_collision = CollisionShape.new()
	var shape := CapsuleShape.new()
	shape.radius = 0.38
	shape.height = 1.55
	_body_collision.shape = shape
	_body_collision.translation = Vector3.UP * 0.95
	add_child(_body_collision)


func _create_ragdoll_proxy() -> void:
	_ragdoll_proxy = RigidBody.new()
	_ragdoll_proxy.name = "RagdollProxy"
	_ragdoll_proxy.mode = RigidBody.MODE_STATIC
	_ragdoll_proxy.visible = false
	_ragdoll_proxy.collision_layer = 0
	_ragdoll_proxy.collision_mask = 1
	_ragdoll_collision = CollisionShape.new()
	var shape := CapsuleShape.new()
	shape.radius = 0.38
	shape.height = 1.35
	_ragdoll_collision.shape = shape
	_ragdoll_proxy.add_child(_ragdoll_collision)
	add_child(_ragdoll_proxy)
	_ragdoll_proxy.set_as_toplevel(true)


func _set_walking_animation(animation_hint: String) -> void:
	if not is_instance_valid(_model):
		return
	var animation_player := _model.find_node("AnimationPlayer", true, false) as AnimationPlayer
	if not is_instance_valid(animation_player):
		return
	var keywords: Array = []
	match animation_hint.to_lower():
		"idle":
			keywords = ["idle", "stand", "breath"]
		"walk":
			keywords = ["walk", "locomotion", "move"]
		"run":
			keywords = ["run", "sprint", "jog"]
		_:
			keywords = [animation_hint.to_lower()]
	var target_name := ""
	for animation_name in animation_player.get_animation_list():
		var normalized := str(animation_name).to_lower().replace(" ", "_")
		for keyword in keywords:
			if normalized.find(keyword) >= 0:
				target_name = str(animation_name)
				break
		if not target_name.empty():
			break
	# Do not silently play the first clip when the requested state is missing.
	if target_name.empty():
		return
	var animation := animation_player.get_animation(target_name)
	if animation:
		animation.loop = true
	if not animation_player.is_playing() or animation_player.current_animation != target_name:
		animation_player.play(target_name)
		animation_player.seek(0.0, true)
