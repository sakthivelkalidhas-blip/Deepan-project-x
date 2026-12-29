extends Reference
class_name WorldSeedUtil

# Static bridge to the WorldSeed autoload. Class files use this bridge so the
# headless `--script` tests can parse them before autoloads are registered.


static func _autoload_node() -> Node:
	var loop = Engine.get_main_loop()
	if loop == null:
		return null
	var tree := loop as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("WorldSeed")


static func world_seed() -> int:
	var node := _autoload_node()
	if node == null:
		return GameConstants.DEFAULT_WORLD_SEED
	return int(node.get("world_seed"))


static func hash_int(x: int, y: int, salt: int = 0) -> int:
	var node := _autoload_node()
	if node != null and node.has_method("hash_int"):
		return int(node.call("hash_int", x, y, salt))
	var value: int = (x * 374761393 + y * 668265263 + world_seed() * 1442695041 + salt * 2246822519) & 0x7fffffff
	value = ((value ^ (value >> 13)) * 1274126177) & 0x7fffffff
	value = (value ^ (value >> 16)) & 0x7fffffff
	return value


static func hash01(x: int, y: int, salt: int = 0) -> float:
	return float(hash_int(x, y, salt) % 10000) / 10000.0


static func stream_seed(stream_name: String) -> int:
	var node := _autoload_node()
	if node != null and node.has_method("stream_seed"):
		return int(node.call("stream_seed", stream_name))
	var name_hash: int = int(abs(float(stream_name.hash()))) & 0xffff
	return hash_int(name_hash, 7919, 31) + 1


static func rng(stream_name: String) -> RandomNumberGenerator:
	var node := _autoload_node()
	if node != null and node.has_method("rng"):
		return node.call("rng", stream_name)
	var generator := RandomNumberGenerator.new()
	generator.seed = stream_seed(stream_name)
	return generator
