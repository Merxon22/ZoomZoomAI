class_name AiVehicleController
extends VehicleController

@export var _vehicle_ai: VehicleAI
var ai_idx: int = 1		## The index of this AI vehicle among all spawned AI vehicles, starting from 1
var _last_time_not_stuck: float = 0.0
var _last_reset_time: float = 0.0

var _sync_node: Sync

func _ready() -> void:
	_vehicle_ai.init(self)
	_vehicle_ai.needs_reset = true
	_vehicle_ai.done = true
	super._ready()

	_sync_node = NodeUtils.find_node_of_type(Sync)

func _physics_process(delta: float) -> void:
	if not GameManager.instance.race_started:
		return

	if _vehicle_ai.needs_reset:
		_vehicle_ai.reset()
		return
	
	if Time.get_ticks_msec() - _last_reset_time > 300_000 and _sync_node.control_mode == Sync.ControlModes.TRAINING:
		# Reset an AI every once in a while to make training manageable (only in training mode)
		print('Resetting AI ' + str(ai_idx) + ' for periodic reset')
		reset_vehicle()
		return

	if abs(kmh_velocity) > 3:
		_last_time_not_stuck = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _last_time_not_stuck > 10000 and Time.get_ticks_msec() - _last_reset_time > 15000 and _sync_node.control_mode == Sync.ControlModes.TRAINING:
		# If the vehicle has been nearly stationary for more than 10 seconds, AND it hasn't been reset recently, reset it (only in training mode)
		print('Resetting AI ' + str(ai_idx) + ' for being stuck')
		reset_vehicle()
		return

	super._physics_process(delta)

func _on_race_start() -> void:
	super._on_race_start()
	_vehicle_ai.reset()
	_vehicle_ai.done = false
	_last_reset_time = Time.get_ticks_msec()

func get_control_input() -> Vector2:
	if _sync_node.control_mode == Sync.ControlModes.ONNX_INFERENCE:
		# When inferencing, add a small of random noise to simulate organic driving
		var random_amount: float = 0.2
		var randomized_input: Vector2 = _vehicle_ai._ai_movement + Vector2(randf_range(-random_amount, random_amount), randf_range(-random_amount, random_amount))
		randomized_input.x = clamp(randomized_input.x, -1, 1)
		randomized_input.y = clamp(randomized_input.y, -1, 1)
		return randomized_input

	return _vehicle_ai._ai_movement

func perform_reward(reward_amount: float) -> void:
	super.perform_reward(reward_amount)
	_vehicle_ai.reward += reward_amount

func perform_punishment(punishment_amount: float) -> void:
	super.perform_punishment(punishment_amount)
	_vehicle_ai.reward -= punishment_amount

func reset_vehicle() -> void:
	super.reset_vehicle()
	_vehicle_ai.needs_reset = true
	_vehicle_ai.done = true
	_last_reset_time = Time.get_ticks_msec()
