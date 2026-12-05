extends Node3D
## How one animal record appears in the world: the cow, a pig, or the whole
## flock of chickens (one view, a little bird for each hen, rooster and chick).
## Animals amble toward wherever the world says they should be, and graze,
## root or peck while they stand.

const PICK_LAYER := 4

var animal_id := ""
var species := ""
var target := Vector3.ZERO
var walk_speed := 3.0
## Which way to stand once there (radians about y), or NAN to stand as it came: the cows at the barn face it, side by
## side (the owner, 4 Dec: in winter they all stood on one spot, "one cow with multiple heads").
var rest_yaw := NAN
## Height of the ground at (x, z).
var ground: Callable

var _body: Node3D
var _head: Node3D
var _birds: Array[Node3D] = []
var _label: Label3D
var _key := ""
var _t := 0.0
var _materials := {}


func setup(record: Dictionary) -> void:
	animal_id = str(record.get("id", ""))
	species = str(record.get("species", ""))
	name = animal_id
	_t = float(hash(animal_id) % 1000) / 100.0
	refresh(record)


## Rebuilds the figure if something visible changed (a pig's size, the flock's numbers).
func refresh(record: Dictionary) -> void:
	var key := species
	match species:
		"pig":
			key += "%d" % roundi(float(record.get("weight_kg", 30)) / 10.0)
		"chickens":
			key += "%d/%d/%d" % [int(record.get("hens", 0)), int(record.get("roosters", 0)), int(record.get("chicks", 0))]
	if key == _key:
		return
	_key = key
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_birds.clear()
	_body = Node3D.new()
	add_child(_body)
	match species:
		"cow":
			_cow()
		"pig":
			_pig(float(record.get("weight_kg", 30)))
		"chickens":
			_flock(int(record.get("hens", 0)), int(record.get("roosters", 0)), int(record.get("chicks", 0)))
	_label = Label3D.new()
	_label.text = str(record.get("name", ""))
	_label.font_size = 40
	_label.pixel_size = 0.008
	_label.outline_size = 6
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = false
	_label.visibility_range_end = 45.0
	_label.position.y = 1.9 if species == "cow" else (1.0 if species == "pig" else 0.8)
	add_child(_label)
	_pick_area()


func _process(delta: float) -> void:
	_t += delta
	var flat := Vector3(target.x - position.x, 0.0, target.z - position.z)
	var dist := flat.length()
	var moving := dist > 0.3
	if moving:
		var step := minf(walk_speed * delta, dist)
		position += flat.normalized() * step
		var face := atan2(flat.x, flat.z)
		rotation.y = lerp_angle(rotation.y, face, minf(delta * 4.0, 1.0))
	elif not is_nan(rest_yaw):
		rotation.y = lerp_angle(rotation.y, rest_yaw, minf(delta * 2.0, 1.0))
	if ground.is_valid():
		position.y = float(ground.call(position.x, position.z))
	# Heads down to graze / root / peck while standing.
	if _head:
		var down := 0.0 if moving else (0.5 + 0.5 * sin(_t * 0.7)) * 0.35
		_head.rotation.x = down
	for i in _birds.size():
		var b := _birds[i]
		b.rotation.x = 0.0 if moving else maxf(sin(_t * 3.0 + i * 1.7), 0.0) * 0.8


func _mat(key: String, color: Color) -> StandardMaterial3D:
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		_materials[key] = m
	return _materials[key]


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, r: float, pos: Vector3, mat: StandardMaterial3D, squash := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = squash
	parent.add_child(mi)
	return mi


## A red-brown cow with a white face: body, legs, head and horns.
func _cow() -> void:
	var hide := _mat("cowhide", Color(0.45, 0.25, 0.14))
	var white := _mat("cowwhite", Color(0.9, 0.88, 0.82))
	var dark := _mat("hoof", Color(0.15, 0.12, 0.1))
	_box(_body, Vector3(0.65, 0.7, 1.7), Vector3(0, 1.05, 0), hide)
	_box(_body, Vector3(0.5, 0.25, 0.9), Vector3(0, 0.72, -0.1), white)  # belly
	for c in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		_box(_body, Vector3(0.14, 0.72, 0.14), Vector3(c.x * 0.22, 0.36, c.y * 0.62), hide)
		_box(_body, Vector3(0.15, 0.08, 0.15), Vector3(c.x * 0.22, 0.04, c.y * 0.62), dark)
	_box(_body, Vector3(0.06, 0.55, 0.06), Vector3(0, 0.9, -0.88), hide)  # tail
	_head = Node3D.new()
	_head.position = Vector3(0, 1.25, 0.85)
	_body.add_child(_head)
	_box(_head, Vector3(0.36, 0.38, 0.5), Vector3(0, -0.05, 0.25), white)
	_box(_head, Vector3(0.3, 0.2, 0.15), Vector3(0, -0.15, 0.52), _mat("muzzle", Color(0.7, 0.55, 0.5)))
	for side in [-1.0, 1.0]:
		_box(_head, Vector3(0.22, 0.05, 0.05), Vector3(side * 0.26, 0.14, 0.15), _mat("horn", Color(0.85, 0.8, 0.66)))
		_box(_head, Vector3(0.14, 0.08, 0.06), Vector3(side * 0.22, 0.05, 0.05), hide)


## A pink pig whose size follows its weight.
func _pig(kg: float) -> void:
	var s := clampf(pow(kg / 100.0, 1.0 / 3.0), 0.35, 1.2)
	_body.scale = Vector3.ONE * s
	var skin := _mat("pig", Color(0.86, 0.62, 0.58))
	var dark := _mat("pigdark", Color(0.55, 0.36, 0.34))
	_sphere(_body, 0.42, Vector3(0, 0.5, 0), skin, Vector3(0.85, 0.85, 1.6))
	for c in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		_box(_body, Vector3(0.12, 0.3, 0.12), Vector3(c.x * 0.18, 0.15, c.y * 0.38), skin)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.55, 0.62)
	_body.add_child(_head)
	_sphere(_head, 0.24, Vector3(0, 0, 0.05), skin)
	var snout := CylinderMesh.new()
	snout.top_radius = 0.1
	snout.bottom_radius = 0.11
	snout.height = 0.12
	var sn := MeshInstance3D.new()
	sn.mesh = snout
	sn.material_override = dark
	sn.rotation_degrees.x = 90
	sn.position = Vector3(0, -0.04, 0.28)
	_head.add_child(sn)
	for side in [-1.0, 1.0]:
		_box(_head, Vector3(0.12, 0.04, 0.12), Vector3(side * 0.14, 0.2, 0.05), dark)


## The flock: hens (brown), the rooster (red-brown with a comb) and chicks (yellow),
## scattered about the flock's position.
func _flock(hens: int, roosters: int, chicks: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var kinds: Array = []
	for i in hens:
		kinds.append("hen")
	for i in roosters:
		kinds.append("rooster")
	for i in chicks:
		kinds.append("chick")
	for i in kinds.size():
		var kind: String = kinds[i]
		var bird := Node3D.new()
		var a := r.randf_range(0.0, TAU)
		var rad := r.randf_range(0.3, 2.2)
		bird.position = Vector3(cos(a) * rad, 0, sin(a) * rad)
		bird.rotation.y = r.randf_range(0.0, TAU)
		_body.add_child(bird)
		var s := 0.45 if kind == "chick" else (1.15 if kind == "rooster" else 1.0)
		bird.scale = Vector3.ONE * s
		var col := Color(0.95, 0.85, 0.35) if kind == "chick" else (Color(0.6, 0.25, 0.12) if kind == "rooster" else Color(0.62, 0.42, 0.24))
		_sphere(bird, 0.16, Vector3(0, 0.22, 0), _mat(kind, col), Vector3(0.9, 0.9, 1.3))
		_sphere(bird, 0.08, Vector3(0, 0.38, 0.14), _mat(kind, col))
		_box(bird, Vector3(0.03, 0.03, 0.06), Vector3(0, 0.37, 0.24), _mat("beak", Color(0.9, 0.7, 0.2)))
		if kind == "rooster":
			_box(bird, Vector3(0.03, 0.07, 0.08), Vector3(0, 0.47, 0.14), _mat("comb", Color(0.8, 0.1, 0.1)))
			_box(bird, Vector3(0.04, 0.16, 0.1), Vector3(0, 0.34, -0.2), _mat("tail", Color(0.1, 0.2, 0.15)))
		_birds.append(bird)


func _pick_area() -> void:
	var area := Area3D.new()
	area.collision_layer = 1 << (PICK_LAYER - 1)
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("animal_id", animal_id)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1 if species == "cow" else (2.2 if species == "chickens" else 0.7)
	shape.shape = sphere
	shape.position.y = 0.7 if species == "cow" else 0.4
	area.add_child(shape)
	add_child(area)
