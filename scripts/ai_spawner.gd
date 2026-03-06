class_name AISpawner
extends Node3D

static var instance: AISpawner

@export_category('Player vehicle')
@export var _player_vehicle_prefab: PackedScene
@export var _spawn_player: bool = true
var _player_vehicle: PlayerVehicle

@export_category('AI vehicle')
@export var _ai_vehicle_prefab: PackedScene
@export var _num_ai_vehicles: int = 16
## The width of the race track. When spawning, AI vehicles' X-axis will be distributed evenly within this distance from the center of the track
@export var _race_track_width: float = 20

var _spawned_ai_vehicles: Array[AiVehicleController] = []

func _enter_tree() -> void:
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _ready() -> void:
	if not _spawn_player and _num_ai_vehicles == 0:
		push_warning('No player or AI spawned, forcing to spawn player!')
		_spawn_player = true

	spawn_ai_vehicles()

	if _spawn_player:
		_player_vehicle = _player_vehicle_prefab.instantiate() as PlayerVehicle
		add_child(_player_vehicle)
		_player_vehicle.position = Vector3.ZERO
		_player_vehicle.rotation_degrees = Vector3.ZERO
		ThirdPersonCamera.instance.set_tracking_vehicle(_player_vehicle)
	else:
		ThirdPersonCamera.instance.set_tracking_vehicle(_spawned_ai_vehicles[0])
		TrainControlUI.instance.update_focused_ai()
		
	
## Returns the local spawn position where a vehicle should spawn given its index
func get_spawn_position(vehicle_idx: int) -> Vector3:
	if _num_ai_vehicles <= 1:
		return Vector3.ZERO
	var x_pos: float = remap(vehicle_idx, 1, _num_ai_vehicles, -_race_track_width / 2.0, _race_track_width / 2.0)
	return Vector3(x_pos, 0, 0)

func spawn_ai_vehicles() -> void:
	for i: int in range(_num_ai_vehicles):
		var ai_vehicle: AiVehicleController = _ai_vehicle_prefab.instantiate() as AiVehicleController
		ai_vehicle.ai_idx = i + 1
		add_child(ai_vehicle)
		ai_vehicle.position = get_spawn_position(ai_vehicle.ai_idx)
		ai_vehicle.rotation_degrees = Vector3.ZERO
		_spawned_ai_vehicles.append(ai_vehicle)
