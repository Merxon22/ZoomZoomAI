class_name PlayerVehicle
extends VehicleController

func get_control_input() -> Vector2:
	var input_vector: Vector2 = Input.get_vector('left', 'right', 'backward', 'forward')
	return input_vector
