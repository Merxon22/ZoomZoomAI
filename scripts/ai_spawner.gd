class_name AISpawner
extends Node3D

@export var _ai_vehicle_prefab: PackedScene
@export var _num_ai_vehicles: int = 16
## Global angle (in degrees) that the AI vehicles will be spawned facing
@export var _spwan_angle: Vector3 = Vector3(0, 0, 0)

func _ready() -> void:
	for i: int in range(_num_ai_vehicles):
		var ai_vehicle: AiVehicleController = _ai_vehicle_prefab.instantiate() as AiVehicleController
		add_child(ai_vehicle)
		ai_vehicle.global_position = global_position
		ai_vehicle.global_rotation_degrees = _spwan_angle
