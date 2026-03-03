class_name GameManager
extends Node

signal race_start

static var instance: GameManager

@export var start_button: Button

var race_started: bool = false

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

func start_button_pressed() -> void:
	race_start.emit()
	start_button.visible = false
	race_started = true
