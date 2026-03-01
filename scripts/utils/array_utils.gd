extends Node
class_name ArrayUtils

static func get_random_element(arr: Array) -> Variant:
	if arr.size() == 0:
		return null
	var random_index: int = randi_range(0, arr.size() - 1)
	return arr[random_index]

static func get_random_elements(arr: Array, count: int) -> Array:
	var result: Array = []
	var operating_arr: Array = arr.duplicate()
	operating_arr.shuffle()

	if count >= len(operating_arr):
		return operating_arr
	for i: int in range(count):
		result.append(operating_arr[i])
	return result