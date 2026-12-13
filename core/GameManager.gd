extends Node

signal cash_changed(new_amount)
signal job_changed(new_job)
signal mission_progress_changed(progress)

var cash: int = 0
var active_job: String = ""
var mission_progress: int = 0  # 0-100

func _ready() -> void:
    # Initialization can be done here if needed
    pass
    var cutscene = get_node("/root/IntroCutsceneManager")
    if cutscene:
        cutscene.start_cutscene()

# Cash management
func set_cash(amount: int) -> void:
    cash = amount
    emit_signal("cash_changed", cash)

func add_cash(amount: int) -> void:
    set_cash(cash + amount)

func get_cash() -> int:
    return cash

# Job management
func set_active_job(job_name: String) -> void:
    active_job = job_name
    emit_signal("job_changed", active_job)

func get_active_job() -> String:
    return active_job

# Mission progression
func set_mission_progress(progress: int) -> void:
    mission_progress = clamp(progress, 0, 100)
    emit_signal("mission_progress_changed", mission_progress)

func get_mission_progress() -> int:
    return mission_progress