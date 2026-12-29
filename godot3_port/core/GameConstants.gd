extends Reference
class_name GameConstants

const CITY_EXTENT: float = 170.0
const ROAD_WIDTH: float = 14.0
const ROAD_SPACING: float = 48.0
const ROAD_BOUNDARY: float = 168.0
const BLOCK_SIZE: float = 34.0

# Shared city grid: roads run along every coordinate on both axes. Block
# centres sit halfway between roads, so buildings never overlap a road.
const ROAD_COORDS = [-144.0, -96.0, -48.0, 0.0, 48.0, 96.0, 144.0]
const BLOCK_CENTERS = [-120.0, -72.0, -24.0, 24.0, 72.0, 120.0]
const PARK_BLOCK_CENTER: Vector3 = Vector3(-120.0, 0.0, 120.0)
const STATION_BLOCK_CENTER: Vector3 = Vector3(-24.0, 0.0, -24.0)
const DEFAULT_WORLD_SEED: int = 1337
const ISLAND_A_CENTER: Vector3 = Vector3(0.0, 0.0, 0.0)
const ISLAND_B_CENTER: Vector3 = Vector3(4750.0, 0.0, 600.0)

const CAMERA_YAW_MIN: float = -PI
const CAMERA_YAW_MAX: float = PI
const CAMERA_PITCH_MIN: float = -1.134464
const CAMERA_PITCH_MAX: float = 0.349066
const CAMERA_FOV_MIN: float = 35.0
const CAMERA_FOV_MAX: float = 75.0
const CAMERA_DISTANCE_MIN: float = 4.5
const CAMERA_DISTANCE_MAX: float = 14.0
const CAMERA_DISTANCE_DEFAULT: float = 8.5
const CAMERA_MOUSE_SENSITIVITY: float = 0.004

const PLAYER_WALK_SPEED: float = 5.0
const PLAYER_SPRINT_SPEED: float = 12.0
const PLAYER_JUMP_FORCE: float = 10.0
const PLAYER_GRAVITY: float = 25.0
const PLAYER_MOVE_DEADZONE: float = 0.16
const PLAYER_SPRINT_THRESHOLD: float = 0.82

const VEHICLE_MAX_SPEED: float = 22.0
const VEHICLE_ACCELERATION: float = 14.0
const VEHICLE_BRAKING: float = 28.0
const VEHICLE_HANDBRAKE_DRAG: float = 10.0
const VEHICLE_STEERING_SPEED: float = 1.8
const VEHICLE_TRAFFIC_SPEED_MIN: float = 5.5
const VEHICLE_TRAFFIC_SPEED_MAX: float = 10.5
const TRAFFIC_SPEED_KEY: String = "traffic_speed"
const TRAFFIC_DIRECTION_KEY: String = "traffic_direction"
const TRAFFIC_AXIS_KEY: String = "traffic_axis"

const NPC_MAX_ACTIVE: int = 38
const NPC_INITIAL_POOL_SIZE: int = 44
const NPC_SPAWN_RADIUS: float = 95.0
const NPC_DESPAWN_DISTANCE: float = 125.0
const NPC_UPDATE_INTERVAL: float = 0.35
const NPC_POOL_MAX: int = 64
const NPC_INTERACTION_RANGE: float = 3.2

const MOBILE_IDLE_OPACITY: float = 0.25
const MOBILE_ACTIVE_OPACITY: float = 0.78
const MOBILE_CONTROL_SCALE: float = 1.0
const MOBILE_TOUCH_CONTROL_SCALE: float = 0.85
const MOBILE_SAFE_INSET_MIN: float = 18.0
const MOBILE_THUMBSTICK_RADIUS: float = 72.0
const MOBILE_CAMERA_PINCH_MIN: float = 4.5
const MOBILE_CAMERA_PINCH_MAX: float = 14.0

const CARGO_MASS_MAX: float = 100.0
const CARGO_MASS_DEFAULT: float = 1.0
const CARGO_FRAGILITY_MIN: float = 0.0
const CARGO_FRAGILITY_MAX: float = 1.0
const CARGO_SHAKE_THRESHOLD: float = 0.25

const TIMER_MISSION_INTERVAL: float = 1.0
const TIMER_INTERACTION_COOLDOWN: float = 0.75
const TIMER_REACTION: float = 2.2
const TIMER_RAGDOLL: float = 2.8
const TIMER_RECOVERY: float = 1.4

const PHYSICS_MIN_DELTA: float = 0.000001
