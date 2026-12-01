extends Node3D
## How one person appears in the world: a simple figure with a name label.
## It walks toward wherever the simulation says the person should be.
## When the person dies, the figure is replaced by a grave marker.

const PICK_LAYER := 2

var person_id := ""
var target := Vector3.ZERO
## Waypoints on the way to the target (the two ends of a footbridge), and the
## bridge deck to walk on: {"a": Vector3, "b": Vector3, "y": float}.
var via: Array = []
var deck: Dictionary = {}
var walk_speed := 6.0  # metres per real second; set each frame by the world
var working := false
## Height of the ground at (x, z); people walk on it.
var ground: Callable

var _body: Node3D
var _grave: Node3D
var _label: Label3D
var _area: Area3D
var _t := 0.0
var _alive := true
var _indoors := false


func setup(person: Dictionary, color: Color, size: float) -> void:
	person_id = str(person.get("id", ""))
	name = person_id

	_body = Node3D.new()
	_body.scale = Vector3.ONE * size
	add_child(_body)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.86, 0.68, 0.55)

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.28
	torso_mesh.height = 1.35
	var torso := MeshInstance3D.new()
	torso.mesh = torso_mesh
	torso.material_override = cloth
	torso.position.y = 0.68
	_body.add_child(torso)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.2
	head_mesh.height = 0.4
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = skin
	head.position.y = 1.55
	_body.add_child(head)

	_area = Area3D.new()
	_area.collision_layer = 1 << (PICK_LAYER - 1)
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta("person_id", person_id)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.6
	capsule.height = 2.2
	shape.shape = capsule
	shape.position.y = 1.0
	_area.add_child(shape)
	_body.add_child(_area)

	_label = Label3D.new()
	_label.text = str(person.get("name", "?")).get_slice(" ", 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 10
	_label.pixel_size = 0.008
	_label.position.y = 2.1 * size + 0.15
	_label.visibility_range_end = 90.0
	add_child(_label)

	_grave = Node3D.new()
	_grave.visible = false
	add_child(_grave)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.62, 0.6)
	var marker_mesh := BoxMesh.new()
	marker_mesh.size = Vector3(0.55, 0.8, 0.14)
	var marker := MeshInstance3D.new()
	marker.mesh = marker_mesh
	marker.material_override = stone
	marker.position.y = 0.4
	_grave.add_child(marker)
	var mound_mesh := BoxMesh.new()
	mound_mesh.size = Vector3(0.8, 0.12, 1.7)
	var mound := MeshInstance3D.new()
	mound.mesh = mound_mesh
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.4, 0.33, 0.24)
	mound.material_override = earth
	mound.position = Vector3(0.0, 0.06, 0.95)
	_grave.add_child(mound)


## place: "home", "play", "site", "asleep" (indoors) or "grave".
func set_state(place: String, target_pos: Vector3, is_working: bool, alive: bool, grave_text: String) -> void:
	var new_target := Vector3(target_pos.x, 0.0, target_pos.z)
	if new_target.distance_to(target) > 0.5:
		via = []  # a new destination: the route is worked out again
	target = new_target
	working = is_working
	if not alive:
		if _alive:
			_alive = false
			position = target
			if ground.is_valid():
				position.y = ground.call(target.x, target.z)
			rotation = Vector3.ZERO
		_body.visible = false
		_grave.visible = true
		_label.text = grave_text
		_label.position.y = 1.2
		return
	_indoors = place == "asleep" or place == "school"  # in the house, or in the schoolroom


func set_body_size(size: float) -> void:
	_body.scale = Vector3.ONE * size
	_label.position.y = 2.1 * size + 0.15


func _process(delta: float) -> void:
	if not _alive:
		return
	if ground.is_valid():
		position.y = ground.call(position.x, position.z)
	if not deck.is_empty():
		# On the footbridge: walk on its deck, not in the creek.
		var a: Vector3 = deck["a"]
		var b: Vector3 = deck["b"]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(position.x - a.x, position.z - a.z)
		var t := ap.dot(ab) / maxf(ab.length_squared(), 0.001)
		if t > -0.05 and t < 1.05 and absf(ap.cross(ab)) / maxf(ab.length(), 0.001) < 0.9:
			position.y = maxf(position.y, float(deck["y"]))
	_t += delta
	var aim := target
	if not via.is_empty():
		aim = via[0]
		if Vector2(position.x - aim.x, position.z - aim.z).length() < 0.3:
			via.pop_front()
			aim = target if via.is_empty() else via[0]
	var to := aim - position
	to.y = 0.0
	var d := to.length()
	if (d > 0.05 or not via.is_empty()) and walk_speed > 0.0 and d > 0.001:
		position += to / d * minf(walk_speed * delta, d)
		rotation.y = atan2(to.x, to.z)
		_body.position.y = absf(sin(_t * 9.0)) * 0.06
		_body.rotation.x = 0.0
	elif working and walk_speed > 0.0:
		_body.position.y = absf(sin(_t * 4.0)) * 0.1
		_body.rotation.x = sin(_t * 4.0) * 0.12
	else:
		_body.position.y = 0.0
		_body.rotation.x = 0.0
	# Indoors (asleep or resting): hidden once they've reached the door.
	var shown := not (_indoors and position.distance_to(target) < 0.3)
	_body.visible = shown
	_label.visible = shown
