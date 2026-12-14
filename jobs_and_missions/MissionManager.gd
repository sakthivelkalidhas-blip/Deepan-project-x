extends Reference

class_name MissionManager

# Mission state
var current_mission: Job = null
var stage_index: int = 0
var time_remaining: int = 0
var progress: int = 0  # 0-100%

# Signals
signal mission_started(mission: Job)
signal mission_progress_updated(progress: int)
signal mission_completed()
signal mission_failed()

# Initialize with no mission
func _init() -> void:
    pass

# Start a new mission
func start_mission(job: Job) -> void:
    if job == null:
        return
    
    current_mission = job
    stage_index = 0
    time_remaining = job.time_limit_seconds
    progress = 0
    
    emit_signal("mission_started", job)
    print("Mission started: %s" % job.job_name)
    
    # TODO: Notify UI to show mission start screen
    # TODO: Set up mission timers and obstacles

# Advance to next stage
func advance_stage() -> void:
    if current_mission == null:
        return
    
    stage_index += 1
    if stage_index >= current_mission.stage_count:
        # Mission completed
        emit_signal("mission_completed")
        # Reward player
        var cash_manager = get_node("/root/core/GameManager")
        cash_manager.add_cash(current_mission.reward_cash)
        print("Mission completed! Earned $%d" % current_mission.reward_cash)
        current_mission = null
        stage_index = 0
        return
    
    # Reset time for next stage
    time_remaining = current_mission.stages["stage_%d" % stage_index].time_limit
    progress = 0
    print("Advanced to stage %d" % stage_index)

# Update mission progress (called from gameplay)
func update_progress(amount: int) -> void:
    if current_mission == null:
        return
    
    progress = clamp(progress + amount, 0, 100)
    emit_signal("mission_progress_updated", progress)
    
    # Check for failure conditions
    if progress <= 0:
        emit_signal("mission_failed")
        current_mission = null

# Handle time expiration
func check_time_expired() -> void:
    if current_mission == null:
        return
    
    time_remaining -= 1
    if time_remaining <= 0:
        emit_signal("mission_failed")
        current_mission = null

# Get current stage info
func get_current_stage() -> Dictionary:
    if current_mission == null:
        return {}
    return current_mission.stages["stage_%d" % stage_index]

# Get remaining time
func get_time_remaining() -> int:
    return time_remaining

# Get progress
func get_progress() -> int:
    return progress