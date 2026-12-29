extends Reference
class_name JobDatabase

signal job_unlocked(job)
signal job_selected(job)

var jobs: Dictionary = {}


func _init() -> void:
	_create_job(
		"Heavy Cargo Delivery",
		"Deliver fragile cargo to the industrial zone.",
		500,
		3,
		120,
		0,
		2,
		{
			"stage_1":
			{
				"time_limit": 60,
				"objective": "Reach checkpoint A",
				"obstacles": ["traffic", "holes"]
			},
			"stage_2":
			{
				"time_limit": 60,
				"objective": "Reach the industrial zone",
				"obstacles": ["fragile_cargo", "speed_limit"]
			}
		}
	)
	_create_job(
		"High-Risk Construction",
		"Complete a construction project under dangerous conditions.",
		800,
		4,
		180,
		25,
		3,
		{
			"stage_1":
			{
				"time_limit": 50,
				"objective": "Set up the foundation",
				"obstacles": ["unstable_ground"]
			},
			"stage_2":
			{"time_limit": 60, "objective": "Erect the structure", "obstacles": ["wind_gusts"]},
			"stage_3":
			{"time_limit": 70, "objective": "Complete demolition", "obstacles": ["falling_debris"]}
		}
	)
	_create_job(
		"Timed Getaway",
		"Deliver a package quickly and evade pursuit.",
		600,
		3,
		90,
		5,
		1,
		{
			"stage_1":
			{
				"time_limit": 90,
				"objective": "Reach the drop-off point",
				"obstacles": ["police", "traffic"]
			}
		}
	)


func _create_job(
	job_name: String,
	description: String,
	reward: int,
	difficulty: int,
	time_limit: int,
	reputation: int,
	stages_count: int,
	stages: Dictionary
) -> void:
	var job := Job.new()
	job.job_name = job_name
	job.description = description
	job.reward_cash = reward
	job.difficulty = difficulty
	job.time_limit_seconds = time_limit
	job.required_reputation = reputation
	job.stage_count = stages_count
	job.stages = stages
	jobs[job_name] = job


func get_job(job_name: String) -> Job:
	return jobs.get(job_name, null)


func unlock_job(job_name: String) -> void:
	var job := get_job(job_name)
	if job:
		emit_signal("job_unlocked", job)


func select_job(job_name: String) -> void:
	var job := get_job(job_name)
	if job:
		emit_signal("job_selected", job)
