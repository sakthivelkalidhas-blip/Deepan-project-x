extends Node

# Deterministic world seed shared by every procedural system (autoload).
# Start the game with `-- --seed=1234` to generate a different world.
# Every system asks for its own named RNG stream, so adding one system does
# not change the output of another system.

var world_seed: int = GameConstants.DEFAULT_WORLD_SEED
var _streams: Dictionary = {}


func _ready() -> void:
	parse_cmdline()
	reset_streams()


func parse_cmdline() -> void:
	var args := OS.get_cmdline_args()
	for i in range(args.size()):
		var arg := str(args[i])
		if arg.begins_with("--seed="):
			var parsed := int(arg.substr(7))
			if parsed > 0:
				world_seed = parsed
		elif arg == "--seed" and i + 1 < args.size():
			var next_value := int(str(args[i + 1]))
			if next_value > 0:
				world_seed = next_value
	if world_seed <= 0:
		world_seed = GameConstants.DEFAULT_WORLD_SEED


func set_seed(next_seed: int) -> void:
	world_seed = next_seed if next_seed > 0 else GameConstants.DEFAULT_WORLD_SEED
	reset_streams()


func reset_streams() -> void:
	_streams.clear()


func hash_int(x: int, y: int, salt: int = 0) -> int:
	var value: int = (x * 374761393 + y * 668265263 + world_seed * 1442695041 + salt * 2246822519) & 0x7fffffff
	value = ((value ^ (value >> 13)) * 1274126177) & 0x7fffffff
	value = (value ^ (value >> 16)) & 0x7fffffff
	return value


func hash01(x: int, y: int, salt: int = 0) -> float:
	return float(hash_int(x, y, salt) % 10000) / 10000.0


func stream_seed(stream_name: String) -> int:
	var name_hash: int = int(abs(float(stream_name.hash()))) & 0xffff
	return hash_int(name_hash, 7919, 31) + 1


func rng(stream_name: String) -> RandomNumberGenerator:
	if _streams.has(stream_name):
		return _streams[stream_name]
	var generator := RandomNumberGenerator.new()
	generator.seed = stream_seed(stream_name)
	_streams[stream_name] = generator
	return generator
