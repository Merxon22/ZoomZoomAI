extends Node
class_name DictionaryUtils

## Selects a random key from the dictionary based on the weights (values).
static func select_random_by_weight(dict: Dictionary) -> Variant:
	# Check if the dictionary is empty
	if dict.size() == 0:
		push_error('Cannot select a random key from an empty dictionary.')
		return null
	# Check if the values are all numbers
	if not dict.values().all(func(v: Variant) -> bool: return v is int or v is float):
		push_error('All values in the dictionary must be numbers to use as weights.')
		return null

	var total_weight: float = 0.0
	for weight: float in dict.values():
		total_weight += float(weight)
	var random_value: float = randf() * total_weight
	var cumulative_weight: float = 0.0
	for key: Variant in dict.keys():
		cumulative_weight += dict[key]
		if random_value <= cumulative_weight:
			return key
	return null # Fallback, should not reach here if weights are positive
	
## Selects multiple unique keys from the dictionary based on the weights (values).
static func select_multiple_by_weight(dict: Dictionary, count: int) -> Array[Variant]:
	if count == 1:
		return [select_random_by_weight(dict)]

	assert(count > 0, 'Count must be greater than zero.')
	assert(count <= dict.size(), 'Count cannot be greater than the number of available keys in the dictionary.')

	var selected_keys: Array[Variant] = []
	var available_dict: Dictionary = dict.duplicate()
	for i: int in range(count):
		var selected_key: Variant = select_random_by_weight(available_dict)
		selected_keys.append(selected_key)
		available_dict.erase(selected_key)
	return selected_keys
