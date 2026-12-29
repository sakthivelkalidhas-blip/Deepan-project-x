extends Reference
class_name RoadGraph

# Shared road graph for the city grid. Vertical and horizontal roads run along
# every coordinate in GameConstants.ROAD_COORDS, so blocks, sidewalks, lamps,
# traffic and placement checks all use the same layout.

const HALF_WIDTH: float = 7.0
const SIDEWALK_CENTER_OFFSET: float = 8.1
const SIDEWALK_WIDTH: float = 2.2
const CORRIDOR_EXTENT: float = 166.0


static func road_coordinates() -> Array:
	return GameConstants.ROAD_COORDS


static func road_count() -> int:
	return GameConstants.ROAD_COORDS.size()


static func nearest_road_coordinate(value: float) -> float:
	var nearest: float = float(GameConstants.ROAD_COORDS[0])
	for coordinate in GameConstants.ROAD_COORDS:
		var current: float = float(coordinate)
		if abs(current - value) < abs(nearest - value):
			nearest = current
	return nearest


static func nearest_intersection(position: Vector3) -> Vector3:
	return Vector3(nearest_road_coordinate(position.x), position.y, nearest_road_coordinate(position.z))


static func is_on_road(x: float, z: float, margin: float = 0.0) -> bool:
	var half: float = HALF_WIDTH + margin
	for coordinate in GameConstants.ROAD_COORDS:
		var c: float = float(coordinate)
		if abs(x - c) <= half and abs(z) <= CORRIDOR_EXTENT + margin:
			return true
		if abs(z - c) <= half and abs(x) <= CORRIDOR_EXTENT + margin:
			return true
	return false


static func is_blocked_for_box(center: Vector3, size: Vector2, margin: float = 0.0) -> bool:
	# True when a ground-level box touches a road corridor.
	var half_x: float = size.x * 0.5
	var half_z: float = size.y * 0.5
	var half_road: float = HALF_WIDTH + margin
	for coordinate in GameConstants.ROAD_COORDS:
		var c: float = float(coordinate)
		if center.x + half_x > c - half_road and center.x - half_x < c + half_road:
			if center.z + half_z > -CORRIDOR_EXTENT and center.z - half_z < CORRIDOR_EXTENT:
				return true
		if center.z + half_z > c - half_road and center.z - half_z < c + half_road:
			if center.x + half_x > -CORRIDOR_EXTENT and center.x - half_x < CORRIDOR_EXTENT:
				return true
	return false


static func is_inside_block(center: Vector3, size: Vector2, margin: float = 0.0) -> bool:
	# True when a box stays inside one city block between the sidewalk edges.
	var max_half: float = GameConstants.ROAD_SPACING * 0.5 - HALF_WIDTH - SIDEWALK_WIDTH - margin
	var block_center_x: float = float(GameConstants.BLOCK_CENTERS[0])
	for value in GameConstants.BLOCK_CENTERS:
		if abs(float(value) - center.x) < abs(block_center_x - center.x):
			block_center_x = float(value)
	var block_center_z: float = float(GameConstants.BLOCK_CENTERS[0])
	for value in GameConstants.BLOCK_CENTERS:
		if abs(float(value) - center.z) < abs(block_center_z - center.z):
			block_center_z = float(value)
	if center.x - size.x * 0.5 < block_center_x - max_half or center.x + size.x * 0.5 > block_center_x + max_half:
		return false
	if center.z - size.y * 0.5 < block_center_z - max_half or center.z + size.y * 0.5 > block_center_z + max_half:
		return false
	return true


static func sidewalk_point(road_coordinate: float, along: float, on_x_axis: bool, side: float) -> Vector3:
	var offset: float = SIDEWALK_CENTER_OFFSET * (1.0 if side >= 0.0 else -1.0)
	if on_x_axis:
		return Vector3(road_coordinate + offset, 0.0, along)
	return Vector3(along, 0.0, road_coordinate + offset)


static func random_sidewalk_position(origin: Vector3, radius: float, generator: RandomNumberGenerator) -> Vector3:
	for _attempt in range(12):
		var angle: float = generator.randf() * TAU
		var distance: float = max(radius * 0.28, 12.0) + generator.randf() * max(radius - max(radius * 0.28, 12.0), 0.01)
		var candidate := origin + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		candidate.x = clamp(candidate.x, -160.0, 160.0)
		candidate.z = clamp(candidate.z, -160.0, 160.0)
		var use_vertical_road: bool = generator.randf() > 0.5
		if use_vertical_road:
			var road_x: float = nearest_road_coordinate(candidate.x)
			var side: float = 1.0 if generator.randf() > 0.5 else -1.0
			candidate = sidewalk_point(road_x, clamp(candidate.z, -155.0, 155.0), true, side)
		else:
			var road_z: float = nearest_road_coordinate(candidate.z)
			var side: float = 1.0 if generator.randf() > 0.5 else -1.0
			candidate = sidewalk_point(road_z, clamp(candidate.x, -155.0, 155.0), false, side)
		candidate.y = 0.0
		if candidate.distance_to(origin) >= 8.0:
			return candidate
	return origin
