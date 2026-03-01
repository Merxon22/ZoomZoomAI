class_name Lidar
extends Node3D

var HORIZONTAL_ANGLES: Array[float] = [0, 5, 10, 15, 20, 25, 30, 45, 60, 75, 90, 135, 180]
var VERTICAL_ANGLES: Array[float] = [-20, -10, -5, 0, 5, 10, 20]	# Angles for simulating a 3-beam LIDAR. This is used to create a more comprehensive perception of the environment by capturing data at different vertical angles, which can help with detecting obstacles of varying heights and better understanding the 3D structure of the surroundings.

var MAX_SENSOR_DISTANCE: float = 50

## A dictionary to store the latest distance readings for each sensor angle. The keys are the angles (Vector2, x for horizontal, y for vertical), and the values are the distances.
var _sensor_distance: Dictionary[Vector2, float] = {}

var _draw_lidar_lines: bool = false

func _ready() -> void:
	# Initialize all sensor distances to max at the start
	for vertical_angle: float in VERTICAL_ANGLES:
		for horizontal_angle: float in get_360_horizontal_angles():
				_sensor_distance[Vector2(horizontal_angle, vertical_angle)] = MAX_SENSOR_DISTANCE

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_BACKSLASH and not event.echo:
			_draw_lidar_lines = not _draw_lidar_lines

func get_360_horizontal_angles() -> Array[float]:
	var all_angles: Array[float] = []
	for angle: float in HORIZONTAL_ANGLES:
		all_angles.append(angle)
		if angle != 0 and angle != 180:	# Avoid duplicates for 0 and 180 degrees
			all_angles.append(360-angle)
	return all_angles

func _process(_delta: float) -> void:
	if _draw_lidar_lines:
		draw_debug_ray()

func _physics_process(_delta: float) -> void:
	for vertical_angle: float in VERTICAL_ANGLES:
		for horizontal_angle: float in get_360_horizontal_angles():
			var direction: Vector3 = get_angle_vector(horizontal_angle, vertical_angle)
			var end_position: Vector3 = global_position + direction * MAX_SENSOR_DISTANCE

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
				_sensor_distance[Vector2(horizontal_angle, vertical_angle)] = MAX_SENSOR_DISTANCE
	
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
		var color: Color = lerp_red_green(distance / MAX_SENSOR_DISTANCE)
		DebugDraw3D.draw_line(global_position, end_position, color)
		DebugDraw3D.draw_sphere(end_position, 0.1, color)

#endregion
