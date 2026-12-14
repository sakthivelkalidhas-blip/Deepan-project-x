extends Reference

# Job data definition
class_name Job

# Job metadata
@export var job_name: String
@export var description: String
@export var reward_cash: int
@export var difficulty: int  # 1 (easy) to 5 (hard)
@export var time_limit_seconds: int
@export var required_reputation: int = 0  # Minimum reputation to unlock
@export var stage_count: int = 1  # Number of stages in the mission

# Stage definitions (each stage has its own parameters)
# For simplicity, we'll store stages as a dictionary of stage index -> parameters
# Each stage can have its own time limit, specific obstacles, etc.
var stages: Dictionary = {}

func init():
    # Initialize stages dictionary if not already done
    if stages.empty():
        stages = {}