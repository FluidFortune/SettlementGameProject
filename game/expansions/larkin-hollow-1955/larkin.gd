extends Node3D
## Larkin Hollow, October 1955: the expansion-pack prototype (owner, 5 Dec 2026).
##
## A scene of its own, started on its own; it never loads, saves or touches the 1827 game.
## Its save is user://larkin_1955.json.
##
## The town is kept as records (roads, buildings, lots with their construction stage), generated
## once from the pack's data files and then saved, so later builds can add to it: a freeway, zones,
## new streets. Everything is drawn from the records; what changes is drawn again.
##
## Cedar Heights builds itself out: crews work lot by lot, stage by stage, in working hours on
## weekdays, and families move into finished houses. Nothing appears all at once.

const Rig = preload("res://expansions/larkin-hollow-1955/larkin_rig.gd")
const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")
const Build = preload("res://expansions/larkin-hollow-1955/larkin_build.gd")
const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")
const Traffic = preload("res://expansions/larkin-hollow-1955/larkin_traffic.gd")
const Mono = preload("res://expansions/larkin-hollow-1955/larkin_monorail.gd")
const Works = preload("res://expansions/larkin-hollow-1955/larkin_works.gd")
const Terrain = preload("res://scripts/simulation/terrain.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const DIR := "res://expansions/larkin-hollow-1955/"
const SAVE_PATH := "user://larkin_1955.json"
const SAVE_VERSION := 1
const X0 := -1024.0
const Z0 := -1024.0
const SPAN := 2304.0
const GRID := 8.0  # terrain vertex spacing
const CELL := 4.0  # occupancy cells (roads, buildings)
const STOREY := 3.4
## Game minutes per real second at each speed (0 = paused).
const SPEEDS := [0.0, 1.0, 10.0, 60.0, 360.0, 1440.0]
const SPEED_NAMES := ["paused", "1 min/s", "10 min/s", "1 hour/s", "6 hours/s", "1 day/s"]
## Working days per construction stage (surveyed -> graded -> foundation -> framed -> roofed -> finished).
const STAGE_DAYS := [2.0, 3.0, 6.0, 4.0, 10.0]
const CREWS := 8
const CREW_SIZE := 4

const PALETTE := {
	"limestone": Color(0.82, 0.79, 0.7), "slate_roof": Color(0.3, 0.32, 0.36), "brick": Color(0.6, 0.3, 0.23),
	"granite": Color(0.62, 0.62, 0.64), "painted_wood": Color(0.86, 0.82, 0.7), "neon_sign": Color(1.0, 0.3, 0.45),
	"stucco": Color(0.9, 0.85, 0.72), "marquee": Color(1.0, 0.85, 0.4), "chrome": Color(0.8, 0.82, 0.86),
	"red_tile": Color(0.7, 0.2, 0.18), "white_clapboard": Color(0.95, 0.95, 0.93), "white_enamel": Color(0.95, 0.95, 0.95),
	"red_trim": Color(0.75, 0.12, 0.12), "corrugated_metal": Color(0.55, 0.57, 0.58), "concrete": Color(0.76, 0.75, 0.71),
	"white_screen": Color(0.95, 0.95, 0.95), "steel": Color(0.62, 0.65, 0.68), "trailer": Color(0.9, 0.9, 0.85),
	"billboard": Color(0.95, 0.8, 0.3), "pastel_stucco": Color(0.75, 0.88, 0.85), "stone_steps": Color(0.7, 0.7, 0.68),
}
const CAR_COLORS := {
	"sea_green": Color(0.45, 0.7, 0.62), "cream": Color(0.93, 0.9, 0.78), "two_tone_red": Color(0.7, 0.15, 0.15),
	"turquoise": Color(0.3, 0.75, 0.75), "black": Color(0.08, 0.08, 0.09), "yellow": Color(0.92, 0.8, 0.25),
	"wood_panel": Color(0.55, 0.38, 0.22), "tan": Color(0.78, 0.7, 0.55), "faded_blue": Color(0.45, 0.55, 0.7),
	"farm_red": Color(0.65, 0.2, 0.15), "white": Color(0.95, 0.95, 0.95), "dairy_blue": Color(0.4, 0.55, 0.8),
	"black_and_white": Color(0.12, 0.12, 0.13), "cream_and_green": Color(0.6, 0.75, 0.55), "red": Color(0.8, 0.1, 0.1),
	"green": Color(0.25, 0.5, 0.25), "orange": Color(0.9, 0.5, 0.15), "boxcar_red": Color(0.5, 0.18, 0.12),
}
const HOUSE_COLORS := [Color(0.72, 0.86, 0.78), Color(0.9, 0.76, 0.76), Color(0.93, 0.88, 0.66), Color(0.7, 0.8, 0.9),
	Color(0.94, 0.94, 0.9), Color(0.66, 0.72, 0.6), Color(0.8, 0.72, 0.58), Color(0.6, 0.66, 0.72)]
const OLD_HOUSE_COLORS := [Color(0.94, 0.94, 0.9), Color(0.93, 0.88, 0.7), Color(0.7, 0.74, 0.64), Color(0.6, 0.32, 0.25),
	Color(0.8, 0.78, 0.7), Color(0.62, 0.68, 0.74)]
const ROOF_COLORS := [Color(0.3, 0.3, 0.32), Color(0.42, 0.32, 0.26), Color(0.35, 0.4, 0.38), Color(0.5, 0.46, 0.42)]
const AUTUMN := [Color(0.85, 0.45, 0.12), Color(0.78, 0.2, 0.1), Color(0.9, 0.7, 0.2), Color(0.45, 0.55, 0.22)]
const ROAD_COLORS := {"arterial": Color(0.28, 0.28, 0.29), "street": Color(0.32, 0.32, 0.33), "highway": Color(0.27, 0.27, 0.28),
	"country": Color(0.34, 0.33, 0.32), "gravel": Color(0.66, 0.6, 0.48), "rail": Color(0.42, 0.38, 0.34),
	"boulevard": Color(0.27, 0.27, 0.28), "backroad": Color(0.55, 0.5, 0.42), "frontage": Color(0.33, 0.33, 0.34)}
const HELP := ("Camera: scroll to zoom · thumb wheel or Q/E to turn · right-drag to orbit · wheel-press drag to pan · W/A/S/D to move · R/F to tilt · O for the whole town\n"
	+ "V (or Enter): drive the Kettle — W/↑ go, S/↓ brake and reverse, A/D or ←/→ steer; up a ramp and along the freeway if you like; V again to park\n"
	+ "G: walk as Jonah, Dr. Finch follows (Shift to hurry)    T: try the dial (stopped, in or beside the Kettle)\n"
	+ "B: build — roads, boulevards, a freeway and its ramps, zones, (if you switch the option on) a monorail; take down, renovate or rebuild a building, or put up a house, a shop or a warehouse. Click to place; Enter to finish a route or approve a plan; Esc to drop it\n"
	+ "Space: pause · 1–5: speed · F5: save · H: hide these keys. This town saves to its own file; your 1827 game is never opened.")

var save_path := SAVE_PATH
var town: Dictionary
var kit: Dictionary
var vehicles: Dictionary
var characters: Dictionary
var region: Dictionary
var creek: Terrain
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()

## The saved state.
var state := {}
## Derived each load.
var _n := 0  # terrain vertices per side
var H := PackedFloat32Array()  # terrain heights
var C := PackedColorArray()  # terrain colours
var road_cells := {}  # Vector2i -> true: ground taken by a road or a piece of work, built or only planned
var open_cells := {}  # ground under roads that are open
var clear_cells := {}  # ground cleared for building: no trees
var _recs := {}  # id -> record (roads, works, buildings)
var _paths := {}  # id -> the line a road or a piece of work follows
var _cedar: Array = []  # the Cedar Heights lots
var blocked := {}  # Vector2i -> building id
var landmarks := {}  # id -> Vector3
var _zone_mesh := {}  # zone id -> MeshInstance3D
var _dirty := {}  # zone id -> true
var _mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _walkers: Array = []
var _crews: Array = []  # {lot, nodes[], truck}
var _train: Node3D
var _train_t := -30.0
var _train_dir := 1.0
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var rig: Rig
var kettle: Node3D
var _coils: Array = []
var _coil_mat: StandardMaterial3D
var _frost: MeshInstance3D
var _frost_mat: StandardMaterial3D
var jonah: Node3D
var finch: Node3D
var mode := "free"  # free | drive | walk
var kettle_speed := 0.0
var _firing := 0.0
var _fire_result := ""
var _hud_top: Label
var _hud_right: Label
var _hud_help: Label
var _drive_btn: Button
var build_btn: Button
var hud_layer: CanvasLayer
var build: Build
var traffic: Traffic
var mono: Mono
var works: Works
var hud_stack: VBoxContainer
var streets_stale := false
var trees_stale := false
var _trees_t := 0.0
var _hud_t := 0.0
var _last_speed := 1
var _load_note := ""
var _walk_btn: Button
var _hud_msg: Label
var _msg_t := 0.0
var _save_t := 0.0
var built_ok := false


func _ready() -> void:
	town = WorldData.load_json(DIR + "town.json")
	kit = WorldData.load_json(DIR + "buildings.json")
	vehicles = WorldData.load_json(DIR + "vehicles.json")
	characters = WorldData.load_json(DIR + "characters.json")
	region = WorldData.load_json(DIR + str(town.get("region", "region_3x3.json")))
	creek = Terrain.new()
	var centre: Dictionary = (region["zones"] as Array)[0]
	for z in region["zones"]:
		if str(z["id"]) == "zone_0_0":
			centre = z
	creek.setup(centre)
	noise.seed = 1955
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.9
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.vertex_color_use_as_albedo = true
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_environment()
	_heights()
	if not _load():
		_generate()
	_tidy_loaded()
	_index_records()
	_build_terrain()
	build = Build.new()
	build.name = "Build"
	build.s = self
	add_child(build)
	traffic = Traffic.new()
	traffic.name = "TrafficNetwork"
	traffic.s = self
	add_child(traffic)
	works = Works.new()
	works.name = "Works"
	works.s = self
	add_child(works)
	works.setup()
	_build_hud()
	build.setup()
	mono = Mono.new()
	mono.name = "Monorail"
	mono.s = self
	add_child(mono)
	mono.setup()
	traffic.ensure()
	_build_static()
	_build_trees()
	for zid in _zone_ids():
		_draw_zone(zid)
	traffic.spawn(80)
	_spawn_walkers(30)
	_build_train()
	_build_kettle()
	_build_pair()
	_build_crews()
	rig = Rig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.world_min = Vector2(X0, Z0)
	rig.world_max = Vector2(X0 + SPAN, Z0 + SPAN)
	rig.max_distance = 1100.0
	rig.ground = ground
	var cam: Dictionary = state.get("cam", {})
	rig.position = Vector3(float(cam.get("x", 300.0)), 0.0, float(cam.get("z", 170.0)))
	rig.yaw_deg = float(cam.get("yaw", 35.0))
	rig.pitch_deg = float(cam.get("pitch", -32.0))
	rig.distance = float(cam.get("dist", 90.0))
	_settle_kettle()
	_set_mode(str(state.get("mode", "free")), false)
	_update_sun()
	built_ok = true
	_say(_load_note if _load_note != "" else "Larkin Hollow, October 1955. A prototype: the keys are at the foot of the screen (H hides them).")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and built_ok:
		save()


# ---------------------------------------------------------------- the land

func _heights() -> void:
	_n = int(SPAN / GRID) + 1
	H.resize(_n * _n)
	C.resize(_n * _n)
	for j in _n:
		for i in _n:
			var x := X0 + i * GRID
			var z := Z0 + j * GRID
			var d := creek.distance_to_creek(x, z)
			var h := clampf((d - 30.0) * 0.012, 0.0, 16.0)
			h += noise.get_noise_2d(x, z) * 2.0 * clampf((d - 20.0) / 80.0, 0.0, 1.0)
			H[j * _n + i] = h
			C[j * _n + i] = _district_color(x, z)


func ground(x: float, z: float) -> float:
	var fx := clampf((x - X0) / GRID, 0.0, _n - 1.001)
	var fz := clampf((z - Z0) / GRID, 0.0, _n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(H[j * _n + i], H[j * _n + i + 1], tx)
	var b := lerpf(H[(j + 1) * _n + i], H[(j + 1) * _n + i + 1], tx)
	return lerpf(a, b, tz)


func zone_of(x: float, z: float) -> String:
	var gx := clampi(floori((x + 256.0) / 768.0), -1, 1)
	var gz := clampi(floori((z + 256.0) / 768.0), -1, 1)
	return "zone_%d_%d" % [gx, gz]


func _zone_ids() -> Array:
	var out: Array = []
	for z in region["zones"]:
		out.append(str(z["id"]))
	return out


func district_name(x: float, z: float) -> String:
	return str((town["zones"] as Dictionary).get(zone_of(x, z), {}).get("name", "Larkin Hollow"))


func _district_color(x: float, z: float) -> Color:
	match str((town["zones"] as Dictionary).get(zone_of(x, z), {}).get("density", "")):
		"dense", "residential":
			return Color(0.36, 0.5, 0.27)
		"construction":
			return Color(0.55, 0.54, 0.33)
		"industrial":
			return Color(0.5, 0.5, 0.4)
		"commercial":
			return Color(0.46, 0.5, 0.31)
	return Color(0.56, 0.55, 0.33)


func _paint(r: Rect2, col: Color) -> void:
	var i0 := clampi(ceili((r.position.x - X0) / GRID), 0, _n - 1)
	var i1 := clampi(floori((r.end.x - X0) / GRID), 0, _n - 1)
	var j0 := clampi(ceili((r.position.y - Z0) / GRID), 0, _n - 1)
	var j1 := clampi(floori((r.end.y - Z0) / GRID), 0, _n - 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			C[j * _n + i] = col


## Lowers the ground in a rectangle to one level (a reservoir, a quarry).
func _sink(r: Rect2, below: float) -> float:
	var lo := INF
	var i0 := clampi(ceili((r.position.x - X0) / GRID), 0, _n - 1)
	var i1 := clampi(floori((r.end.x - X0) / GRID), 0, _n - 1)
	var j0 := clampi(ceili((r.position.y - Z0) / GRID), 0, _n - 1)
	var j1 := clampi(floori((r.end.y - Z0) / GRID), 0, _n - 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			lo = minf(lo, H[j * _n + i])
	for j in range(j0 + 1, j1):
		for i in range(i0 + 1, i1):
			H[j * _n + i] = lo - below
	return lo


func _build_terrain() -> void:
	# Static ground painting (orchards, fields, the square's lawn and the rest).
	_paint(Rect2(136, 48, 144, 160), Color(0.3, 0.5, 0.25))  # the square
	_paint(Rect2(70, 40, 66, 180), Color(0.32, 0.5, 0.26))  # the creek park
	_paint(Rect2(-1000, -1000, 700, 700), Color(0.42, 0.52, 0.28))  # orchard grass
	_paint(Rect2(1100, 290, 160, 160), Color(0.55, 0.52, 0.45))  # the drive-in's gravel
	_paint(Rect2(670, 380, 100, 60), Color(0.3, 0.56, 0.26))  # the football field
	for k in 9:  # fields in the farm zone, stubble and ploughed strips
		_paint(Rect2(560 + k * 48, 560, 40, 300), Color(0.72, 0.62, 0.36) if k % 2 == 0 else Color(0.45, 0.33, 0.22))
	_paint(Rect2(560, 1060, 300, 200), Color(0.34, 0.48, 0.27))  # the cemetery
	var lvl := _sink(Rect2(900, -980, 330, 230), 3.0)
	state["reservoir_level"] = lvl
	_paint(Rect2(890, -990, 350, 250), Color(0.6, 0.58, 0.45))
	_sink(Rect2(560, -1000, 170, 130), 6.0)
	_paint(Rect2(560, -1000, 170, 130), Color(0.58, 0.57, 0.55))
	# The mesh.
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(_n * _n)
	norms.resize(_n * _n)
	for j in _n:
		for i in _n:
			var k := j * _n + i
			verts[k] = Vector3(X0 + i * GRID, H[k], Z0 + j * GRID)
			var hl := H[j * _n + maxi(i - 1, 0)]
			var hr := H[j * _n + mini(i + 1, _n - 1)]
			var hd := H[maxi(j - 1, 0) * _n + i]
			var hu := H[mini(j + 1, _n - 1) * _n + i]
			norms[k] = Vector3(hl - hr, 2.0 * GRID, hd - hu).normalized()
	var idx := PackedInt32Array()
	idx.resize((_n - 1) * (_n - 1) * 6)
	var p := 0
	for j in _n - 1:
		for i in _n - 1:
			var a := j * _n + i
			idx[p] = a; idx[p + 1] = a + 1; idx[p + 2] = a + _n + 1
			idx[p + 3] = a; idx[p + 4] = a + _n + 1; idx[p + 5] = a + _n
			p += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = m
	mi.material_override = _mat
	add_child(mi)


# ---------------------------------------------------------------- generating the town

## A new road along a line (two points for a straight one). It is open unless the caller says otherwise.
func add_road(title: String, kind: String, line: PackedVector2Array, w: float) -> Dictionary:
	var r := {"id": "road_%04d" % (state["roads"] as Array).size(), "name": title, "kind": kind,
		"a": [line[0].x, line[0].y], "b": [line[line.size() - 1].x, line[line.size() - 1].y], "w": w, "status": "open"}
	if line.size() > 2:
		r["pts"] = Path.to_list(line)
	state["roads"].append(r)
	_recs[str(r["id"])] = r
	_mark_road(r)
	return r


func _road(title: String, kind: String, ax: float, az: float, bx: float, bz: float, w: float) -> Dictionary:
	return add_road(title, kind, PackedVector2Array([Vector2(ax, az), Vector2(bx, bz)]), w)


## The line a road or a piece of work follows.
func path(r: Dictionary) -> PackedVector2Array:
	var id := str(r["id"])
	if not _paths.has(id):
		_paths[id] = Path.of(r)
	return _paths[id]


## The record with an id (a road, a piece of work or a building); empty if there's none.
func rec(id: String) -> Dictionary:
	return _recs.get(id, {})


func index(r: Dictionary) -> void:
	_recs[str(r["id"])] = r


## The height of a road's surface at a place: the ground, or the bridge over the creek.
func road_y(p: Vector2) -> float:
	return maxf(ground(p.x, p.y), _deck(p)) + 0.14


func _mark_road(r: Dictionary) -> void:
	mark_line(road_cells, path(r), float(r["w"]) / 2.0 + (2.5 if _has_walks(r) else 1.0))


## Marks the cells within half a width of a line of points.
func mark_line(cells: Dictionary, line: PackedVector2Array, half: float) -> void:
	for i in line.size() - 1:
		mark_band(cells, line[i], line[i + 1], half, true)


## Ground cleared for building (an entry of the saved "cleared" list): no trees there.
func mark_cleared(entry: Variant) -> void:
	if entry is Dictionary:
		mark_line(clear_cells, Path.of(entry), float(entry["half"]))
	else:
		mark_band(clear_cells, Vector2(float(entry[0]), float(entry[1])), Vector2(float(entry[2]), float(entry[3])), float(entry[4]), true)


## Marks the cells within half a width of a line (any direction).
func mark_band(cells: Dictionary, a: Vector2, b: Vector2, half: float, value: Variant) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.001)
	var side := Vector2(-dir.y, dir.x)
	var t := 0.0
	while t <= length + 0.01:
		var o := -half
		while o <= half + 0.01:
			var p := a + dir * t + side * o
			cells[Vector2i(floori(p.x / CELL), floori(p.y / CELL))] = value
			o += CELL * 0.5
		t += CELL * 0.5


func _has_walks(r: Dictionary) -> bool:
	return str(r["kind"]) in ["arterial", "street", "boulevard"]


func is_open(r: Dictionary) -> bool:
	return str(r.get("status", "open")) == "open"


func _free(center: Vector2, w: float, d: float, yaw: float, margin := 1.0) -> bool:
	var ext := _extent(w, d, yaw)
	for cj in range(floori((center.y - ext.y - margin) / CELL), floori((center.y + ext.y + margin) / CELL) + 1):
		for ci in range(floori((center.x - ext.x - margin) / CELL), floori((center.x + ext.x + margin) / CELL) + 1):
			var c := Vector2i(ci, cj)
			if road_cells.has(c) or blocked.has(c):
				return false
	if center.x < X0 + 10 or center.y < Z0 + 10 or center.x > X0 + SPAN - 10 or center.y > Z0 + SPAN - 10:
		return false
	return creek.distance_to_creek(center.x, center.y) > maxf(w, d) / 2.0 + 14.0


func _extent(w: float, d: float, yaw: float) -> Vector2:
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	return Vector2(w / 2.0 * c + d / 2.0 * s, w / 2.0 * s + d / 2.0 * c)


func _block(b: Dictionary) -> void:
	var ext := _extent(float(b["w"]), float(b["d"]), float(b["yaw"]))
	var x := float(b["x"])
	var z := float(b["z"])
	for cj in range(floori((z - ext.y) / CELL), floori((z + ext.y) / CELL) + 1):
		for ci in range(floori((x - ext.x) / CELL), floori((x + ext.x) / CELL) + 1):
			blocked[Vector2i(ci, cj)] = str(b["id"])


func _add_building(kind: String, type: String, x: float, z: float, yaw: float, w: float, d: float, h: float, extra := {}) -> Dictionary:
	var made := {"id": "b_%05d" % int(state["next_id"]), "kind": kind, "type": type, "x": snappedf(x, 0.01), "z": snappedf(z, 0.01),
		"yaw": snappedf(yaw, 0.0001), "w": w, "d": d, "h": h, "stage": 6, "prog": 0.0, "zone": zone_of(x, z)}
	state["next_id"] = int(state["next_id"]) + 1
	made.merge(extra, true)
	state["buildings"].append(made)
	_recs[str(made["id"])] = made
	_block(made)
	return made


func _spec(id: String) -> Dictionary:
	for b in kit["buildings"]:
		if str(b["id"]) == id:
			return b
	return {}


func _house_type(id: String) -> Dictionary:
	for b in kit["house_types"]:
		if str(b["id"]) == id:
			return b
	return {}


func _kit_rec(id: String, x: float, z: float, front: Vector2) -> Dictionary:
	var s := _spec(id)
	var fp: Array = s.get("footprint", [10, 10])
	var h := float(s.get("height_m", float(s.get("storeys", 1)) * STOREY))
	var pal: Array = s.get("palette", ["painted_wood"])
	return _add_building("kit", id, x, z, atan2(front.x, front.y), float(fp[0]), float(fp[1]), h,
		{"name": str(s.get("name", id)), "col": _hex(PALETTE.get(str(pal[0]), Color.WHITE)),
		"col2": _hex(PALETTE.get(str(pal[-1]), Color.GRAY))})


func _hex(c: Color) -> String:
	return c.to_html(false)


## Buildings side by side along a straight road, fronts toward it. side +1 = east/south.
func _frontage(r: Dictionary, side: int, s0: float, s1: float, specs: Array, fill := "", gap := 3.0) -> void:
	var ns := float(r["a"][0]) == float(r["b"][0])
	var line := float(r["a"][0]) if ns else float(r["a"][1])
	var set_back := float(r["w"]) / 2.0 + (2.5 if _has_walks(r) else 1.0) + CELL + 0.6
	var front := Vector2(-side, 0) if ns else Vector2(0, -side)
	var s := s0
	var queue := specs.duplicate()
	var tries := 0
	while s < s1 and tries < 400:
		tries += 1
		var id := ""
		var w := 0.0
		var d := 0.0
		if not queue.is_empty():
			id = str(queue[0])
			var fp: Array = _spec(id).get("footprint", [10, 10])
			w = float(fp[0]); d = float(fp[1])
		elif fill != "":
			w = [8.0, 10.0, 12.0, 14.0][rng.randi() % 4]; d = rng.randf_range(14.0, 22.0)
		else:
			return
		if s + w > s1:
			return
		var off := line + side * (set_back + d / 2.0)
		var c := Vector2(off, s + w / 2.0) if ns else Vector2(s + w / 2.0, off)
		if not _free(c, w, d, atan2(front.x, front.y), 0.5):
			s += 4.0
			continue
		if id != "":
			_kit_rec(id, c.x, c.y, front)
			queue.pop_front()
		else:
			var storeys := 1 + int(rng.randf() < 0.45)
			var cols := ["brick", "painted_wood", "stucco", "granite", "brick"]
			_add_building("shop", fill, c.x, c.y, atan2(front.x, front.y), w, d, storeys * STOREY,
				{"col": _hex((PALETTE[cols[rng.randi() % cols.size()]] as Color).darkened(rng.randf_range(0.0, 0.15))),
				"col2": _hex([Color(0.7, 0.15, 0.15), Color(0.15, 0.35, 0.6), Color(0.2, 0.5, 0.3), Color(0.85, 0.7, 0.2)][rng.randi() % 4])})
		s += w + gap


func _generate() -> void:
	rng.seed = 1955
	state = {"version": SAVE_VERSION, "t_min": 15.0 * 60.0, "speed": 1, "roads": [], "buildings": [], "next_id": 1,
		"kettle": {"x": 286.0, "z": 150.0, "yaw": 0.0}, "mode": "free", "goal": "", "found": [], "cleared": []}
	# The arterials, named for the founding families.
	var main_st := _road("Main Street", "arterial", 280, Z0 + 8, 280, Z0 + SPAN - 8, 18)
	var hale_w := _road("Hale Street", "arterial", X0 + 8, 128, 136, 128, 16)
	var hale_e := _road("Hale Street", "arterial", 280, 128, X0 + SPAN - 8, 128, 16)
	var court_n := _road("Court Street", "street", 136, 48, 280, 48, 12)
	var court_s := _road("Court Street", "street", 136, 208, 280, 208, 12)
	_road("Creek Street", "street", 136, 48, 136, 208, 12)
	var pratt := _road("Pratt Avenue", "arterial", X0 + 8, -640, X0 + SPAN - 8, -640, 12)
	var ashby := _road("Ashby Road", "country", X0 + 8, 896, X0 + SPAN - 8, 896, 10)
	var whitcomb := _road("Whitcomb Lane", "street", -640, Z0 + 8, -640, Z0 + SPAN - 8, 10)
	_road("Beddows Road", "country", 896, Z0 + 8, 896, Z0 + SPAN - 8, 10)
	var hwy := _road("State Highway 9", "highway", X0 + 8, 1160, X0 + SPAN - 8, 1160, 14)
	var rail := _road("The railway", "rail", X0, 1040, X0 + SPAN, 1040, 5)
	# Landmarks first, so nothing is built over them.
	_add_building("kit", "hale_cabin", 125, 87, -PI / 2.0, 6, 5, 3, {"name": "The Hale Cabin, 1824", "col": _hex(Color(0.45, 0.33, 0.22)), "col2": _hex(Color(0.35, 0.3, 0.26))})
	_add_building("tree", "old_cedar", 150, -560, 0.0, 14, 14, 26, {"name": "The Old Cedar"})
	_kit_rec("courthouse", 208, 128, Vector2(1, 0))
	_kit_rec("newsstand", 262, 66, Vector2(1, 0))
	_add_building("kit", "bandstand", 168, 172, 0.0, 9, 9, 4, {"name": "Bandstand", "col": _hex(Color(0.95, 0.95, 0.93)), "col2": _hex(Color(0.6, 0.2, 0.2))})
	_kit_rec("water_tower", -900, -820, Vector2(0, 1))
	_kit_rec("sales_office", 266, -616, Vector2(1, 0))
	_kit_rec("model_home", 262, -588, Vector2(1, 0))
	# The square's frontages.
	_frontage(court_n, -1, 140, 278, ["town_hall", "fire_station"], "shop")
	_frontage(main_st, 1, 52, 118, ["bank", "drugstore", "hardware"], "", 2.0)
	_frontage(main_st, 1, 138, 290, ["cinema", "diner_main", "barber", "five_and_dime"], "shop", 2.0)
	_frontage(court_s, 1, 140, 278, [], "shop")
	_frontage(main_st, -1, -260, 38, [], "shop")
	_frontage(main_st, 1, -260, 40, [], "shop")
	_frontage(main_st, -1, 218, 460, [], "shop")
	_frontage(main_st, 1, 300, 460, [], "shop")
	_frontage(hale_e, -1, 296, 520, [], "shop")
	_frontage(hale_e, 1, 296, 520, [], "shop")
	_frontage(hale_w, -1, -240, 60, [], "shop")
	_frontage(hale_w, 1, -240, 60, [], "shop")
	# Civic Westside, the highway strip, the depot, the fairground.
	_frontage(whitcomb, 1, -200, 140, ["library", "church", "elementary"])
	_frontage(hwy, -1, 296, 760, ["gas_station", "diner_road", "motel", "garage"])
	_frontage(hwy, 1, 300, 420, ["gas_station"])
	_frontage(rail, -1, -980, -300, ["warehouse", "grain_elevator", "depot", "warehouse"], "", 12.0)
	_frontage(ashby, -1, 960, 1240, ["fairground_hall"])
	_kit_rec("high_school", 720, 340, Vector2(0, -1))
	_kit_rec("drive_in_screen", 1180, 370, Vector2(-1, 0))
	_add_building("kit", "stadium", 720, 410, 0.0, 100, 60, 0.1, {"name": "", "col": "ffffff", "col2": "ffffff"})
	_add_building("kit", "drive_in_lot", 1170, 370, 0.0, 150, 150, 0.1, {"name": "", "col": "ffffff", "col2": "ffffff"})
	# Neighbourhoods.
	_neighbourhood(Rect2(-1016, -248, 744, 744), "street", "westside")
	_neighbourhood(Rect2(-248, -248, 320, 752), "street", "westside")
	_neighbourhood(Rect2(136, -248, 368, 200), "street", "westside")
	_neighbourhood(Rect2(136, 470, 368, 40), "street", "westside")
	_neighbourhood(Rect2(520, -248, 744, 744), "street", "eastside")
	_neighbourhood(Rect2(-248, 552, 752, 280), "street", "westside")
	_cedar_heights(pratt)
	# Farmhouses along the country roads.
	for r in [pratt, ashby, whitcomb]:
		for side: int in [-1, 1]:
			for k in 6:
				var s := rng.randf_range(-1000.0, 1250.0)
				var t := _house_type("two_storey_farmhouse")
				var fp: Array = t["footprint"]
				var ns := float(r["a"][0]) == float(r["b"][0])
				var line := float(r["a"][0]) if ns else float(r["a"][1])
				var off := line + side * (float(r["w"]) / 2.0 + 18.0)
				var c := Vector2(off, s) if ns else Vector2(s, off)
				var front := Vector2(-side, 0) if ns else Vector2(0, -side)
				var zd := str((town["zones"] as Dictionary).get(zone_of(c.x, c.y), {}).get("density", ""))
				if zd != "rural" and zd != "industrial":
					continue
				if _free(c, float(fp[0]) + 10, float(fp[1]) + 10, atan2(front.x, front.y)):
					_house_rec("two_storey_farmhouse", c, front, 6, OLD_HOUSE_COLORS)


## A grid of streets with houses on both sides of each east-west street.
func _neighbourhood(r: Rect2, kind: String, style: String) -> void:
	var rows: Array = []
	var z := snappedf(r.position.y + 56.0, 8.0)
	while z < r.end.y - 30.0:
		if not _near_road_line(z, false, r.position.x, r.end.x, 40.0):
			rows.append(_road("", kind, r.position.x, z, r.end.x, z, 10.0))
		z += 112.0
	var x := snappedf(r.position.x + 96.0, 8.0)
	while x < r.end.x - 40.0:
		if not _near_road_line(x, true, r.position.y, r.end.y, 50.0) and creek.distance_to_creek(x, r.get_center().y) > 40.0:
			_road("", kind, x, r.position.y, x, r.end.y, 10.0)
		x += 192.0
	for row in rows:
		for side: int in [-1, 1]:
			var s := float(row["a"][0]) + 6.0
			while s < float(row["b"][0]) - 10.0:
				var types := ["bungalow", "cape_cod", "bungalow"] if style == "westside" else ["ranch_house", "cape_cod", "ranch_house"]
				var t := _house_type(types[rng.randi() % types.size()])
				var fp: Array = t["footprint"]
				var c := Vector2(s + float(fp[0]) / 2.0, float(row["a"][1]) + side * (5.0 + 9.0 + float(fp[1]) / 2.0))
				if _free(c, float(fp[0]) + 4.0, float(fp[1]) + 4.0, 0.0, 0.5):
					_house_rec(str(t["id"]), c, Vector2(0, -side), 6, OLD_HOUSE_COLORS if style == "westside" else HOUSE_COLORS)
					s += float(fp[0]) + rng.randf_range(10.0, 16.0)
				else:
					s += 6.0


func _near_road_line(v: float, ns: bool, s0: float, s1: float, within: float) -> bool:
	for r in state["roads"]:
		var rns := float(r["a"][0]) == float(r["b"][0])
		if rns != ns or str(r["kind"]) == "rail" or not _axis(r):
			continue
		var line := float(r["a"][0]) if ns else float(r["a"][1])
		var lo := minf(float(r["a"][1]), float(r["b"][1])) if ns else minf(float(r["a"][0]), float(r["b"][0]))
		var hi := maxf(float(r["a"][1]), float(r["b"][1])) if ns else maxf(float(r["a"][0]), float(r["b"][0]))
		if absf(line - v) < within and hi > s0 and lo < s1:
			return true
	return false


func _house_rec(type: String, c: Vector2, front: Vector2, stage: int, colors: Array) -> Dictionary:
	var t := _house_type(type)
	var fp: Array = t["footprint"]
	return _add_building("house", type, c.x, c.y, atan2(front.x, front.y), float(fp[0]), float(fp[1]),
		float(t.get("storeys", 1)) * 2.9, {"stage": stage, "col": _hex(colors[rng.randi() % colors.size()]),
		"col2": _hex(ROOF_COLORS[rng.randi() % ROOF_COLORS.size()]), "car": _hex(CAR_COLORS.values()[rng.randi() % 12])})


## Cedar Heights Estates: gravel streets and lots at every stage of building.
func _cedar_heights(pratt: Dictionary) -> void:
	var r := Rect2(136, -1016, 368, 720)
	var rows: Array = []
	var z := r.position.y + 48.0
	while z < r.end.y - 20.0:
		if absf(z - float(pratt["a"][1])) > 40.0:
			rows.append(_road("", "gravel", r.position.x, z, r.end.x, z, 9.0))
		z += 96.0
	_road("", "gravel", 432, r.position.y, 432, r.end.y, 9.0)
	var spots: Array = []
	for row in rows:
		for side: int in [-1, 1]:
			var s := float(row["a"][0]) + 4.0
			while s < float(row["b"][0]) - 8.0:
				var type := "ranch_house" if rng.randf() < 0.65 else "split_level"
				var fp: Array = _house_type(type)["footprint"]
				var c := Vector2(s + float(fp[0]) / 2.0, float(row["a"][1]) + side * (4.5 + 10.0 + float(fp[1]) / 2.0))
				if _free(c, float(fp[0]) + 6.0, float(fp[1]) + 6.0, 0.0, 0.5):
					spots.append({"c": c, "type": type, "front": Vector2(0, -side)})
					blocked[Vector2i(floori(c.x / CELL), floori(c.y / CELL))] = "spot"
					s += float(fp[0]) + 9.0
				else:
					s += 6.0
	var entrance := Vector2(280, -640)
	spots.sort_custom(func(a, b): return (a["c"] as Vector2).distance_to(entrance) < (b["c"] as Vector2).distance_to(entrance))
	var lots := int(town.get("cedar_heights_plan", {}).get("lots", 140))
	for k in mini(lots, spots.size()):
		var sp: Dictionary = spots[k]
		var stage := 0
		if k < 45:
			stage = 6
		elif k < 55:
			stage = 5
		elif k < 85:
			stage = 1 + rng.randi() % 4
		var lot := _house_rec(str(sp["type"]), sp["c"], sp["front"], stage, HOUSE_COLORS)
		lot["kind"] = "lot"
		lot["lot"] = k + 1
		lot["prog"] = rng.randf_range(0.0, 0.8) if stage in [1, 2, 3, 4, 5] else 0.0
		lot["sell_days"] = rng.randf_range(8.0, 30.0)


## Works out again, from the records, what ground is taken and where everything is.
func _index_records() -> void:
	road_cells.clear()
	open_cells.clear()
	clear_cells.clear()
	blocked.clear()
	landmarks.clear()
	_recs.clear()
	_cedar.clear()
	for r in state["roads"]:
		_recs[str(r["id"])] = r
		_mark_road(r)
		if is_open(r):
			mark_line(open_cells, path(r), float(r["w"]) / 2.0 + (2.5 if _has_walks(r) else 1.0))
	for it in state.get("works", []):
		_recs[str(it["id"])] = it
		mark_line(road_cells, path(it), float(it["w"]) / 2.0 + 2.0)
		for band in it.get("bands", []):
			mark_line(road_cells, Path.of({"pts": band[0]}), float(band[1]))
	for l in state.get("mono_lines", []):
		_recs[str(l["id"])] = l
	for entry in state.get("cleared", []):
		mark_cleared(entry)
	var names := {"courthouse": "clock_tower", "hale_cabin": "hale_cabin", "old_cedar": "old_cedar",
		"water_tower": "water_tower", "depot": "depot", "drive_in_screen": "drive_in"}
	for b in state["buildings"]:
		_recs[str(b["id"])] = b
		_block(b)
		if str(b["kind"]) == "lot" and not b.has("estate"):
			_cedar.append(b)
		if names.has(str(b["type"])):
			landmarks[names[str(b["type"])]] = Vector3(float(b["x"]), 0.0, float(b["z"]))


## The same, after buildings have come down; crews whose lot has gone find another.
func reindex() -> void:
	_index_records()
	if not _crews.is_empty():
		_assign_crews()


## Puts right what a save from an older build lacks.
func _tidy_loaded() -> void:
	if not state.has("cleared"):
		state["cleared"] = []
	# Ramps from the 5 Dec build stopped short of the road they serve: each foot is carried on to it.
	for it in state.get("works", []):
		if str(it["role"]) != "ramp" or it.has("pts") or it.has("tidied"):
			continue
		it["tidied"] = true
		var foot := Vector2(float(it["b"][0]), float(it["b"][1]))
		var gap := 30.0
		var onto := foot
		for r in state["roads"]:
			if not is_open(r) or str(r["kind"]) not in ["arterial", "boulevard", "highway"]:
				continue
			var line := Path.of(r)
			var near := Path.nearest(line, foot)
			if near.y < gap:
				gap = near.y
				onto = Path.at(line, near.x)
		if gap > 1.0 and onto != foot:
			it["b"] = [onto.x, onto.y]


# ---------------------------------------------------------------- drawing

## A flat patch following the ground (a lot, a lawn).
func _patch(bt: Batch, ctr: Vector2, w: float, d: float, yaw: float, col: Color, lift := 0.1) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var pts: Array[Vector3] = []
	for q: Vector3 in [Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, 0, -d / 2), Vector3(w / 2, 0, d / 2), Vector3(-w / 2, 0, d / 2)]:
		var p := Vector3(ctr.x, 0, ctr.y) + bs * q
		p.y = ground(p.x, p.z) + lift
		pts.append(p)
	bt.quad(pts[0], pts[1], pts[2], pts[3], Vector3.UP, col)


func _draw_zone(zid: String) -> void:
	if _zone_mesh.has(zid):
		(_zone_mesh[zid] as Node).queue_free()
		_zone_mesh.erase(zid)
	var bt := Batch.new()
	var glow := Batch.new()
	for b in state["buildings"]:
		if str(b["zone"]) == zid:
			_draw_building(bt, glow, b)
	var root := Node3D.new()
	root.name = "Zone_" + zid
	root.add_child(bt.commit(_mat, "Buildings"))
	root.add_child(glow.commit(_glow_mat, "Lights"))
	add_child(root)
	_zone_mesh[zid] = root


func _draw_building(bt: Batch, glow: Batch, b: Dictionary) -> void:
	var x := float(b["x"])
	var z := float(b["z"])
	var yaw := float(b["yaw"])
	var w := float(b["w"])
	var d := float(b["d"])
	var h := float(b["h"])
	var col := Color.html(str(b.get("col", "cccccc")))
	var col2 := Color.html(str(b.get("col2", "666666")))
	var gy := ground(x, z)
	var cb := Vector3(x, gy, z)
	var bs := Basis(Vector3.UP, yaw)
	var fwd := bs * Vector3(0, 0, 1)  # the front
	match str(b["kind"]):
		"house", "lot":
			_draw_house(bt, b, cb, bs, fwd)
			return
		"tree":
			bt.prism(cb, 1.3, 9.0, 8, Color(0.36, 0.24, 0.16))
			bt.cone(cb + Vector3(0, 6, 0), 8.0, 22.0, 12, Color(0.12, 0.28, 0.17))
			bt.cone(cb + Vector3(0, 14, 0), 6.0, 14.0, 12, Color(0.14, 0.32, 0.19))
			return
		"shop":
			bt.box(cb - Vector3(0, 1, 0), Vector3(w, h + 1, d), yaw, col)
			bt.box(cb + Vector3(0, h, 0), Vector3(w + 0.3, 0.6, d + 0.3), yaw, col.darkened(0.25))
			bt.box(cb + fwd * (d / 2.0 + 0.9) + Vector3(0, 2.8, 0), Vector3(w * 0.9, 0.25, 1.8), yaw, col2)  # awning
			bt.box(cb + fwd * (d / 2.0 + 0.05) + Vector3(0, 0.0, 0), Vector3(w * 0.7, 2.4, 0.1), yaw, Color(0.15, 0.2, 0.24))  # window
			glow.box(cb + fwd * (d / 2.0 + 0.12) + Vector3(0, 3.4, 0), Vector3(w * 0.6, 0.7, 0.1), yaw, col2.lightened(0.35))
			return
	var t := str(b["type"])
	match t:
		"courthouse":
			bt.box(cb - Vector3(0, 1, 0), Vector3(w, h + 1, d), yaw, col)
			bt.gable(cb + Vector3(0, h, 0), w, d, 3.5, yaw, col2)
			for k in 6:  # columns
				bt.box(cb + fwd * (d / 2.0 + 1.6) + bs * Vector3(-w * 0.3 + k * w * 0.12, 0, 0), Vector3(0.8, h - 1.5, 0.8), yaw, col.lightened(0.1))
			bt.box(cb + fwd * (d / 2.0 + 1.6) + Vector3(0, h - 1.5, 0), Vector3(w * 0.75, 1.2, 3.6), yaw, col)
			bt.box(cb + Vector3(0, h, 0), Vector3(7, 26.0 - h, 7), yaw, col)
			bt.box(cb + Vector3(0, 26, 0), Vector3(7.6, 0.8, 7.6), yaw, col2)
			bt.prism(cb + Vector3(0, 26.8, 0), 2.6, 3.0, 8, col)
			bt.cone(cb + Vector3(0, 29.8, 0), 3.0, 4.5, 8, col2)
			var hrs := 2.0 + 50.0 / 60.0  # the stopped hour
			for k in 4:
				var fb := Basis(Vector3.UP, yaw + k * PI / 2.0)
				var n := fb * Vector3(0, 0, 1)
				var fc := cb + Vector3(0, 21.5, 0) + n * 3.55
				glow.box_b(fc, Vector3(3.6, 3.6, 0.1), fb, Color(0.97, 0.95, 0.85))
				for hand in [[hrs / 12.0 * TAU, 1.0], [fmod(hrs, 1.0) * TAU, 1.5]]:
					var hb := Basis(n, -float(hand[0])) * fb
					bt.box_b(fc + n * 0.1 + hb * Vector3(0, float(hand[1]) / 2.0, 0), Vector3(0.18, float(hand[1]), 0.06), hb, Color(0.1, 0.1, 0.1))
		"church":
			bt.box(cb - Vector3(0, 1, 0), Vector3(w, 7, d), yaw, col)
			bt.gable(cb + Vector3(0, 6, 0), d, w, 4.0, yaw + PI / 2.0, Color(0.35, 0.35, 0.38))
			bt.box(cb + fwd * (d / 2.0 - 2.0), Vector3(3.5, 14, 3.5), yaw, col)
			bt.cone(cb + fwd * (d / 2.0 - 2.0) + Vector3(0, 14, 0), 2.4, 10, 4, col)
		"water_tower":
			for k in 4:
				var lg := bs * Vector3(-3 + 6 * (k % 2), 0, -3 + 6 * (k >> 1))
				bt.box(cb + lg, Vector3(0.5, 19, 0.5), yaw, col.darkened(0.2))
			bt.prism(cb + Vector3(0, 18, 0), 5.0, 6.0, 12, col)
			bt.cone(cb + Vector3(0, 24, 0), 5.2, 2.5, 12, col.darkened(0.15))
			glow.box(cb + Vector3(0, 26.6, 0), Vector3(0.4, 0.4, 0.4), yaw, Color(1, 0.2, 0.2))
		"grain_elevator":
			for k in 3:
				bt.prism(cb + bs * Vector3(-4.5 + k * 4.5, 0, 0), 2.6, h, 10, col)
			bt.box(cb + bs * Vector3(0, 0, -4), Vector3(5, h + 6, 4), yaw, col.darkened(0.1))
		"drive_in_screen":
			bt.box(cb, Vector3(w, h, 1.0), yaw, col)
			bt.box(cb - fwd * 1.5, Vector3(w * 0.9, h * 0.9, 1.0), yaw, Color(0.4, 0.38, 0.35))
			bt.box(cb + fwd * 70.0, Vector3(10, 3.4, 8), yaw, Color(0.9, 0.85, 0.75))
			glow.box(cb + fwd * 70.0 + Vector3(0, 3.6, 0), Vector3(6, 1.0, 0.2), yaw, Color(1.0, 0.4, 0.6))
		"drive_in_lot":
			for row in 6:
				for k in 10:
					var p := cb + bs * Vector3(-45 + k * 10, 0, -40 + row * 14)
					bt.box(p, Vector3(0.15, 1.2, 0.15), yaw, Color(0.3, 0.3, 0.3))
		"stadium":
			bt.box(cb + bs * Vector3(0, 0, -36), Vector3(90, 4, 8), yaw, Color(0.6, 0.6, 0.62))
			bt.box(cb + bs * Vector3(0, 0, 36), Vector3(90, 4, 8), yaw, Color(0.6, 0.6, 0.62))
			for k in 11:
				bt.box(cb + bs * Vector3(-45 + k * 9, 0.05, 0), Vector3(0.3, 0.06, 56), yaw, Color(0.95, 0.95, 0.95))
		"gas_station":
			bt.box(cb - fwd * 2.0, Vector3(w, 4, d * 0.6), yaw, col)
			bt.box(cb + fwd * 5.0 + Vector3(0, 4.2, 0), Vector3(w + 2, 0.5, 7), yaw, col2)
			for k in 2:
				bt.box(cb + fwd * 5.0 + bs * Vector3(-3 + 6 * k, 0, 0), Vector3(0.6, 4.2, 0.6), yaw, Color(0.9, 0.9, 0.9))
				bt.box(cb + fwd * 5.0 + bs * Vector3(-1.5 + 3 * k, 0, 0), Vector3(0.8, 1.6, 0.6), yaw, col2)
			glow.box(cb + fwd * (d / 2.0 + 3.0) + bs * Vector3(w / 2.0, 0, 0) + Vector3(0, 6.5, 0), Vector3(2.4, 2.4, 0.2), yaw, Color(1, 0.85, 0.3))
		"bandstand":
			bt.prism(cb, 4.0, 1.0, 8, col)
			for k in 8:
				var a := TAU * k / 8.0
				bt.box(cb + Vector3(cos(a) * 3.7, 1.0, sin(a) * 3.7), Vector3(0.25, 2.8, 0.25), 0.0, col)
			bt.cone(cb + Vector3(0, 3.8, 0), 4.6, 2.4, 8, col2)
		"hale_cabin":
			bt.box(cb - Vector3(0, 0.3, 0), Vector3(w, h + 0.3, d), yaw, col)
			bt.gable(cb + Vector3(0, h, 0), w, d, 2.0, yaw, col2)
			bt.box(cb + bs * Vector3(w / 2.0 - 0.6, 0, 0), Vector3(1.2, h + 2.4, 1.2), yaw, Color(0.5, 0.5, 0.48))
			bt.box(cb + fwd * (d / 2.0 + 3.0), Vector3(1.2, 1.1, 0.25), yaw, Color(0.55, 0.45, 0.25))  # the plaque
		"cinema":
			bt.box(cb - Vector3(0, 1, 0), Vector3(w, h + 1, d), yaw, col)
			bt.box(cb + fwd * (d / 2.0 + 2.0) + Vector3(0, 3.0, 0), Vector3(w, 1.6, 4.0), yaw, col2)
			glow.box(cb + fwd * (d / 2.0 + 4.05) + Vector3(0, 3.2, 0), Vector3(w * 0.9, 1.2, 0.1), yaw, Color(1.0, 0.9, 0.5))
			glow.box(cb + fwd * (d / 2.0 + 0.6) + Vector3(0, h - 1.0, 0), Vector3(1.2, 6.0, 0.3), yaw, Color(1.0, 0.3, 0.4))
		_:
			bt.box(cb - Vector3(0, 1, 0), Vector3(w, h + 1, d), yaw, col)
			bt.box(cb + Vector3(0, h, 0), Vector3(w + 0.3, 0.6, d + 0.3), yaw, col2)
			bt.box(cb + fwd * (d / 2.0 + 0.05), Vector3(minf(w * 0.3, 3.0), 2.6, 0.1), yaw, Color(0.2, 0.15, 0.12))
			if str(_spec(t).get("palette", [""])[-1]) == "neon_sign":
				glow.box(cb + fwd * (d / 2.0 + 0.2) + Vector3(0, h + 0.8, 0), Vector3(w * 0.5, 1.2, 0.2), yaw, Color(1.0, 0.35, 0.5))


func _draw_house(bt: Batch, b: Dictionary, cb: Vector3, bs: Basis, fwd: Vector3) -> void:
	var w := float(b["w"])
	var d := float(b["d"])
	var h := float(b["h"])
	var yaw := float(b["yaw"])
	var stage := int(b.get("stage", 6))
	var col := Color.html(str(b["col"]))
	var roof := Color.html(str(b["col2"]))
	var t := _house_type(str(b["type"]))
	var clay := Color(0.62, 0.45, 0.32)
	var lawn := Color(0.33, 0.55, 0.27)
	var ctr := Vector2(cb.x, cb.z) + Vector2(fwd.x, fwd.z) * 3.0
	if stage < 0:
		return
	var use := str(b.get("use", "house"))
	if use != "house" and stage >= 5:
		_patch(bt, ctr, w + 6.0, d + 10.0, yaw, Color(0.62, 0.6, 0.56) if use == "warehouse" else Color(0.7, 0.69, 0.66), 0.12)
		bt.box(cb - Vector3(0, 1, 0), Vector3(w, h + 1, d), yaw, col)
		bt.box(cb + Vector3(0, h, 0), Vector3(w + 0.3, 0.6, d + 0.3), yaw, roof)
		bt.box(cb + fwd * (d / 2.0 + 0.05), Vector3(w * (0.7 if use == "shop" else 0.3), 2.6, 0.1), yaw, Color(0.15, 0.2, 0.24))
		if use == "shop":
			bt.box(cb + fwd * (d / 2.0 + 0.9) + Vector3(0, 2.8, 0), Vector3(w * 0.9, 0.25, 1.8), yaw, roof)
		return
	if stage == 0:
		for q: Vector3 in [Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, 0, -d / 2), Vector3(w / 2, 0, d / 2), Vector3(-w / 2, 0, d / 2)]:
			var p := cb + bs * q
			p.y = ground(p.x, p.z)
			bt.box(p, Vector3(0.12, 1.0, 0.12), yaw, Color(0.95, 0.45, 0.1))
		return
	_patch(bt, ctr, w + 8.0, d + 12.0, yaw, lawn if stage == 6 else clay, 0.12)
	if stage == 1:
		return
	var floor_y := cb.y + 0.5
	bt.box(Vector3(cb.x, cb.y - 0.4, cb.z), Vector3(w, 0.9, d), yaw, Color(0.72, 0.71, 0.68))
	if stage == 2:
		return
	var top := floor_y + h
	if stage in [3, 4]:
		var wood := Color(0.86, 0.74, 0.52)
		var per := 2.0 * (w + d)
		var count := int(per / 1.6)
		for k in count:
			var s := k * 1.6
			var q: Vector3
			if s < w:
				q = Vector3(-w / 2 + s, 0, -d / 2)
			elif s < w + d:
				q = Vector3(w / 2, 0, -d / 2 + (s - w))
			elif s < 2 * w + d:
				q = Vector3(w / 2 - (s - w - d), 0, d / 2)
			else:
				q = Vector3(-w / 2, 0, d / 2 - (s - 2 * w - d))
			bt.box(Vector3(cb.x, floor_y, cb.z) + bs * q, Vector3(0.1, h, 0.1), yaw, wood)
		bt.box(Vector3(cb.x, top - 0.1, cb.z) + bs * Vector3(0, 0, -d / 2), Vector3(w, 0.15, 0.15), yaw, wood)
		bt.box(Vector3(cb.x, top - 0.1, cb.z) + bs * Vector3(0, 0, d / 2), Vector3(w, 0.15, 0.15), yaw, wood)
		bt.box(Vector3(cb.x, top - 0.1, cb.z) + bs * Vector3(-w / 2, 0, 0), Vector3(0.15, 0.15, d), yaw, wood)
		bt.box(Vector3(cb.x, top - 0.1, cb.z) + bs * Vector3(w / 2, 0, 0), Vector3(0.15, 0.15, d), yaw, wood)
		if stage == 4:
			bt.gable(Vector3(cb.x, top, cb.z), w, d, _roof_h(t, d), yaw, Color(0.6, 0.48, 0.34))
		else:
			for k in int(w / 1.2):  # rafters
				var rx := -w / 2 + 0.6 + k * 1.2
				for sgn: float in [-1.0, 1.0]:
					var rb := Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), sgn * atan2(_roof_h(t, d), d / 2.0))
					bt.box_b(Vector3(cb.x, top, cb.z) + bs * Vector3(rx, _roof_h(t, d) / 2.0, sgn * d / 4.0), Vector3(0.08, 0.12, d / 2.0 + 0.4), rb, wood)
		return
	bt.box(Vector3(cb.x, floor_y, cb.z), Vector3(w, h, d), yaw, col)
	bt.gable(Vector3(cb.x, top, cb.z), w, d, _roof_h(t, d), yaw, roof)
	bt.box(Vector3(cb.x, floor_y, cb.z) + fwd * (d / 2 + 0.03), Vector3(1.0, 2.1, 0.08), yaw, col.darkened(0.45))
	for sx: float in [-0.3, 0.3]:
		bt.box(Vector3(cb.x, floor_y + 1.0, cb.z) + fwd * (d / 2 + 0.03) + bs * Vector3(w * sx, 0, 0), Vector3(1.4, 1.2, 0.08), yaw, Color(0.2, 0.25, 0.3))
	if str(t.get("garage", "")) == "attached":
		var g := Vector3(cb.x, floor_y, cb.z) + bs * Vector3(w / 2 + 3.2, 0, d / 2 - 3.6)
		bt.box(g, Vector3(6.2, 2.7, 7.0), yaw, col.darkened(0.05))
		bt.gable(g + Vector3(0, 2.7, 0), 6.2, 7.0, 1.2, yaw, roof)
		if stage == 6:
			_car(bt, g + fwd * 7.0 - Vector3(0, 0.5, 0), yaw, Color.html(str(b.get("car", "888888"))))
	elif stage == 6 and int(str(b["id"]).hash()) % 3 == 0:
		_car(bt, Vector3(cb.x, cb.y, cb.z) + bs * Vector3(w / 2 + 2.5, 0, d / 2 + 3.0), yaw, Color.html(str(b.get("car", "888888"))))
	if str(t.get("era", "")) < "1940":
		bt.box(Vector3(cb.x, top - 1.0, cb.z) + bs * Vector3(-w / 2 + 1.2, 0, 0), Vector3(0.8, _roof_h(t, d) + 2.0, 0.8), yaw, Color(0.5, 0.3, 0.24))


func _roof_h(t: Dictionary, d: float) -> float:
	match str(t.get("roof", "gable")):
		"low_hip":
			return d * 0.18
		"steep_gable":
			return d * 0.55
	return d * 0.35


func _car(bt: Batch, at: Vector3, yaw: float, col: Color) -> void:
	bt.box(at + Vector3(0, 0.25, 0), Vector3(1.8, 0.4, 4.6), yaw, Color(0.1, 0.1, 0.1))
	bt.box(at + Vector3(0, 0.55, 0), Vector3(1.9, 0.75, 5.1), yaw, col)
	bt.box(at + Vector3(0, 1.3, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.3), Vector3(1.7, 0.62, 2.4), yaw, col.lightened(0.15))


## Roads, sidewalks, lamps, poles, the creek, bridges, the rail, the reservoir: drawn once.
var _streets: Node3D
var _trees: Node3D


func _build_static() -> void:
	if _streets:
		_streets.queue_free()
	_streets = Node3D.new()
	_streets.name = "Streets"
	add_child(_streets)
	var bt := Batch.new()
	var glow := Batch.new()
	traffic.ensure()
	for r in state["roads"]:
		if is_open(r):
			_draw_road(bt, glow, r, traffic.cuts.get(str(r["id"]), []))
	# The creek, in its 1950s stone channel.
	var z := Z0
	while z < Z0 + SPAN:
		var x0 := creek.creek_x(z)
		var x1 := creek.creek_x(z + 4.0)
		var y0 := ground(x0, z) + 0.06
		var y1 := ground(x1, z + 4.0) + 0.06
		bt.quad(Vector3(x0 - 2.5, y0, z), Vector3(x0 + 2.5, y0, z), Vector3(x1 + 2.5, y1, z + 4.0), Vector3(x1 - 2.5, y1, z + 4.0), Vector3.UP, Color(0.24, 0.38, 0.46))
		for s: float in [-1.0, 1.0]:
			bt.quad(Vector3(x0 + s * 2.5, y0, z), Vector3(x0 + s * 3.4, y0 + 0.35, z), Vector3(x1 + s * 3.4, y1 + 0.35, z + 4.0), Vector3(x1 + s * 2.5, y1, z + 4.0), Vector3.UP, Color(0.6, 0.6, 0.56))
		z += 4.0
	# A footbridge by the Hale cabin.
	var fz := 100.0
	var fx := creek.creek_x(fz)
	bt.box(Vector3(fx, ground(fx, fz) + 0.6, fz), Vector3(9, 0.25, 2.2), 0.0, Color(0.5, 0.38, 0.25))
	# The reservoir.
	var lvl := float(state.get("reservoir_level", 10.0)) - 0.4
	bt.quad(Vector3(900, lvl, -980), Vector3(1230, lvl, -980), Vector3(1230, lvl, -750), Vector3(900, lvl, -750), Vector3.UP, Color(0.22, 0.4, 0.5))
	bt.box(Vector3(1065, lvl - 2.0, -748), Vector3(330, 3.0, 4.0), 0.0, Color(0.7, 0.7, 0.66))  # the dam wall
	# The cemetery's stones and the billboard at Cedar Heights.
	for row in 14:
		for k in 24:
			var p := Vector3(580 + k * 11, 0, 1075 + row * 12)
			p.y = ground(p.x, p.z)
			bt.box(p, Vector3(0.7, 0.9, 0.25), 0.0, Color(0.7, 0.7, 0.68))
	var bb := Vector3(300, ground(300, -660), -660)
	bt.box(bb + Vector3(-3, 0, 0), Vector3(0.3, 4.5, 0.3), 0.0, Color(0.4, 0.3, 0.2))
	bt.box(bb + Vector3(3, 0, 0), Vector3(0.3, 4.5, 0.3), 0.0, Color(0.4, 0.3, 0.2))
	bt.box(bb + Vector3(0, 4.5, 0), Vector3(9, 3.5, 0.3), 0.0, Color(0.95, 0.8, 0.3))
	# Parked cars nosed in at the square.
	var crng := RandomNumberGenerator.new()
	crng.seed = 77
	for k in 30:
		var cz := 56.0 + k * 5.0
		if absf(cz - 128.0) < 12.0 or crng.randf() < 0.25:
			continue
		var cx := 280.0 - 6.6 if k % 2 == 0 else 280.0 + 6.6
		var cy := ground(cx, cz)
		_car(bt, Vector3(cx, cy + 0.12, cz), (PI / 4.0 if k % 2 == 0 else -PI * 0.75), CAR_COLORS.values()[crng.randi() % 12])
	_streets.add_child(bt.commit(_mat, "Streets"))
	_streets.add_child(glow.commit(_glow_mat, "StreetLights"))


## Is this one of the straight north-south or east-west roads the town was laid out with?
func _axis(r: Dictionary) -> bool:
	return not r.has("pts") and (float(r["a"][0]) == float(r["b"][0]) or float(r["a"][1]) == float(r["b"][1]))


func _at3(p: Vector2, normal: Vector2, off: float, y: float) -> Vector3:
	return Vector3(p.x + normal.x * off, y, p.y + normal.y * off)


## One road, along its line: the surface and, by its kind, the rails, the planted middle, the
## centre line, sidewalks, lamps and poles. `cuts` is where other roads meet it: sidewalks and
## lines stop there. A bridge wherever it crosses the creek.
func _draw_road(bt: Batch, glow: Batch, r: Dictionary, cuts: Array) -> void:
	var kind := str(r["kind"])
	var w := float(r["w"])
	var col: Color = ROAD_COLORS.get(kind, Color.GRAY)
	var st: Dictionary = Path.stations(path(r), 8.0)
	var pts: PackedVector2Array = st["p"]
	var nor: PackedVector2Array = st["n"]
	var along: PackedFloat32Array = st["s"]
	var walks := _has_walks(r)
	var post := Color(0.2, 0.28, 0.22)
	for i in pts.size() - 1:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var n0 := nor[i]
		var n1 := nor[i + 1]
		var y0 := road_y(p0)
		var y1 := road_y(p1)
		var dir := (p1 - p0).normalized()
		bt.quad(_at3(p0, n0, -w / 2, y0), _at3(p0, n0, w / 2, y0), _at3(p1, n1, w / 2, y1), _at3(p1, n1, -w / 2, y1), Vector3.UP, col)
		if kind == "rail":
			for off: float in [-0.75, 0.75]:
				bt.quad(_at3(p0, n0, off - 0.06, y0 + 0.15), _at3(p0, n0, off + 0.06, y0 + 0.15), _at3(p1, n1, off + 0.06, y1 + 0.15), _at3(p1, n1, off - 0.06, y1 + 0.15), Vector3.UP, Color(0.5, 0.5, 0.52))
			continue
		if kind == "boulevard":
			bt.quad(_at3(p0, n0, -2.5, y0 + 0.2), _at3(p0, n0, 2.5, y0 + 0.2), _at3(p1, n1, 2.5, y1 + 0.2), _at3(p1, n1, -2.5, y1 + 0.2), Vector3.UP, Color(0.3, 0.5, 0.25))
		var mid := (along[i] + along[i + 1]) / 2.0
		var at_cross := false
		for cu in cuts:
			if absf(float(cu["s"]) - mid) < float(cu["half"]) + 2.0:
				at_cross = true
				break
		if at_cross:
			continue
		if (kind == "arterial" or kind == "highway") and i % 2 == 0:
			var c0 := p0 + dir * 1.0
			var c1 := p0 + dir * minf(5.0, p0.distance_to(p1))
			bt.quad(_at3(c0, n0, -0.12, y0 + 0.02), _at3(c0, n0, 0.12, y0 + 0.02), _at3(c1, n0, 0.12, y0 + 0.02), _at3(c1, n0, -0.12, y0 + 0.02), Vector3.UP, Color(0.9, 0.78, 0.25))
		if not walks:
			continue
		for sgn: float in [-1.0, 1.0]:
			bt.quad(_at3(p0, n0, sgn * w / 2, y0 + 0.12), _at3(p0, n0, sgn * (w / 2 + 2.4), y0 + 0.12), _at3(p1, n1, sgn * (w / 2 + 2.4), y1 + 0.12), _at3(p1, n1, sgn * w / 2, y1 + 0.12), Vector3.UP, Color(0.74, 0.73, 0.69))
		var lit := kind == "boulevard" or (kind == "arterial" and str((town["zones"] as Dictionary).get(zone_of(p0.x, p0.y), {}).get("density", "")) in ["dense", "residential", "commercial", "construction"])
		if lit and i % 4 == 0:
			for sgn: float in [-1.0, 1.0]:
				var lp := p0 + n0 * sgn * (w / 2 + 1.6)
				var ly := ground(lp.x, lp.y)
				var arm := p0 + n0 * sgn * (w / 2 + 1.1)
				var head := p0 + n0 * sgn * (w / 2 + 0.6)
				bt.box(Vector3(lp.x, ly, lp.y), Vector3(0.18, 5.5, 0.18), 0.0, post)
				bt.box_b(Vector3(arm.x, ly + 5.45, arm.y), Vector3(0.12, 0.12, 1.1), Basis(Vector3.UP, atan2(n0.x, n0.y)), post)
				glow.box(Vector3(head.x, ly + 5.1, head.y), Vector3(0.5, 0.3, 0.5), 0.0, Color(1.0, 0.92, 0.7))
		elif kind == "street" and i % 5 == 0:
			var pp := p0 + n0 * (w / 2 + 3.2)
			var py := ground(pp.x, pp.y)
			bt.box(Vector3(pp.x, py, pp.y), Vector3(0.28, 9.0, 0.28), 0.0, Color(0.4, 0.3, 0.2))
			bt.box_b(Vector3(pp.x, py + 8.37, pp.y), Vector3(0.15, 0.15, 2.4), Basis(Vector3.UP, atan2(dir.x, dir.y)), Color(0.4, 0.3, 0.2))
	if kind == "rail":
		return
	for i in pts.size() - 1:
		var s0 := pts[i].x - creek.creek_x(pts[i].y)
		var s1 := pts[i + 1].x - creek.creek_x(pts[i + 1].y)
		if (s0 < 0.0) == (s1 < 0.0):
			continue
		var m := pts[i].lerp(pts[i + 1], absf(s0) / maxf(absf(s0) + absf(s1), 0.001))
		var dir := (pts[i + 1] - pts[i]).normalized()
		var y := ground(m.x, m.y) + 0.95
		for sgn: float in [-1.0, 1.0]:
			var c := m + nor[i] * sgn * (w / 2 + 0.3)
			bt.box_b(Vector3(c.x, y, c.y), Vector3(0.5, 1.1, 12.0), Basis(Vector3.UP, atan2(dir.x, dir.y)), Color(0.66, 0.65, 0.6))


## The bridges lift the road a little over the creek.
func _deck(p: Vector2) -> float:
	var d := creek.distance_to_creek(p.x, p.y)
	if d < 6.0:
		return ground(p.x, p.y) + 0.45 * (1.0 - d / 6.0)
	return -INF


func _build_trees() -> void:
	if _trees:
		_trees.queue_free()
	_trees = Node3D.new()
	_trees.name = "Trees"
	add_child(_trees)
	traffic.ensure()
	var sets := {"conifer": [], "trunk": [], "a0": [], "a1": [], "a2": [], "a3": [], "orchard": []}
	# A tree's turn and height come from where it stands, so it's the same tree each time the woods are drawn again.
	var put := func(kind: String, p: Vector3, size: float) -> void:
		var h := hash(Vector3i(roundi(p.x * 10.0), roundi(p.y * 10.0), roundi(p.z * 10.0)))
		var turned := Basis(Vector3.UP, (h % 628) / 100.0).scaled(Vector3(size, size * (0.9 + ((h >> 10) % 30) / 100.0), size))
		(sets[kind] as Array).append(Transform3D(turned, p))
	# Lots that are only surveyed keep their trees; ground cleared for roads and works has none.
	var raw := {}
	for b in state["buildings"]:
		if str(b["kind"]) == "lot" and int(b["stage"]) < 1:
			raw[str(b["id"])] = true
	var ok := func(p: Vector2, r: float) -> bool:
		for cj in range(floori((p.y - r) / CELL), floori((p.y + r) / CELL) + 1):
			for ci in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
				var key := Vector2i(ci, cj)
				if open_cells.has(key) or clear_cells.has(key) or (blocked.has(key) and not raw.has(blocked[key])):
					return false
		if p.x > 880 and p.x < 1250 and p.y > -1000 and p.y < -730:
			return false
		return creek.distance_to_creek(p.x, p.y) > 5.0
	# Woods on the high ground and along the creek outside the town. Every roll is made before a
	# tree is kept or dropped, so clearing one never moves the rest.
	var trng := RandomNumberGenerator.new()
	trng.seed = 1955
	for k in 5000:
		var p := Vector2(trng.randf_range(X0, X0 + SPAN), trng.randf_range(Z0, Z0 + SPAN))
		var rolls := [trng.randf(), trng.randf(), trng.randf(), trng.randf(), trng.randf_range(0.8, 1.4), trng.randi() % 4]
		var dens := str((town["zones"] as Dictionary).get(zone_of(p.x, p.y), {}).get("density", ""))
		var dc := creek.distance_to_creek(p.x, p.y)
		var want := (dens == "rural" and float(rolls[0]) < 0.55) or (dc < 30.0 and dens != "dense" and float(rolls[1]) < 0.9) or float(rolls[2]) < 0.04
		if dens == "construction" and p.x > 130:
			want = false
		if p.x > 540 and p.x < 1000 and p.y > 540 and p.y < 880:
			want = false
		if not want or not ok.call(p, 2.5):
			continue
		var y := ground(p.x, p.y)
		var size := float(rolls[4])
		put.call("trunk", Vector3(p.x, y, p.y), size)
		if float(rolls[3]) < 0.45:
			put.call("conifer", Vector3(p.x, y + 3.0, p.y), size)
		else:
			put.call("a%d" % int(rolls[5]), Vector3(p.x, y + 4.2 * size, p.y), size)
	# Street trees: full grown in the older neighbourhoods, young on streets built since. None where
	# another road meets the street, or on ground cleared for something else.
	for r in state["roads"]:
		if not is_open(r) or (str(r["kind"]) != "street" and str(r["name"]) != "Hale Street"):
			continue
		var srng := RandomNumberGenerator.new()
		srng.seed = hash(str(r["id"]))
		var line := path(r)
		var total := Path.length(line)
		var cuts: Array = traffic.cuts.get(str(r["id"]), [])
		var d := 6.0
		while d < total:
			var loc := Path.locate(line, d)
			var at_cross := false
			for cu in cuts:
				if absf(float(cu["s"]) - d) < float(cu["half"]) + 3.0:
					at_cross = true
			for sgn: float in [-1.0, 1.0]:
				var rolls := [srng.randf(), srng.randf_range(0.9, 1.3), srng.randi() % 4]
				var p := loc[0] + Vector2(-loc[1].y, loc[1].x) * sgn * (float(r["w"]) / 2.0 + 4.0)
				var dens := str((town["zones"] as Dictionary).get(zone_of(p.x, p.y), {}).get("density", ""))
				if at_cross or dens == "construction" or float(rolls[0]) < 0.3 or clear_cells.has(Vector2i(floori(p.x / CELL), floori(p.y / CELL))):
					continue
				var y := ground(p.x, p.y)
				var size := float(rolls[1]) * (0.45 if r.has("seq") else (1.0 if p.x < 520 else 0.55))
				put.call("trunk", Vector3(p.x, y, p.y), size)
				put.call("a%d" % int(rolls[2]), Vector3(p.x, y + 4.2 * size, p.y), size)
			d += 16.0
	var qrng := RandomNumberGenerator.new()
	qrng.seed = 7
	for k in 60:
		var p := Vector2(qrng.randf_range(142, 274), qrng.randf_range(54, 202))
		if ok.call(p, 3.0) and (absf(p.x - 208) > 24 or absf(p.y - 128) > 20):
			var y := ground(p.x, p.y)
			put.call("trunk", Vector3(p.x, y, p.y), 1.2)
			put.call("a%d" % (k % 4), Vector3(p.x, y + 5.0, p.y), 1.25)
	# Orchards in rows.
	for blk in [Rect2(-990, -990, 300, 260), Rect2(-600, -990, 250, 300), Rect2(-990, -560, 280, 230)]:
		var oz: float = blk.position.y
		while oz < blk.end.y:
			var ox: float = blk.position.x
			while ox < blk.end.x:
				var p := Vector2(ox, oz)
				if ok.call(p, 1.5):
					var y := ground(p.x, p.y)
					put.call("trunk", Vector3(p.x, y, p.y), 0.5)
					put.call("orchard", Vector3(p.x, y + 2.3, p.y), 0.6)
				ox += 7.0
			oz += 7.0
	var meshes := {}
	var trunk := CylinderMesh.new(); trunk.top_radius = 0.2; trunk.bottom_radius = 0.28; trunk.height = 4.0; trunk.radial_segments = 6
	meshes["trunk"] = [trunk, Color(0.32, 0.23, 0.15), Vector3(0, 2.0, 0)]
	var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 2.2; cone.height = 7.0; cone.radial_segments = 8
	meshes["conifer"] = [cone, Color(0.14, 0.3, 0.18), Vector3(0, 3.5, 0)]
	var ball := SphereMesh.new(); ball.radius = 2.6; ball.height = 4.6; ball.radial_segments = 8; ball.rings = 4
	for k in 4:
		meshes["a%d" % k] = [ball, AUTUMN[k], Vector3.ZERO]
	meshes["orchard"] = [ball, Color(0.5, 0.55, 0.22), Vector3.ZERO]
	for kind in sets:
		var list: Array = sets[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[kind][0]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D).translated_local(meshes[kind][2]))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trees_" + kind
		mmi.multimesh = mm
		var m := StandardMaterial3D.new()
		m.albedo_color = meshes[kind][1]
		m.roughness = 1.0
		mmi.material_override = m
		_trees.add_child(mmi)
	# Names over the landmarks and the town's buildings.
	for b in state["buildings"]:
		var nm := str(b.get("name", ""))
		if nm == "" or str(b["kind"]) not in ["kit", "tree"]:
			continue
		var lb := Label3D.new()
		lb.text = nm
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 44
		lb.pixel_size = 0.045
		lb.outline_size = 10
		lb.modulate = Color(1, 0.97, 0.85)
		lb.visibility_range_end = 420.0
		var top := float(b["h"]) + 4.0
		if str(b["type"]) == "courthouse":
			top = 38.0
		elif str(b["type"]) == "old_cedar":
			top = 34.0
		lb.position = Vector3(float(b["x"]), ground(float(b["x"]), float(b["z"])) + top, float(b["z"]))
		_trees.add_child(lb)


# ---------------------------------------------------------------- traffic

func _car_node(col: Color, long := 5.1) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.9, 0.8, long)
	body.mesh = bm
	body.position.y = 0.75
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.3
	m.roughness = 0.4
	body.material_override = m
	n.add_child(body)
	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.7, 0.62, long * 0.48)
	cab.mesh = cm
	cab.position = Vector3(0, 1.45, 0.25)
	cab.material_override = m
	n.add_child(cab)
	var under := MeshInstance3D.new()
	var um := BoxMesh.new()
	um.size = Vector3(1.8, 0.45, long - 0.6)
	under.mesh = um
	under.position.y = 0.3
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.08, 0.08, 0.08)
	under.material_override = dm
	n.add_child(under)
	return n


func _person(cloth: Color, hair: Color, size := 1.0, fluffy := false) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28 * size
	cap.height = 1.3 * size
	body.mesh = cap
	body.position.y = 0.85 * size
	var m := StandardMaterial3D.new()
	m.albedo_color = cloth
	body.material_override = m
	n.add_child(body)
	var head := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.17 * size
	sp.height = 0.34 * size
	head.mesh = sp
	head.position.y = 1.68 * size
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color(0.86, 0.7, 0.58)
	head.material_override = sk
	n.add_child(head)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = hair
	for k in (5 if fluffy else 1):
		var h := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = (0.13 if fluffy else 0.175) * size
		hs.height = hs.radius * 2.0
		h.mesh = hs
		h.position = Vector3(0, 1.76 * size, 0) + (Vector3(cos(k * 1.3) * 0.14, sin(k * 2.1) * 0.06, sin(k * 1.3) * 0.14) if fluffy else Vector3.ZERO)
		h.material_override = hm
		n.add_child(h)
	return n


func _spawn_walkers(count: int) -> void:
	var root := Node3D.new()
	root.name = "Pedestrians"
	add_child(root)
	var wrng := RandomNumberGenerator.new()
	wrng.seed = 33
	for k in count:
		var p := _person(Color.from_hsv(wrng.randf(), 0.4, wrng.randf_range(0.35, 0.8)), Color(0.25, 0.18, 0.1))
		root.add_child(p)
		_walkers.append({"node": p, "t": wrng.randf() * _loop_len(), "v": wrng.randf_range(1.1, 1.5) * (1.0 if wrng.randf() < 0.5 else -1.0)})


## The sidewalk all the way round the square.
const LOOP := [Vector2(145, 57), Vector2(271, 57), Vector2(271, 199), Vector2(145, 199)]


func _loop_len() -> float:
	return 2.0 * ((LOOP[1] as Vector2).x - (LOOP[0] as Vector2).x + (LOOP[2] as Vector2).y - (LOOP[1] as Vector2).y)


func _loop_at(t: float) -> Array:
	t = fposmod(t, _loop_len())
	for k in 4:
		var a: Vector2 = LOOP[k]
		var b: Vector2 = LOOP[(k + 1) % 4]
		var l := a.distance_to(b)
		if t <= l:
			return [a.lerp(b, t / l), (b - a).normalized()]
		t -= l
	return [LOOP[0], Vector2(1, 0)]


func _build_train() -> void:
	_train = Node3D.new()
	_train.name = "Train"
	add_child(_train)
	for k in 18:
		var car := _car_node(Color(0.08, 0.08, 0.09) if k == 0 else CAR_COLORS["boxcar_red"], 14.0)
		car.scale = Vector3(1.5, 2.0, 1.0)
		car.rotation.y = PI / 2.0
		car.position = Vector3(-k * 15.0, 0, 0)
		_train.add_child(car)


# ---------------------------------------------------------------- the pair and the Kettle

func _build_kettle() -> void:
	kettle = Node3D.new()
	kettle.name = "TheKettle"
	add_child(kettle)
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.36, 0.58, 0.5)
	copper.metallic = 0.6
	copper.roughness = 0.45
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.8, 0.62, 0.25)
	brass.metallic = 0.8
	brass.roughness = 0.3
	_coil_mat = StandardMaterial3D.new()
	_coil_mat.albedo_color = Color(0.75, 0.42, 0.22)
	_coil_mat.metallic = 0.8
	_coil_mat.roughness = 0.35
	_coil_mat.emission_enabled = true
	_coil_mat.emission = Color(0.6, 0.85, 1.0)
	_coil_mat.emission_energy_multiplier = 0.0
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.07, 0.08)
	var parts := [
		[BoxMesh, Vector3(2.0, 0.5, 5.2), Vector3(0, 0.55, 0), dark],
		[BoxMesh, Vector3(2.1, 1.6, 3.8), Vector3(0, 1.55, 0.7), copper],
		[BoxMesh, Vector3(2.1, 1.3, 1.5), Vector3(0, 1.4, -1.9), copper],
		[BoxMesh, Vector3(1.8, 0.55, 0.08), Vector3(0, 1.75, -2.66), dark],
	]
	for pdef in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pdef[1]
		mi.mesh = bm
		mi.position = pdef[2]
		mi.material_override = pdef[3]
		kettle.add_child(mi)
	var roof := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.05
	cy.bottom_radius = 1.05
	cy.height = 3.8
	roof.mesh = cy
	roof.rotation.x = PI / 2.0
	roof.position = Vector3(0, 2.2, 0.7)
	roof.scale = Vector3(1.0, 1.0, 0.55)
	roof.material_override = copper
	kettle.add_child(roof)
	for k in 3:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.45 - k * 0.08
		tm.outer_radius = 0.62 - k * 0.08
		t.mesh = tm
		t.position = Vector3(0, 2.95 + k * 0.22, 0.7)
		t.material_override = _coil_mat
		kettle.add_child(t)
		_coils.append(t)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.32
	dm.height = 0.5
	dome.mesh = dm
	dome.position = Vector3(0, 3.6, 0.7)
	dome.material_override = brass
	kettle.add_child(dome)
	for k in 4:
		var wh := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.42
		wm.bottom_radius = 0.42
		wm.height = 0.3
		wh.mesh = wm
		wh.rotation.z = PI / 2.0
		wh.position = Vector3(-1.0 + 2.0 * (k % 2), 0.42, -1.7 + 3.4 * (k >> 1))
		wh.material_override = dark
		kettle.add_child(wh)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1, 0.95, 0.75)
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sx: float in [-0.7, 0.7]:
		var hl := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.14
		hm.height = 0.28
		hl.mesh = hm
		hl.position = Vector3(sx, 1.0, -2.65)
		hl.material_override = lamp
		kettle.add_child(hl)
	var lb := Label3D.new()
	lb.text = "the Kettle"
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 36
	lb.pixel_size = 0.03
	lb.outline_size = 8
	lb.position = Vector3(0, 5.0, 0)
	kettle.add_child(lb)
	_frost = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 9.0
	fm.bottom_radius = 9.0
	fm.height = 0.05
	_frost.mesh = fm
	_frost_mat = StandardMaterial3D.new()
	_frost_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.0)
	_frost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_frost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_frost.material_override = _frost_mat
	_frost.visible = false
	add_child(_frost)
	var k: Dictionary = state.get("kettle", {})
	kettle.position = Vector3(float(k.get("x", 286.0)), 0.0, float(k.get("z", 150.0)))
	kettle.position.y = ground(kettle.position.x, kettle.position.z) + 0.15
	kettle.rotation.y = float(k.get("yaw", 0.0))


func _build_pair() -> void:
	var pair: Array = characters.get("controlled_pair", [])
	jonah = _person(Color(0.72, 0.62, 0.42), Color(0.78, 0.66, 0.4), 0.95)
	finch = _person(Color(0.95, 0.95, 0.93), Color(0.85, 0.86, 0.88), 0.98, true)
	for pr in [[jonah, 0], [finch, 1]]:
		var lb := Label3D.new()
		lb.text = str((pair[pr[1]] as Dictionary).get("name", "")) if pair.size() > int(pr[1]) else ""
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 30
		lb.pixel_size = 0.025
		lb.outline_size = 8
		lb.position.y = 2.5
		(pr[0] as Node3D).add_child(lb)
		add_child(pr[0])
	_place_pair_by_kettle()


func _place_pair_by_kettle() -> void:
	var side := kettle.global_basis * Vector3(1, 0, 0)
	for pr in [[jonah, 2.0], [finch, 3.2]]:
		var p := kettle.position + side * float(pr[1]) + kettle.global_basis * Vector3(0, 0, -0.5 + float(pr[1]) * 0.3)
		(pr[0] as Node3D).position = Vector3(p.x, ground(p.x, p.z), p.z)
		(pr[0] as Node3D).rotation.y = kettle.rotation.y


func _set_mode(m: String, say := true) -> void:
	mode = m
	jonah.visible = m != "drive" and not kettle_up()
	finch.visible = jonah.visible
	if rig:
		match m:
			"drive":
				rig.chase = kettle
				rig.behind = true
				rig.yaw_deg = rad_to_deg(kettle.rotation.y)
				rig.distance = clampf(rig.distance, 14.0, 30.0)
				rig.pitch_deg = minf(rig.pitch_deg, -16.0)
			"walk":
				rig.behind = false
				rig.chase = jonah
				rig.distance = clampf(rig.distance, 8.0, 25.0)
			_:
				rig.behind = false
				rig.chase = null
	if say:
		match m:
			"drive":
				_say("Jonah drives; Dr. Finch watches the dial. W or ↑ to go, S or ↓ to brake, A/D or ←/→ to steer. V to park.")
			"walk":
				_say("On foot. W/A/S/D or the arrows to walk (Shift to hurry). V by the Kettle to drive, G to stop.")
			_:
				_say("Free camera.")


## Is the Kettle up on a freeway or one of its ramps (too high to step out)?
func kettle_up() -> bool:
	return kettle.position.y - road_y(Vector2(kettle.position.x, kettle.position.z)) > 1.0


## After loading: back on the deck if that's where it was left.
func _settle_kettle() -> void:
	var here := Vector2(kettle.position.x, kettle.position.z)
	var top: float = build.surface(here, float((state.get("kettle", {}) as Dictionary).get("y", -INF)) + 0.5)
	kettle.position.y = maxf(road_y(here) + 0.01, top + 0.03)


## One step of driving: throttle -1..1, steer -1..1 (also used by the checks). The Kettle keeps to
## the ground, or to a freeway's deck, ramps and end pieces once it has driven up onto them.
func drive_step(dt: float, throttle: float, steer: float) -> void:
	if throttle > 0.0:
		kettle_speed = minf(kettle_speed + 6.0 * throttle * dt, 24.0)
	elif throttle < 0.0:
		kettle_speed = maxf(kettle_speed + (14.0 if kettle_speed > 0.0 else 4.0) * throttle * dt, -5.0)
	else:
		kettle_speed = move_toward(kettle_speed, 0.0, 3.0 * dt)
	kettle.rotation.y -= steer * 0.9 * clampf(kettle_speed / 6.0, -1.0, 1.0) * dt
	var fwd := Vector3(-sin(kettle.rotation.y), 0.0, -cos(kettle.rotation.y))
	var nxt := kettle.position + fwd * kettle_speed * dt
	var probe := nxt + fwd * signf(kettle_speed) * 2.6
	var here := Vector2(nxt.x, nxt.z)
	var on_ground := road_y(here) + 0.01
	var top: float = build.surface(here, kettle.position.y)
	var y := maxf(on_ground, top + 0.03)
	if not _inside(probe) or kettle.position.y - y > 1.6:
		kettle_speed = 0.0  # the edge of the map, or the edge of a deck
		return
	if y - on_ground < 2.0 and blocked.has(Vector2i(floori(probe.x / CELL), floori(probe.z / CELL))):
		kettle_speed = 0.0
		return
	# A car: the Kettle stops against it (backing away, or turning off it, is free).
	var f2 := Vector2(fwd.x, fwd.z)
	var room := traffic.room_at(here, f2, y)
	if room < 0.0 and room < traffic.room_at(Vector2(kettle.position.x, kettle.position.z), f2, kettle.position.y) - 0.001:
		kettle_speed = 0.0
		return
	var run := Vector2(nxt.x - kettle.position.x, nxt.z - kettle.position.z).length()
	if run > 0.001:
		kettle.rotation.x = lerp_angle(kettle.rotation.x, atan2(y - kettle.position.y, run) * signf(kettle_speed), minf(1.0, dt * 8.0))
	kettle.position = Vector3(nxt.x, y, nxt.z)


func _inside(p: Vector3) -> bool:
	return p.x > X0 + 4 and p.z > Z0 + 4 and p.x < X0 + SPAN - 4 and p.z < Z0 + SPAN - 4


func _walk_step(dt: float) -> void:
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): mv.y += 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): mv.y -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): mv.x += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): mv.x -= 1
	if mv != Vector2.ZERO:
		var yaw := deg_to_rad(rig.yaw_deg)
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var v := (right * mv.x + fwd * mv.y).normalized() * (6.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.6)
		var nxt := jonah.position + v * dt
		if not blocked.has(Vector2i(floori(nxt.x / CELL), floori(nxt.z / CELL))) and _inside(nxt):
			jonah.position = Vector3(nxt.x, ground(nxt.x, nxt.z), nxt.z)
			jonah.rotation.y = atan2(-v.x, -v.z)
	var to := jonah.position - finch.position
	to.y = 0
	if to.length() > 2.2:
		var step := to.normalized() * minf(to.length() - 2.0, 6.5 * dt)
		finch.position += step
		finch.position.y = ground(finch.position.x, finch.position.z)
		finch.rotation.y = atan2(-to.x, -to.z)


## The dial: the pair's errand, known only to them. It answers warmer or colder.
func try_dial() -> void:
	if _firing > 0.0:
		return
	if absf(kettle_speed) > 1.0:
		_say("'Stop first, Jonah,' says Dr. Finch.")
		return
	if mode == "walk" and jonah.position.distance_to(kettle.position) > 8.0:
		_say("The dial is in the Kettle.")
		return
	var goal := str(state.get("goal", ""))
	var found: Array = state.get("found", [])
	if goal == "" or not landmarks.has(goal):
		var left: Array = landmarks.keys().filter(func(k): return not found.has(k))
		if left.is_empty():
			_say("Dr. Finch's notebook is full. (The rest of their errand is for a later build.)")
			return
		goal = str(left[hash(str(found.size()) + "kettle") % left.size()])
		state["goal"] = goal
	var d := Vector2(kettle.position.x, kettle.position.z).distance_to(Vector2((landmarks[goal] as Vector3).x, (landmarks[goal] as Vector3).z))
	_firing = 3.0
	if d < 60.0:
		_fire_result = "found"
		found.append(goal)
		state["found"] = found
		state["goal"] = ""
	elif d < 300.0:
		_fire_result = "near"
	elif d < 900.0:
		_fire_result = "mid"
	else:
		_fire_result = "far"


func _dial_frames(dt: float) -> void:
	if _firing <= 0.0:
		return
	_firing -= dt
	var t := 3.0 - _firing
	var glow := clampf(t / 1.5, 0.0, 1.0) * (4.0 if _fire_result in ["found", "near"] else 1.2)
	_coil_mat.emission_energy_multiplier = glow if _firing > 0.0 else 0.0
	if _fire_result in ["found", "near"] and t > 1.4:
		_frost.visible = true
		_frost.position = kettle.position + Vector3(0, 0.05, 0)
		_frost_mat.albedo_color.a = clampf(1.0 - (t - 1.4) / 1.6, 0.0, 0.8)
		if _fire_result == "found":
			kettle.visible = t > 2.6
	if _firing <= 0.0:
		_frost.visible = false
		kettle.visible = true
		match _fire_result:
			"found":
				_say("The coils sing, the road goes white with frost, and for a moment the Kettle is gone. When it's back, Dr. Finch is writing in her notebook. Jonah won't say what.")
			"near":
				_say("The road frosts at the edges. 'Close,' says Dr. Finch. 'Very close.'")
			"mid":
				_say("The coils hum, then stop. 'Right side of town, at least,' says Dr. Finch.")
			_:
				_say("Dr. Finch taps the dial and shakes her head. 'Not from here, Jonah.'")


# ---------------------------------------------------------------- building out Cedar Heights

func _build_crews() -> void:
	var root := Node3D.new()
	root.name = "Crews"
	add_child(root)
	var saved: Array = state.get("crews", [])
	for k in CREWS:
		var crew := {"lot": str(saved[k]) if k < saved.size() else "", "nodes": [], "truck": null}
		for m in CREW_SIZE:
			var p := _person(Color(0.3, 0.38, 0.55) if m % 2 == 0 else Color(0.55, 0.45, 0.3), Color(0.9, 0.9, 0.85) if m == 0 else Color(0.3, 0.2, 0.12))
			root.add_child(p)
			crew["nodes"].append(p)
		var truck := _car_node(CAR_COLORS[["faded_blue", "farm_red", "green", "tan"][k % 4]])
		root.add_child(truck)
		crew["truck"] = truck
		_crews.append(crew)
	_assign_crews()


func _lot(id: String) -> Dictionary:
	return rec(id)


func _assign_crews() -> void:
	var taken := {}
	for c in _crews:
		var l := _lot(str(c["lot"]))
		if l.is_empty() or int(l["stage"]) >= 5:
			c["lot"] = ""
		else:
			taken[str(c["lot"])] = true
	for c in _crews:
		if str(c["lot"]) != "":
			continue
		var best: Dictionary = {}
		for b in _cedar:
			if int(b["stage"]) >= 5 or taken.has(str(b["id"])):
				continue
			# Finish what's started before breaking new ground; then the lots nearest the entrance.
			if best.is_empty() or int(b["stage"]) > int(best["stage"]) or (int(b["stage"]) == int(best["stage"]) and int(b["lot"]) < int(best["lot"])):
				best = b
		if not best.is_empty():
			c["lot"] = str(best["id"])
			taken[str(best["id"])] = true
	state["crews"] = _crews.map(func(c): return str(c["lot"]))


func weekday() -> int:  # 0 = Sunday
	return (6 + int(float(state["t_min"]) / 1440.0)) % 7


func hour() -> float:
	return fmod(float(state["t_min"]), 1440.0) / 60.0


func working_hours() -> bool:
	var h := hour()
	return weekday() >= 1 and weekday() <= 5 and h >= 7.0 and h < 16.0


## Game time moves on by minutes: crews work their lots, finished houses find families, and the
## road crews and builders get on with what's been approved.
func advance(minutes: float) -> void:
	while minutes > 0.0:
		var step := minf(minutes, 30.0)
		minutes -= step
		var working := working_hours()
		state["t_min"] = float(state["t_min"]) + step
		var changed := false
		if working:
			for c in _crews:
				var l := rec(str(c["lot"]))
				if l.is_empty():
					continue
				var st := int(l["stage"])
				l["prog"] = float(l["prog"]) + step / (STAGE_DAYS[st] * 9.0 * 60.0)
				if float(l["prog"]) >= 1.0:
					l["stage"] = st + 1
					l["prog"] = 0.0
					_dirty[str(l["zone"])] = true
					changed = true
					if int(l["stage"]) == 5:
						_say("Lot %d in Cedar Heights is finished and up for sale." % int(l["lot"]), true)
		for b in _cedar:
			if int(b["stage"]) == 5:
				b["prog"] = float(b["prog"]) + step / (float(b.get("sell_days", 14.0)) * 1440.0)
				if float(b["prog"]) >= 1.0:
					b["stage"] = 6
					b["prog"] = 0.0
					_dirty[str(b["zone"])] = true
					changed = true
					state["waiting"] = maxf(0.0, float(state.get("waiting", 0.0)) - 1.0)
					_say("A family moves into lot %d in Cedar Heights." % int(b["lot"]), true)
		if changed:
			_assign_crews()
		build.advance_step(step, working)
		works.advance_step(step, working)
		mono.advance_step(step)


func cedar_counts() -> Dictionary:
	var out := {"lived_in": 0, "for_sale": 0, "under_way": 0, "waiting": 0, "lots": _cedar.size()}
	for b in _cedar:
		var st := int(b["stage"])
		if st == 6:
			out["lived_in"] += 1
		elif st == 5:
			out["for_sale"] += 1
		elif st == 0 and float(b["prog"]) == 0.0:
			out["waiting"] += 1
		else:
			out["under_way"] += 1
	return out


func _place_crews(t: float) -> void:
	var on := working_hours()
	for c in _crews:
		var l := _lot(str(c["lot"]))
		var at_work := on and not l.is_empty()
		for m in (c["nodes"] as Array).size():
			var node: Node3D = c["nodes"][m]
			node.visible = at_work
			if at_work:
				var bs := Basis(Vector3.UP, float(l["yaw"]))
				var off := bs * Vector3(-float(l["w"]) / 2.0 + m * float(l["w"]) / 3.0, 0, -1.5 + (m % 2) * 3.0)
				var p := Vector3(float(l["x"]), 0, float(l["z"])) + off
				node.position = Vector3(p.x, ground(p.x, p.z) + 0.5 * absf(sin(t * 5.0 + m)) * 0.2, p.z)
				node.rotation.y = t * 0.3 + m
		var truck: Node3D = c["truck"]
		truck.visible = at_work
		if at_work:
			var bs2 := Basis(Vector3.UP, float(l["yaw"]))
			var tp := Vector3(float(l["x"]), 0, float(l["z"])) + bs2 * Vector3(0, 0, float(l["d"]) / 2.0 + 9.5)
			truck.position = Vector3(tp.x, ground(tp.x, tp.z), tp.z)
			truck.rotation.y = float(l["yaw"]) + PI / 2.0


# ---------------------------------------------------------------- the frame

func _process(delta: float) -> void:
	if not built_ok:
		return
	var rate: float = SPEEDS[int(state.get("speed", 1))]
	if rate > 0.0:
		advance(rate * delta)
		traffic.step(delta)
		for wk in _walkers:
			wk["t"] = float(wk["t"]) + float(wk["v"]) * delta
			var at := _loop_at(float(wk["t"]))
			var p: Vector2 = at[0]
			var dir: Vector2 = at[1] * signf(float(wk["v"]))
			(wk["node"] as Node3D).position = Vector3(p.x, ground(p.x, p.y), p.y)
			(wk["node"] as Node3D).rotation.y = atan2(-dir.x, -dir.y)
		_train_t += delta
	# What has changed is drawn again here, once a frame at most (never from inside the game's clock).
	if streets_stale:
		streets_stale = false
		_build_static()
	_trees_t -= delta
	if trees_stale and _trees_t <= 0.0:
		trees_stale = false
		_trees_t = 2.0
		_build_trees()
	if not _dirty.is_empty():
		var zid: String = _dirty.keys()[0]
		_dirty.erase(zid)
		_draw_zone(zid)
	_place_crews(Time.get_ticks_msec() / 1000.0)
	build.frame(delta, rate > 0.0)
	works.frame(delta, rate > 0.0)
	mono.frame(delta, rate > 0.0)
	_run_train()
	match mode:
		"drive":
			var throttle := 0.0
			var steer := 0.0
			if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): throttle += 1.0
			if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): throttle -= 1.0
			if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): steer -= 1.0
			if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): steer += 1.0
			drive_step(delta, throttle, steer)
		"walk":
			_walk_step(delta)
	_dial_frames(delta)
	_update_sun()
	_update_hud(delta)
	_save_t += delta
	if _save_t > 30.0:
		_save_t = 0.0
		save()


func _run_train() -> void:
	var length := SPAN + 400.0
	var t := _train_t * 15.0
	_train.visible = _train_t > 0.0 and t < length
	if _train_t > 0.0 and t >= length:
		_train_t = -120.0
		_train_dir = -_train_dir
	if _train.visible:
		var x := (X0 - 50.0 + t) if _train_dir > 0.0 else (X0 + SPAN + 50.0 - t)
		_train.position = Vector3(x, ground(clampf(x, X0, X0 + SPAN), 1040.0) + 0.3, 1040.0)
		_train.rotation.y = 0.0 if _train_dir > 0.0 else PI


func _unhandled_input(event: InputEvent) -> void:
	if build.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).physical_keycode:
		KEY_V, KEY_TAB, KEY_ENTER, KEY_KP_ENTER:
			toggle_drive()
		KEY_G:
			toggle_walk()
		KEY_T:
			try_dial()
		KEY_SPACE:
			set_speed(_last_speed if int(state["speed"]) == 0 else 0)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			set_speed(int((event as InputEventKey).physical_keycode - KEY_0))
		KEY_F5:
			if save():
				_say("Saved (Larkin Hollow only; your 1827 game is untouched).")
		KEY_H:
			_hud_help.visible = not _hud_help.visible
		KEY_O:
			_overview()


func toggle_drive() -> void:
	if mode == "drive":
		kettle_speed = 0.0
		if not kettle_up():
			_place_pair_by_kettle()
		_set_mode("free")
	elif mode == "walk" and jonah.position.distance_to(kettle.position) > 8.0:
		_say("Walk back to the Kettle first.")
	else:
		_set_mode("drive")


func toggle_walk() -> void:
	if mode == "walk":
		_set_mode("free")
	elif kettle_up():
		_say("'Not up here, Jonah,' says Dr. Finch. Drive down to the street first.")
	else:
		if mode == "drive":
			kettle_speed = 0.0
			_place_pair_by_kettle()
		_set_mode("walk")


func set_speed(v: int) -> void:
	state["speed"] = v
	if v > 0:
		_last_speed = v
	_say("Paused." if v == 0 else "Speed: " + SPEED_NAMES[v] + ".")


# ---------------------------------------------------------------- light, HUD, saving

func _build_environment() -> void:
	var sky := Sky.new()
	_sky = ProceduralSkyMaterial.new()
	sky.sky_material = _sky
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.fog_enabled = true
	_env.fog_density = 0.00004
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 350.0
	add_child(_sun)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color(0.6, 0.7, 1.0)
	_moon.light_energy = 0.12
	_moon.rotation_degrees = Vector3(-50, 30, 0)
	add_child(_moon)


func _update_sun() -> void:
	var h := hour()
	var up := sin(PI * (h - 6.5) / 12.0)  # October: about 6:30 to 6:30
	var day := clampf(up * 3.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(-maxf(up, 0.02) * 48.0, 200.0 - (h - 12.0) * 15.0, 0.0)
	_sun.light_energy = day * 1.25
	_sun.light_color = Color(1.0, 0.82, 0.62).lerp(Color(1, 0.97, 0.92), clampf(up * 2.0, 0.0, 1.0))
	_sun.visible = day > 0.01
	_moon.visible = day < 0.6
	_sky.sky_energy_multiplier = lerpf(0.06, 1.0, day)
	_env.ambient_light_energy = lerpf(0.25, 1.0, day)
	_env.fog_light_color = Color(0.08, 0.09, 0.14).lerp(Color(0.75, 0.8, 0.88), day)


func _overview() -> void:
	if mode == "drive":
		kettle_speed = 0.0
		if not kettle_up():
			_place_pair_by_kettle()
	_set_mode("free", false)
	rig.position = Vector3(128, 0, 128)
	rig.distance = 1000.0
	rig.pitch_deg = -60.0


func _button(bar: Container, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(action)
	bar.add_child(b)
	return b


func _label(parent: Node, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


## The words and buttons on the screen. Everything is anchored to an edge and laid out by
## containers, so nothing can land off the screen whatever its size.
func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	_hud_top = _label(hud_layer, 17)
	_hud_top.position = Vector2(16, 12)
	_hud_msg = _label(hud_layer, 16)
	_hud_msg.position = Vector2(16, 104)
	_hud_msg.size = Vector2(600, 90)
	_hud_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_right = _label(hud_layer, 15)
	_hud_right.anchor_left = 1.0
	_hud_right.anchor_right = 1.0
	_hud_right.offset_left = -620.0
	_hud_right.offset_right = -16.0
	_hud_right.offset_top = 12.0
	_hud_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# A long line (several crews' jobs, the monorail's counts) wraps rather than running off the screen's edge.
	_hud_right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	# The foot of the screen, stacked: the keys, the build bar when it's open, the main bar.
	hud_stack = VBoxContainer.new()
	hud_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_stack.anchor_right = 1.0
	hud_stack.anchor_top = 1.0
	hud_stack.anchor_bottom = 1.0
	hud_stack.offset_left = 16.0
	hud_stack.offset_right = -16.0
	hud_stack.offset_top = -12.0
	hud_stack.offset_bottom = -12.0
	hud_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud_stack.add_theme_constant_override("separation", 6)
	hud_layer.add_child(hud_stack)
	_hud_help = _label(hud_stack, 14)
	_hud_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_help.text = HELP
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0.05, 0.06, 0.08, 0.6)
	shade.set_content_margin_all(8.0)
	shade.set_corner_radius_all(4)
	_hud_help.add_theme_stylebox_override("normal", shade)
	var bar := HFlowContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)
	hud_stack.add_child(bar)
	_drive_btn = _button(bar, "Drive the Kettle (V)", toggle_drive)
	_walk_btn = _button(bar, "Walk as the pair (G)", toggle_walk)
	_button(bar, "Try the dial (T)", try_dial)
	_button(bar, "Pause", set_speed.bind(0))
	for k in range(1, 6):
		_button(bar, ["", "1 min/s", "10 min/s", "1 h/s", "6 h/s", "1 day/s"][k], set_speed.bind(k))
	build_btn = _button(bar, "Build ▸ (B)", func(): build.toggle_bar())
	_button(bar, "Town from above (O)", _overview)
	_button(bar, "Keys (H)", func(): _hud_help.visible = not _hud_help.visible)


func _update_hud(dt: float) -> void:
	var day := int(float(state["t_min"]) / 1440.0)
	var base := Time.get_unix_time_from_datetime_dict({"year": 1955, "month": 10, "day": 15, "hour": 12, "minute": 0, "second": 0})
	var dd := Time.get_datetime_dict_from_unix_time(base + day * 86400)
	var months := ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var days := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
	var h := hour()
	var hh := int(h)
	var mm := int((h - hh) * 60.0)
	var clock := "%d:%02d %s" % [12 if hh % 12 == 0 else hh % 12, mm, "am" if hh < 12 else "pm"]
	var at := rig.position if mode == "free" else (kettle.position if mode == "drive" else jonah.position)
	var mode_txt: String = {"free": "free camera", "drive": "driving the Kettle (%d mph)%s" % [int(absf(kettle_speed) * 2.237), " on the freeway" if kettle_up() else ""], "walk": "on foot"}[mode]
	_hud_top.text = "THE HILL VALLEY SCENARIO · Larkin Hollow, 1955 · prototype\n%s %d %s %d, %s · %s\n%s · %s" % [
		days[weekday()], int(dd["day"]), months[int(dd["month"])], int(dd["year"]), clock, SPEED_NAMES[int(state["speed"])],
		district_name(at.x, at.z), mode_txt]
	_drive_btn.text = "Park the Kettle (V)" if mode == "drive" else "Drive the Kettle (V)"
	_walk_btn.text = "Stop walking (G)" if mode == "walk" else "Walk as the pair (G)"
	_msg_t -= dt
	_hud_msg.visible = _msg_t > 0.0
	# The figures on the right are counted a few times a second, not every frame.
	_hud_t -= dt
	if _hud_t > 0.0:
		return
	_hud_t = 0.3
	var cc := cedar_counts()
	var working := 0
	for c in _crews:
		if str(c["lot"]) != "":
			working += 1
	var lines := "Cedar Heights Estates: %d lived in · %d for sale · %d being built · %d lots waiting\n%d crews (%d men) %s\n%s" % [
		cc["lived_in"], cc["for_sale"], cc["under_way"], cc["waiting"], working, working * CREW_SIZE,
		"at work" if working_hours() else "off until 7 am on a weekday", build.status_line()]
	var more := mono.status_line()
	if more != "":
		lines += "\n" + more
	var works_line := works.status_line()
	if works_line != "":
		lines += "\n" + works_line
	_hud_right.text = lines


func _say(text: String, quiet := false) -> void:
	if quiet and int(state.get("speed", 1)) >= 3:
		return
	if _hud_msg:
		_hud_msg.text = text
		_msg_t = 7.0
	if not quiet:
		print("[Hill Valley] ", text)


## Writes the town to its own file. It's written beside the save and then swapped in, so a crash
## part-way can't leave half a file. False (and a message) if it couldn't be written.
func save() -> bool:
	state["kettle"] = {"x": kettle.position.x, "z": kettle.position.z, "yaw": kettle.rotation.y, "y": kettle.position.y}
	state["mode"] = mode if mode != "drive" else "free"
	state["cam"] = {"x": rig.position.x, "z": rig.position.z, "yaw": rig.yaw_deg, "pitch": rig.pitch_deg, "dist": rig.distance}
	state["crews"] = _crews.map(func(c): return str(c["lot"]))
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		_say("Couldn't save: %s." % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(state, "", false, true))
	f.close()
	if DirAccess.rename_absolute(tmp, save_path) != OK:
		_say("Couldn't save: the new file couldn't be put in place of the old one.")
		return false
	return true


## Reads the saved town. A file this build can't open is kept, under another name, rather than
## have a new town saved over it.
func _load() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var json := JSON.new()
	var data: Variant = json.data if json.parse(FileAccess.get_file_as_string(save_path)) == OK else null
	var good := data is Dictionary and int((data as Dictionary).get("version", 0)) == SAVE_VERSION
	if good:
		for key in ["roads", "buildings", "t_min"]:
			good = good and (data as Dictionary).has(key)
	if not good:
		var aside := "%s.unreadable-%d.json" % [save_path.get_basename(), int(Time.get_unix_time_from_system())]
		DirAccess.rename_absolute(save_path, aside)
		_load_note = "The saved town couldn't be opened, so this is a new one. The old file is kept as %s." % aside.get_file()
		return false
	state = data
	for b in state["buildings"]:
		b["stage"] = int(b["stage"])
	return true
