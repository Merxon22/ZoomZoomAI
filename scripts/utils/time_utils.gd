extends Node
class_name TimeUtils

## Utility functions for time-related operations.
static func delayed_call(seconds: float, callback: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not tree:
		push_error('Cannot perform delayed_call: Not in a SceneTree.')
		return
	await tree.create_timer(seconds).timeout
	if callback and callback.is_valid():
		callback.call()
