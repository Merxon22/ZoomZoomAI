class_name Checkpoint
extends Area3D

@export var is_final_checkpoint: bool = false

var checkpoint_idx: int = -1

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is VehicleController:
		var vehicle: VehicleController = body
		vehicle.on_touch_checkpoint(self)
		