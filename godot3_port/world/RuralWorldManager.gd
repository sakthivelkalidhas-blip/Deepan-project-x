extends Reference
class_name RuralWorldManager

# Lightweight countryside extension beyond the six-district city.
# Terrain patches are merged into one mesh, and repeated vegetation, crops and
# road markers use MultiMesh so the countryside stays at a handful of draws.

var world: Spatial
var _terrain_tool: SurfaceTool
var _world_seed: int = GameConstants.DEFAULT_WORLD_SEED


func _init(owner: Spatial) -> void:
	world = owner


func build() -> void:
	_world_seed = int(WorldSeedUtil.world_seed())
	_terrain_tool = MeshUtils.new_surface_tool()
	_build_north_farms()
	_build_west_forest()
	_build_southern_hills()
	_build_rural_roads()
	_build_pond()
	_flush_terrain()


func _flush_terrain() -> void:
	var material := MeshUtils.make_vertex_color_material(1.0, 0.0)
	var mesh := MeshUtils.finish(_terrain_tool, material, true)
	if mesh == null:
		return
	var instance := MeshInstance.new()
	instance.name = "RuralTerrainMerged"
	instance.mesh = mesh
	instance.material_override = material
	world.add_child(instance)


func _build_north_farms() -> void:
	_add_ground_patch(Vector3(-10.0, -0.08, 255.0), Vector3(330.0, 0.12, 170.0), Color(0.25, 0.38, 0.19))
	var field_centers := [
		Vector3(-112.0, 0.0, 220.0), Vector3(-35.0, 0.0, 220.0),
		Vector3(42.0, 0.0, 220.0), Vector3(105.0, 0.0, 220.0),
		Vector3(-112.0, 0.0, 292.0), Vector3(-35.0, 0.0, 292.0),
		Vector3(42.0, 0.0, 292.0), Vector3(105.0, 0.0, 292.0)
	]
	for i in range(field_centers.size()):
		var center: Vector3 = field_centers[i]
		var field_color := Color(0.34, 0.43, 0.18) if i % 2 == 0 else Color(0.43, 0.39, 0.19)
		_add_ground_patch(center + Vector3.UP * 0.015, Vector3(58.0, 0.04, 48.0), field_color)
	_add_crop_rows(field_centers)


func _add_crop_rows(centers) -> void:
	var transforms: Array = []
	for center in centers:
		var center_position: Vector3 = center
		for row in range(7):
			for column in range(18):
				var x := -25.0 + float(column) * 2.8
				var z := -17.0 + float(row) * 5.0
				var position: Vector3 = center_position + Vector3(x, 0.45, z)
				var basis := Basis()
				transforms.append(Transform(basis.scaled(Vector3(0.18, 0.9, 0.18)), position))
	_add_multimesh(transforms, _make_box_mesh(Vector3(0.22, 1.0, 0.22)), Color(0.48, 0.55, 0.22), "FarmCropRows")


func _build_west_forest() -> void:
	_add_ground_patch(Vector3(-250.0, -0.08, 0.0), Vector3(160.0, 0.12, 330.0), Color(0.13, 0.28, 0.15))
	var tree_transforms: Array = []
	var canopy_transforms: Array = []
	for row in range(11):
		for column in range(9):
			var x := -320.0 + float(column) * 17.0 + float((row % 2) * 5)
			var z := -155.0 + float(row) * 30.0
			var height := 5.0 + float((row * 7 + column * 3) % 4)
			var position := Vector3(x, height * 0.5, z)
			tree_transforms.append(Transform(Basis.IDENTITY.scaled(Vector3(0.55, height, 0.55)), position))
			canopy_transforms.append(Transform(Basis.IDENTITY.scaled(Vector3(2.2, 2.6, 2.2)), Vector3(x, height + 1.0, z)))
	_add_multimesh(tree_transforms, _make_cylinder_mesh(0.5, 1.0), Color(0.30, 0.19, 0.10), "ForestTrunks")
	_add_multimesh(canopy_transforms, _make_sphere_mesh(), Color(0.10, 0.29, 0.13), "ForestCanopies")


func _build_southern_hills() -> void:
	_add_ground_patch(Vector3(-5.0, -0.08, -255.0), Vector3(330.0, 0.12, 170.0), Color(0.34, 0.36, 0.20))
	var hill_material := MeshUtils.make_standard_material(Color(0.30, 0.34, 0.19), 1.0, 0.0)
	for i in range(7):
		var x := -145.0 + float(i) * 46.0
		var hill := MeshInstance.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = 14
		mesh.rings = 6
		hill.mesh = mesh
		hill.translation = Vector3(x, 8.0 + float(i % 3) * 2.0, -305.0 + float(i % 2) * 22.0)
		hill.scale = Vector3(34.0, 16.0 + float(i % 3) * 4.0, 28.0)
		hill.material_override = hill_material
		world.add_child(hill)
	_add_tree_line(Vector3(-150.0, 0.0, -190.0), 16, Vector3(17.0, 0.0, 0.0))


func _build_rural_roads() -> void:
	var road_material := Color(0.25, 0.24, 0.20)
	_add_ground_patch(Vector3(4.0, 0.015, 250.0), Vector3(7.0, 0.05, 180.0), road_material)
	_add_ground_patch(Vector3(-74.0, 0.02, 255.0), Vector3(5.0, 0.05, 160.0), road_material)
	_add_ground_patch(Vector3(68.0, 0.02, 255.0), Vector3(5.0, 0.05, 160.0), road_material)
	_add_ground_patch(Vector3(-250.0, 0.02, 4.0), Vector3(160.0, 0.05, 6.0), road_material)
	_add_ground_patch(Vector3(-8.0, 0.02, -190.0), Vector3(300.0, 0.05, 6.0), road_material)
	_add_road_edge_lines()


func _add_road_edge_lines() -> void:
	var transforms: Array = []
	for z in range(170, 336, 12):
		transforms.append(Transform(Basis.IDENTITY, Vector3(4.0, 0.055, float(z))))
	for x in range(-320, -170, 12):
		transforms.append(Transform(Basis.IDENTITY, Vector3(float(x), 0.055, 4.0)))
	_add_multimesh(transforms, _make_box_mesh(Vector3(0.12, 0.025, 3.0)), Color(0.76, 0.68, 0.42), "RuralRoadMarkers")


func _build_pond() -> void:
	_add_ground_patch(Vector3(112.0, -0.01, 310.0), Vector3(28.0, 0.08, 20.0), Color(0.08, 0.31, 0.40))
	_add_ground_patch(Vector3(112.0, 0.04, 299.0), Vector3(36.0, 0.05, 2.0), Color(0.48, 0.43, 0.28))


func _add_tree_line(start: Vector3, count: int, step: Vector3) -> void:
	var trunks: Array = []
	var crowns: Array = []
	for i in range(count):
		var p := start + step * float(i)
		trunks.append(Transform(Basis.IDENTITY.scaled(Vector3(0.45, 5.0, 0.45)), p + Vector3.UP * 2.5))
		crowns.append(Transform(Basis.IDENTITY.scaled(Vector3(2.0, 2.5, 2.0)), p + Vector3.UP * 6.0))
	_add_multimesh(trunks, _make_box_mesh(Vector3.ONE), Color(0.30, 0.20, 0.12), "HillTreeTrunks")
	_add_multimesh(crowns, _make_sphere_mesh(), Color(0.12, 0.31, 0.15), "HillTreeCrowns")


func _add_ground_patch(position: Vector3, size: Vector3, color: Color) -> void:
	MeshUtils.add_box(_terrain_tool, size, Transform(Basis.IDENTITY, position), color)


func _add_multimesh(transforms: Array, mesh: Mesh, color: Color, node_name: String) -> void:
	if transforms.empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance.new()
	instance.name = node_name
	instance.multimesh = multimesh
	var material := MeshUtils.make_standard_material(color, 1.0, 0.0)
	instance.material_override = material
	world.add_child(instance)


func _make_box_mesh(size: Vector3) -> CubeMesh:
	var mesh := CubeMesh.new()
	mesh.size = size
	return mesh


func _make_cylinder_mesh(bottom_radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = bottom_radius * 0.8
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 1
	return mesh


func _make_sphere_mesh() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	return mesh
