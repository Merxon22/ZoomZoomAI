extends Node3D
class_name ThirdPersonCamera

static var instance: ThirdPersonCamera

@export_category('Node Tracking')
@export var _spring_arm: SpringArm3D
@export var tracking_offset: Vector3

@export_category('Camera Settings')
@export var mouse_sensitivity: float  = 5.0
@export var min_spring_length: float = 5.0
@export var max_spring_length: float = 20.0
@export var zoom_step: float = 1.0

var _target_rotation: Vector3
var _target_spring_length: float
var _camera: Camera3D
var _is_mouse_down: bool = false
var _rotation_locked: bool = false
@export var _tracking_vehicle: VehicleController

var _last_mouse_input_time: float	# The last time receiving mouse input (in msec)
var _is_auto_aligning: bool = false	# Whether the camera is currently auto-aligning behind the vehicle
var auto_align_enabled: bool = true		# Whether auto-aligning behind the vehicle is enabled. Can be toggled on/off for debugging purposes
var driving_tracking_offset: Vector3 = Vector3.ZERO		# Temporary additional offset applied to the camera when auto-aligning to help with tracking the vehicle's movement. This is reset whenever there is mouse input to avoid interfering with manual camera control.

#region Built-in Func

func _enter_tree() -> void:
	if instance == null:
		instance = self
	elif instance != self:
		queue_free()

func _ready() -> void:
	_camera = NodeUtils.find_child_of_type_recursive(self, Camera3D)
	_target_rotation = rotation
	_target_spring_length = _spring_arm.spring_length

	Engine.max_fps = 60

func _process(delta: float) -> void:
	if Input.is_action_just_pressed('right_mouse_click') or Input.is_action_just_pressed('left_mouse_click'):
		_is_mouse_down = true
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)
	elif Input.is_action_just_released('right_mouse_click') or Input.is_action_just_released('left_mouse_click'):
		_is_mouse_down = false
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

	# If: 1) there has been no mouse input for a short time, 2) vehicle is driving above a certain speed, then automatically align the camera behind the vehicle to help the player regain orientation
	if (Time.get_ticks_msec() - _last_mouse_input_time > 1000
		and auto_align_enabled):
		if sign(_tracking_vehicle.kmh_velocity) == 1 and _tracking_vehicle.kmh_velocity > 10:
			_is_auto_aligning = true
			_target_rotation.x = -PI/10.0
			_target_rotation.y = _tracking_vehicle.global_rotation.y + PI
			driving_tracking_offset = Vector3(0, 2, -10) * pow(_target_spring_length, 1.5) / 100	# Scale the tracking offset based on the current spring length to help with tracking the vehicle's movement at longer camera distances
		elif sign(_tracking_vehicle.kmh_velocity) == -1 and _tracking_vehicle.kmh_velocity < -10:
			_is_auto_aligning = true
			_target_rotation.x = -PI/10.0
			_target_rotation.y = _tracking_vehicle.global_rotation.y
			driving_tracking_offset = Vector3(0, 2, -10) * pow(_target_spring_length, 1.5) / 100	# Scale the tracking offset based on the current spring length to help with tracking the vehicle's movement at longer camera distances

	global_position = lerp(global_position, _tracking_vehicle.global_position, delta * 20)
	
	var y_lift_factor: float = remap(_target_rotation.x, -PI/6, PI/6, 0, 3)
	y_lift_factor = max(0, y_lift_factor)
	var adjusted_offset: Vector3 = tracking_offset
	# adjusted_offset += driving_tracking_offset
	adjusted_offset.y += y_lift_factor

	_spring_arm.position = lerp(_spring_arm.position, adjusted_offset, delta * (1 if _is_auto_aligning and auto_align_enabled else 5))
	
	var lerp_speed: float = delta * (3 if (_is_auto_aligning and auto_align_enabled) else 15)
	rotation.x = lerp_angle(rotation.x, _target_rotation.x, lerp_speed)
	rotation.y = lerp_angle(rotation.y, _target_rotation.y, lerp_speed)

	_spring_arm.spring_length = lerp(_spring_arm.spring_length, _target_spring_length, delta * 5)

func _exit_tree() -> void:
	if instance == self:
		instance = null

#endregion

func allow_camera_control() -> bool:
	return (
		not _rotation_locked
	)

func lock_rotation() -> void:
	_rotation_locked = true

func unlock_rotation() -> void:
	_rotation_locked = false

func _unhandled_input(event: InputEvent) -> void:
	if not allow_camera_control():
		return

	# Handle mouse motion for camera rotation and mouse wheel for zooming
	if event is InputEventMouseMotion and not _rotation_locked and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _is_mouse_down):
		var mouse_delta: Vector2 = event.relative
		_target_rotation.y -= mouse_delta.x * mouse_sensitivity
		_target_rotation.x -= mouse_delta.y * mouse_sensitivity
		_target_rotation.x = clamp(_target_rotation.x, -PI/2, PI/6)
		_last_mouse_input_time = Time.get_ticks_msec()
		_is_auto_aligning = false
		driving_tracking_offset = Vector3.ZERO		# Reset any temporary tracking offset from auto-aligning when receiving mouse input
	
	# Change Spring Arm Length with Mouse Wheel
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_target_spring_length = max(_spring_arm.spring_length * (1 - zoom_step), min_spring_length)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_target_spring_length = min(_spring_arm.spring_length * (1 + zoom_step), max_spring_length)

func set_tracking_vehicle(vehicle: VehicleController) -> void:
	_tracking_vehicle = vehicle
