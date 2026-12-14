# MissionBase Scene Script (res://scenes/MissionBase.gd)
extends Node2D

var job_data : Resource
var time_left : float
var is_mission_active : bool = false

func _ready():
    $Timer.timeout.connect(_on_timer_timeout)
    $StageManager.connect("stage_complete", self, "_on_stage_complete")

func set_job_data(data : Resource) -> void:
    job_data = data
    # Set time limit based on job difficulty
    var difficulty = job_data.difficulty_level
    time_left = 300.0 - (difficulty * 60)  # 5 min for lvl 1, 3 min for lvl 2, 1 min for lvl 3
    $Timer.wait_time = time_left

func start_mission() -> void:
    is_mission_active = true
    $Timer.start()
    _spawn_obstacles()

func _spawn_obstacles() -> void:
    # Spawn fragile cargo based on difficulty level
    if job_data.difficulty_level >= 2:
        var cargo_scene = load("res://scenes/FragileCargo.tscn")
        var cargo_instance = cargo_scene.instantiate()
        cargo_instance.position = Vector2(100, 100)
        add_child(cargo_instance)

func _on_timer_timeout() -> void:
    if is_mission_active:
        # Check if mission is complete
        if _check_objectives():
            is_mission_active = false
            MissionManager.complete_mission()
        else:
            # Mission failed due to time
            MissionManager.complete_mission()
            is_mission_active = false

func _check_objectives() -> bool:
    # Check if all fragile cargo is intact (no collisions)
    # This would be implemented with collision detection
    return true  # Placeholder for actual logic

func _on_stage_complete() -> void:
    # Handle stage completion
    pass

func _on_collision_area_2d_body_entered(area: Node) -> void:
    # Handle penalties for collisions (e.g., traffic penalties)
    if area.name == "TrafficPenalty":
        time_left -= 10.0  # Deduct 10 seconds
        $Timer.wait_time = max(time_left, 0)