extends Reference

class_name JobDatabase

# Singleton to manage all job definitions
signal job_unlocked(job: Job)
signal job_selected(job: Job)

# Define job types
var jobs: Dictionary = {}

func _init() -> void:
    # Create sample jobs
    var heavy_cargo = Job.new()
    heavy_cargo.job_name = "Heavy Cargo Delivery"
    heavy_cargo.description = "Deliver a fragile cargo to the industrial zone without dropping it."
    heavy_cargo.reward_cash = 500
    heavy_cargo.difficulty = 3
    heavy_cargo.time_limit_seconds = 120
    heavy_cargo.required_reputation = 10
    heavy_cargo.stage_count = 2
    heavy_cargo.stages["stage_1"] = {
        "time_limit": 60,
        "objective": "Transport cargo from start to checkpoint A",
        "obstacles": ["traffic_penalty", "road_holes"]
    }
    heavy_cargo.stages["stage_2"] = {
        "time_limit": 60,
        "objective": "Reach the industrial zone",
        "obstacles": ["fragile_cargo", "speed_limit"]
    }
    jobs[heavy_cargo.job_name] = heavy_cargo

    var high_risk_construction = Job.new()
    high_risk_construction.job_name = "High-Risk Construction/Demolition"
    high_risk_construction.description = "Complete a construction project under dangerous conditions."
    high_risk_construction.reward_cash = 800
    high_risk_construction.difficulty = 4
    high_risk_construction.time_limit_seconds = 180
    high_risk_construction.required_reputation = 25
    high_risk_construction.stage_count = 3
    high_risk_construction.stages["stage_1"] = {
        "time_limit": 50,
        "objective": "Set up foundation",
        "obstacles": ["unstable_ground", "equipment_failure"]
    }
    high_risk_construction.stages["stage_2"] = {
        "time_limit": 60,
        "objective": "Erect structure",
        "obstacles": ["wind_gusts", "equipment_failure"]
    }
    high_risk_construction.stages["stage_3"] = {
        "time_limit": 70,
        "objective": "Demolition phase",
        "obstacles": ["falling_debris", "explosives"]
    }
    jobs[high_risk_construction.job_name] = high_risk_construction

    var timed_getaway = Job.new()
    timed_getaway.job_name = "Timed Getaway/Courier"
    timed_getaway.description = "Deliver a package within a strict time limit while evading police."
    timed_getaway.reward_cash = 600
    timed_getaway.difficulty = 3
    timed_getaway.time_limit_seconds = 90
    timed_getaway.required_reputation = 5
    timed_getaway.stage_count = 1
    timed_getaway.stages["stage_1"] = {
        "time_limit": 90,
        "objective": "Reach the drop-off point",
        "obstacles": ["police_chase", "traffic", "roadblocks"]
    }
    jobs[timed_getaway.job_name] = timed_getaway

    # You can add more jobs as needed

func get_job(name: String) -> Job:
    return jobs.get(name, null)

func unlock_job(job_name: String) -> void:
    var job = jobs.get(job_name)
    if job and job.required_reputation > 0:
        # Check if player has enough reputation (will be handled elsewhere)
        pass
    # Emit signal to notify UI
    emit_signal("job_unlocked", job)

func select_job(job_name: String) -> void:
    var job = jobs.get(job_name)
    if job:
        emit_signal("job_selected", job)