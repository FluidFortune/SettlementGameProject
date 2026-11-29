extends Node3D
## Builds the opening valley (terrain, creek, trees, rocks), presents the
## buildings and people recorded in the simulation, and runs the day/night light.
## Everything is simple placeholder geometry made in code. No art yet.

const WorldData = preload("res://scripts/persistence/world_data.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const PersonView = preload("res://scripts/world/person_view.gd")
const CameraRig = preload("res://scripts/camera/camera_rig.gd")
const Household = preload("res://scripts/simulation/household.gd")

const WORLD_SIZE := 256.0
const WORLD_SEED := 1824
const CREEK_BASE_X := 110.0
const CREEK_AMPLITUDE := 15.0
const CREEK_WAVELENGTH := 30.0
const CREEK_WIDTH := 3.5
const TREE_COUNT := 180
const ROCK_COUNT := 45
const PERSON_COLORS := [Color(0.25, 0.35, 0.6), Color(0.6, 0.25, 0.25), Color(0.3, 0.5, 0.3),
	Color(0.75, 0.6, 0.25), Color(0.5, 0.3, 0.55), Color(0.3, 0.55, 0.6)]

var rng := RandomNumberGenerator.new()
var homestead_position := Vector3(WORLD_SIZE / 2.0, 0.0, WORLD_SIZE / 2.0)
var sim: Simulation

var _sun: DirectionalLight3D
var _env: Environment
var _buildings_root: Node3D
var _people_root: Node3D
var _views := {}  # person id -> PersonView
var _tree_positions: Array[Vector3] = []
var _hud: Hud
var _rig: CameraRig


func _ready() -> void:
	rng.seed = WORLD_SEED
	_build_environment()
	_build_terrain()
	_build_creek()

	_buildings_root = Node3D.new()
	_buildings_root.name = "Buildings"
	add_child(_buildings_root)
	_people_root = Node3D.new()
	_people_root.name = "People"
	add_child(_people_root)

	sim = Simulation.new()
	sim.name = "Simulation"
	add_child(sim)
	sim.world_loaded.connect(_rebuild_buildings)
	sim.world_loaded.connect(_rebuild_people)
	sim.changed.connect(_sync_people)
	sim.day_started.connect(func(): sim.save_game(true))  # autosave each dawn
	if not sim.load_game():
		sim.new_world()
		sim.save_game(true)

	_scatter_trees(TREE_COUNT)
	_scatter_rocks(ROCK_COUNT)
	sim.sites = _work_sites()

	_hud = Hud.new()
	_hud.sim = sim
	add_child(_hud)
	_hud.follow_requested.connect(_follow)

	_rig = get_node_or_null("CameraRig") as CameraRig
	if _rig:
		_rig.position = homestead_position
	_update_daylight()
	_sync_people()
	for v in _views.values():
		v.position = v.target


func _process(_delta: float) -> void:
	_update_daylight()
	# Walking pace scales with game speed so trips keep up with the clock.
	var walk := 0.0
	if sim.speed > 0:
		walk = clampf(8.0 / float(Simulation.SECONDS_PER_HOUR[sim.speed]), 5.0, 60.0)
	for v in _views.values():
		v.walk_speed = walk


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _person_at((event as InputEventMouseButton).position)
		if id != "":
			_hud.show_person(id)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_SPACE:
				sim.toggle_pause()
			KEY_1:
				sim.set_speed(1)
			KEY_2:
				sim.set_speed(2)
			KEY_3:
				sim.set_speed(3)
			KEY_4:
				sim.set_speed(4)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and sim:
		sim.save_game(true)


func _rebuild_buildings() -> void:
	for child in _buildings_root.get_children():
		_buildings_root.remove_child(child)
		child.queue_free()
	for record in sim.buildings:
		_build_house(record)


# --- People ------------------------------------------------------------------

func _rebuild_people() -> void:
	for child in _people_root.get_children():
		_people_root.remove_child(child)
		child.queue_free()
	_views.clear()
	var i := 0
	for m in sim.household.members:
		var v := PersonView.new()
		_people_root.add_child(v)
		v.setup(m, PERSON_COLORS[i % PERSON_COLORS.size()], _body_size(m))
		_views[str(m["id"])] = v
		i += 1
	_sync_people()
	for v in _views.values():
		v.position = v.target


func _body_size(m: Dictionary) -> float:
	var age := Household.age_of(m, sim.clock)
	return 1.0 if age >= 16 else 0.55 + 0.028 * age


## Tells each figure where its person should be right now.
func _sync_people() -> void:
	if sim.clock == null:
		return
	var house: Node3D = null
	if _buildings_root.get_child_count() > 0:
		house = _buildings_root.get_child(0) as Node3D
	var i := 0
	var graves := 0
	for m in sim.household.members:
		var id := str(m["id"])
		var v = _views.get(id)
		if v == null:
			continue
		var place: String = m.get("place", "home")
		var alive := Household.is_alive(m)
		var target := homestead_position
		match place:
			"site":
				var site: Dictionary = sim.task_of(m).get("site", {})
				if site.is_empty():
					target = _near_house(house, i, 3.0, 6.0)
				else:
					target = Vector3(float(site["x"]), 0.0, float(site["z"]))
			"asleep":
				target = _house_point(house, Vector3(0.0, 0.0, 3.2))
			"play":
				target = _near_house(house, i, 6.0, 12.0)
			"grave":
				target = _house_point(house, Vector3(-5.0 - 1.4 * graves, 0.0, -9.0))
				graves += 1
			_:
				target = _near_house(house, i, 3.0, 6.0)
		var born: Dictionary = m.get("born", {})
		var died: Dictionary = m.get("died", {})
		var grave_text := "%s\n%d–%d" % [m.get("name", "?"), int(born.get("year", 0)), int(died.get("year", 0))]
		v.set_state(place, target, place == "site", alive, grave_text)
		if alive:
			v.set_body_size(_body_size(m))
		i += 1


## A point in the house's own frame (x right, z out of the front door).
func _house_point(house: Node3D, local: Vector3) -> Vector3:
	if house == null:
		return homestead_position + local
	return house.to_global(local)


## A spot near the house that drifts every few game hours, so people mill about.
func _near_house(house: Node3D, index: int, min_r: float, max_r: float) -> Vector3:
	var slot := int(sim.clock.total_hours / 3)
	var h := hash("%d:%d" % [index, slot])
	var angle := deg_to_rad(float(h % 140) + 20.0)  # in front of / beside the house
	var r := min_r + float((h >> 8) % 100) / 100.0 * (max_r - min_r)
	return _house_point(house, Vector3(cos(angle) * r * 1.3, 0.0, sin(angle) * r + 2.5))


## Where each kind of work happens: the creek bank, nearby trees, and
## good foraging and fishing spots.
func _work_sites() -> Dictionary:
	var water: Array = []
	var food: Array = []
	var wood: Array = []
	var hx := homestead_position.x
	var hz := homestead_position.z
	var z := hz - 30.0
	while z <= hz + 30.0:
		var cx := creek_x(z)
		var side := signf(hx - cx)
		water.append({"x": cx + side * (CREEK_WIDTH / 2.0 + 0.6), "z": z})
		z += 5.0
	z = hz - 70.0
	while z <= hz + 70.0:
		var cx2 := creek_x(z)
		food.append({"x": cx2 + signf(hx - cx2) * (CREEK_WIDTH / 2.0 + 0.6), "z": z})
		z += 14.0
	var site_rng := RandomNumberGenerator.new()
	site_rng.seed = WORLD_SEED + 7
	for i in 8:
		var a := site_rng.randf_range(0.0, TAU)
		var r := site_rng.randf_range(25.0, 55.0)
		food.append({"x": hx + cos(a) * r, "z": hz + sin(a) * r})
	var by_distance := _tree_positions.duplicate()
	by_distance.sort_custom(func(a, b): return a.distance_squared_to(homestead_position) < b.distance_squared_to(homestead_position))
	for p in by_distance.slice(0, 12):
		var off: Vector3 = (homestead_position - p).normalized() * 1.3
		wood.append({"x": p.x + off.x, "z": p.z + off.z})
	return {"water": water, "food": food, "firewood": wood}


func _person_at(screen_pos: Vector2) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 600.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 << (PersonView.PICK_LAYER - 1))
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var collider: Object = hit["collider"]
	return str(collider.get_meta("person_id", "")) if collider.has_meta("person_id") else ""


func _follow(person_id: String) -> void:
	if _rig and _views.has(person_id):
		_rig.follow_target = _views[person_id]


## Sun angle and sky brightness follow the simulation clock.
func _update_daylight() -> void:
	if sim == null or sim.clock == null:
		return
	var t := (float(sim.clock.hour) + sim.hour_fraction()) / 24.0
	var angle := (t - 0.25) * 360.0  # 0 at 06:00, 90 at noon, 180 at 18:00
	var daylight := clampf(sin(deg_to_rad(angle)) * 3.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(-clampf(angle, 6.0, 174.0), -30.0, 0.0)
	_sun.light_energy = daylight
	_env.background_energy_multiplier = lerpf(0.06, 1.0, daylight)
	_env.ambient_light_energy = lerpf(0.12, 1.0, daylight)


## X position of the creek's centre line at a given z.
func creek_x(z: float) -> float:
	return CREEK_BASE_X + CREEK_AMPLITUDE * sin(z / CREEK_WAVELENGTH)


func _material(color: Color, roughness := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _build_environment() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.002
	_env = env
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)
	_sun = sun


func _build_terrain() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE, WORLD_SIZE)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = plane
	ground.material_override = _material(Color(0.36, 0.5, 0.26))
	ground.position = Vector3(WORLD_SIZE / 2.0, 0.0, WORLD_SIZE / 2.0)
	add_child(ground)


func _build_creek() -> void:
	var creek := Node3D.new()
	creek.name = "Creek"
	add_child(creek)
	var water := _material(Color(0.22, 0.45, 0.65), 0.15)
	var bank := _material(Color(0.45, 0.4, 0.3))
	var step := 4.0
	var z := 0.0
	while z < WORLD_SIZE:
		var a := Vector3(creek_x(z), 0.0, z)
		var b := Vector3(creek_x(z + step), 0.0, z + step)
		var dir := b - a
		var angle := atan2(dir.x, dir.z)
		var mid := (a + b) / 2.0
		for layer in [[CREEK_WIDTH + 2.0, 0.02, bank], [CREEK_WIDTH, 0.05, water]]:
			var box := BoxMesh.new()
			box.size = Vector3(layer[0], 0.04, dir.length() + 0.6)
			var seg := MeshInstance3D.new()
			seg.mesh = box
			seg.material_override = layer[2]
			seg.position = Vector3(mid.x, layer[1], mid.z)
			seg.rotation.y = angle
			creek.add_child(seg)
		z += step


func _build_house(record: Dictionary) -> void:
	var fp: Dictionary = record.get("footprint", {})
	var width := float(fp.get("width", 6))
	var depth := float(fp.get("depth", 5))
	var wall_h := float(fp.get("wall_height", 3))
	homestead_position = WorldData.vec3(record.get("position", {}))

	var house := Node3D.new()
	house.name = str(record.get("id", "building"))
	house.position = homestead_position
	house.rotation_degrees.y = float(record.get("rotation_y_degrees", 0))
	house.set_meta("record", record)
	_buildings_root.add_child(house)

	var walls_mesh := BoxMesh.new()
	walls_mesh.size = Vector3(width, wall_h, depth)
	var walls := MeshInstance3D.new()
	walls.mesh = walls_mesh
	walls.material_override = _material(Color(0.55, 0.38, 0.22))
	walls.position.y = wall_h / 2.0
	house.add_child(walls)

	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(width + 0.8, 2.2, depth + 0.6)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.material_override = _material(Color(0.3, 0.22, 0.16))
	roof.position.y = wall_h + 1.1
	house.add_child(roof)

	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.0, 2.0, 0.1)
	var door := MeshInstance3D.new()
	door.mesh = door_mesh
	door.material_override = _material(Color(0.2, 0.13, 0.08))
	door.position = Vector3(0.0, 1.0, depth / 2.0 + 0.05)
	house.add_child(door)

	var chimney_mesh := BoxMesh.new()
	chimney_mesh.size = Vector3(0.8, 3.0, 0.8)
	var chimney := MeshInstance3D.new()
	chimney.mesh = chimney_mesh
	chimney.material_override = _material(Color(0.5, 0.5, 0.48))
	chimney.position = Vector3(width / 2.0 - 0.8, wall_h + 1.2, 0.0)
	house.add_child(chimney)


func _is_clear(pos: Vector3, creek_margin: float, house_margin: float) -> bool:
	if absf(pos.x - creek_x(pos.z)) < CREEK_WIDTH / 2.0 + creek_margin:
		return false
	return Vector2(pos.x, pos.z).distance_to(Vector2(homestead_position.x, homestead_position.z)) > house_margin


func _random_ground_point() -> Vector3:
	return Vector3(rng.randf_range(2.0, WORLD_SIZE - 2.0), 0.0, rng.randf_range(2.0, WORLD_SIZE - 2.0))


func _scatter_trees(count: int) -> void:
	var trees := Node3D.new()
	trees.name = "Trees"
	add_child(trees)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 3.0
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.0
	crown_mesh.bottom_radius = 1.9
	crown_mesh.height = 5.5
	var bark := _material(Color(0.33, 0.23, 0.14))
	var needles := _material(Color(0.16, 0.34, 0.18))

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 20:
		attempts += 1
		var pos := _random_ground_point()
		if not _is_clear(pos, 4.0, 14.0):
			continue
		var tree := Node3D.new()
		tree.position = pos
		_tree_positions.append(pos)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		var s := rng.randf_range(0.7, 1.35)
		tree.scale = Vector3(s, s * rng.randf_range(0.9, 1.2), s)
		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.material_override = bark
		trunk.position.y = 1.5
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		crown.mesh = crown_mesh
		crown.material_override = needles
		crown.position.y = 5.5
		tree.add_child(crown)
		trees.add_child(tree)
		placed += 1


func _scatter_rocks(count: int) -> void:
	var rocks := Node3D.new()
	rocks.name = "Rocks"
	add_child(rocks)
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 4
	var stone := _material(Color(0.5, 0.5, 0.47))

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 20:
		attempts += 1
		var pos := _random_ground_point()
		if not _is_clear(pos, 0.5, 8.0):
			continue
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.material_override = stone
		rock.position = pos + Vector3(0.0, 0.15, 0.0)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		rock.scale = Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.3, 0.8), rng.randf_range(0.4, 1.6))
		rocks.add_child(rock)
		placed += 1
