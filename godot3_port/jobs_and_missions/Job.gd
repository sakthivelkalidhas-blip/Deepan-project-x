extends Resource
class_name Job

export var job_name: String
export(String, MULTILINE) var description: String
export(int, 0, 100000) var reward_cash: int
export(int, 1, 5) var difficulty: int
export(int, 1, 3600) var time_limit_seconds: int
export(int, 0, 10000) var required_reputation: int
export(int, 1, 10) var stage_count: int
var stages: Dictionary = {}
