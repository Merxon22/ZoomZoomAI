class_name NodeUtils

## Sets the active state of a node and its visibility if applicable.
static func completely_set_active(node: Node, active: bool) -> void:
	if node is Node2D or node is Node3D or node is CanvasItem:
		node.set('visible', active)
	node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED

## Recursively finds the *first* child of a given type in the entire hierarchy. Returns the node if found, otherwise returns null.
static func find_child_of_type_recursive(parent: Node, type: Variant) -> Node:
	for child: Node in parent.get_children():
		if is_instance_of(child, type):
			return child
		
		var nested_child: Node = find_child_of_type_recursive(child, type)
		if nested_child:
			return nested_child
			
	return null

static func find_children_of_type(parent: Node, type: Variant) -> Array:
	var found_nodes: Array[Node] = []
	for child: Node in parent.get_children():
		if is_instance_of(child, type):
			found_nodes.append(child)
			
	return found_nodes

## Recursively finds *all* children of a given type in the entire hierarchy. Returns an array of found nodes.
static func find_all_children_of_type_recursive(parent: Node, type: Variant) -> Array:
	var found_nodes: Array[Node] = []
	for child: Node in parent.get_children():
		if is_instance_of(child, type):
			found_nodes.append(child)
		
		found_nodes += find_all_children_of_type_recursive(child, type)
			
	return found_nodes

## Recursively finds the first parent of a given type in the entire hierarchy. Returns the node if found, otherwise returns null.
static func find_parent_of_type_recursive(child: Node, type: Variant) -> Node:
	var current: Node = child.get_parent()
	while current:
		if is_instance_of(current, type):
			return current
		current = current.get_parent()
	return null

## Finds the first node of a given type in the entire scene tree
static func find_node_of_type(type: Variant) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return find_child_of_type_recursive(tree.current_scene, type)

## Checks if p_node is a descendant of p_parent in the scene tree
static func is_child_of(node: Node, parent: Node) -> bool:
	var current: Node = node
	while current:
		if current == parent:
			return true
		current = current.get_parent()
	return false

## Removes all children of the given node
static func clear_children_for(node: Node) -> void:
	for child: Node in node.get_children():
		child.queue_free()
