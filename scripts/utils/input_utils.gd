class_name InputUtils extends Node

## Detects if the given InputEvent is a key press of the specified keycode.
static func is_key_press(event: InputEvent, keycode: Key) -> bool:
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == keycode:
			return true
	return false
