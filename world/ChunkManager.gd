extends RefCounted
class_name ChunkManager

var city: Node3D


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	var building_paths := [
		"res://assets/world/Building_Small_1.plain.glb",
		"res://assets/world/Building_Medium_2_001.plain.glb",
		"res://assets/world/Building_Large_2.plain.glb"
	]
	var block_centers := [-120.0, -72.0, -24.0, 24.0, 72.0, 120.0]
	var index := 0
	for x in block_centers:
		for z in block_centers:
			if absf(x) < 40.0 and absf(z) < 40.0:
				continue
			var resource := load(building_paths[index % building_paths.size()])
			if resource is PackedScene:
				var building := (resource as PackedScene).instantiate()
				building.name = "Building_%d" % index
				building.position = Vector3(
					x + float((index % 3) - 1) * 7.0,
					0.0,
					z + float(((index / 3) % 3) - 1) * 7.0
				)
				building.scale = Vector3(
					1.8 + float(index % 3) * 0.35,
					1.8 + float((index / 2) % 4) * 0.28,
					1.8 + float((index / 5) % 3) * 0.35
				)
				building.rotation.y = deg_to_rad(float(index % 4) * 90.0)
				building.visible = true
				building.visibility_range_begin = 0.0
				building.visibility_range_end = 190.0
				building.visibility_range_begin_margin = 12.0
				building.visibility_range_end_margin = 18.0
				building.visibility_range_fade_mode = Node3D.VISIBILITY_RANGE_FADE_SELF
				city.add_child(building)
			index += 1
