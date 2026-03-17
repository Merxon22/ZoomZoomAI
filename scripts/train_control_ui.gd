class_name TrainControlUI
extends Control

static var instance: TrainControlUI

## Index for the currently focused AI vehicle. -1 means tracking player
@export var _current_focus_ai_idx: int = -1
@export var _focused_ai_label: Label
@export var _reset_player_button: Button
@export var _reset_all_ai_button: Button
@export var _reset_this_ai_button: Button

func _enter_tree() -> void:
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _ready() -> void:
	visible = false
	GameManager.instance.race_start.connect(_on_race_start)
	_reset_all_ai_button.visible = AISpawner.instance._num_ai_vehicles > 0
	_reset_this_ai_button.visible = false

	_current_focus_ai_idx = -1 if AISpawner.instance._spawn_player else 0


func _process(_delta: float) -> void:
	_reset_player_button.visible = PlayerVehicle.instance != null
	visible = not GameManager.instance.competition_on

func _increment_focus_ai_idx() -> void:
	_current_focus_ai_idx += 1
	if _current_focus_ai_idx >= _get_ai_count():
		# Loop back to player or first AI if incrementing past the last AI
		_current_focus_ai_idx = -1 if AISpawner.instance._spawn_player else 0
	update_focused_ai()

func _decrement_focus_ai_idx() -> void:
	_current_focus_ai_idx -= 1
	if _current_focus_ai_idx < (-1 if AISpawner.instance._spawn_player else 0):
		# Loop back to last AI if decrementing past the player
		_current_focus_ai_idx = _get_ai_count() - 1
	update_focused_ai()

func update_focused_ai() -> void:
	var focused_vehicle: VehicleController = (PlayerVehicle.instance as VehicleController) if _current_focus_ai_idx == -1 else (AISpawner.instance._spawned_ai_vehicles[_current_focus_ai_idx] as VehicleController)
	ThirdPersonCamera.instance.set_tracking_vehicle(focused_vehicle)
	_focused_ai_label.text = 'Focus: ' + ('Player' if _current_focus_ai_idx == -1 else 'AI ' + str(_current_focus_ai_idx + 1))
	_reset_this_ai_button.visible = _current_focus_ai_idx != -1

func _on_reset_player_pressed() -> void:
	PlayerVehicle.instance.reset_vehicle()

func _on_reset_all_ai_pressed() -> void:
	for ai_vehicle: AiVehicleController in AISpawner.instance._spawned_ai_vehicles:
		ai_vehicle.reset_vehicle()

func _on_reset_this_ai_pressed() -> void:
	if _current_focus_ai_idx != -1:
		var ai_vehicle: AiVehicleController = AISpawner.instance._spawned_ai_vehicles[_current_focus_ai_idx] as AiVehicleController
		ai_vehicle.reset_vehicle()

func _on_race_start() -> void:
	visible = true

func _get_ai_count() -> int:
	return AISpawner.instance._num_ai_vehicles
