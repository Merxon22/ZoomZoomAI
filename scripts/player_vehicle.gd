class_name PlayerVehicle
extends VehicleController

static var instance: PlayerVehicle

func _enter_tree() -> void:
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()

func _exit_tree() -> void:
	if instance == self:
		instance = null

func get_control_input() -> Vector2:
	var vertical_input: float = Input.get_axis('backward', 'forward')
	var horizontal_input: float = Input.get_axis('left', 'right')
	return Vector2(horizontal_input, vertical_input)
