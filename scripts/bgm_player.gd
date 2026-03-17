class_name BgmPlayer
extends AudioStreamPlayer

func _ready() -> void:
	if GameManager.instance.competition_on:
		play()
	else:
		stop()