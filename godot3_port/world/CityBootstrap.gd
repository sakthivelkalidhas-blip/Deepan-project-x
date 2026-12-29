extends Reference
class_name CityBootstrap

var city: Spatial
var player: KinematicBody


func _init(owner: Spatial) -> void:
	city = owner


func create_player() -> KinematicBody:
	var player_scene := load("res://player/Player.tscn") as PackedScene
	if player_scene == null:
		push_error("Player.tscn is missing")
		return null
	var instance := player_scene.instance()
	if not instance is KinematicBody:
		instance.queue_free()
		push_error("Player.tscn does not contain the authoritative KinematicBody")
		return null
	player = instance as KinematicBody
	player.name = "Player"
	player.add_to_group("player")
	player.position = Vector3.ZERO
	city.add_child(player)
	return player
