extends Node3D
## Someone on the road (step 31): a freight wagon and its oxen, riders, a drover with
## cattle, a peddler on foot. Glides toward where the simulation says it is this hour.

var ground: Callable
var kind := "wagon"
var _target := Vector3.ZERO
var _placed := false
var _label: Label3D


func setup(k: String, label: String) -> void:
	kind = k
	for c in get_children():
		c.queue_free()
	match k:
		"wagon", "emigrants":
			_box(Vector3(1.4, 0.6, 2.6), Vector3(0, 0.8, 0), Color(0.45, 0.32, 0.2))
			var cover := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.75
			cyl.bottom_radius = 0.75
			cyl.height = 2.4
			cover.mesh = cyl
			cover.rotation_degrees = Vector3(90, 0, 0)
			cover.position = Vector3(0, 1.25, 0)
			cover.material_override = _mat(Color(0.9, 0.88, 0.8))
			add_child(cover)
			for sx in [-0.75, 0.75]:
				for sz in [-0.9, 0.9]:
					_box(Vector3(0.1, 0.7, 0.7), Vector3(sx, 0.35, sz), Color(0.3, 0.22, 0.15))
			_box(Vector3(0.7, 0.9, 1.6), Vector3(0, 0.6, 2.6), Color(0.35, 0.25, 0.18))  # the ox team
		"rider":
			_box(Vector3(0.5, 0.9, 1.7), Vector3(0, 1.0, 0), Color(0.4, 0.27, 0.17))
			_box(Vector3(0.35, 0.8, 0.35), Vector3(0, 1.85, -0.1), Color(0.25, 0.25, 0.3))
			_box(Vector3(0.5, 0.9, 1.7), Vector3(1.0, 1.0, -1.2), Color(0.3, 0.22, 0.15))
			_box(Vector3(0.35, 0.8, 0.35), Vector3(1.0, 1.85, -1.3), Color(0.3, 0.28, 0.25))
		"drover":
			for i in 4:
				_box(Vector3(0.7, 0.8, 1.5), Vector3(float(i % 2) * 1.2 - 0.6, 0.6, float(i / 2) * 2.0), Color(0.5, 0.36, 0.25) if i % 2 == 0 else Color(0.25, 0.2, 0.16))
			_box(Vector3(0.35, 1.6, 0.35), Vector3(0.3, 0.8, -1.5), Color(0.3, 0.3, 0.28))
		_:
			_box(Vector3(0.4, 1.6, 0.4), Vector3(0, 0.8, 0), Color(0.33, 0.3, 0.26))
			_box(Vector3(0.6, 0.5, 0.4), Vector3(0, 1.2, 0.35), Color(0.5, 0.42, 0.3))  # the pack
	_label = Label3D.new()
	_label.text = label
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.pixel_size = 0.01
	_label.position = Vector3(0, 3.0, 0)
	_label.modulate = Color(1, 1, 1, 0.85)
	add_child(_label)


func set_place(x: float, z: float, heading: float) -> void:
	var y := float(ground.call(x, z)) if ground.is_valid() else 0.0
	_target = Vector3(x, y, z)
	rotation.y = heading
	if not _placed or position.distance_to(_target) > 40.0:
		position = _target
		_placed = true


func _process(delta: float) -> void:
	if _placed:
		position = position.lerp(_target, clampf(delta * 1.5, 0.0, 1.0))


func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(color)
	add_child(mi)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
