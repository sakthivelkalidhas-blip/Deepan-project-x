extends RefCounted
class_name VehicleManager

const TRAFFIC_COUNT: int = 18
const ROAD_START: float = -140.0
const ROAD_STEP: float = 48.0
const LANE_OFFSET: float = 3.2

var city: Node3D
var vehicles: Array[Node3D] = []


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	for i in range(TRAFFIC_COUNT):
		var axis := "x" if i % 2 == 0 else "z"
		var road_index := (i / 2) % 6
		var lane_side := 1.0 if (i / 4) % 2 == 0 else -1.0
		var travel_index := i / 12
		var travel_position := -120.0 + float(i % 12) * 24.0
		var lane_coordinate := ROAD_START + float(road_index) * ROAD_STEP + lane_side * LANE_OFFSET
		var position := Vector3(travel_position, 0.65, lane_coordinate)
		if axis == "z":
			position = Vector3(lane_coordinate, 0.65, travel_position)
		_add_vehicle(position, i, axis, lane_side)


func _add_vehicle(position: Vector3, index: int, axis: String, lane_side: float) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "TrafficVehicle_%02d" % index
	vehicle.set_script(load("res://vehicles/CityVehicleController.gd"))
	vehicle.add_to_group("traffic_vehicle")
	vehicle.position = position
	vehicle.set_meta(GameConstants.TRAFFIC_SPEED_KEY, randf_range(GameConstants.VEHICLE_TRAFFIC_SPEED_MIN, GameConstants.VEHICLE_TRAFFIC_SPEED_MAX))
	var direction := 1.0 if index % 4 < 2 else -1.0
	vehicle.set_meta(GameConstants.TRAFFIC_AXIS_KEY, axis)
	vehicle.set_meta(GameConstants.TRAFFIC_DIRECTION_KEY, direction)
	vehicle.set_meta("traffic_lane", position.z if axis == "x" else position.x)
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
