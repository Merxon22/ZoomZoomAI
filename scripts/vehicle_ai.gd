class_name VehicleAI
extends AIController3D

@export var _vehicle_control: VehicleController
var _ai_movement: Vector2

func get_obs() -> Dictionary:
	return {
		'obs': _vehicle_control.get_sensor_readings()
	}

func get_reward() -> float:
	return _vehicle_control._total_reward - _vehicle_control._total_punishment

func get_action_space() -> Dictionary:
	return {
		'throttle': {
			'size': 1,
			'action_type': 'continuous',
		},
		'steering': {
			'size': 1,
			'action_type': 'continuous',
		},
	}

func set_action(action: Variant) -> void:
	_ai_movement.x = clamp(action['steering'][0], -1, 1)
	_ai_movement.y = clamp(action['throttle'][0], -1, 1)
