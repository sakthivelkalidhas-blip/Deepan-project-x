extends Reference
class_name VehicleManager

# Traffic cars are built from four shared mesh templates. Each template has
# eight material groups (paint, trim, glass, chrome, tires, rims, headlights,
# taillights). Every car shares those meshes and only overrides its paint.
# This cuts a car from about 30 draw calls to 8.

const TRAFFIC_COUNT: int = 18
const TRAFFIC_LANE_OFFSET: float = 3.0
const GROUPS = ["paint", "trim", "glass", "chrome", "tire", "rim", "headlight", "taillight"]

const PAINT_COLORS = [
	Color(0.58, 0.07, 0.08),
	Color(0.06, 0.16, 0.42),
	Color(0.62, 0.64, 0.68),
	Color(0.05, 0.32, 0.16),
	Color(0.88, 0.64, 0.08),
	Color(0.05, 0.05, 0.06),
	Color(0.78, 0.78, 0.80),
	Color(0.72, 0.24, 0.05),
	Color(0.10, 0.34, 0.44),
]

# Body styles: sedan, sports coupe, van, SUV.
const CAR_KINDS = [
	{"length": 4.45, "width": 1.88, "body_height": 0.56, "cabin_height": 0.52, "cabin_length": 2.25, "cabin_z": 0.20, "wheel_radius": 0.36, "wheel_z": 1.36},
	{"length": 4.55, "width": 1.95, "body_height": 0.46, "cabin_height": 0.44, "cabin_length": 1.95, "cabin_z": 0.36, "wheel_radius": 0.34, "wheel_z": 1.42},
	{"length": 5.00, "width": 2.00, "body_height": 0.86, "cabin_height": 0.82, "cabin_length": 3.20, "cabin_z": 0.48, "wheel_radius": 0.38, "wheel_z": 1.55},
	{"length": 4.70, "width": 2.06, "body_height": 0.70, "cabin_height": 0.66, "cabin_length": 2.55, "cabin_z": 0.28, "wheel_radius": 0.42, "wheel_z": 1.45},
]

var city: Spatial
var vehicles: Array = []
var _materials: Dictionary = {}
var _group_meshes: Dictionary = {}


func _init(owner: Spatial) -> void:
	city = owner


func build() -> void:
	for kind_index in range(CAR_KINDS.size()):
		_group_meshes[kind_index] = _build_kind_template(kind_index)
	var generator: RandomNumberGenerator = WorldSeedUtil.rng("traffic")
	var road_coordinates: Array = GameConstants.ROAD_COORDS
	for i in range(TRAFFIC_COUNT):
		var axis := "x" if i % 2 == 0 else "z"
		var axis_index := int(i / 2)
		var direction := 1.0 if i % 4 < 2 else -1.0
		var road_index := axis_index % road_coordinates.size()
		var road_coordinate: float = float(road_coordinates[road_index])
		var longitudinal_position := -118.0 + float(int(axis_index / road_coordinates.size())) * 220.0
		var lane_offset := TRAFFIC_LANE_OFFSET * direction
		var position := Vector3.ZERO
		if axis == "x":
			position = Vector3(longitudinal_position, 0.03, road_coordinate + lane_offset)
		else:
			position = Vector3(road_coordinate - lane_offset, 0.03, longitudinal_position)
		_add_vehicle(position, i, axis, direction, generator)


func _add_vehicle(position: Vector3, index: int, axis: String, direction: float, generator: RandomNumberGenerator) -> void:
	var vehicle := Spatial.new()
	vehicle.name = "TrafficVehicle_%02d" % index
	vehicle.set_script(load("res://vehicles/CityVehicleController.gd"))
	vehicle.add_to_group("traffic_vehicle")
	vehicle.translation = position
	var speed_roll: float = generator.randf()
	vehicle.set_meta(GameConstants.TRAFFIC_SPEED_KEY, GameConstants.VEHICLE_TRAFFIC_SPEED_MIN + speed_roll * (GameConstants.VEHICLE_TRAFFIC_SPEED_MAX - GameConstants.VEHICLE_TRAFFIC_SPEED_MIN))
	vehicle.set_meta(GameConstants.TRAFFIC_AXIS_KEY, axis)
	vehicle.set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, direction)
	vehicle.rotation.y = (-PI * 0.5 if direction > 0.0 else PI * 0.5) if axis == "x" else (PI if direction > 0.0 else 0.0)
	_build_car(vehicle, index)
	city.add_child(vehicle)
	vehicles.append(vehicle)


func _rot_basis(rotation_deg: Vector3) -> Basis:
	return Basis(Vector3(1, 0, 0), deg2rad(rotation_deg.x)) * Basis(Vector3(0, 1, 0), deg2rad(rotation_deg.y)) * Basis(Vector3(0, 0, 1), deg2rad(rotation_deg.z))


func _add_group_box(tools: Dictionary, group: String, size: Vector3, center: Vector3, rotation_deg: Vector3 = Vector3.ZERO) -> void:
	var xform := Transform(_rot_basis(rotation_deg), center)
	MeshUtils.add_box(tools[group], size, xform, Color(1, 1, 1, 1))


func _add_group_cylinder(tools: Dictionary, group: String, radius: float, width: float, center: Vector3, segments: int) -> void:
	var xform := Transform(Basis(Vector3(0, 0, 1), deg2rad(90.0)), center)
	MeshUtils.add_cylinder(tools[group], radius, width, segments, xform, Color(1, 1, 1, 1))


func _build_kind_template(kind_index: int) -> Dictionary:
	var kind: Dictionary = CAR_KINDS[kind_index]
	var length: float = kind["length"]
	var width: float = kind["width"]
	var body_height: float = kind["body_height"]
	var cabin_height: float = kind["cabin_height"]
	var cabin_length: float = kind["cabin_length"]
	var cabin_z: float = kind["cabin_z"]
	var wheel_radius: float = kind["wheel_radius"]
	var wheel_z: float = kind["wheel_z"]

	var tools: Dictionary = {}
	for group in GROUPS:
		tools[group] = MeshUtils.new_surface_tool()

	var body_y := 0.36 + body_height * 0.5
	var cabin_y := 0.36 + body_height + cabin_height * 0.5 - 0.08
	var half_length := length * 0.5
	var half_width := width * 0.5

	# Main painted body shell.
	_add_group_box(tools, "paint", Vector3(width, body_height, length), Vector3(0.0, body_y, 0.0))
	# Lower dark sill and bumpers give the body a sculpted profile.
	_add_group_box(tools, "trim", Vector3(width + 0.04, 0.18, length - 0.30), Vector3(0.0, 0.36, 0.0))
	_add_group_box(tools, "trim", Vector3(width - 0.06, 0.20, 0.20), Vector3(0.0, 0.42, -half_length - 0.02))
	_add_group_box(tools, "trim", Vector3(width - 0.06, 0.20, 0.20), Vector3(0.0, 0.42, half_length + 0.02))

	# Cabin, roof and glass.
	_add_group_box(tools, "paint", Vector3(width * 0.86, cabin_height, cabin_length), Vector3(0.0, cabin_y, cabin_z))
	_add_group_box(tools, "paint", Vector3(width * 0.80, 0.06, cabin_length * 0.80), Vector3(0.0, cabin_y + cabin_height * 0.5 + 0.02, cabin_z))
	for side in [-1.0, 1.0]:
		_add_group_box(
			tools,
			"glass",
			Vector3(0.04, cabin_height * 0.62, cabin_length * 0.72),
			Vector3(side * (width * 0.86 * 0.5 + 0.012), cabin_y + cabin_height * 0.06, cabin_z)
		)
	_add_group_box(tools, "glass", Vector3(width * 0.74, cabin_height * 0.60, 0.05), Vector3(0.0, cabin_y + cabin_height * 0.04, cabin_z - cabin_length * 0.5 - 0.012), Vector3(-16.0, 0.0, 0.0))
	_add_group_box(tools, "glass", Vector3(width * 0.72, cabin_height * 0.56, 0.05), Vector3(0.0, cabin_y + cabin_height * 0.04, cabin_z + cabin_length * 0.5 + 0.012), Vector3(14.0, 0.0, 0.0))

	# Grille, lights and mirrors.
	_add_group_box(tools, "trim", Vector3(width * 0.46, 0.20, 0.07), Vector3(0.0, body_y - 0.08, -half_length - 0.025))
	_add_group_box(tools, "chrome", Vector3(width * 0.24, 0.10, 0.08), Vector3(0.0, body_y + 0.06, -half_length - 0.03))
	for side in [-1.0, 1.0]:
		_add_group_box(tools, "headlight", Vector3(0.34, 0.14, 0.08), Vector3(side * (half_width - 0.30), body_y + 0.10, -half_length - 0.025))
		_add_group_box(tools, "taillight", Vector3(0.36, 0.12, 0.08), Vector3(side * (half_width - 0.28), body_y + 0.14, half_length + 0.025))
		_add_group_box(tools, "paint", Vector3(0.16, 0.10, 0.10), Vector3(side * (half_width + 0.05), cabin_y - cabin_height * 0.06, cabin_z - cabin_length * 0.32))

	# Wheels and rims as merged cylinders.
	for side in [-1.0, 1.0]:
		for axle in [-1.0, 1.0]:
			_add_group_cylinder(tools, "tire", wheel_radius, 0.28, Vector3(side * (half_width - 0.06), wheel_radius, axle * wheel_z), 14)
			_add_group_cylinder(tools, "rim", wheel_radius * 0.58, 0.05, Vector3(side * (half_width + 0.065), wheel_radius, axle * wheel_z), 10)

	var result: Dictionary = {}
	for group in GROUPS:
		result[group] = MeshUtils.finish(tools[group], null, true)
	return result


func _build_car(vehicle: Spatial, index: int) -> void:
	var kind_index := index % CAR_KINDS.size()
	var paint_color: Color = PAINT_COLORS[(index * 5 + int(index / 4)) % PAINT_COLORS.size()]
	var materials := {
		"paint": _paint_material(paint_color),
		"trim": _simple_material("trim", Color(0.105, 0.11, 0.125), 0.55, 0.25),
		"glass": _glass_material(),
		"chrome": _simple_material("chrome", Color(0.78, 0.80, 0.84), 0.18, 1.0),
		"tire": _simple_material("tire", Color(0.035, 0.035, 0.04), 0.92, 0.0),
		"rim": _simple_material("rim", Color(0.70, 0.72, 0.76), 0.25, 0.9),
		"headlight": _emissive_material("headlight", Color(1.0, 0.96, 0.86), 2.0),
		"taillight": _emissive_material("taillight", Color(0.72, 0.09, 0.07), 0.8),
	}
	var meshes: Dictionary = _group_meshes.get(kind_index, {})
	for group in GROUPS:
		var mesh = meshes.get(group)
		if mesh == null:
			continue
		var part := MeshInstance.new()
		part.name = "Car_" + group
		part.mesh = mesh
		part.material_override = materials[group]
		vehicle.add_child(part)


func _paint_material(color: Color) -> SpatialMaterial:
	var key := "paint|" + color.to_html()
	if _materials.has(key):
		return _materials[key]
	var base := color
	if base.get_luminance() < 0.2:
		base = base.lightened(0.16)
	var material := _simple_material(key, base, 0.34, 0.35)
	material.clearcoat_enabled = true
	material.clearcoat = 0.45
	material.clearcoat_gloss = 0.82
	return material


func _glass_material() -> SpatialMaterial:
	return _simple_material("glass", Color(0.035, 0.06, 0.085), 0.06, 0.75)


func _emissive_material(key: String, color: Color, energy: float) -> SpatialMaterial:
	if _materials.has(key):
		return _materials[key]
	var material := _simple_material(key, color, 0.35, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy = energy
	return material


func _simple_material(key: String, color: Color, roughness: float, metallic: float) -> SpatialMaterial:
	if _materials.has(key):
		return _materials[key]
	var material := SpatialMaterial.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	_materials[key] = material
	return material


func get_draw_calls_per_vehicle() -> int:
	return GROUPS.size()


func get_template_count() -> int:
	return _group_meshes.size()
