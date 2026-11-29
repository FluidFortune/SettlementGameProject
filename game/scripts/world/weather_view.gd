extends Node3D
## Rain and snow falling around the camera. Keeps itself centred over
## whatever it follows (the camera rig), so it's always raining where you look.

var follow: Node3D

var _rain: CPUParticles3D
var _snow: CPUParticles3D


func _ready() -> void:
	_rain = _make_rain()
	add_child(_rain)
	_snow = _make_snow()
	add_child(_snow)


func _process(_delta: float) -> void:
	if follow and is_instance_valid(follow):
		global_position = Vector3(follow.global_position.x, 0.0, follow.global_position.z)


## kind: weather type ("rain", "heavy_rain", "snow", "heavy_snow", ...)
func set_weather(kind: String) -> void:
	var heavy := kind.begins_with("heavy_")
	var raining := kind.ends_with("rain")
	var snowing := kind.ends_with("snow")
	_rain.emitting = raining
	_rain.amount = 6000 if heavy else 2500
	_snow.emitting = snowing
	_snow.amount = 5000 if heavy else 2500


func _make_rain() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var streak := BoxMesh.new()
	streak.size = Vector3(0.02, 0.5, 0.02)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.78, 0.88, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = mat
	p.mesh = streak
	p.amount = 2500
	p.lifetime = 1.4
	p.emitting = false
	p.local_coords = false
	p.position = Vector3(0, 24, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(45, 1, 45)
	p.direction = Vector3(0.05, -1, 0)
	p.spread = 2.0
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector3(0, -9.8, 0)
	p.visibility_aabb = AABB(Vector3(-50, -30, -50), Vector3(100, 40, 100))
	return p


func _make_snow() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var flake := SphereMesh.new()
	flake.radius = 0.05
	flake.height = 0.1
	flake.radial_segments = 4
	flake.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.97, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = mat
	p.mesh = flake
	p.amount = 2500
	p.lifetime = 14.0
	p.preprocess = 6.0
	p.emitting = false
	p.local_coords = false
	p.position = Vector3(0, 18, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(45, 1, 45)
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 25.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -0.35, 0)
	p.visibility_aabb = AABB(Vector3(-50, -25, -50), Vector3(100, 30, 100))
	return p
