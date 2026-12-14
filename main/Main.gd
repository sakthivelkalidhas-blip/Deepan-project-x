extends Node

# Main game entry point
class_name Main

@onready var game_manager: Node = $GameManager
@onready var job_board: Node = $UI/JobBoard

func _ready() -> void:
    # Connect job board signals
    job_board.connect("job_selected", Callable(self, "_on_job_selected"))
    
    # Example: Open job board after a short delay
    get_tree().create_timer(2.0).timeout.connect(_open_job_board)

func _on_job_selected(job_name: String) -> void:
    print("Player selected job: %s" % job_name)
    # This should trigger mission start via GameManager
    game_manager.call("select_job_from_board", job_name)

func _open_job_board() -> void:
    print("Opening job board...")
    game_manager.call("open_job_board")