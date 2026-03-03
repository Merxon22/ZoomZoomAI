class_name Lidar
extends Node3D

const HORIZONTAL_ANGLES: Array[float] = [0, 2, 4, 6, 8, 10, 15, 20, 25, 30, 45, 60, 75, 90, 135]
const VERTICAL_ANGLES: Array[float] = [0]	# Angles for simulating a 3-beam LIDAR. This is used to create a more comprehensive perception of the environment by capturing data at different vertical angles, which can help with detecting obstacles of varying heights and better understanding the 3D structure of the surroundings.

const MAX_SENSOR_DISTANCE: float = 100

var _all_vertical_angles: Array[float]
var _all_horizontal_angles: Array[float] = []

## A dictionary to store the latest distance readings for each sensor angle. The keys are the angles (Vector2, x for horizontal, y for vertical), and the values are the distances.
var _sensor_distance: Dictionary[Vector2, float] = {}

var _draw_lidar_lines: bool = false

func _ready() -> void:
	_all_horizontal_angles = get_360_horizontal_angles()
	_all_horizontal_angles.sort()
	_all_vertical_angles = VERTICAL_ANGLES.duplicate()
	_all_vertical_angles.sort()

	print('LIDAR initialized with horizontal angles: ', _all_horizontal_angles)
	print('LIDAR initialized with vertical angles: ', _all_vertical_angles)

	# Initialize all sensor distances to max at the start
	for vertical_angle: float in _all_vertical_angles:
		for horizontal_angle: float in _all_horizontal_angles:
				_sensor_distance[Vector2(horizontal_angle, vertical_angle)] = MAX_SENSOR_DISTANCE

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_BACKSLASH and not event.echo:
			_draw_lidar_lines = not _draw_lidar_lines

func get_angle_max_distance(horizontal_angle: float) -> float:
	# Forward sensors have longer range, side & backward sensors have shorter range (to avoid noise from environment)
	var dot: float = cos(deg_to_rad(horizontal_angle))
	var ratio_in_this_direction: float = remap(dot, -1, 1, 0.2, 1.0)
	return MAX_SENSOR_DISTANCE * ratio_in_this_direction

func get_360_horizontal_angles() -> Array[float]:
	var all_angles: Array[float] = []
	for angle: float in HORIZONTAL_ANGLES:
		all_angles.append(angle)
		if angle != 0 and angle != 180:	# Avoid duplicates for 0 and 180 degrees
			all_angles.append(-angle)
	return all_angles

func _process(_delta: float) -> void:
	if _draw_lidar_lines:
		draw_debug_ray()

func _physics_process(_delta: float) -> void:
	for vertical_angle: float in _all_vertical_angles:
		for horizontal_angle: float in _all_horizontal_angles:
			var direction: Vector3 = get_angle_vector(horizontal_angle, vertical_angle)
			var end_position: Vector3 = global_position + direction * get_angle_max_distance(horizontal_angle)

			var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				global_position,
				end_position,
				1
			)
			var result: Dictionary = space_state.intersect_ray(query)

			if result:
				var distance_squared: float = result.position.distance_to(global_position)
				_sensor_distance[Vector2(horizontal_angle, vertical_angle)] = distance_squared
			else:
				_sensor_distance[Vector2(horizontal_angle, vertical_angle)] = get_angle_max_distance(horizontal_angle)
	
#region Helper Func

func get_angle_vector(horizontal_angle: float, vertical_angle: float) -> Vector3:
	return global_basis.z.rotated(global_basis.x, deg_to_rad(vertical_angle)).rotated(global_basis.y, deg_to_rad(horizontal_angle)).normalized()

func lerp_red_green(t: float) -> Color:
	if t < 0.5:
		return Color(1, t * 2, 0)	# Red to Yellow
	else:
		return Color((1 - t) * 2, 1, 0)	# Yellow to Green

func draw_debug_ray() -> void:
	var _s: Variant = DebugDraw3D.new_scoped_config().set_thickness(0)
	for compound_angle: Vector2 in _sensor_distance:
		var direction: Vector3 = get_angle_vector(compound_angle.x, compound_angle.y)
		var distance: float = _sensor_distance[compound_angle]
		var end_position: Vector3 = global_position + direction * distance
		var color: Color = lerp_red_green(distance / get_angle_max_distance(compound_angle.x))
		DebugDraw3D.draw_line(global_position, end_position, color)
		DebugDraw3D.draw_sphere(end_position, 0.1, color)

#endregion
