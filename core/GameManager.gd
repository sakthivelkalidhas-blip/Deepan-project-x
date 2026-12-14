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
# Job Board integration
func open_job_board() -> void:
    # Notify JobBoard to open with current available jobs
    # This assumes JobBoard has a method to populate with available jobs
    if is_instance_valid(job_board):
        job_board.call("open_job_board")

func select_job_from_board(job_name: String) -> void:
    # Set active job and start mission
    set_active_job(job_name)
    var job = load("/workspaces/Deepan-project-x/jobs_and_missions/JobDatabase.gd").get_job(job_name)
    if job:
        mission_manager.start_mission(job)
    else:
        print("Job not found: %s" % job_name)
    emit_signal("mission_progress_changed", mission_progress)

func get_mission_progress() -> int:
    return mission_progress