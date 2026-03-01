class_name VehicleController
extends VehicleBody3D

@export_category('Vehicle Control Parameters')
@export_range(0, 90, 0.01, 'radians_as_degrees') var max_wheel_steer: float = 0.9
@export_custom(PROPERTY_HINT_NONE, 'suffix:kg·m/s²') var engine_power: float = 300
@export_custom(PROPERTY_HINT_NONE, 'suffix:kg·m/s²') var brake_force: float = 100
@export_custom(PROPERTY_HINT_NONE, 'suffix:km/h') var max_forward_speed: float = 100
@export_custom(PROPERTY_HINT_NONE, 'suffix:km/h') var max_reverse_speed: float = -30
## Force pushing the vehicle downwards to improve wheel contact with the ground
@export_custom(PROPERTY_HINT_NONE, 'suffix:N') var downward_force: float = 10000
## Torque applied to upright the vehicle when tilted
@export_custom(PROPERTY_HINT_NONE, 'suffix:N·m') var upright_torque: float = 10000
var is_reversing: bool:
	get:
		return (linear_velocity.dot(transform.basis.z) + 0.5) < 0
var kmh_velocity: float:
	get:
		var vehicle_velocity: Vector3 = linear_velocity
		vehicle_velocity.y = 0
		var reverse_multiplier: int = -1 if is_reversing else 1
		return vehicle_velocity.length() * 3.6 * reverse_multiplier

@export_category('Misc')
@export var _engine_sound_player: AudioStreamPlayer3D
@export var exhaust_particle_system: GPUParticles3D

## Current player input
var _control_input: Vector2

# Prevent freezing in the start of the game
var prevent_physics_freeze_till_msec: float = 5000

#region Built-in Func

func _process(_delta: float) -> void:
	if _engine_sound_player:
		_engine_sound_player.pitch_scale = remap(absf(kmh_velocity), 0, max_forward_speed, 1.0, 2.0)

func _physics_process(delta: float) -> void:
	_control_input = Input.get_vector('right', 'left', 'backward', 'forward')

	var supposed_forward_vector: Vector3 = transform.basis.z if _control_input.y >= 0 else -transform.basis.z	
	# If no input on the throttle, or the vehicle is moving to the direction opposite to input, apply brake
	if _control_input.y == 0 or supposed_forward_vector.dot(linear_velocity) < 0:
		brake = lerp(brake, brake_force, delta * 5)
	else:
		brake = 0

	# Smoothly adjust steering based on speed (less steering at higher speeds)
	steering = move_toward(steering, _control_input.x * max_wheel_steer * maxf(1 - kmh_velocity / 120, 0.2), delta * 5)

	# Only apply engine force if below max speed and fuel is available
	if max_reverse_speed + 0.5 < kmh_velocity and kmh_velocity < max_forward_speed + 0.5:
		engine_force = _control_input.y * engine_power
	else:
		engine_force = 0

	# Apply torque to align vehicle upright with the ground normal if tilted too much
	var ground_normal: Vector3 = get_ground_normal()
	var ground_normal_dot_vehicle_up: float = clampf(ground_normal.dot(global_basis.y), -1, 1)
	if ground_normal_dot_vehicle_up < 0.94:		# Apply upright torque if the angle difference is more than ~20 degrees
		var rotation_axis: Vector3 = global_basis.y.cross(ground_normal)
		var torque_magnitude: float = remap(ground_normal_dot_vehicle_up, -1, 1, 3, 0) * upright_torque
		apply_torque(rotation_axis.normalized() * torque_magnitude)

	# Provide a downward force so the wheels stay on the ground better
	apply_central_force(Vector3.DOWN * downward_force)

	# Update exhaust particle system based on throttle input and fuel availability
	if exhaust_particle_system:
		var target_exhaust_amount_ratio: float = (0.25 if _control_input.y == 0 else 1.0)
		exhaust_particle_system.amount_ratio = lerp(exhaust_particle_system.amount_ratio, target_exhaust_amount_ratio, delta * 5)

#endregion

#region Helper Func

func get_ground_normal() -> Vector3:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position
	var to: Vector3 = from - Vector3.UP * 30.0 # Cast 30 meters down
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	query.from = from
	query.to = to
	var result: Dictionary = space_state.intersect_ray(query)
	if result and result.has("normal"):
		return result.normal
	return Vector3.UP # Default if no ground detected

#endregion
	