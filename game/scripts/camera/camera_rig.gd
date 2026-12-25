extends Node3D
## Orbit camera. The rig sits on the ground; the camera orbits it.
## Mouse (set up for a Logitech MX Master 3S):
##   Scroll wheel: zoom   Thumb wheel: rotate
##   Right-drag: orbit (rotate and tilt)   Middle-drag (press the wheel): pan
## Keyboard: WASD / arrows move   Q/E rotate   R/F tilt
## Trackpad: two-finger swipe zooms and rotates, pinch zooms

@export var distance := 45.0
@export var min_distance := 8.0
@export var max_distance := 220.0
@export var pitch_deg := -35.0
@export var yaw_deg := 30.0
@export var move_speed := 30.0
@export var rotate_speed := 90.0
@export var world_min := Vector2(0, 0)
@export var world_max := Vector2(256, 256)

## Set while the title screen is up: the view is the title's to turn (place()), not the mouse's or the keys'.
var held := false

## When set, the camera glides after this node (a person). Moving the camera
## yourself stops following.
var follow_target: Node3D = null
## Build mode borrows the thumb wheel to rotate what you're placing.
var thumb_wheel_rotates := true
## Height of the ground at (x, z): the camera orbits a point on the ground.
var ground: Callable
var _camera: Camera3D
var _orbiting := false
var _panning := false


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.far = 2000.0
	add_child(_camera)
	_camera.current = true
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if held:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var f := mb.factor if mb.factor > 0.0 else 1.0
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					_zoom(pow(0.9, f))
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_zoom(pow(1.1, f))
			MOUSE_BUTTON_WHEEL_LEFT:
				if mb.pressed and thumb_wheel_rotates:
					yaw_deg += 4.0 * f
			MOUSE_BUTTON_WHEEL_RIGHT:
				if mb.pressed and thumb_wheel_rotates:
					yaw_deg -= 4.0 * f
			MOUSE_BUTTON_RIGHT:
				_orbiting = mb.pressed
			MOUSE_BUTTON_MIDDLE:
				_panning = mb.pressed
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbiting:
			yaw_deg -= mm.relative.x * 0.3
			_tilt(-mm.relative.y * 0.3)
		elif _panning:
			# Drag the ground: the world follows the mouse.
			var k := distance * 0.0025
			_move_ground(Vector2(-mm.relative.x, mm.relative.y) * k)
	elif event is InputEventPanGesture:
		# Smooth scrolling on macOS (trackpad, or a mouse with smooth scrolling on).
		var pg := event as InputEventPanGesture
		_zoom(1.0 + pg.delta.y * 0.05)
		yaw_deg -= pg.delta.x * 1.5
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / (event as InputEventMagnifyGesture).factor)
	_apply()


func _process(delta: float) -> void:
	# Someone typing (a save's name, the model's name in the Game section) isn't steering the camera.
	var typing := get_viewport().gui_get_focus_owner()
	if held or typing is LineEdit or typing is TextEdit:
		return
	var move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_Q):
		yaw_deg += rotate_speed * delta
	if Input.is_physical_key_pressed(KEY_E):
		yaw_deg -= rotate_speed * delta
	if Input.is_physical_key_pressed(KEY_R):
		_tilt(-rotate_speed * 0.5 * delta)
	if Input.is_physical_key_pressed(KEY_F):
		_tilt(rotate_speed * 0.5 * delta)

	if follow_target != null:
		if is_instance_valid(follow_target):
			var goal := follow_target.global_position
			position = position.lerp(Vector3(goal.x, 0.0, goal.z), minf(1.0, delta * 4.0))
		else:
			follow_target = null
	if move != Vector2.ZERO:
		var speed := move_speed * (distance / 45.0)
		_move_ground(move.normalized() * speed * delta)
	if ground.is_valid():
		position.y = lerpf(position.y, float(ground.call(position.x, position.z)), minf(1.0, delta * 6.0))
	_apply()


## Moves the rig across the ground. x = right, y = forward (camera-relative).
func _move_ground(amount: Vector2) -> void:
	follow_target = null
	var yaw := deg_to_rad(yaw_deg)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	position += right * amount.x + forward * amount.y
	position.x = clampf(position.x, world_min.x, world_max.x)
	position.z = clampf(position.z, world_min.y, world_max.y)


func _zoom(factor: float) -> void:
	distance = clampf(distance * factor, min_distance, max_distance)


func _tilt(amount_deg: float) -> void:
	pitch_deg = clampf(pitch_deg + amount_deg, -85.0, -8.0)


func _apply() -> void:
	rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	if _camera:
		_camera.position = Vector3(0.0, 0.0, distance)


## Puts the view somewhere outright (the title screen's slow turn about the homestead, while `held`).
func place(at: Vector3, dist: float, pitch: float, yaw: float) -> void:
	position = at
	distance = dist
	pitch_deg = pitch
	yaw_deg = yaw
	_apply()


func camera() -> Camera3D:
	return _camera
