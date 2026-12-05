extends "res://scripts/camera/camera_rig.gd"
## The 1955 prototype's camera: the base game's orbit camera (same mouse and keys), plus a
## chase mode that keeps the Kettle or the pair in the middle while they're driven or walked.
## While chasing, W/A/S/D drive or walk instead of moving the camera; Q/E/R/F and the mouse
## still turn, tilt and zoom.

var chase: Node3D = null
## Swing round behind what's being chased (the Kettle), unless the player is turning the camera.
var behind := false


func _process(delta: float) -> void:
	if chase == null or not is_instance_valid(chase):
		chase = null
		super._process(delta)
		return
	if Input.is_physical_key_pressed(KEY_Q):
		yaw_deg += rotate_speed * delta
	if Input.is_physical_key_pressed(KEY_E):
		yaw_deg -= rotate_speed * delta
	if Input.is_physical_key_pressed(KEY_R):
		_tilt(-rotate_speed * 0.5 * delta)
	if Input.is_physical_key_pressed(KEY_F):
		_tilt(rotate_speed * 0.5 * delta)
	if behind and not (Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		yaw_deg = rad_to_deg(lerp_angle(deg_to_rad(yaw_deg), chase.rotation.y, minf(1.0, delta * 2.5)))
	var g := chase.global_position
	position = position.lerp(g, minf(1.0, delta * 6.0))
	_apply()
