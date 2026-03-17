@abstract
class_name VehicleController
extends VehicleBody3D

@export_category('Vehicle Control Parameters')
@export_range(0, 90, 0.01, 'radians_as_degrees') var max_wheel_steer: float = PI / 4
@export_custom(PROPERTY_HINT_NONE, 'suffix:kg·m/s²') var engine_power: float = 200
@export_custom(PROPERTY_HINT_NONE, 'suffix:kg·m/s²') var brake_force: float = 1
@export_custom(PROPERTY_HINT_NONE, 'suffix:km/h') var max_forward_speed: float = 225
@export_custom(PROPERTY_HINT_NONE, 'suffix:km/h') var max_reverse_speed: float = -100
## Force pushing the vehicle downwards to improve wheel contact with the ground
@export_custom(PROPERTY_HINT_NONE, 'suffix:N') var downward_force: float = 300
## Torque applied to upright the vehicle when tilted
@export_custom(PROPERTY_HINT_NONE, 'suffix:N·m') var upright_torque: float = 3000
var is_reversing: bool:
	get:
		return (linear_velocity.dot(global_transform.basis.z) + 0.5) < 0
var kmh_velocity: float:
	get:
		var vehicle_velocity: Vector3 = linear_velocity
		vehicle_velocity.y = 0
		var reverse_multiplier: int = -1 if is_reversing else 1
		return vehicle_velocity.length() * 3.6 * reverse_multiplier

@export_category('Misc')
@export var _engine_sound_player: AudioStreamPlayer
@export var exhaust_particle_system: GPUParticles3D
@export var _status_text_mesh_instance: MeshInstance3D
var _status_text_mesh: TextMesh

## Current input (either from player or AI)
var _control_input: Vector2

# Prevent freezing in the start of the game
var prevent_physics_freeze_till_msec: float = 5000

## Keep track of checkpoints already scored to prevent multiple scoring from the same checkpoint
var _current_checkpoint_idx: int = 0
var _total_reward: float = 0
var _total_punishment: float = 0
var _finished_laps: int = 0
var _last_checkpoint_touch_time: float = 0
## List of checkpoints that have given punishment for being touched in the wrong order. Keep track to prevent duplicated punishment[br]
## Will be cleared whenever a new reward is given, so that if the player touches the same wrong checkpoint again after touching the correct one, they will be punished again.
var _punished_checkpoints: Array = []
var _last_terrain_collision_time: float = 0		## Prevent too frequent punishment when colliding with terrain
var _lidar: Lidar
var _direction_reward_timer: Timer

#region Built-in Func

func _ready() -> void:
	_status_text_mesh = _status_text_mesh_instance.mesh	
	GameManager.instance.race_start.connect(_on_race_start)

	body_entered.connect(_on_body_entered)
	freeze = true

	_lidar = NodeUtils.find_child_of_type_recursive(self, Lidar)

	_direction_reward_timer = Timer.new()
	_direction_reward_timer.wait_time = 1
	_direction_reward_timer.one_shot = false
	_direction_reward_timer.autostart = true
	add_child(_direction_reward_timer)
	_direction_reward_timer.timeout.connect(_calculate_direction_reward)

func _process(_delta: float) -> void:
	if _engine_sound_player:
		_engine_sound_player.pitch_scale = remap(absf(kmh_velocity), 0, max_forward_speed * 0.8, 1.0, 3.0)
	_status_text_mesh.text = (
		('Player' if is_instance_of(self, PlayerVehicle) else 'AI ' + str((self as AiVehicleController).ai_idx))+ '\n'
		+ str(floori(kmh_velocity)) + ' km/h, Laps: ' + str(_finished_laps) + '\n'
		+ 'Reward: ' + str(round(_total_reward * 100) / 100) + '\n'
		+ 'Punishment: ' + str(round(_total_punishment * 100) / 100)
	)
@abstract
## An abstract function that must be implemented by child classes[br]
## Will be called in every physics frame to get the current control input for the vehicle, where x is the steering input (-1 for full left, 1 for full right) and y is the throttle input (-1 for full reverse, 0 for no throttle, 1 for full forward)
func get_control_input() -> Vector2

func _physics_process(delta: float) -> void:
	_control_input = get_control_input()

	if GameManager.instance.competition_on and _finished_laps >= GameManager.instance.total_laps:
		_control_input = Vector2.ZERO		# Freeze the vehicle when it finishes the race

	var supposed_forward_vector: Vector3 = transform.basis.z if _control_input.y >= 0 else -transform.basis.z	
	# If no input on the throttle, or the vehicle is moving to the direction opposite to input, apply brake
	if _control_input.y == 0 or supposed_forward_vector.dot(linear_velocity) < 0:
		brake = lerp(brake, brake_force, delta * 5)
	else:
		brake = 0

	# Smoothly adjust steering based on speed (less steering at higher speeds)
	steering = move_toward(steering, - _control_input.x * max_wheel_steer * maxf(1 - kmh_velocity / 120, 0.2), delta * 5)

	# Only apply engine force if below max speed and fuel is available
	if max_reverse_speed + 0.5 < kmh_velocity and kmh_velocity < max_forward_speed + 0.5:
		engine_force = _control_input.y * engine_power
	else:
		engine_force = 0

	# Apply torque to align vehicle upright with the ground normal if tilted too much
	var ground_normal: Vector3 = get_ground_normal()
	var ground_normal_dot_vehicle_up: float = clampf(ground_normal.dot(global_basis.y), -1, 1)
	if ground_normal_dot_vehicle_up < 0.99:		# Apply upright torque if the angle difference is too big
		var rotation_axis: Vector3 = global_basis.y.cross(ground_normal)
		var torque_magnitude: float = remap(ground_normal_dot_vehicle_up, -1, 1, 3, 0) * upright_torque
		apply_torque(rotation_axis.normalized() * torque_magnitude)

	# Provide a downward force so the wheels stay on the ground better
	apply_central_force(Vector3.DOWN * downward_force)

	# Update exhaust particle system based on throttle input and fuel availability
	if exhaust_particle_system:
		var target_exhaust_amount_ratio: float = (0.25 if _control_input.y == 0 else 1.0)
		exhaust_particle_system.amount_ratio = lerp(exhaust_particle_system.amount_ratio, target_exhaust_amount_ratio, delta * 5)

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if (
				(event.keycode == KEY_EQUAL and is_instance_of(self, AiVehicleController))
				or (event.keycode == KEY_MINUS and is_instance_of(self, PlayerVehicle))
				):
				_status_text_mesh_instance.visible = !_status_text_mesh_instance.visible

#endregion

#region Agent
func on_touch_checkpoint(checkpoint: Checkpoint) -> void:
	if checkpoint.checkpoint_idx == _current_checkpoint_idx:
		# If the next checkpoint is correctedly touched, give reward
		var time_since_last_checkpoint_touch: float = Time.get_ticks_msec() - _last_checkpoint_touch_time
		var max_time_reward: float = 1
		var time_reward: float = remap(time_since_last_checkpoint_touch, 0, 10000, max_time_reward, 0) # More reward for touching the next checkpoint faster
		time_reward = clampf(time_reward, 0, max_time_reward)
		
		perform_reward(1 + time_reward)
		_current_checkpoint_idx += 1
		_last_checkpoint_touch_time = Time.get_ticks_msec()
		_punished_checkpoints.clear() # Clear punished checkpoints so that the player can be punished again for touching wrong checkpoints after touching the correct one

		if checkpoint.is_final_checkpoint:
			# If it's the final checkpoint, also count lap finish and reset checkpoint index
			_current_checkpoint_idx = 0
			_finished_laps += 1
			GameManager.instance.vehicle_finished_lap(self)

	elif not _punished_checkpoints.has(checkpoint):
		# If the touched checkpoint is not the next one (Likely means the car is driving in the negative direction), give punishment
		if not _punished_checkpoints.has(checkpoint):
			perform_punishment(5 if checkpoint.is_final_checkpoint else 1)
			_punished_checkpoints.append(checkpoint)

func perform_reward(reward_amount: float) -> void:
	_total_reward += reward_amount

func perform_punishment(punishment_amount: float) -> void:
	_total_punishment += punishment_amount

func _on_body_entered(body: Node) -> void:
	if body.is_in_group('terrain') and Time.get_ticks_msec() - _last_terrain_collision_time > 500:		# Prevent too frequent punishment when colliding with terrain
		perform_punishment(1)
		_last_terrain_collision_time = Time.get_ticks_msec()

## Returns a list of sensor readings
func get_sensor_readings() -> Array:
	var lidar_data: Array[float] = _lidar.get_sensor_readings()
	
	var next_checkpoint: Checkpoint = GameManager.instance.get_checkpoint(_current_checkpoint_idx)
	if not next_checkpoint:
		return lidar_data + [0, 0, 0]
	var direction_to_next_checkpoint: Vector3 = to_local(next_checkpoint.global_position).normalized()

	return lidar_data + [direction_to_next_checkpoint.x, direction_to_next_checkpoint.y, direction_to_next_checkpoint.z]

#region Race management

func _on_race_start() -> void:
	# Reset all scoring and progress when a new race starts
	_current_checkpoint_idx = 0
	_total_reward = 0
	_total_punishment = 0
	_finished_laps = 0
	_last_checkpoint_touch_time = Time.get_ticks_msec()
	_punished_checkpoints.clear()

	freeze = false

func _calculate_direction_reward() -> void:
	if not GameManager.instance.race_started:
		return

	var next_checkpoint: Checkpoint = GameManager.instance.get_checkpoint(_current_checkpoint_idx)
	var global_direction_to_next_checkpoint: Vector3 = (next_checkpoint.global_position - global_position).normalized()
	var reward_dot: float = global_direction_to_next_checkpoint.dot(linear_velocity) * 0.05

	if reward_dot > 0:
		perform_reward(reward_dot)
	else:
		perform_punishment(-reward_dot)

func reset_vehicle() -> void:
	# Reset vehicle position, rotation, velocity, and scoring/progress
	freeze = true
	TimeUtils.delayed_call(0.2, func() -> void:
		var spawn_position: Vector3 = AISpawner.instance.get_spawn_position((self as AiVehicleController).ai_idx) if is_instance_of(self, AiVehicleController) else Vector3.ZERO
		position = spawn_position
		rotation_degrees = Vector3.ZERO
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		freeze = false
		_current_checkpoint_idx = 0
		_total_reward = 0
		_total_punishment = 0
		_finished_laps = 0
		_last_checkpoint_touch_time = Time.get_ticks_msec()
		_punished_checkpoints.clear()
	)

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
	
