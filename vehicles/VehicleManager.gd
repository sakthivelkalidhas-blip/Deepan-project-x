extends RefCounted
class_name VehicleManager

const TRAFFIC_COUNT: int = 18
const ROAD_COORDINATES: Array[float] = [-140.0, -92.0, -44.0, 4.0, 52.0, 100.0, 148.0]
const TRAFFIC_LANE_OFFSET: float = 3.0

var city: Node3D
var vehicles: Array[Node3D] = []


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	for i in range(TRAFFIC_COUNT):
		var axis := "x" if i % 2 == 0 else "z"
		var axis_index := int(i / 2)
		var direction := 1.0 if i % 4 < 2 else -1.0
		var road_index := axis_index % ROAD_COORDINATES.size()
		var road_coordinate: float = ROAD_COORDINATES[road_index]
		var longitudinal_position := -118.0 + float(int(axis_index / ROAD_COORDINATES.size())) * 220.0
		var lane_offset := TRAFFIC_LANE_OFFSET * direction
		var position := Vector3.ZERO
		if axis == "x":
			position = Vector3(longitudinal_position, 0.65, road_coordinate + lane_offset)
		else:
			position = Vector3(road_coordinate - lane_offset, 0.65, longitudinal_position)
		_add_vehicle(position, i, axis, direction)


func _add_vehicle(position: Vector3, index: int, axis: String, direction: float) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "TrafficVehicle_%02d" % index
	vehicle.set_script(load("res://vehicles/CityVehicleController.gd"))
	vehicle.add_to_group("traffic_vehicle")
	vehicle.position = position
	vehicle.set_meta(GameConstants.TRAFFIC_SPEED_KEY, randf_range(GameConstants.VEHICLE_TRAFFIC_SPEED_MIN, GameConstants.VEHICLE_TRAFFIC_SPEED_MAX))
	vehicle.set_meta(GameConstants.TRAFFIC_AXIS_KEY, axis)
	vehicle.set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, direction)
	vehicle.rotation.y = (-PI * 0.5 if direction > 0.0 else PI * 0.5) if axis == "x" else (PI if direction > 0.0 else 0.0)

	var car := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(4.0, 1.3, 7.5)
	car.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = [
		Color(0.65, 0.12, 0.12),
		Color(0.10, 0.28, 0.58),
		Color(0.82, 0.82, 0.84),
		Color(0.12, 0.55, 0.28)
	][index % 4]
	car.material_override = material
	vehicle.add_child(car)
	city.add_child(vehicle)
	vehicles.append(vehicle)
