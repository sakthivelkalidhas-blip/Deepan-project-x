extends CanvasLayer

# JobBoard UI
class_name JobBoard

@onready var vbox_jobs: VBoxContainer = $VBoxJobs
@onready var button_template: Button = $ButtonTemplate
@onready var panel_root: Panel = $PanelRoot

# List of available jobs
var available_jobs: Array = []

# Callback to open the job selection screen
func open_job_board() -> void:
    # Clear existing jobs
    vbox_jobs.clear()
    
    # Populate with job buttons
    for job in available_jobs:
        var button = button_template.duplicate()
        button.text = "%s\n%s" % [job.job_name, job.description]
        button.tooltip_text = "Reward: $%d | Difficulty: %d" % [job.reward_cash, job.difficulty]
        button.connect("pressed", callable(self).bind("select_job", job.job_name))
        vbox_jobs.add_child(button)
    
    panel_root.visible = true

func close_job_board() -> void:
    panel_root.visible = false

func select_job(job_name: String) -> void:
    # Notify the system to start the job
    print("Selecting job: %s" % job_name)
    # TODO: Notify GameManager or MissionManager to start this job
    close_job_board()

# Initialize with empty job list
func _ready() -> void:
    # Connect button template to close button (if any)
    pass