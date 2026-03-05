class_name GameManager
extends Node

signal race_start

static var instance: GameManager

@export_category('Rage management')
@export var start_button: Button
@export var countdown_timer: Timer
@export var countdown_label: Label
var race_started: bool = false

@export_category('Checkpoint management')
var _all_checkpoints: Array[Checkpoint] = []

func _enter_tree() -> void:
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _ready() -> void:
	start_button.pressed.connect(start_button_pressed)

	for child: Node in get_tree().get_nodes_in_group('Checkpoint'):
		if child is Checkpoint:
			var checkpoint: Checkpoint = child
			checkpoint.checkpoint_idx = len(_all_checkpoints)
			_all_checkpoints.append(checkpoint)
	
	countdown_timer.start()
	countdown_timer.timeout.connect(_on_countdown_timeout)

func get_checkpoint(idx: int) -> Checkpoint:
	if idx >= 0 and idx < len(_all_checkpoints):
		return _all_checkpoints[idx]
	else:
		return null

func _process(_delta: float) -> void:
	if not race_started:
		countdown_label.text = str(ceili(countdown_timer.time_left))
	else:
		countdown_label.text = 'GO!'

func start_button_pressed() -> void:
	race_start.emit()
	start_button.visible = false
	race_started = true

	TimeUtils.delayed_call(2, func() -> void:
		countdown_label.visible = false
	)

func _on_countdown_timeout() -> void:
	if not race_started:
		start_button_pressed()
