extends RefCounted
class_name VehicleManager

const TRAFFIC_COUNT: int = 18
const SPAWN_MIN: float = -156.0
const SPAWN_STEP: float = 18.0

var city: Node3D
var vehicles: Array[Node3D] = []


func _init(owner: Node3D) -> void:
	city = owner


func build() -> void:
	for i in range(TRAFFIC_COUNT):
		var position := Vector3(
			SPAWN_MIN + float(i) * SPAWN_STEP,
			0.65,
			-140.0 + float(i % 3) * 48.0
		)
		_add_vehicle(position, i)


func _add_vehicle(position: Vector3, index: int) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "TrafficVehicle_%02d" % index
	vehicle.set_script(load("res://vehicles/CityVehicleController.gd"))
	vehicle.add_to_group("traffic_vehicle")
	vehicle.position = position
	vehicle.set_meta(GameConstants.TRAFFIC_SPEED_KEY, randf_range(GameConstants.VEHICLE_TRAFFIC_SPEED_MIN, GameConstants.VEHICLE_TRAFFIC_SPEED_MAX))
	var axis := "x" if index % 2 == 0 else "z"
	var direction := 1.0 if index % 4 < 2 else -1.0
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
	car.rotation.y = 0.0
	vehicle.add_child(car)
	city.add_child(vehicle)
	vehicles.append(vehicle)
