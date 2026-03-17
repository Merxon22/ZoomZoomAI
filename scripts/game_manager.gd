class_name GameManager
extends Node

signal race_start

static var instance: GameManager

@export_category('Rage management')
@export var start_button: Button
@export var countdown_timer: Timer
@export var countdown_label: RichTextLabel
@export var auto_start_label: Label
@export var start_now_button: Button
var race_started: bool = false

@export_category('Checkpoint management')
var _all_checkpoints: Array[Checkpoint] = []

@export_category('Competition settings')
@export var competition_on: bool = false
@export var competition_intro_panel: Control
@export var vehicle_info_panel: Control
@export var current_lap_label: Label
@export var current_speed_label: Label
@export var used_time_label: Label
@export var ranking_panel: Control
@export var ranking_label: RichTextLabel
@export var finished_time_label: RichTextLabel
@export var finish_sfx_player: AudioStreamPlayer
var total_laps: int = 3
var finished_vehicles: Array[VehicleController] = []
var competition_start_time: float = 0.0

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
	
	if competition_on:
		competition_intro_panel.visible = true
	else:
		competition_intro_panel.visible = false
		start_countdown()


func start_countdown() -> void:
	auto_start_label.visible = not competition_on
	start_now_button.visible = not competition_on
	competition_intro_panel.visible = false
	countdown_label.visible = true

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
		countdown_label.text = '[i]GO![/i]'

	vehicle_info_panel.visible = competition_on and race_started and not ranking_panel.visible
	if PlayerVehicle.instance:
		current_lap_label.text = 'Lap: ' + str(min(PlayerVehicle.instance._finished_laps + 1, total_laps)) + '/' + str(total_laps)
		current_speed_label.text = 'Speed: ' + str(ceili(PlayerVehicle.instance.kmh_velocity)) + ' km/h'
		used_time_label.text = msec_to_time_string(Time.get_ticks_msec() - competition_start_time)

func start_button_pressed() -> void:
	race_start.emit()
	start_button.visible = false
	race_started = true
	competition_start_time = Time.get_ticks_msec()

	TimeUtils.delayed_call(2, func() -> void:
		countdown_label.visible = false
	)

func vehicle_finished_lap(vehicle_controller: VehicleController) -> void:
	if competition_on and vehicle_controller._finished_laps == total_laps and not finished_vehicles.has(vehicle_controller):
		finished_vehicles.append(vehicle_controller)
		if vehicle_controller is PlayerVehicle:
			show_ranking(len(finished_vehicles))

func show_ranking(position: int) -> void:
	if not competition_on:
		return

	finish_sfx_player.play()

	ranking_panel.visible = true
	var ranking_string: String = str(position) + (
		'st' if position == 1 else
		'nd' if position == 2 else
		'rd' if position == 3 else
		'th'
	)
	ranking_label.text = '[i]' + ranking_string + '![/i]'
	
	
	finished_time_label.text = msec_to_time_string(Time.get_ticks_msec() - competition_start_time)

func msec_to_time_string(msec: float) -> String:
	var minute: int = floori(msec / 60000)
	var second: int = floori((int(msec) % 60000) / 1000.0)
	var msec_remainder: int = floori(int(msec) % 1000)
	return str(minute).pad_zeros(2) + ':' + str(second).pad_zeros(2) + '.' + str(msec_remainder).pad_zeros(3)

func _on_countdown_timeout() -> void:
	if not race_started:
		start_button_pressed()

func quit_game() -> void:
	get_tree().quit()

func retry_game() -> void:
	get_tree().reload_current_scene()
