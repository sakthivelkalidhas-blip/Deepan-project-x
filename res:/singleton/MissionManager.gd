# MissionManager Singleton (res://singleton/MissionManager.gd)
extends Node
class_name MissionManager

var current_mission = null
var player_reputation = 0
var mission_queue = []

func _ready():
    # Initialize mission queue with sample jobs
    load_jobs()
    update_reputation(0)

func load_jobs():
    # Load job data from res://data/jobs.gd
    var job_data = load("res://data/jobs.gd")
    mission_queue = [
        job_data.new("Heavy Cargo Delivery", "Deliver fragile cargo across town", 500, 1, 0),
        job_data.new("High-Risk Construction", "Demolish a building under time pressure", 1000, 2, 100),
        job_data.new("Timed Getaway", "Escape police in a timed courier run", 1500, 3, 250)
    ]

func start_mission(job_data):
    if current_mission == null:
        # Load mission scene
        var mission_scene = load("res://scenes/MissionBase.tscn")
        current_mission = mission_scene.instantiate()
        current_mission.set_job_data(job_data)
        get_tree().current_scene.add_child(current_mission)
        current_mission.start_mission()

func complete_mission():
    if current_mission:
        # Award cash and update reputation
        var reward = current_mission.job_data.pay
        player_reputation += current_mission.job_data.difficulty_level * 10
        update_reputation(player_reputation)
        # Clean up
        current_mission.queue_free()
        current_mission = null
        # Notify UI to refresh job board
        get_tree().call_deferred("_on_job_board_refresh")

func update_reputation(amount):
    player_reputation = amount
    # Update available jobs based on reputation
    _filter_jobs_by_reputation()

func _filter_jobs_by_reputation():
    # Filter mission_queue to show only jobs within reputation range
    pass  # Implementation depends on UI refresh logic

func _on_job_board_refresh():
    # Refresh job board UI to show available jobs
    pass  # Implementation depends on UI refresh logic