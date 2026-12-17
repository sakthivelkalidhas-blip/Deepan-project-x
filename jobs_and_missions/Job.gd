extends Resource
class_name Job

@export var job_name: String
@export_multiline var description: String
@export_range(0, 100000) var reward_cash: int
@export_range(1, 5) var difficulty: int
@export_range(1, 3600) var time_limit_seconds: int
@export_range(0, 10000) var required_reputation: int
@export_range(1, 10) var stage_count: int
var stages: Dictionary = {}
