class_name AiVehicleController
extends VehicleController

@export var _vehicle_ai: VehicleAI

func _ready() -> void:
	super._ready()

	_vehicle_ai.init(self)
	_vehicle_ai.done = true

func _on_race_start() -> void:
	super._on_race_start()
	_vehicle_ai.reset()

func get_control_input() -> Vector2:
	return _vehicle_ai._ai_movement
