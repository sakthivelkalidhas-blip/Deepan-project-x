extends RefCounted
class_name CityBootstrap

var city: Node3D
var player: CharacterBody3D


func _init(owner: Node3D) -> void:
	city = owner


func create_player() -> CharacterBody3D:
	var player_scene := load("res://player/Player.tscn") as PackedScene
	if player_scene == null:
		push_error("Player.tscn is missing")
		return null
	var instance := player_scene.instantiate()
	if not instance is CharacterBody3D:
		instance.queue_free()
		push_error("Player.tscn does not contain the authoritative CharacterBody3D")
		return null
	player = instance as CharacterBody3D
	player.name = "Player"
	player.add_to_group("player")
	player.position = Vector3.ZERO
	city.add_child(player)
	return player
