extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var npc := NPCController.new()
	npc.name = "NPC_Behavior_Test"
	root.add_child(npc)
	npc.global_position = Vector3(20.0, 0.0, 20.0)
	npc.configure({
		"npc_id": 9001,
		"personality": NPCController.Personality.CAUTIOUS,
		"walk_speed": 1.8,
		"model_path": "res://assets/glb/q-animated-characters-Casual_Male-default.glb",
		"waypoint": Vector3(28.0, 0.0, 20.0),
		"work_point": Vector3(20.0, 0.0, 20.0),
	})
	await process_frame
	await process_frame

	if npc.current_state != NPCController.State.WANDERING:
		_fail("NPC did not enter wandering state")
		return
	if npc._body_collision == null or npc._ragdoll_proxy == null:
		_fail("NPC collision or ragdoll proxy was not created")
		return

	var animation_player := npc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if is_instance_valid(animation_player) and animation_player.get_animation_list().is_empty():
		_fail("NPC AnimationPlayer exists but contains no animation clips")
		return

	npc.react_to_danger(Vector3.ZERO, 0.8)
	if npc.current_state != NPCController.State.FLEEING:
		_fail("Cautious NPC did not flee from a strong nearby threat")
		return
	if npc.flee_source != Vector3.ZERO:
		_fail("NPC did not retain the danger source position")
		return

	npc.trigger_ragdoll(Vector3.ZERO, 4.0)
	if npc.current_state != NPCController.State.RAGDOLL_RECOVERING:
		_fail("NPC did not enter ragdoll recovery state")
		return
	if not npc._body_collision.disabled:
		_fail("NPC capsule collision remained active during ragdoll")
		return
	if npc._ragdoll_proxy.freeze:
		_fail("NPC ragdoll proxy did not unfreeze")
		return

	npc._start_recovery()
	if npc.ragdoll_immunity_timer <= 0.0:
		_fail("NPC recovery immunity was not enabled")
		return
	npc._update_recovery(maxf(npc.recovery_duration, 0.1) + 0.2)
	if npc.current_state != NPCController.State.WANDERING:
		_fail("NPC did not return to wandering after recovery")
		return
	if npc._body_collision.disabled:
		_fail("NPC collision was not restored after recovery")
		return

	npc.deactivate()
	if npc.visible or npc.process_mode != Node.PROCESS_MODE_DISABLED:
		_fail("NPC deactivation did not hide and pause the NPC")
		return
	npc.activate()
	if not npc.visible or npc.process_mode == Node.PROCESS_MODE_DISABLED:
		_fail("NPC activation did not restore visibility and processing")
		return

	print("NPC behavior test passed: spawn, wander, flee, ragdoll, recover, activate/deactivate.")
	npc.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("NPC behavior test failed: " + message)
	quit(1)
