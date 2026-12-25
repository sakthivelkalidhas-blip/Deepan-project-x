extends CanvasLayer
class_name JobBoard

signal job_selected(job_name: String)

@onready var panel_root: PanelContainer = $PanelRoot
@onready var vbox_jobs: VBoxContainer = $PanelRoot/Margin/VBoxJobs
@onready var reputation_label: Label = $PanelRoot/Margin/VBoxJobs/Status


func _ready() -> void:
	panel_root.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameManager.reputation_changed.connect(refresh)
	GameManager.cash_changed.connect(refresh)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "CLOSE"
	close_button.pressed.connect(close_job_board)
	vbox_jobs.add_child(close_button)
	refresh()


func open_job_board() -> void:
	refresh()
	panel_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_job_board() -> void:
	panel_root.visible = false


func refresh(_value: int = 0) -> void:
	reputation_label.text = (
		"Reputation: %d  |  Cash: $%d" % [GameManager.get_reputation(), GameManager.get_cash()]
	)
	for child in vbox_jobs.get_children():
		if child is Button and child.name != "CloseButton":
			child.queue_free()
	for job_name in GameManager.job_database.jobs:
		var job: Job = GameManager.job_database.jobs[job_name]
		var button := Button.new()
		var locked := job.required_reputation > GameManager.get_reputation()
		button.text = (
			("%s — LOCKED (requires %d rep)" % [job.job_name, job.required_reputation])
			if locked
			else ("%s — $%d" % [job.job_name, job.reward_cash])
		)
		button.tooltip_text = "%s\nDifficulty: %d/5" % [job.description, job.difficulty]
		button.disabled = locked or MissionManager.current_mission != null
		button.pressed.connect(select_job.bind(job.job_name))
		vbox_jobs.add_child(button)


func select_job(job_name: String) -> void:
	if GameManager.select_job_from_board(job_name):
		close_job_board()
		job_selected.emit(job_name)
