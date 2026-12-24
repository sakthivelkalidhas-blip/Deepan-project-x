extends Node

signal cash_changed(new_amount: int)
signal reputation_changed(new_reputation: int)
signal job_changed(new_job: String)
signal mission_progress_changed(progress: int)

var cash: int = 0
var reputation: int = 0
var active_job: String = ""
var mission_progress: int = 0

var job_database: JobDatabase


func _ready() -> void:
	job_database = JobDatabase.new()


func set_cash(amount: int) -> void:
	cash = maxi(amount, 0)
	cash_changed.emit(cash)


func add_cash(amount: int) -> void:
	set_cash(cash + amount)


func get_cash() -> int:
	return cash


func add_reputation(amount: int) -> void:
	reputation = maxi(reputation + amount, 0)
	reputation_changed.emit(reputation)


func set_reputation(amount: int) -> void:
	reputation = maxi(amount, 0)
	reputation_changed.emit(reputation)


func get_reputation() -> int:
	return reputation


func set_active_job(job_name: String) -> void:
	active_job = job_name
	job_changed.emit(active_job)


func get_active_job() -> String:
	return active_job


func set_mission_progress(progress: int) -> void:
	mission_progress = clampi(progress, 0, 100)
	mission_progress_changed.emit(mission_progress)


func get_mission_progress() -> int:
	return mission_progress


func select_job_from_board(job_name: String) -> bool:
	var job: Job = job_database.get_job(job_name)
	if job == null:
		push_warning("Unknown job: %s" % job_name)
		return false
	if job.required_reputation > reputation:
		push_warning("Job locked; reputation required: %d" % job.required_reputation)
		return false
	set_active_job(job_name)
	set_mission_progress(0)
	MissionManager.start_mission(job)
	return true
