extends Node3D
## Builds the opening valley (terrain, creek, trees, rocks), presents the
## buildings and people recorded in the simulation, and runs the day/night light.
## Everything is simple placeholder geometry made in code. No art yet.

const WorldData = preload("res://scripts/persistence/world_data.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const TitleScreen = preload("res://scripts/ui/title_screen.gd")
const DirectorLink = preload("res://scripts/link/director_link.gd")
const PersonView = preload("res://scripts/world/person_view.gd")
const CameraRig = preload("res://scripts/camera/camera_rig.gd")
const Household = preload("res://scripts/simulation/household.gd")
const BuildingView = preload("res://scripts/world/building_view.gd")
const PathView = preload("res://scripts/world/path_view.gd")
const Units = preload("res://scripts/ui/units.gd")
const WeatherView = preload("res://scripts/world/weather_view.gd")
const TerrainView = preload("res://scripts/world/terrain_view.gd")
const WaterView = preload("res://scripts/world/water_view.gd")
const Terrain = preload("res://scripts/simulation/terrain.gd")
const AnimalView = preload("res://scripts/world/animal_view.gd")
const ClaimView = preload("res://scripts/world/claim_view.gd")
const TravellerView = preload("res://scripts/world/traveller_view.gd")
const CountryView = preload("res://scripts/world/country_view.gd")
const SNOW := Color(0.92, 0.93, 0.96)

const WORLD_SIZE := 256.0
const WORLD_SEED := 1824
const CREEK_WIDTH := 3.5
const TREE_COUNT := 180
const ROCK_COUNT := 45
## Trees and rocks in the land added when the zone grew to 768 m (29 Nov).
## The original 180 trees and 45 rocks keep their numbers (saves refer to them).
const EXTRA_TREE_COUNT := 1400
const EXTRA_ROCK_COUNT := 240
const PERSON_COLORS := [Color(0.25, 0.35, 0.6), Color(0.6, 0.25, 0.25), Color(0.3, 0.5, 0.3),
	Color(0.75, 0.6, 0.25), Color(0.5, 0.3, 0.55), Color(0.3, 0.55, 0.6)]

var rng := RandomNumberGenerator.new()
var homestead_position := Vector3(WORLD_SIZE / 2.0, 0.0, WORLD_SIZE / 2.0)
## The active zone's corner in region coordinates, and its size. Everything
## in the world is placed in region coordinates; the zone is a window on them.
var origin := Vector3.ZERO
var zone_size := WORLD_SIZE
var sim: Simulation

var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
const Clock = preload("res://scripts/simulation/clock.gd")
var _env: Environment
var _buildings_root: Node3D
var _people_root: Node3D
var _views := {}  # person id -> PersonView
var _shown_home := ""
var _claims_root: Node3D
var _claim_views := {}  # claim id -> ClaimView
var show_bounds := true
# Redrawing the claim: first click sets a corner, second click the opposite one.
var _claim_edit := false
var _claim_anchor: Variant = null
var _claim_rot := 0.0
var _claim_preview: ClaimView
var _claim_rect := {}
var _claim_reason := ""
var _animals_root: Node3D
var _animal_views := {}  # animal id -> AnimalView
var _tree_positions: Array[Vector3] = []
var _tree_nodes: Array[Node3D] = []
# The extra trees are drawn in bulk (one MultiMesh for trunks, one for crowns).
var _extra_trunks: MultiMesh
var _extra_crowns: MultiMesh
var _extra_tree_xforms: Array[Transform3D] = []
var _original_origin := Vector3.ZERO
var _original_size := WORLD_SIZE
var _rock_spots: Array = []  # [{"pos": Vector3, "r": float}]
var _rock_nodes: Array[MeshInstance3D] = []
var _rock_scales: Array[Vector3] = []
var _building_views := {}  # building id -> BuildingView
var _paths: PathView
var _weather_view: WeatherView
var _sky_mat: ProceduralSkyMaterial
var _sky_top: Color
var _sky_horizon: Color
var _shown_weather := ""
var terrain: Terrain
var _terrain_view: TerrainView
var _water_view: WaterView
## The land round the valley (step 61): ground, woods, the creek and the road going on. Scenery, built once.
var _country_view: CountryView
## Whether it is drawn (the Game section; kept in the settings file). Off, the view keeps to the valley as before.
var draw_country := true
signal drawing_measured(result: Dictionary)
var _measuring := false
var _needles_mat: StandardMaterial3D
const NEEDLES := Color(0.16, 0.34, 0.18)

# Build mode
var _placing_type := ""
var _ghost: MeshInstance3D
var _ghost_rot := 0.0
var _ghost_reason := ""
var _ghost_mat_ok: StandardMaterial3D
var _ghost_mat_bad: StandardMaterial3D
var _hud: Hud
var _link: Node
var _fresh := false  # no game on disk at the start: the title screen has nothing to continue
var _title: TitleScreen
var _scene_stale := true  # the simulation has changed since the scene was last brought up to date
var _claims_stale := true  # and a claim, a lot or a building may have, too
var _paths_drawn := -1  # a fingerprint of the path cells last drawn
var _rig: CameraRig
# Plotting a path, lane or trail (step 47): the points clicked so far, and the line shown as it's drawn.
var _plot_kind := ""
var _plot_points: Array = []  # Vector3, on the ground
var _plot_view: MultiMeshInstance3D
var _plot_marks: MultiMeshInstance3D
var _plot_seen := ""
var _plot_plan := {}


func _ready() -> void:
	rng.seed = WORLD_SEED
	var region: Dictionary = WorldData.load_json("res://data/world/region.json")
	var zones: Array = region.get("zones", [])
	if not zones.is_empty():
		var o: Dictionary = zones[0].get("origin", {})
		origin = Vector3(float(o.get("x", 0)), 0.0, float(o.get("z", 0)))
		zone_size = float(zones[0].get("size_m", WORLD_SIZE))
		var orig: Dictionary = zones[0].get("terrain", {}).get("original_area", {})
		var oo: Dictionary = orig.get("origin", o)
		_original_origin = Vector3(float(oo.get("x", 0)), 0.0, float(oo.get("z", 0)))
		_original_size = float(orig.get("size_m", zone_size))
	_build_environment()

	_paths = PathView.new()
	_paths.name = "Paths"
	add_child(_paths)
	_buildings_root = Node3D.new()
	_buildings_root.name = "Buildings"
	add_child(_buildings_root)
	_people_root = Node3D.new()
	_people_root.name = "People"
	add_child(_people_root)
	_animals_root = Node3D.new()
	_animals_root.name = "Animals"
	add_child(_animals_root)
	_claims_root = Node3D.new()
	_claims_root.name = "Claims"
	add_child(_claims_root)

	sim = Simulation.new()
	sim.name = "Simulation"
	add_child(sim)
	sim.world_loaded.connect(_sync_buildings)
	sim.world_loaded.connect(_rebuild_people)
	sim.world_loaded.connect(_apply_felled)
	# The simulation says "changed" after every hour it plays, and at the faster speeds it plays several hours
	# between two drawn frames. The scene is brought up to date once a frame (in _process), not once an hour.
	sim.changed.connect(func(): _scene_stale = true)
	sim.world_loaded.connect(_rebuild_animals)
	# "World changed" (a building, a claim, an animal bought) can be said many times in an hour, once for every
	# neighbor's errand that ends: the same once-a-frame rule, with the claims drawn again as well.
	sim.world_changed.connect(func():
		_scene_stale = true
		_claims_stale = true)
	sim.world_loaded.connect(_sync_claims)
	sim.tree_felled.connect(func(i: int): _set_stump(i, true))
	sim.paths_changed.connect(_redraw_paths)
	sim.world_loaded.connect(_redraw_paths)
	sim.autosave = true  # also saves the moment the land changes (bounds redrawn or marked, land traded)
	sim.day_started.connect(func():
		sim.save_game(true)  # autosave each dawn
		sim.monthly_state())  # and keep the 1st of each month as a saved state
	_fresh = not sim.load_game()
	if _fresh:
		sim.new_world()
		sim.save_game(true)

	# The land comes from the simulation's terrain model, so floods, heights
	# and what you see all agree.
	terrain = sim.terrain
	_paths.ground = terrain.height
	_build_terrain()
	_build_creek()
	_scatter_trees(TREE_COUNT)
	_scatter_rocks(ROCK_COUNT)
	_scatter_extra_land()
	_build_country()
	_apply_felled()
	_redraw_paths()
	sim.sites = _work_sites()
	var tree_list: Array = []
	for i in _tree_positions.size():
		tree_list.append({"i": i, "x": _tree_positions[i].x, "z": _tree_positions[i].z})
	sim.trees = tree_list
	# Each field rock holds stone in proportion to its size (about half of
	# it usable once broken up).
	var rock_list: Array = []
	for i in _rock_nodes.size():
		var sc := _rock_scales[i]
		var kg := 4.0 / 3.0 * PI * sc.x * sc.y * sc.z * 2600.0 * 0.5
		rock_list.append({"i": i, "x": _rock_nodes[i].position.x, "z": _rock_nodes[i].position.z, "kg": snappedf(kg, 10.0)})
	sim.rocks = rock_list
	sim.rock_quarried.connect(_set_rock_size)
	sim.world_loaded.connect(_apply_quarried)
	_apply_quarried()

	# The experimental link between the director and a language model (step 56): outside the simulation, off by default.
	_link = DirectorLink.new()
	_link.name = "DirectorLink"
	_link.sim = sim
	add_child(_link)

	_hud = Hud.new()
	_hud.sim = sim
	_hud.link = _link
	add_child(_hud)
	_hud.follow_requested.connect(_follow)
	_hud.build_requested.connect(_start_placing)
	_hud.claim_edit_requested.connect(_start_claim_edit)
	_hud.way_requested.connect(start_plotting)
	_hud.plot_command.connect(_plot_command)
	_hud.land_preview.connect(_show_land_preview)
	_hud.bounds_toggled.connect(func(on: bool):
		show_bounds = on
		_sync_claims())

	_hud.country_toggled.connect(set_draw_country)
	_hud.measure_requested.connect(measure_drawing)
	drawing_measured.connect(_hud.show_drawing_measured)
	_rig = get_node_or_null("CameraRig") as CameraRig
	if _rig:
		_rig.position = homestead_position
		_rig.ground = terrain.height
		_set_view_bounds()
	_weather_view = WeatherView.new()
	_weather_view.name = "Weather"
	_weather_view.follow = _rig
	add_child(_weather_view)
	_update_daylight()
	_sync_people()
	for v in _views.values():
		v.position = v.target
	_rebuild_animals()
	_sync_claims()
	# The game opens on the title screen (step 57), over the valley as it was left. Only when the game itself is
	# run: a tool that makes this scene for its own purposes (the unattended run, the screenshots) starts straight in.
	_title = TitleScreen.new()
	_title.name = "TitleScreen"
	_title.sim = sim
	_title.hud = _hud
	_title.rig = _rig
	add_child(_title)
	# The lines of the claims are the panels' business, like the panels: away while the title is up.
	_title.opened.connect(func():
		if _claims_root:
			_claims_root.visible = false)
	_title.closed.connect(func():
		if _claims_root:
			_claims_root.visible = true)
	sim.world_loaded.connect(func():  # (after _sync_buildings, above: the house is where the game now has it)
		if _title.is_open():
			_title.home_moved(homestead_position))
	_hud.menu_requested.connect(open_title)
	if get_tree().current_scene == self:
		open_title(_fresh, true, true)


func _process(_delta: float) -> void:
	if _scene_stale:
		_scene_stale = false
		_sync_far_road()
		_sync_site_marks()
		_sync_buildings()
		_sync_people()
		_sync_animals()
		if _claims_stale:
			_claims_stale = false
			_sync_claims()
	_update_daylight()
	_update_ghost()
	_update_claim_preview()
	_update_plot_preview()
	# Walking pace scales with game speed so trips keep up with the clock.
	var walk := 0.0
	if sim.speed > 0:
		walk = clampf(8.0 / float(Simulation.SECONDS_PER_HOUR[sim.speed]), 5.0, 60.0)
	for v in _views.values():
		v.walk_speed = walk
	for v in _animal_views.values():
		v.walk_speed = walk * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if _title != null and _title.is_open():
		return  # the title screen is up: no key or click is the game's (it takes its own)
	if _plot_kind != "" and _plot_input(event):
		get_viewport().set_input_as_handled()
		return
	if _placing_type != "" and _placement_input(event):
		get_viewport().set_input_as_handled()
		return
	if _claim_edit and _claim_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		var id := _pick(pos, PersonView.PICK_LAYER, "person_id")
		if id != "" and _visitor_views.has(id):
			_hud.show_visitor(id)
			get_viewport().set_input_as_handled()
			return
		if id != "":
			_hud.show_person(id)
			get_viewport().set_input_as_handled()
			return
		var aid := _pick(pos, AnimalView.PICK_LAYER, "animal_id")
		if aid != "":
			_hud.show_animal(aid)
			get_viewport().set_input_as_handled()
			return
		var bid := _pick(pos, BuildingView.PICK_LAYER, "building_id")
		if bid != "":
			_hud.show_building(bid)
			get_viewport().set_input_as_handled()
			return
		# A path, lane or trail the player made (step 47).
		if not sim.ways.is_empty():
			var hit = _mouse_ground(pos)
			if hit != null:
				var w: Dictionary = sim.Ways.nearest(sim, Vector2((hit as Vector3).x, (hit as Vector3).z), 2.0)
				if not w.is_empty():
					_hud.show_way(str(w["id"]))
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
			KEY_TAB:
				_hud.toggle_panel()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:  # nothing being placed, drawn or marked out (those take Esc first, above)
				if not _hud.escape():
					open_title()
				get_viewport().set_input_as_handled()


## Brings the title screen up, turning about the house the family lives in now. fresh: no game played yet.
## instant, from_black: as at the game's own start (see title_screen.gd).
func open_title(fresh := false, instant := false, from_black := false) -> void:
	_title.home = homestead_position
	_title.open(fresh, instant, from_black)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and sim:
		sim.save_game(true)


## Creates, updates and removes building views to match the records.
func _sync_buildings() -> void:
	if sim.clock == null:
		return
	var ids := {}
	var fill := float(sim.stock.get("firewood", 0.0)) / maxf(sim.capacity("firewood"), 1.0)
	for record in sim.all_buildings():
		var id := str(record.get("id", ""))
		ids[id] = true
		var v: BuildingView = _building_views.get(id)
		if v == null:
			v = BuildingView.new()
			_buildings_root.add_child(v)
			_building_views[id] = v
		var extra := {}
		if id == sim.household.home or str(record.get("type", "")) == "rain_barrel":
			# (the water barrel, stone heap and haystack stand by whichever house is home)
			extra = {"water_fill": float(sim.stock.get("water", 0.0)) / maxf(sim.capacity("water"), 1.0),
				"stone_kg": float(sim.stock.get("stone", 0.0)) if id == sim.household.home else 0.0,
				"hay_kg": float(sim.hay_split()["stack"]) if id == sim.household.home else 0.0,
				"is_home": id == sim.household.home}
		if str(record.get("type", "")) == "hay_barrack" and str(record.get("status", "")) == "complete":
			# Its share of the hay under roof (with the barn loft).
			var hb: Dictionary = sim.hay_split()
			extra = {"hay_kg": float(hb["roof"]) * 4000.0 / maxf(float(hb["roof_capacity"]), 1.0)}
		if str(record.get("type", "")) == "hay_rick":
			extra = {"hay_kg": float(sim.rick_loads().get(id, 0.0)), "thatched": sim.rick_thatched(record)} if str(record.get("status", "")) == "complete" else {}
		var owner_n: Dictionary = sim.Settlers.find(sim, str(record.get("owner", "")))
		if not owner_n.is_empty() and id == str(owner_n.get("home", "")):
			# A neighbour's hay stands by their house (step 28).
			# On the side away from their garden and woodshed.
			extra = {"hay_kg": float(owner_n.get("stock", {}).get("hay", 0.0)), "hay_side": -float(owner_n.get("home_side", 1))}
		if str(record.get("type", "")) == "root_cellar":
			extra = {"cellar_fill": sim.food_in_cellar() / maxf(sim.cellar_capacity(), 1.0),
				"snow": clampf(sim.snow_cm() / 15.0, 0.0, 1.0)}
		if record.has("garden"):
			extra = {"growth": (record["garden"]["beds"] as Array).map(func(b): return sim.bed_growth(b)),
				"crops": sim.crops()}
		v.refresh(record, fill, extra)
		if id == sim.household.home:
			if _shown_home != id and _shown_home != "":
				# The family moved: their water, food and wood spots are now near the new house.
				homestead_position = v.position
				sim.sites = _work_sites()
				_woods_cache = Vector3.INF
			_shown_home = id
			homestead_position = v.position
			var door := v.to_global(Vector3(0.0, 0.0, 3.2)) if v.is_inside_tree() else v.position
			sim.home_door = {"x": door.x, "z": door.z}
	for id in _building_views.keys():
		if not ids.has(id):
			var gone: BuildingView = _building_views[id]
			_building_views.erase(id)
			gone.queue_free()


## Paths fade a little every night, but which cells show as a trail changes on few days: the patches are laid
## out again only when the cells to draw are different from the ones last drawn.
func _redraw_paths() -> void:
	if not (_paths and _paths.multimesh):
		return
	var cells: Array = sim.visible_path_cells()
	cells.append_array(sim.meadow_cells())  # hay meadows, standing and mown (step 48)
	cells.append_array(sim.Grass.drawn_cells(sim))  # the wild grass mown for hay (step 49)
	var stones: Array = sim.Ways.stones(sim) if not sim.ways.is_empty() else []
	var stakes: Array = sim.Ways.stakes(sim) if not sim.ways.is_empty() else []
	stakes = stakes + sim.Pasture.stakes(sim)  # the summer pasture's edge (step 53)
	var mark := hash([cells, stones.size(), stakes])
	if mark == _paths_drawn:
		return
	_paths_drawn = mark
	_paths.redraw(cells)
	_paths.redraw_extras(stones, stakes)


# --- Rocks -------------------------------------------------------------------

## Quarried rocks shrink; a rock with nothing left is gone.
func _set_rock_size(i: int, remaining: float) -> void:
	if i < 0 or i >= _rock_nodes.size():
		return
	var node := _rock_nodes[i]
	node.visible = remaining > 0.02
	node.scale = _rock_scales[i] * pow(maxf(remaining, 0.02), 1.0 / 3.0)
	_rock_spots[i]["r"] = maxf(node.scale.x, node.scale.z) if node.visible else 0.0


func _apply_quarried() -> void:
	for i in _rock_nodes.size():
		_set_rock_size(i, sim.rock_fraction_left(i))


# --- Trees -------------------------------------------------------------------

func _apply_felled() -> void:
	for i in _tree_nodes.size():
		_set_stump(i, sim.is_felled(i))


## A felled tree leaves a stump.
func _set_stump(i: int, stump: bool) -> void:
	if i < 0 or i >= _tree_nodes.size():
		return
	if i >= _extra_first_index:
		var k := i - _extra_first_index
		var x := _extra_tree_xforms[k]
		if stump:
			_extra_crowns.set_instance_transform(k, x * Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, 5.5, 0)))
			_extra_trunks.set_instance_transform(k, x * Transform3D(Basis().scaled(Vector3(1.15, 0.13, 1.15)), Vector3(0, 0.2, 0)))
		else:
			_extra_crowns.set_instance_transform(k, x * Transform3D(Basis(), Vector3(0, 5.5, 0)))
			_extra_trunks.set_instance_transform(k, x * Transform3D(Basis(), Vector3(0, 1.5, 0)))
		return
	var tree := _tree_nodes[i]
	var trunk := tree.get_child(0) as Node3D
	var crown := tree.get_child(1) as Node3D
	crown.visible = not stump
	trunk.scale = Vector3(1.15, 0.13, 1.15) if stump else Vector3.ONE
	trunk.position.y = 0.2 if stump else 1.5


func _tree_standing(i: int) -> bool:
	return not sim.is_felled(i)


# --- Build mode --------------------------------------------------------------

func _start_placing(type_id: String) -> void:
	_cancel_placing()
	_end_claim_edit()
	_end_plotting()
	var t: Dictionary = sim.structure_types.get(type_id, {})
	if t.is_empty():
		return
	if str(t.get("attach", "")) == "home":
		# Goes at the house itself (under the eaves): no choosing a spot.
		var house: Node3D = _building_views.get(sim.household.home)
		if house:
			var spot := house.to_global(Vector3(3.6, 0.0, 1.9))
			sim.place_structure(type_id, spot.x, spot.z, house.rotation_degrees.y)
		return
	_placing_type = type_id
	var fp: Dictionary = t.get("footprint", {})
	var mesh := BoxMesh.new()
	mesh.size = Vector3(float(fp.get("width", 4)), 1.0, float(fp.get("depth", 4)))
	_ghost = MeshInstance3D.new()
	_ghost.mesh = mesh
	_ghost.visible = false
	add_child(_ghost)
	if _ghost_mat_ok == null:
		_ghost_mat_ok = _ghost_material(Color(0.3, 0.95, 0.4, 0.4))
		_ghost_mat_bad = _ghost_material(Color(0.95, 0.25, 0.2, 0.4))
	if _rig:
		_rig.thumb_wheel_rotates = false
	_hud.set_placing(str(t["label"]), "")


func _cancel_placing() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	_placing_type = ""
	if _rig:
		_rig.thumb_wheel_rotates = true
	if _hud:
		_hud.set_placing("", "")


func _ghost_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Returns true if the event was used by build mode.
func _placement_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				if _ghost and _ghost.visible and _ghost_reason == "":
					var type_id := _placing_type
					var p := _ghost.position
					_cancel_placing()
					sim.place_structure(type_id, p.x, p.z, _ghost_rot)
				return true
			MOUSE_BUTTON_RIGHT:
				_cancel_placing()
				return true
			MOUSE_BUTTON_WHEEL_LEFT:
				_ghost_rot = fposmod(_ghost_rot + 15.0, 360.0)
				return true
			MOUSE_BUTTON_WHEEL_RIGHT:
				_ghost_rot = fposmod(_ghost_rot - 15.0, 360.0)
				return true
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_ESCAPE:
				_cancel_placing()
				return true
			KEY_Z:
				_ghost_rot = fposmod(_ghost_rot + 15.0, 360.0)
				return true
			KEY_X:
				_ghost_rot = fposmod(_ghost_rot - 15.0, 360.0)
				return true
	return false


func _update_ghost() -> void:
	if _ghost == null:
		return
	var hit = _mouse_ground(get_viewport().get_mouse_position())
	if hit == null:
		_ghost.visible = false
		return
	var p: Vector3 = hit
	var t: Dictionary = sim.structure_types.get(_placing_type, {})
	if bool(t.get("spans_creek", false)):
		# A footbridge snaps to the creek, square to the water.
		var fs: Dictionary = sim.footbridge_site(p.x, p.z)
		_ghost.visible = true
		if fs.has("why"):
			_ghost_reason = str(fs["why"])
			_ghost.position = Vector3(p.x, terrain.height(p.x, p.z) + 0.3, p.z)
			_ghost.scale = Vector3.ONE
		else:
			_ghost_reason = ""
			_ghost_rot = float(fs["rot"])
			_ghost.position = Vector3(float(fs["x"]), terrain.bank_top(float(fs["z"])) + 0.3, float(fs["z"]))
			_ghost.scale = Vector3(float(fs["span"]) / float(t.get("footprint", {}).get("width", 6.0)), 0.3, 1.0)
		_ghost.rotation_degrees = Vector3(0.0, _ghost_rot, 0.0)
		_ghost.material_override = _ghost_mat_ok if _ghost_reason == "" else _ghost_mat_bad
		var note := ""
		if _ghost_reason == "":
			var mine := sim.my_claim()
			note = "Crosses the creek square to the water"
			if not mine.is_empty():
				note += "  ·  " + ("On your claim" if Simulation.in_claim(mine, p.x, p.z) else "Outside your claim")
		_hud.set_placing(str(t.get("label", "")), _ghost_reason, note)
		return
	var fp: Dictionary = t.get("footprint", {})
	var w := float(fp.get("width", 4))
	var d := float(fp.get("depth", 4))
	p = Vector3(snappedf(p.x, 0.5), 0.0, snappedf(p.z, 0.5))
	var g := terrain.ground_under(p, w, d, _ghost_rot)
	_ghost.visible = true
	_ghost.position = Vector3(p.x, float(g["mean"]) + 0.5, p.z)
	_ghost.rotation_degrees = Vector3(0.0, _ghost_rot, 0.0)
	_ghost_reason = placement_problem(Vector3(p.x, 0.0, p.z), w, d, _ghost_rot, _placing_type)
	_ghost.material_override = _ghost_mat_ok if _ghost_reason == "" else _ghost_mat_bad
	var risk := ""
	if _ghost_reason == "":
		var floors: Dictionary = sim.creek_rules.get("floor_above_ground_m", {})
		var margin := float(g["mean"]) + float(floors.get(_placing_type, 0.2)) - terrain.bank_top(p.z)
		risk = "Flood risk: %s" % Simulation.flood_risk_label(margin)
		var piers: Dictionary = sim.slope_need(_placing_type, p.x, p.z, _ghost_rot, w, d)
		if piers.has("stone"):
			risk += "  ·  " + Units.render("Sloping: on stone piers, %s more stone and %d more hours" % [sim.tok("kg", float(piers["stone"])), int(piers["hours"])])
		if _placing_type == "privy" or _placing_type == "well":
			risk += "  ·  " + Units.render(sim.water_placement_note(_placing_type, p.x, p.z))
		if bool(t.get("clears_trees", false)):
			var nt: int = sim.trees_on(p.x, p.z, _ghost_rot, fp).size()
			if nt > 0:
				risk += "  ·  %d tree%s to fell, %s h more (the wood to the woodpile)" % [nt, "" if nt == 1 else "s", Simulation.fmt(nt * float(t.get("hours_per_tree", 4)))]
		var mine := sim.my_claim()
		if not mine.is_empty():
			risk += "  ·  " + ("On your claim" if Simulation.in_claim(mine, p.x, p.z) else "Outside your claim: you can, but the land isn't yours")
	_hud.set_placing(str(t.get("label", "")), _ghost_reason, risk)


## Where the mouse ray meets the ground (y = 0), or null.
# --- Plotting a path (step 47) ---------------------------------------------------------

## Click by click: each left-click puts down a point; clicking the last point again (or Enter) finishes; Backspace
## takes the last point back; Esc stops. Right-drag still turns the camera, so a long line can be followed round.
func start_plotting(kind_id: String) -> void:
	_cancel_placing()
	_end_claim_edit()
	_end_plotting()
	if sim.Ways.kind(kind_id).is_empty():
		return
	_plot_kind = kind_id
	_plot_points = []
	_plot_seen = ""
	if _plot_view == null:
		_plot_view = _plot_multimesh(0.5, 0.02)
		_plot_marks = _plot_multimesh(0.9, 0.05)
	_plot_view.visible = true
	_plot_marks.visible = true
	_hud.set_plotting(str(sim.Ways.kind(kind_id).get("label", "")), "Click where it starts.", "", "")


func _plot_multimesh(radius: float, height: float) -> MultiMeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = height
	disc.radial_segments = 10
	disc.rings = 1
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = disc
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _end_plotting() -> void:
	if _plot_kind == "":
		return
	_plot_kind = ""
	_plot_points = []
	_plot_plan = {}
	if _plot_view:
		_plot_view.visible = false
		_plot_marks.visible = false
	if _hud:
		_hud.set_plotting("", "", "", "")


func _plot_command(what: String) -> void:
	if what == "finish":
		plot_finish()
	elif what == "undo":
		plot_undo()
	else:
		_end_plotting()


func plot_undo() -> void:
	if _plot_kind != "" and not _plot_points.is_empty():
		_plot_points.pop_back()
		_plot_seen = ""


## Stakes the way out if it can go where it's plotted; otherwise says why and keeps plotting.
func plot_finish() -> void:
	if _plot_kind == "":
		return
	var pts: Array = _plot_points.map(func(p): return Vector2((p as Vector3).x, (p as Vector3).z))
	var pl: Dictionary = sim.Ways.plan(sim, _plot_kind, pts)
	if not bool(pl["ok"]):
		_hud.set_plotting(str(sim.Ways.kind(_plot_kind).get("label", "")), _plot_instruction(), str(pl["why"]), "")
		return
	var kind_id := _plot_kind
	_end_plotting()
	sim.Ways.stake(sim, kind_id, pts)


func _plot_instruction() -> String:
	if _plot_points.is_empty():
		return "Click where it starts."
	if _plot_points.size() == 1:
		return "Click where it goes next."
	return "Click where it goes next, or click the last point again (or Enter) to finish."


func _plot_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var hit = _mouse_ground(mb.position)
			if hit == null:
				return true
			var p: Vector3 = hit
			if _plot_points.size() >= 2 and Vector2(p.x, p.z).distance_to(Vector2((_plot_points[-1] as Vector3).x, (_plot_points[-1] as Vector3).z)) < 1.5:
				plot_finish()
				return true
			if not _plot_points.is_empty() and Vector2(p.x, p.z).distance_to(Vector2((_plot_points[-1] as Vector3).x, (_plot_points[-1] as Vector3).z)) < 0.5:
				return true
			_plot_points.append(p)
			_plot_seen = ""
			return true
		return false  # right-drag turns the camera; the wheel zooms
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_ESCAPE:
				_end_plotting()
				return true
			KEY_BACKSPACE, KEY_DELETE:
				plot_undo()
				return true
			KEY_ENTER, KEY_KP_ENTER:
				plot_finish()
				return true
	return false


## The line as plotted so far, out to the mouse: green where it can go, red where it can't, with the length and the
## work it would take.
func _update_plot_preview() -> void:
	if _plot_kind == "" or _plot_view == null:
		return
	var pts: Array = _plot_points.duplicate()
	var hit = _mouse_ground(get_viewport().get_mouse_position())
	if hit != null:
		pts.append(hit)
	var key := "%d|%s" % [pts.size(), str(pts[-1].snapped(Vector3(0.25, 0.25, 0.25))) if not pts.is_empty() else ""]
	if key == _plot_seen:
		return
	_plot_seen = key
	var flat: Array = pts.map(func(p): return Vector2((p as Vector3).x, (p as Vector3).z))
	var k: Dictionary = sim.Ways.kind(_plot_kind)
	var pl: Dictionary = sim.Ways.plan(sim, _plot_kind, flat) if flat.size() >= 2 else {"ok": false, "why": "", "length_m": 0.0}
	_plot_plan = pl
	var ok := bool(pl.get("ok", false)) or (flat.size() < 2)
	var col := Color(0.35, 0.95, 0.45, 0.55) if ok else Color(0.95, 0.3, 0.25, 0.6)
	if str(pl.get("why", "")) == "Click where it goes next.":
		col = Color(0.35, 0.95, 0.45, 0.55)
	var length := sim.Ways.length_of(flat)
	var n := mini(maxi(ceili(length / 0.8), 1), 3000) if flat.size() >= 2 else 0
	_plot_view.multimesh.instance_count = n + 1 if n > 0 else 0
	var r := float(PathView.LEVEL_RADIUS[clampi(int(k.get("level", 2)), 1, PathView.LEVEL_RADIUS.size() - 1)]) / 0.5
	for i in (n + 1 if n > 0 else 0):
		var q: Vector2 = sim.Ways.point_at(flat, length * float(i) / float(n))
		var t := Transform3D(Basis().scaled(Vector3(r, 1.0, r)), Vector3(q.x, terrain.height(q.x, q.y) + 0.06, q.y))
		_plot_view.multimesh.set_instance_transform(i, t)
		_plot_view.multimesh.set_instance_color(i, col)
	_plot_marks.multimesh.instance_count = _plot_points.size()
	for i in _plot_points.size():
		var pv: Vector3 = _plot_points[i]
		_plot_marks.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(pv.x, terrain.height(pv.x, pv.z) + 0.08, pv.z)))
		_plot_marks.multimesh.set_instance_color(i, Color(1.0, 0.85, 0.4, 0.85))
	var info := ""
	if flat.size() >= 2:
		info = "%s · about %d hours" % [Units.q("m", length), int(pl.get("hours", 0.0))]
		if float(pl.get("stone_kg", 0.0)) > 0.0:
			info += " · %s of stone (%s in the heap)" % [Units.q("kg", float(pl["stone_kg"])), Units.q("kg", float(sim.stock.get("stone", 0.0)))]
		var nt := (pl.get("trees", []) as Array).size()
		if nt > 0:
			info += " · %d tree%s to fell, for firewood" % [nt, "" if nt == 1 else "s"]
		var ends := str(pl.get("name", ""))
		if ends != "" and not ends.begins_with("A "):
			info += "\n%s" % ends
	var why := str(pl.get("why", ""))
	if why == "Click where it goes next.":
		why = ""
	_hud.set_plotting(str(k.get("label", "")), _plot_instruction(), why, info)


func _mouse_ground(screen_pos: Vector2) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	# March along the ray until it goes below the ground, then refine.
	var t := 0.0
	var prev := 0.0
	while t < 800.0:
		var p := from + dir * t
		if p.y <= terrain.height(p.x, p.z):
			var lo := prev
			var hi := t
			for i in 12:
				var mid := (lo + hi) / 2.0
				var q := from + dir * mid
				if q.y <= terrain.height(q.x, q.z):
					hi = mid
				else:
					lo = mid
			var hit := from + dir * hi
			return hit if _in_zone(hit, 0.0) else null
		prev = t
		t += 1.0 if t < 200.0 else 3.0
	return null


static func _rect_points(center: Vector3, w: float, d: float, rot_deg: float) -> Array[Vector3]:
	var basis := Basis(Vector3.UP, deg_to_rad(rot_deg))
	var pts: Array[Vector3] = []
	var nx := maxi(ceili(w), 1)
	var nz := maxi(ceili(d), 1)
	for ix in nx + 1:
		for iz in nz + 1:
			var local := Vector3(-w / 2.0 + w * ix / nx, 0.0, -d / 2.0 + d * iz / nz)
			pts.append(center + basis * local)
	return pts


static func _in_rect(p: Vector3, center: Vector3, w: float, d: float, rot_deg: float, margin: float) -> bool:
	var local := Basis(Vector3.UP, deg_to_rad(rot_deg)).inverse() * (Vector3(p.x, 0.0, p.z) - Vector3(center.x, 0.0, center.z))
	return absf(local.x) <= w / 2.0 + margin and absf(local.z) <= d / 2.0 + margin


## Empty if a structure fits here, otherwise what's in the way.
func placement_problem(center: Vector3, w: float, d: float, rot_deg: float, type_id := "") -> String:
	var reach := float(sim.structure_types.get(type_id, {}).get("reach_m", sim.land_rules.get("build_within_m_of_home", 100)))  # a meadow may lie farther out (step 48)
	if Vector2(center.x - homestead_position.x, center.z - homestead_position.z).length() > reach:
		return "Too far from the house (keep within %s)" % Units.q("m", reach)
	var pts := _rect_points(center, w, d, rot_deg)
	for p in pts:
		if not _in_zone(p, 3.0):
			return "Too close to the edge of the valley"
		if terrain.distance_to_creek(p.x, p.z) < terrain.channel_half_width + 2.5:
			return "Too close to the creek"
	var sl: Dictionary = sim.slope_need(type_id, center.x, center.z, rot_deg, w, d)
	if sl.has("why"):
		return Units.render(str(sl["why"]))
	var clears := bool(sim.structure_types.get(type_id, {}).get("clears_trees", false))  # a meadow fells its trees (step 48)
	for i in _tree_positions.size():
		if not clears and _tree_standing(i) and _in_rect(_tree_positions[i], center, w, d, rot_deg, 1.0):
			return "A tree is in the way"
	for rock in _rock_spots:
		if float(rock["r"]) > 0.0 and _in_rect(rock["pos"], center, w, d, rot_deg, float(rock["r"]) * 0.8):
			return "A rock is in the way"
	for b in sim.all_buildings():
		var fp: Dictionary = b.get("footprint", {})
		var bc := WorldData.vec3(b.get("position", {}))
		var bw := float(fp.get("width", 6))
		var bd := float(fp.get("depth", 5))
		var br := float(b.get("rotation_y_degrees", 0))
		for p in pts:
			if _in_rect(p, bc, bw, bd, br, 1.5):
				return "Too close to %s" % _the_name(b)
		for p in _rect_points(bc, bw, bd, br):
			if _in_rect(p, center, w, d, rot_deg, 1.5):
				return "Too close to %s" % _the_name(b)
	return ""


## "the woodshed", "the Pratts' cabin" (not "the the pratts' cabin").
func _the_name(b: Dictionary) -> String:
	var nm := str(b.get("name", "building"))
	if nm.begins_with("The "):
		return "the " + nm.substr(4)
	return "the " + nm.substr(0, 1).to_lower() + nm.substr(1)


# --- People ------------------------------------------------------------------

const NEIGHBOR_COLORS := [Color(0.45, 0.4, 0.2), Color(0.5, 0.3, 0.45), Color(0.25, 0.45, 0.5), Color(0.55, 0.45, 0.3), Color(0.35, 0.3, 0.25)]


var _people_rebuilt_frame := -1


func _rebuild_people() -> void:
	for child in _people_root.get_children():
		_people_root.remove_child(child)
		child.queue_free()
	_views.clear()
	_visitor_views.clear()  # their figures were freed with the rest
	_road_views.clear()     # and the travellers' on the road (step 59: left pointing at figures that were gone)
	var i := 0
	for m in sim.household.members:
		var v := PersonView.new()
		_people_root.add_child(v)
		v.ground = sim.terrain.height
		v.setup(m, PERSON_COLORS[i % PERSON_COLORS.size()], _body_size(m))
		_views[str(m["id"])] = v
		i += 1
	var k := 0
	for n in sim.neighbors:
		for m in n["members"]:
			var v := PersonView.new()
			_people_root.add_child(v)
			v.ground = sim.terrain.height
			v.setup(m, NEIGHBOR_COLORS[k % NEIGHBOR_COLORS.size()], _body_size(m))
			_views[str(m["id"])] = v
			var d: Dictionary = m.get("site_pos", n.get("camp", {}))
			v.position = Vector3(float(d.get("x", 0)), 0, float(d.get("z", 0)))
			k += 1
	_sync_people()
	for v in _views.values():
		v.position = v.target


func _body_size(m: Dictionary) -> float:
	var age := Household.age_of(m, sim.clock)
	return 1.0 if age >= 16 else 0.55 + 0.028 * age


var _visitor_views := {}  # visit id -> PersonView


## Visitors in the world: a caller stands by the house on the day he comes;
## Clark Beddows lives at the old cabin, and works about the place by day.
func _sync_visitors() -> void:
	if _people_root == null:
		return
	var today: int = sim.Visitors.today(sim)
	var seen := {}
	for v in sim.visits:
		var staying := str(v.get("status", "")) == "staying"
		if not staying and int(v.get("day", -1)) != today:
			continue
		var id := str(v["id"])
		seen[id] = true
		var pv: PersonView = _visitor_views.get(id)
		if pv == null:
			pv = PersonView.new()
			_people_root.add_child(pv)
			pv.ground = sim.terrain.height
			pv.setup({"id": id, "name": str(v["name"]), "sex": "male", "born": {"year": 1790, "month": 1, "day": 1}}, Color(0.32, 0.3, 0.34), 1.0)
			_visitor_views[id] = pv
		var door := Vector3(float(sim.home_door.get("x", homestead_position.x)), 0.0, float(sim.home_door.get("z", homestead_position.z)))
		var t := door + Vector3(1.5, 0.0, 2.0)
		var place := "home"
		if staying:
			var oc: Dictionary = sim.find_building(str(v.get("lodging", "")))
			var night := sim.clock.hour < 7 or sim.clock.hour >= 18
			if not oc.is_empty() and night:
				t = WorldData.vec3(oc.get("position", {})) + Vector3(0.0, 0.0, 3.0)
			else:
				t = door + Vector3(-5.0, 0.0, 6.0)  # at work about the place
				place = "site"
		pv.set_state(place, t, place == "site", true, "")
	for id in _visitor_views.keys():
		if not seen.has(id):
			var gone: PersonView = _visitor_views[id]
			_visitor_views.erase(id)
			gone.queue_free()


## If a figure's way crosses the creek by a footbridge, it walks over the bridge.
func _route_over_bridge(v: PersonView, m: Dictionary, target: Vector3) -> void:
	if not v.via.is_empty() or Vector2(v.position.x - target.x, v.position.z - target.z).length() < 1.0:
		return
	var c: Dictionary = sim.crossing_for(m, Vector2(v.position.x, v.position.z), Vector2(target.x, target.z))
	if str(c.get("by", "")) != "bridge":
		# Along a made path when that's the quicker way (step 47).
		if c.is_empty() and not sim.ways.is_empty() and Vector2(v.position.x - target.x, v.position.z - target.z).length() > 6.0:
			var via: Array = sim.Ways.route(sim, Vector2(v.position.x, v.position.z), Vector2(target.x, target.z))
			if not via.is_empty():
				v.via = via.map(func(q): return Vector3((q as Vector2).x, 0.0, (q as Vector2).y))
				v.deck = {}
		return
	var near: Vector2 = c["near"]
	var far: Vector2 = c["far"]
	v.via = [Vector3(near.x, 0.0, near.y), Vector3(far.x, 0.0, far.y)]
	var bd: Dictionary = sim.find_building(str(c.get("bridge", "")))
	v.deck = {"a": Vector3(near.x, 0.0, near.y), "b": Vector3(far.x, 0.0, far.y), "y": float(bd.get("position", {}).get("y", 0.0))}


## Tells each figure where its person should be right now.
func _sync_people() -> void:
	if sim.clock == null:
		return
	var house: Node3D = _building_views.get(sim.household.home)
	var i := 0
	var graves := 0
	var ids := {}  # everyone who should have a figure, by id: a count would never agree if an id came twice
	var missing := false
	for m in sim.household.members:
		var id := str(m["id"])
		ids[id] = true
		var v = _views.get(id)
		if v == null:
			missing = true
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
			"school":
				var sw: Dictionary = sim.School.where(sim)
				target = Vector3(float(sw.get("x", homestead_position.x)), 0.0, float(sw.get("z", homestead_position.z)))
			"refuge":
				# Gathered together on high ground, a little apart from each other.
				var r: Dictionary = sim.refuge
				target = Vector3(float(r.get("x", homestead_position.x)) + (i % 3) * 1.2, 0.0,
					float(r.get("z", homestead_position.z)) + int(i / 3) * 1.2)
			"grave":
				target = _house_point(house, Vector3(-5.0 - 1.4 * graves, 0.0, -9.0))
				graves += 1
			_:
				target = _near_house(house, i, 3.0, 6.0)
		var born: Dictionary = m.get("born", {})
		var died: Dictionary = m.get("died", {})
		var grave_text := "%s\n%d–%d" % [m.get("name", "?"), int(born.get("year", 0)), int(died.get("year", 0))]
		v.set_state(place, target, place == "site", alive, grave_text)
		_route_over_bridge(v, m, target)
		if alive:
			v.set_body_size(_body_size(m))
		i += 1
	# Neighbours: the simulation says where each one is.
	for n in sim.neighbors:
		var gone: bool = str(n.get("kind", "")) == "gone" or n.has("died_out")  # a household that died (step 51): its graves by its house
		var their_graves := 0
		for m in n["members"]:
			ids[str(m["id"])] = true
			var nv = _views.get(str(m["id"]))
			if nv == null:
				missing = true
				continue
			nv.visible = not n.has("left") or (gone and not Household.is_alive(m))
			if gone and not Household.is_alive(m):
				var gb: Dictionary = m.get("born", {})
				var gd: Dictionary = m.get("died", {})
				var spot := _house_point(_building_views.get(str(n.get("home", ""))), Vector3(-5.0 - 1.4 * their_graves, 0.0, -9.0))
				their_graves += 1
				nv.set_state("grave", spot, false, false, "%s\n%d–%d" % [m.get("name", "?"), int(gb.get("year", 0)), int(gd.get("year", 0))])
				continue
			if n.has("left"):
				continue
			var pos: Dictionary = m.get("site_pos", n.get("camp", {}))
			var place := str(m.get("place", "home"))
			var target := Vector3(float(pos.get("x", 0)), 0, float(pos.get("z", 0)))
			if place == "play" or place == "home":
				var h := hash("%s:%d" % [m["id"], int(sim.clock.total_hours / 3)])
				target += Vector3(float(h % 100) / 100.0 * 8.0 - 4.0, 0, float((h >> 8) % 100) / 100.0 * 6.0)
			var nb: Dictionary = m.get("born", {})
			var nd: Dictionary = m.get("died", {})
			nv.set_state(place, target, place == "site", Household.is_alive(m), "%s\n%d–%d" % [m.get("name", "?"), int(nb.get("year", 0)), int(nd.get("year", 0))])
			if Household.is_alive(m):
				nv.set_body_size(_body_size(m))
				_route_over_bridge(nv, m, target)
	# Someone new, or someone gone: the figures again, at most once a frame (a rebuild ends in this sync).
	if (missing or ids.size() != _views.size()) and _people_rebuilt_frame != Engine.get_process_frames():
		_people_rebuilt_frame = Engine.get_process_frames()
		_rebuild_people.call_deferred()
	_sync_visitors()
	_sync_road()


# --- Animals -----------------------------------------------------------------

func _rebuild_animals() -> void:
	for child in _animals_root.get_children():
		_animals_root.remove_child(child)
		child.queue_free()
	_animal_views.clear()
	_sync_animals()
	for v in _animal_views.values():
		v.position = v.target


## Where each animal should be this hour: out at pasture, rooting in the
## woods, pecking round the yard, or in by the barn, coop or house.
func _sync_animals() -> void:
	if sim.clock == null or _animals_root == null or terrain == null:
		return
	var house: Node3D = _building_views.get(sim.household.home)
	var barn := _building_of("barn")
	var coop := _building_of("chicken_coop")
	var night := sim.clock.hour < 6 or sim.clock.hour >= 20
	var in_refuge := sim.household.members.any(func(m): return str(m.get("place", "")) == "refuge")
	var side := signf(homestead_position.x - creek_x(homestead_position.z))
	var slot := int(sim.clock.total_hours / 2)
	var seen := {}
	var pig_i := 0
	# Each cow her own place at the barn, side by side (owner, 4 Dec: "they were all standing on the same square and
	# looked like one cow with multiple heads next to the barn").
	var cow_ids: Array = sim.living_animals("cow").map(func(c): return str(c["id"]))
	for a in sim.living_animals():
		var id := str(a["id"])
		seen[id] = true
		var v: AnimalView = _animal_views.get(id)
		if v == null:
			v = AnimalView.new()
			_animals_root.add_child(v)
			v.ground = sim.terrain.height
			v.setup(a)
			_animal_views[id] = v
			v.position = Vector3(homestead_position.x + 4.0, 0.0, homestead_position.z + 4.0)
		v.refresh(a)
		var sp := str(a["species"])
		var housed := sim.is_housed(sp) or night
		var t := homestead_position
		var h := hash("%s:%d" % [id, slot])
		var jitter := Vector3(float(h % 100) / 100.0 - 0.5, 0.0, float((h >> 8) % 100) / 100.0 - 0.5)
		v.rest_yaw = NAN
		match sp:
			"cow":
				var k := cow_ids.find(id)
				if sim.Pasture.ours_up(sim) and not sim.is_housed("cow") and (not night or not _in_milk(a)):
					# Up with the valley's herd on the summer pasture; the cows in milk come down at night (step 53).
					t = _herd_point(jitter)
				elif housed and barn:
					# In the barnyard, side by side in rows of five, heads to the barn.
					t = barn.to_global(Vector3(float(k % 5 - 2) * 1.4, 0.0, 4.8 + float(k / 5) * 3.0))
					var to_barn := -barn.global_transform.basis.z
					v.rest_yaw = atan2(to_barn.x, to_barn.z)
				elif housed:
					# Kept behind the house, side by side, heads to it (clear of the haystack by its side).
					t = _house_point(house, Vector3(float(k % 5 - 2) * 1.4, 0.0, -8.5 - float(k / 5) * 3.0))
					if house:
						var to_house := house.global_transform.basis.z
						v.rest_yaw = atan2(to_house.x, to_house.z)
				else:
					# The pasture: open ground away from the creek.
					t = homestead_position + Vector3(side * 34.0, 0.0, 12.0) + jitter * 16.0
			"pig":
				if housed:
					t = (barn.to_global(Vector3(-5.5 + pig_i * 0.9, 0, 1.0)) if barn else _house_point(house, Vector3(-6.0 - (pig_i % 3) * 1.1, 0, -4.0 - int(pig_i / 3) * 1.1)))
				else:
					# Rooting for mast and roots under the trees.
					var woods := _pig_woods()
					t = woods + Vector3((pig_i % 4) * 2.0, 0.0, int(pig_i / 4) * 2.0) + jitter * 10.0
				pig_i += 1
			"chickens":
				if housed and coop:
					t = coop.to_global(Vector3(0, 0, 2.2) + jitter * (0.0 if night else 1.5))
				elif housed:
					t = _house_point(house, Vector3(-4.0, 0, -5.0))
				else:
					t = _house_point(house, Vector3(-3.0, 0, 6.5)) + jitter * 6.0
		if in_refuge:
			var r: Dictionary = sim.refuge
			t = Vector3(float(r.get("x", t.x)) + 4.0 + pig_i, 0.0, float(r.get("z", t.z)) - 3.0)
		v.target = t
	# Neighbours' animals (the Pratts' pigs): rooting about near their cabin.
	for n in sim.neighbors:
		var cab: Dictionary = sim.Settlers.cabin(n)
		var npos := WorldData.vec3(cab.get("position", {})) if not cab.is_empty() else Vector3(float((n.get("camp", {}) as Dictionary).get("x", 0.0)), 0.0, float((n.get("camp", {}) as Dictionary).get("z", 0.0)))
		var ni := 0
		var ci := 0
		var herd_up: bool = sim.Pasture.up_for(sim, n) and not sim.is_housed("cow")
		for a in n.get("animals", []):
			if not bool(a.get("alive", true)):
				continue
			var id := str(a["id"])
			seen[id] = true
			var v: AnimalView = _animal_views.get(id)
			if v == null:
				v = AnimalView.new()
				_animals_root.add_child(v)
				v.ground = sim.terrain.height
				v.setup(a)
				_animal_views[id] = v
				v.position = npos + Vector3(-5.0, 0.0, 3.0)
			v.refresh(a)
			var h := hash("%s:%d" % [id, slot])
			var jitter := Vector3(float(h % 100) / 100.0 - 0.5, 0.0, float((h >> 8) % 100) / 100.0 - 0.5)
			if str(a.get("species", "")) == "cow" and herd_up and (not night or str(a.get("role", "")) != "milk"):
				# Up with the valley's herd on the summer pasture (step 53).
				v.target = _herd_point(jitter)
				continue
			var nside := signf(npos.x - creek_x(npos.z))
			if str(a.get("species", "")) == "cow":
				# Their cattle each in a place of their own behind the cabin, clear of their haystack and garden, side by
				# side, moving no more than a step (owner, 4 Dec: the cows stood on one spot by the barn).
				v.target = npos + Vector3(-nside * (1.5 + (ci % 3) * 1.6), 0.0, -9.0 - int(ci / 3) * 3.2) + (Vector3.ZERO if night else jitter * 1.0)
				ci += 1
				continue
			# Their pigs keep to the creek side of the cabin, away from the garden.
			v.target = npos + Vector3(-nside * (6.0 + (ni % 3) * 1.4), 0.0, 5.0 + int(ni / 3) * 1.4) + (Vector3.ZERO if night else jitter * 4.0)
			ni += 1
	# A visitor's animals: Clark's bull, kept by the old cabin.
	for v in sim.visits:
		if str(v.get("status", "")) != "staying":
			continue
		var oc: Dictionary = sim.find_building(str(v.get("lodging", "")))
		var base := WorldData.vec3(oc.get("position", {})) if not oc.is_empty() else homestead_position
		var vi := 0
		for a in v.get("animals", []):
			var aid := str(a["id"])
			seen[aid] = true
			var av: AnimalView = _animal_views.get(aid)
			if av == null:
				av = AnimalView.new()
				_animals_root.add_child(av)
				av.ground = sim.terrain.height
				av.setup(a)
				_animal_views[aid] = av
				av.position = base + Vector3(-4.0, 0.0, 2.0)
			av.refresh(a)
			av.target = base + Vector3(-4.0 - (vi % 3) * 1.6, 0.0, 2.5 + int(vi / 3) * 3.0)  # each in a place of its own
			vi += 1
	for id in _animal_views.keys():
		if not seen.has(id):
			var gone: AnimalView = _animal_views[id]
			_animal_views.erase(id)
			gone.queue_free()


## Somewhere in the valley's herd on the summer pasture (step 53): round where it grazed today.
func _herd_point(jitter: Vector3) -> Vector3:
	var h: Dictionary = sim.Pasture.herd_at(sim)
	return Vector3(float(h.get("x", 0.0)), 0.0, float(h.get("z", 0.0))) + jitter * 36.0


## A cow giving milk (she comes down from the pasture each evening to be milked).
func _in_milk(a: Dictionary) -> bool:
	return str(a.get("role", "")) != "calf" and a.has("calved") and sim.cow_lactation(a) > 0.0


func _building_of(type_id: String) -> Node3D:
	for b in sim.buildings:
		if str(b.get("type", "")) == type_id and str(b.get("status", "")) == "complete":
			return _building_views.get(str(b["id"]))
	return null


var _woods_cache := Vector3.INF

## A patch of standing trees a little way from the house, for the pigs.
func _pig_woods() -> Vector3:
	if _woods_cache != Vector3.INF:
		return _woods_cache
	var best := homestead_position + Vector3(0, 0, -30)
	var best_d := INF
	for p in _tree_positions:
		var d := p.distance_to(homestead_position)
		if d > 25.0 and d < best_d and absf(p.x - creek_x(p.z)) > 8.0:
			best_d = d
			best = p
	_woods_cache = best + Vector3(2.0, 0, 2.0)
	return _woods_cache


# --- Land claims ----------------------------------------------------------------

func _sync_claims() -> void:
	if sim.clock == null or _claims_root == null or terrain == null:
		return
	var seen := {}
	for c in sim.claims:
		var id := str(c.get("id", ""))
		seen[id] = true
		var v: ClaimView = _claim_views.get(id)
		if v == null:
			v = ClaimView.new()
			v.ground = terrain.height
			_claims_root.add_child(v)
			_claim_views[id] = v
		v.visible = not _claim_edit or str(c.get("holder", "")) != sim.household.id
		var kind := str(c.get("status", "claimed"))
		if str(c.get("holder", "")) != sim.household.id:
			kind = "other_" + kind
		v.show_claim(Simulation.claim_corners(c), kind, str(c.get("corners", "")), show_bounds)
	# Rights of way across claims (step 30).
	for e in sim.easements:
		if str(e.get("status", "")) != "active":
			continue
		var eid := str(e.get("id", ""))
		seen[eid] = true
		var ev: ClaimView = _claim_views.get(eid)
		if ev == null:
			ev = ClaimView.new()
			ev.ground = terrain.height
			_claims_root.add_child(ev)
			_claim_views[eid] = ev
		ev.show_claim(Simulation.claim_corners(e), "easement", "", show_bounds)
	# The summer pasture's edge (step 53).
	if sim.Pasture.agreed(sim):
		seen["pasture"] = true
		var pv: ClaimView = _claim_views.get("pasture")
		if pv == null:
			pv = ClaimView.new()
			pv.ground = terrain.height
			_claims_root.add_child(pv)
			_claim_views["pasture"] = pv
		pv.show_segments(sim.Pasture.edges(sim), "pasture", show_bounds)
	# The township's lots not yet taken up, and the school site (step 37).
	for l in sim.township.get("lots", []):
		if str(l.get("taken_by", "")) != "":
			continue
		var lid := "plat_" + str(l["id"])
		seen[lid] = true
		var lv: ClaimView = _claim_views.get(lid)
		if lv == null:
			lv = ClaimView.new()
			lv.ground = terrain.height
			_claims_root.add_child(lv)
			_claim_views[lid] = lv
		lv.show_claim(Simulation.claim_corners(l), "plat_school" if str(l["tier"]) == "school" else "plat", "", show_bounds)
	for id in _claim_views.keys():
		if not seen.has(id):
			_claim_views[id].queue_free()
			_claim_views.erase(id)


func _start_claim_edit() -> void:
	_cancel_placing()
	_claim_edit = true
	_claim_anchor = null
	_claim_rot = float(sim.my_claim().get("rotation_y_degrees", 0.0))
	if _claim_preview == null:
		_claim_preview = ClaimView.new()
		_claim_preview.ground = terrain.height
		add_child(_claim_preview)
	_claim_preview.visible = false
	if _rig:
		_rig.thumb_wheel_rotates = false
	_sync_claims()
	_hud.set_claim_editing(true, "Click one corner of the claim.", "", "")


func _end_claim_edit() -> void:
	if not _claim_edit:
		return
	_claim_edit = false
	_claim_anchor = null
	if _claim_preview:
		_claim_preview.visible = false
	if _rig:
		_rig.thumb_wheel_rotates = true
	_hud.set_claim_editing(false, "", "", "")
	_sync_claims()


func _claim_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				var hit = _mouse_ground(mb.position)
				if hit == null:
					return true
				if _claim_anchor == null:
					_claim_anchor = hit
				elif _claim_reason == "" and not _claim_rect.is_empty():
					var r := _claim_rect
					_end_claim_edit()
					sim.set_claim(float(r["x"]), float(r["z"]), float(r["width"]), float(r["depth"]), float(r["rotation_y_degrees"]))
				return true
			MOUSE_BUTTON_RIGHT:
				_end_claim_edit()
				return true
			MOUSE_BUTTON_WHEEL_LEFT:
				_claim_rot = fposmod(_claim_rot + 5.0, 360.0)
				return true
			MOUSE_BUTTON_WHEEL_RIGHT:
				_claim_rot = fposmod(_claim_rot - 5.0, 360.0)
				return true
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_ESCAPE:
				_end_claim_edit()
				return true
			KEY_Z:
				_claim_rot = fposmod(_claim_rot + 5.0, 360.0)
				return true
			KEY_X:
				_claim_rot = fposmod(_claim_rot - 5.0, 360.0)
				return true
	return false


func _update_claim_preview() -> void:
	if not _claim_edit or _claim_anchor == null:
		return
	var hit = _mouse_ground(get_viewport().get_mouse_position())
	if hit == null:
		return
	var a: Vector3 = _claim_anchor
	var b: Vector3 = hit
	var basis := Basis(Vector3.UP, deg_to_rad(_claim_rot))
	var local: Vector3 = basis.inverse() * Vector3(b.x - a.x, 0.0, b.z - a.z)
	var center: Vector3 = a + basis * (local / 2.0)
	_claim_rect = {"x": center.x, "z": center.z, "width": absf(local.x), "depth": absf(local.z), "rotation_y_degrees": _claim_rot}
	_claim_reason = sim.why_not_claim(_claim_rect)
	_claim_preview.visible = true
	_claim_preview.show_claim(Simulation.claim_corners(_claim_rect), "ok" if _claim_reason == "" else "bad", "", true)
	var info := "%s  ·  %s of creek bank  ·  %s × %s" % [Units.q("land", sim.claim_area_m2(_claim_rect)),
		Units.q("m", sim.claim_frontage_m(_claim_rect)), Units.q("m", absf(local.x)), Units.q("m", absf(local.z))]
	_hud.set_claim_editing(true, "Click the opposite corner.", Units.render(_claim_reason), info)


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


## What's under the mouse on a pick layer (people or buildings), by its id.
func _pick(screen_pos: Vector2, layer: int, meta: String) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 600.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 << (layer - 1))
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var collider: Object = hit["collider"]
	return str(collider.get_meta(meta, "")) if collider.has_meta(meta) else ""


func _follow(person_id: String) -> void:
	if _rig and _views.has(person_id):
		_rig.follow_target = _views[person_id]


## Sun angle and sky brightness follow the simulation clock.
func _update_daylight() -> void:
	if sim == null or sim.clock == null:
		return
	var t := (float(sim.clock.hour) + sim.hour_fraction()) / 24.0
	# Behind the title screen the valley is shown under a low sun whatever the hour (a new game begins before sunrise,
	# and a title over a black valley is no title; long shadows also show the lie of the land): its own season, weather
	# and snow, in the light of eight in the morning before noon and of four in the afternoon after it. The game's own
	# sun is where it was the moment the title goes.
	if _title != null and _title.is_open():
		t = lerpf(t, (8.0 if t < 0.5 else 16.0) / 24.0, _title.blend())
	var angle := (t - 0.25) * 360.0  # 0 at 06:00, 90 at noon, 180 at 18:00
	var daylight := clampf(sin(deg_to_rad(angle)) * 3.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(-clampf(angle, 6.0, 174.0), -30.0, 0.0)
	# Weather: cloud dims the sun and greys the sky; fog and falling rain or
	# snow thicken the air; snow on the ground whitens it.
	var wtype := sim.weather_type() if sim.weather_enabled else {}
	var light := float(wtype.get("light", 1.0))
	var kind := str(sim.weather.get("type", "clear")) if sim.weather_enabled else "clear"
	_sun.light_energy = daylight * light
	# The moon rises about 50 minutes later each day: new moon with the sun,
	# full moon at sunset. Its light depends on how much of it is lit, how
	# high it is, and the cloud.
	var phase := sim.clock.moon_phase(sim.hour_fraction())
	var moon_angle := fposmod(angle - phase * 360.0, 360.0)
	var moon_up := clampf(sin(deg_to_rad(moon_angle)) * 3.0, 0.0, 1.0)
	var night := 1.0 - daylight
	var moonlight := Clock.moon_illumination(phase) * moon_up * night * light
	_moon.visible = moonlight > 0.01
	_moon.light_energy = 0.45 * moonlight
	_moon.rotation_degrees = Vector3(-clampf(moon_angle, 6.0, 174.0), 150.0, 0.0)
	_moon.shadow_opacity = clampf(moonlight * 1.2, 0.0, 0.8)
	var snow_glow := clampf(float(sim.weather.get("snow_cm", 0.0)) / 15.0, 0.0, 1.0) if sim.weather_enabled else 0.0
	_env.background_energy_multiplier = lerpf(0.09 + 0.22 * moonlight, 1.0, daylight) * lerpf(0.55, 1.0, light)
	_env.ambient_light_energy = lerpf(0.2 + 0.4 * moonlight + snow_glow * (0.06 + 0.2 * moonlight), 1.0, daylight) * lerpf(0.75, 1.0, light)
	var grey := Color(0.55, 0.57, 0.6)
	_sky_mat.sky_top_color = _sky_top.lerp(grey, 1.0 - light)
	_sky_mat.sky_horizon_color = _sky_horizon.lerp(grey.lightened(0.1), 1.0 - light)
	var fog := 0.0012
	match kind:
		"fog":
			fog = 0.035
		"rain", "snow":
			fog = 0.006
		"heavy_rain", "heavy_snow":
			fog = 0.014
	if fog <= 0.0012:
		# Looked at from further off than the valley ever was (step 61), fair-weather haze thins, or the country
		# would be lost in it. Up to the old furthest view it is exactly as it was.
		fog *= clampf(pow(VALLEY_VIEW_M / maxf(_rig.distance if _rig else 1.0, 1.0), 1.5), 0.25, 1.0)
	_env.fog_density = fog
	var snow_cover := clampf(float(sim.weather.get("snow_cm", 0.0)) / 15.0, 0.0, 1.0) if sim.weather_enabled else 0.0
	if _terrain_view:
		_terrain_view.set_snow(snow_cover)
	if _water_view:
		_water_view.show_level(float(sim.creek.get("stage", 0.3)), bool(sim.creek.get("frozen", false)))
	if _country_view and _country_view.visible:
		_country_view.set_snow(snow_cover)
		_country_view.show_level(float(sim.creek.get("stage", 0.3)), bool(sim.creek.get("frozen", false)))
	if _paths:
		_paths.set_snow(snow_cover)
	if _needles_mat:
		_needles_mat.albedo_color = NEEDLES.lerp(SNOW, snow_cover * 0.45)
	_sun.shadow_opacity = clampf(light * 1.4 - 0.4, 0.15, 1.0)
	if _weather_view and kind != _shown_weather:
		_shown_weather = kind
		_weather_view.set_weather(kind)


## X position of the creek's centre line at a given z.
func creek_x(z: float) -> float:
	return terrain.creek_x(z)


## Inside the active zone, at least margin metres from its edge.
func _in_zone(p: Vector3, margin: float) -> bool:
	return p.x >= origin.x + margin and p.z >= origin.z + margin \
		and p.x <= origin.x + zone_size - margin and p.z <= origin.z + zone_size - margin


func _material(color: Color, roughness := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _build_environment() -> void:
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_top = _sky_mat.sky_top_color
	_sky_horizon = _sky_mat.sky_horizon_color
	sky.sky_material = _sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.0012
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
	# The moon: a faint, cool light that follows its phase across the night sky.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.72, 0.8, 1.0)
	moon.light_energy = 0.0
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 150.0
	moon.light_angular_distance = 0.6
	add_child(moon)
	_moon = moon


func _build_terrain() -> void:
	_terrain_view = TerrainView.new()
	_terrain_view.name = "Terrain"
	add_child(_terrain_view)
	_terrain_view.build(terrain)


## The furthest the view could draw back when the valley was all there was to see (and still is, with the land
## round it not drawn).
const VALLEY_VIEW_M := 460.0
const COUNTRY_VIEW_M := 950.0


## The land round the valley (step 61): drawn once, from the terrain the simulation shares.
func _build_country() -> void:
	Units.load_preference()
	var cfg := ConfigFile.new()
	if cfg.load(Units.SETTINGS_PATH) == OK:
		draw_country = bool(cfg.get_value("display", "country", true))
	if not terrain.country_on:
		draw_country = false
		return
	_country_view = CountryView.new()
	_country_view.name = "Country"
	add_child(_country_view)
	_country_view.build(terrain, (sim.region.get("country", {}) as Dictionary).get("woods", {}), _needles_mat)
	_country_view.visible = draw_country


## How far the view may go: over the country when it is drawn, else the valley as before.
func _set_view_bounds() -> void:
	if _rig == null:
		return
	if draw_country and terrain.country_on:
		_rig.world_min = terrain.country_min + Vector2(60.0, 60.0)
		_rig.world_max = terrain.country_max - Vector2(60.0, 60.0)
		_rig.max_distance = COUNTRY_VIEW_M
		_rig.camera().far = 5000.0
	else:
		_rig.world_min = Vector2(origin.x, origin.z)
		_rig.world_max = Vector2(origin.x + zone_size, origin.z + zone_size)
		_rig.max_distance = clampf(zone_size * 0.6, 220.0, 480.0)
		_rig.camera().far = 2000.0
		_rig.distance = minf(_rig.distance, _rig.max_distance)
		_rig.position.x = clampf(_rig.position.x, _rig.world_min.x, _rig.world_max.x)
		_rig.position.z = clampf(_rig.position.z, _rig.world_min.y, _rig.world_max.y)


## The Game section's box: draw the land round the valley, or not. Kept in the settings file, with the units.
func set_draw_country(on: bool) -> void:
	draw_country = on and terrain.country_on
	if _country_view:
		_country_view.visible = draw_country
	_set_view_bounds()
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	cfg.set_value("display", "country", on)
	cfg.save(Units.SETTINGS_PATH)


## The road beyond the valley's edge: drawn once the valley's own is cut (country.gd says where it runs).
## A cairn at each site of the country that somebody from the valley has stood on, and a surveyor's stake beside it
## once it is measured (step 62). Only for sites in the eight squares; nothing marks one that is only heard of.
func _sync_site_marks() -> void:
	if _country_view == null:
		return
	var marks: Array = []
	var key := ""
	for s in sim.Finding.known(sim, "seen"):
		if s.has("place"):
			continue
		var at: Vector2 = sim.Finding.position(sim, s)
		var lvl: String = sim.Finding.level(sim, str(s["id"]))
		# (beside the creek, not in it: a site on the creek has its cairn on the bank)
		if bool(s.get("on_creek", false)) or sim.terrain.distance_to_creek(at.x, at.y) < sim.terrain.channel_half_width + 3.0:
			at.x = sim.terrain.creek_x(at.y) + sim.terrain.channel_half_width + 4.0
		marks.append({"x": at.x, "z": at.y, "measured": lvl == "measured"})
		key += "%s:%s," % [str(s["id"]), lvl]
	# A stake where each piece of the meadows below was marked, where they go to whoever stakes them (step 63).
	for st in sim.Meadows.stake_marks(sim):
		marks.append({"x": float(st["x"]), "z": float(st["z"]), "piece": true})
		key += "p%.0f,%.0f;" % [float(st["x"]), float(st["z"])]
	_country_view.show_marks(marks, key)


func _sync_far_road() -> void:
	if _country_view == null:
		return
	var road: Array = sim.Country.valley_road(sim)
	var key := "" if road.is_empty() else "%d-%s-%s" % [road.size(), str(road[0]), str(road[-1])]
	if key == _country_view._road_key:
		return
	_country_view.show_road(sim.Country.far_road(sim), key)


## Measures what the land round the valley costs to draw, from where the view now is: so many seconds with it
## hidden and so many with it shown, the frame rate let run free for the while. For the Game section's button.
func measure_drawing(seconds := 3.0) -> void:
	if _measuring or _country_view == null:
		return
	_measuring = true
	var was_shown := _country_view.visible
	var vsync := DisplayServer.window_get_vsync_mode()
	var cap := Engine.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var result := {"seconds": seconds}
	for shown in [false, true]:
		_country_view.visible = shown
		for i in 12:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var frames := 0
		while Time.get_ticks_usec() - t0 < int(seconds * 1e6):
			await get_tree().process_frame
			frames += 1
		var took := float(Time.get_ticks_usec() - t0) / 1e6
		var info := {"frames": frames, "ms": 1000.0 * took / maxf(frames, 1.0), "fps": float(frames) / maxf(took, 0.001),
			"draws": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
			"triangles": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))}
		result["with" if shown else "without"] = info
	_country_view.visible = was_shown
	DisplayServer.window_set_vsync_mode(vsync)
	Engine.max_fps = cap
	_measuring = false
	drawing_measured.emit(result)


func _build_creek() -> void:
	_water_view = WaterView.new()
	_water_view.name = "Creek"
	add_child(_water_view)
	_water_view.setup(terrain)
	_water_view.show_level(float(sim.creek.get("stage", 0.3)), bool(sim.creek.get("frozen", false)))


## For scattering trees and rocks: away from the creek and from the original
## homestead's spot (fixed, from the world data, so the layout never depends on
## where the family lives now; saves refer to trees and rocks by number).
func _is_clear(pos: Vector3, creek_margin: float, house_margin: float) -> bool:
	if terrain.distance_to_creek(pos.x, pos.z) < terrain.channel_half_width + creek_margin:
		return false
	return Vector2(pos.x, pos.z).distance_to(Vector2(_first_home.x, _first_home.z)) > house_margin


## A random point in the original 256 m valley (the first scatter keeps its old layout).
func _random_ground_point() -> Vector3:
	return _original_origin + Vector3(rng.randf_range(2.0, _original_size - 2.0), 0.0, rng.randf_range(2.0, _original_size - 2.0))


func _in_original_area(p: Vector3) -> bool:
	return p.x >= _original_origin.x and p.z >= _original_origin.z \
		and p.x <= _original_origin.x + _original_size and p.z <= _original_origin.z + _original_size


## Forest and field rocks in the land beyond the original valley. Their own
## random sequence, so the original trees and rocks are untouched.
func _scatter_extra_land() -> void:
	if zone_size <= _original_size + 1.0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = WORLD_SEED + 101
	var first := _tree_positions.size()
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 3.0
	trunk_mesh.radial_segments = 8
	trunk_mm.mesh = trunk_mesh
	var crown_mm := MultiMesh.new()
	crown_mm.transform_format = MultiMesh.TRANSFORM_3D
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.0
	crown_mesh.bottom_radius = 1.9
	crown_mesh.height = 5.5
	crown_mesh.radial_segments = 10
	crown_mm.mesh = crown_mesh
	var xforms: Array[Transform3D] = []
	var attempts := 0
	while xforms.size() < EXTRA_TREE_COUNT and attempts < EXTRA_TREE_COUNT * 20:
		attempts += 1
		var pos := origin + Vector3(r.randf_range(2.0, zone_size - 2.0), 0.0, r.randf_range(2.0, zone_size - 2.0))
		if _in_original_area(pos) or not _is_clear(pos, 4.0, 14.0):
			continue
		pos.y = terrain.height(pos.x, pos.z)
		var s := r.randf_range(0.7, 1.35)
		var basis := Basis(Vector3.UP, r.randf_range(0.0, TAU)).scaled(Vector3(s, s * r.randf_range(0.9, 1.2), s))
		xforms.append(Transform3D(basis, pos))
		_tree_positions.append(pos)
		_tree_nodes.append(null)
	trunk_mm.instance_count = xforms.size()
	crown_mm.instance_count = xforms.size()
	for i in xforms.size():
		trunk_mm.set_instance_transform(i, xforms[i] * Transform3D(Basis(), Vector3(0, 1.5, 0)))
		crown_mm.set_instance_transform(i, xforms[i] * Transform3D(Basis(), Vector3(0, 5.5, 0)))
	_extra_tree_xforms = xforms
	_extra_trunks = trunk_mm
	_extra_crowns = crown_mm
	var trunks := MultiMeshInstance3D.new()
	trunks.name = "ExtraTrunks"
	trunks.multimesh = trunk_mm
	trunks.material_override = _material(Color(0.33, 0.23, 0.14))
	add_child(trunks)
	var crowns := MultiMeshInstance3D.new()
	crowns.name = "ExtraCrowns"
	crowns.multimesh = crown_mm
	crowns.material_override = _needles_mat
	add_child(crowns)
	_extra_first_index = first
	# Field rocks.
	var rocks := get_node_or_null("Rocks")
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 4
	var stone := _material(Color(0.5, 0.5, 0.47))
	var placed := 0
	attempts = 0
	while placed < EXTRA_ROCK_COUNT and attempts < EXTRA_ROCK_COUNT * 20:
		attempts += 1
		var pos := origin + Vector3(r.randf_range(2.0, zone_size - 2.0), 0.0, r.randf_range(2.0, zone_size - 2.0))
		if _in_original_area(pos) or not _is_clear(pos, 0.5, 8.0):
			continue
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.material_override = stone
		rock.position = Vector3(pos.x, terrain.height(pos.x, pos.z) + 0.15, pos.z)
		rock.rotation.y = r.randf_range(0.0, TAU)
		rock.scale = Vector3(r.randf_range(0.4, 1.6), r.randf_range(0.3, 0.8), r.randf_range(0.4, 1.6))
		if rocks:
			rocks.add_child(rock)
		else:
			add_child(rock)
		_rock_spots.append({"pos": rock.position, "r": maxf(rock.scale.x, rock.scale.z)})
		_rock_nodes.append(rock)
		_rock_scales.append(rock.scale)
		placed += 1


var _extra_first_index := 1 << 30
var _first_home := WorldData.vec3(WorldData.load_json("res://data/world/building_000001.json").get("position", {}))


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
	var needles := _material(NEEDLES)
	_needles_mat = needles

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 20:
		attempts += 1
		var pos := _random_ground_point()
		if not _is_clear(pos, 4.0, 14.0):
			continue
		var tree := Node3D.new()
		pos.y = terrain.height(pos.x, pos.z)
		tree.position = pos
		_tree_positions.append(pos)
		_tree_nodes.append(tree)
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
		rock.position = Vector3(pos.x, terrain.height(pos.x, pos.z) + 0.15, pos.z)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		rock.scale = Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.3, 0.8), rng.randf_range(0.4, 1.6))
		rocks.add_child(rock)
		_rock_spots.append({"pos": rock.position, "r": maxf(rock.scale.x, rock.scale.z)})
		_rock_nodes.append(rock)
		_rock_scales.append(rock.scale)
		placed += 1


## The strip a land deal is about, drawn on the ground in green while the window is open.
var _land_preview_view: ClaimView


func _show_land_preview(corners: Array) -> void:
	if _land_preview_view == null:
		_land_preview_view = ClaimView.new()
		_land_preview_view.ground = terrain.height
		_claims_root.add_child(_land_preview_view)
	_land_preview_view.visible = not corners.is_empty()
	if not corners.is_empty():
		_land_preview_view.show_claim(corners, "ok", "", true)


# --- On the road (step 31) -----------------------------------------------------------------

var _road_views := {}  # id -> TravellerView
var _ford_node: Node3D


func _sync_road() -> void:
	if _people_root == null or sim.clock == null or terrain == null:
		return
	var seen := {}
	for t in sim.Roads.Traffic.on_road(sim):
		var id := str(t["id"])
		seen[id] = true
		var v = _road_views.get(id)
		if v == null or not is_instance_valid(v):
			v = TravellerView.new()
			v.ground = terrain.height
			_people_root.add_child(v)
			v.setup(str(t["kind"]), str(t["label"]))
			_road_views[id] = v
		var p: Vector2 = t["pos"]
		v.set_place(p.x, p.y, float(t.get("dir", 0.0)))
	for id in _road_views.keys():
		if not seen.has(id):
			if is_instance_valid(_road_views[id]):
				_road_views[id].queue_free()
			_road_views.erase(id)
	_sync_ford()


## The ford: a line of flat stones across the creek where the road crosses.
func _sync_ford() -> void:
	var r: Dictionary = sim.Roads.Traffic.open_trail(sim)
	if r.is_empty() or not r.has("ford"):
		if _ford_node:
			_ford_node.queue_free()
			_ford_node = null
		return
	if _ford_node != null:
		return
	_ford_node = Node3D.new()
	_ford_node.name = "Ford"
	add_child(_ford_node)
	var f: Dictionary = r["ford"]
	var z := float(f["z"])
	var cx: float = sim.terrain.creek_x(z)
	var w: float = sim.terrain.channel_half_width + 2.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.6, 0.55)
	var x := cx - w
	var k := 0
	while x <= cx + w:
		for dz in [-1.2, 0.0, 1.2]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.9, 0.25, 0.9)
			mi.mesh = bm
			mi.material_override = mat
			var y: float = maxf(terrain.height(x, z + dz), sim.terrain.bed(z) + 0.15)
			mi.position = Vector3(x + float(k % 2) * 0.3, y + 0.1, z + dz)
			_ford_node.add_child(mi)
		x += 1.1
		k += 1
