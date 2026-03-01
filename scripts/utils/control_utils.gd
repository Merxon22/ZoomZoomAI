class_name ControlUtils

static func is_cursor_over(control: Control) -> bool:
    if not control or not control.is_visible_in_tree():
        return false
    
    var mouse_pos: Vector2 = control.get_global_mouse_position()
    var control_rect: Rect2 = control.get_global_rect()
    
    return control_rect.has_point(mouse_pos)