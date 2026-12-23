extends Node3D
## Los Angeles, today: a third playable scenario, apart from the 1827 game and the Hill Valley Scenario.
## The whole of Los Angeles County: the Antelope Valley and the Santa Clarita Valley, the San Gabriel Mountains,
## the San Fernando and San Gabriel Valleys, the city, Malibu and the beach cities, Long Beach and the ports, and the
## islands of Santa Catalina and San Clemente. 159 by 294 squares of 768 m (122 by 226 km); the 22,073 squares
## inside the county line are drawn in detail, the ground beyond it (Ventura, Kern, San Bernardino and Orange
## Counties) coarsely.
##
## Everything is built from public map data by tools/build_region.py (the result is in data/): the ground
## from the USGS 3DEP survey, and the streets, freeways, rail lines, water and buildings from OpenStreetMap
## (© OpenStreetMap contributors, ODbL). Roads are drawn at their real widths: a freeway lane is 3.66 m
## (12 ft), with a 2.4 m shoulder outside and a narrow one by the barrier.
##
## The region is big, so it's drawn as it's needed: the ground everywhere, coarsely, with the freeways and
## the towers over 40 m (the skyline is always there); and close to where you are looking, square by
## square, the ground in detail, the roads, the buildings (each square's are in their own file, read when
## it's wanted), the trees, lights and signals. The traffic is driven car by car within a few kilometres
## of where you're looking (la_traffic.gd); the Metro's trains run their lines (la_metro.gd).
##
## Run it on its own (Run Current Scene). It saves to user://la_today.json and opens nothing else.

const DIR := "res://expansions/los-angeles-today/data/"
const SAVE_PATH := "user://la_today.json"
const SAVE_VERSION := 1
const Rig = preload("res://scripts/camera/camera_rig.gd")
const Landmarks = preload("res://expansions/los-angeles-today/la_landmarks.gd")
const Traffic = preload("res://expansions/los-angeles-today/la_traffic.gd")
const Metro = preload("res://expansions/los-angeles-today/la_metro.gd")
const Build = preload("res://expansions/los-angeles-today/la_build.gd")
const BLOCK := 4  # far away, the ground is drawn in blocks of 4 by 4 squares
const COARSE := 12  # every 12th point of the 8 m grid (96 m)
const FAR_GROUND := 42000.0  # the far ground is made this far round where you're looking (and further, the higher you are)
## The city's mayor in this scenario (the owner, 8 Dec: "You should make Zora the Mayor of Los Angeles"). A character
## of the game's, not the city's real mayor.
const MAYOR := "Zora"
const NEAR := 2300.0  # squares this close to where you're looking are drawn in detail
const FAR := 2900.0  # and let go again beyond this
const LIFT := {"motorway": 0.16, "trunk": 0.15, "motorway_link": 0.155, "trunk_link": 0.15, "primary": 0.14, "primary_link": 0.14,
	"secondary": 0.13, "secondary_link": 0.13, "tertiary": 0.12, "tertiary_link": 0.12, "residential": 0.11, "unclassified": 0.11,
	"living_street": 0.105, "service": 0.09, "pedestrian": 0.085, "footway": 0.08, "path": 0.08, "steps": 0.08, "track": 0.08}
const ROAD_COL := {"motorway": Color(0.36, 0.36, 0.37), "motorway_link": Color(0.36, 0.36, 0.37), "trunk": Color(0.33, 0.33, 0.34),
	"primary": Color(0.3, 0.3, 0.31), "secondary": Color(0.31, 0.31, 0.32), "tertiary": Color(0.32, 0.32, 0.33), "residential": Color(0.34, 0.34, 0.35),
	"service": Color(0.4, 0.4, 0.4), "pedestrian": Color(0.68, 0.64, 0.58), "footway": Color(0.66, 0.62, 0.55), "path": Color(0.6, 0.53, 0.42),
	"steps": Color(0.7, 0.68, 0.64), "track": Color(0.58, 0.5, 0.38)}
const WALKS := ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street", "trunk"]
const COVER_COL := [Color(0.56, 0.56, 0.49), Color(0.38, 0.54, 0.28), Color(0.45, 0.46, 0.32), Color(0.3, 0.42, 0.25), Color(0.38, 0.6, 0.3),
	Color(0.42, 0.42, 0.43), Color(0.3, 0.42, 0.48), Color(0.4, 0.55, 0.32), Color(0.62, 0.61, 0.56), Color(0.55, 0.53, 0.5), Color(0.35, 0.57, 0.29),
	Color(0.86, 0.8, 0.64), Color(0.33, 0.33, 0.34), Color(0.56, 0.5, 0.4), Color(0.21, 0.43, 0.52), Color(0.18, 0.39, 0.5), Color(0.16, 0.36, 0.48),
	Color(0.44, 0.52, 0.32), Color(0.5, 0.45, 0.34), Color(0.68, 0.62, 0.47), Color(0.36, 0.38, 0.24), Color(0.5, 0.44, 0.34)]  # 17 fields (a winter's grass and wheat),
	# 18 vineyards (rows of bare vines), 19 desert (the Antelope Valley: pale sand and creosote), 20 a planted grove (tilled ground;
	# its trees stand in rows on it: _groves), 21 bare earth (a farmyard, a roadside)
const SEA := 14  # cover 14 to 16: the sea, shallow to deep
const SPEED := {"motorway": 29.0, "trunk": 22.0, "motorway_link": 16.0, "trunk_link": 14.0, "primary": 14.0, "primary_link": 11.0,
	"secondary": 13.0, "secondary_link": 10.0, "tertiary": 11.0, "tertiary_link": 9.0, "residential": 8.5, "unclassified": 8.5}
const CAR_COLORS := [Color(0.9, 0.9, 0.9), Color(0.1, 0.1, 0.12), Color(0.55, 0.56, 0.58), Color(0.7, 0.72, 0.74), Color(0.2, 0.3, 0.55),
	Color(0.6, 0.1, 0.1), Color(0.85, 0.85, 0.82), Color(0.25, 0.25, 0.28), Color(0.4, 0.45, 0.5), Color(0.75, 0.6, 0.3)]
const HELP := "Mouse: scroll zoom · right-drag orbit · wheel-press pan · thumb wheel turn\nW/A/S/D move · Q/E turn · R/F tilt · O the whole region · 1–0 go to a place (G lists them)\nB build: click a building, or drag across an area · P pause · −/+ slower, faster · T three hours on\nV drive a car (W/S go and brake, A/D steer; V again to get out) · L labels · H hide these · F5 save"
## Places to go to, on the number keys: [name, longitude, latitude, yaw, pitch, distance].
const PLACES := [["Hollywood", -118.3389, 34.1017, 200.0, -24.0, 900.0], ["Downtown", -118.2525, 34.049, 200.0, -26.0, 1100.0],
	["Santa Monica Pier", -118.4973, 34.0092, 120.0, -22.0, 700.0], ["Malibu: Point Dume and Zuma Beach", -118.8065, 34.0011, 300.0, -20.0, 2200.0],
	["Inglewood: SoFi, the Forum, Intuit Dome", -118.3375, 33.9545, 160.0, -28.0, 1100.0], ["Long Beach: the Queen Mary and downtown", -118.19, 33.7625, 330.0, -24.0, 1400.0],
	["Pasadena and the Rose Bowl", -118.1676, 34.1613, 20.0, -22.0, 2200.0], ["Mount Wilson and the San Gabriels", -118.0647, 34.2257, 340.0, -18.0, 3500.0],
	["Lancaster, Palmdale and the Antelope Valley", -118.137, 34.66, 20.0, -20.0, 4500.0], ["Avalon, on Santa Catalina Island", -118.3267, 33.3428, 220.0, -20.0, 1500.0]]

var save_path := SAVE_PATH
## What makes this scene Los Angeles. Another city on the same engine (Portland: portland.gd) extends this script and
## sets these in its _init().
var data_dir := DIR
var mayor := MAYOR  # "" for a city without one in the scenario
var places: Array = PLACES
var title_line := "LOS ANGELES, TODAY · the whole county · prototype"
var city_line := "City of Los Angeles · Mayor %s" % MAYOR
var city_name := "Los Angeles"
var welcome := "Welcome to Los Angeles. — Mayor %s\nThe whole county: the Antelope Valley to Long Beach, Malibu to Pomona, and Catalina. Keys 1–0 go to places. Map data © OpenStreetMap contributors; heights from the USGS 3DEP survey." % MAYOR
var start_car := Vector2(-118.3389, 34.1017)  # where the car is parked in a new game (longitude, latitude)
var banners := true  # Mayor Zora's banners and the Office of the Mayor
var landmarks_script: Script = Landmarks  # what draws the landmarks (Portland's own extends it)
var haze := 0.00004  # the fog's density at street level (it thins as you rise); Portland's air is clearer than the basin's
var palm_streets := true  # palms along some streets (Los Angeles); Portland's are all broadleaf and fir
var traffic_cap := 0  # car slots, if not la_traffic.gd's own (Kettle Driver's web build drives fewer)
var traffic_zone := 0.0  # how far round you the cars are driven, if not la_traffic.gd's own
var traffic_density := 1.0  # the roads' share of a busy weekday today's cars (a country road of 1931 carries a few)
var sidewalks := true  # kerbs and sidewalks along the streets (a region of country roads has none)
var street_lamps := true  # lights along the main streets
var signals_on := true  # traffic signals where main streets meet
var day0_unix := 0  # the scenario's day 0 (Unix time), if not la_build.gd's own: a Monday, for a scenario set in another year
var groves := false  # the region has planted groves (ground cover 20), their trees to be set out in rows
var lon0 := -118.285  # the map's origin (from map.json's "origin")
var lat0 := 34.0875
var built_ok := false
# The ground: heights (m) on an 8 m grid, and what covers each point.
var gx := 0
var gz := 0
var x0 := 0.0
var z0 := 0.0
var cell := 8.0
# The ground is kept by square (ground/g<k>.bin.gz, loaded when first wanted and let go when long unused), with a coarse
# grid of the whole region (every 12th point) for the far ground: so a region can be as big as a county.
var cstep := 12
var cgx := 0
var cgz := 0
var c_hdm := PackedByteArray()  # the coarse grid's heights, decimetres (int16)
var c_cover := PackedByteArray()
var g_has := PackedByteArray()  # 1 where a square has ground of its own (a region needn't be a rectangle)
var _gt := {}  # square -> PackedByteArray: (per+1)^2 heights (int16 dm), then (per+1)^2 cover bytes
var _gt_used := {}  # square -> when it was last wanted (frames), to let the least used go
var _gt_tick := 0
var _gt_last_k := -1
var _gt_last := PackedByteArray()
var _per := 96  # grid points along a square's side
var _per_inv := 1.0 / 96.0
const GT_KEEP := 3000  # squares of ground held at once (about 28 KB each)
var nx := 47
var nz := 63
var square := 768.0
var map: Dictionary = {}
# The road network, kept flat (road(ri) gives one as a Dictionary, made when it's first wanted).
var nr := 0
var r_kind := PackedInt32Array()
var r_w := PackedFloat32Array()
var r_lanes := PackedInt32Array()
var r_one := PackedInt32Array()  # 1 one-way as mapped, -1 one-way against, 0 both ways
var r_flags := PackedInt32Array()  # 1 bridge, 2 tunnel, 4 on the Portuguese Bend landslide
var r_name := PackedInt32Array()
var r_ref := PackedInt32Array()
var r_poff := PackedInt32Array()
var r_coff := PackedInt32Array()
var all_pts := PackedVector2Array()
var all_ys := PackedFloat32Array()
var all_cuts := PackedFloat32Array()
var run_off := PackedInt32Array()
var run_flat := PackedInt32Array()  # [road, from point, to point] by square
var end_off := PackedInt32Array()
var end_list := PackedInt32Array()  # per road end (road * 2 + side): the road ends meeting it, itself included
var sig_of := PackedInt32Array()  # per road end: its signal, or -1
var names: Array = []
var kinds: Array = []
var lane_km: Dictionary = {}
var _rd: Array = []  # road dictionaries made so far
var _hash := {}  # 32 m cell -> [Vector2i(road, segment)], for driving on; made a square at a time
var _hashed := {}
var towers: Dictionary = {}  # {meta, verts}: the buildings over 40 m, everywhere
var _towers_sq := {}  # square -> [tower index]
var b_stride := 11  # numbers per building: first vertex, vertex count, base cm, height cm, colour, square, min height cm, roof shape, roof height cm, roof colour, kind
var _blocks: Array = []  # far ground, per block of BLOCK x BLOCK squares: {mi, dirty}
var metro: RefCounted
var landmarks: RefCounted
var squares: Array = []  # per square: {coarse, detail: Node3D or null, state}
var _queue: Array[int] = []
var _check_t := 0.0
var rig: Node3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var hour := 15.0
var detail_reach := NEAR  # how far round the view squares are drawn in detail (tour_la.gd lowers it to film on a slow machine)
var mat: StandardMaterial3D
var bmat: ShaderMaterial  # the buildings', with windows
var glow_mat: StandardMaterial3D  # signs, screens: lit day and night
var lamp_mat: StandardMaterial3D  # street lights: lit at night
var sig_mats: Array[StandardMaterial3D] = []  # signal lamps: red and green for each of the two ways through a junction
var _signals: Array = []  # [{p, axis, w, sq}]: where three or more streets meet and one is a main street
var _sig_sq := {}  # square -> [signal index]
var _sig_t := 0.0
var _tree_mesh: ArrayMesh
var _forest_mesh: ArrayMesh  # the trees of a wood: broadleaf (Los Angeles' oaks), or firs (conifers, Portland)
var _grove_mesh: ArrayMesh  # a planted grove's tree
var conifers := false
var _palm_mesh: ArrayMesh
var _lamp_mesh: ArrayMesh
var _banner_mesh: ArrayMesh  # a pole banner: Mayor Zora's poster, printed both sides
var banner_mat: StandardMaterial3D
var banner_count := 0  # the big banners hung on buildings
var labels_on := true
var _labels: Node3D
var _hud_top: Label
var _hud_right: Label
var _hud_keys: Label
var _hud_msg: Label
var _msg_t := 0.0
var mode := "free"
var car: Node3D
var car_speed := 0.0
var traffic: RefCounted  # la_traffic.gd: the city's cars
var build: Node  # la_build.gd: what you build, take down, renovate
var hud_layer: CanvasLayer
var _sun_hour := -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var opened_from := Time.get_ticks_msec()
	_t0 = Time.get_ticks_msec()
	_rng.seed = 2026
	mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat = ShaderMaterial.new()
	bmat.shader = load("res://expansions/los-angeles-today/building.gdshader")
	glow_mat = StandardMaterial3D.new()
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.85, 0.83, 0.75)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.82, 0.5)
	for col in [Color(1.0, 0.12, 0.08), Color(0.15, 1.0, 0.35), Color(1.0, 0.12, 0.08), Color(0.15, 1.0, 0.35)]:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = col.darkened(0.7)
		sm.emission_enabled = true
		sm.emission = col
		sig_mats.append(sm)
	_furniture_meshes()
	_read_ground()
	_lap("_read_ground()")
	_read_network()
	_lap("_read_network()")
	_read_map()
	_read_towers()
	_lap("_read_map()")
	_environment()
	_coarse_ground()
	_lap("_coarse_ground()")
	_skyline()
	_far_freeways()
	if banners:
		_build_banners()
	_lap("_skyline()")
	_build_water()
	_build_coast()
	_lap("_build_water()")
	metro = Metro.new()
	metro.set("s", self)
	metro.call("build")
	_lap("metro")
	_build_labels()
	_lap("_build_labels()")
	rig = Rig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.world_min = Vector2(x0, z0)
	rig.world_max = Vector2(x0 + nx * square, z0 + nz * square)
	# High enough to see the whole region (O): for the county, 135 km up.
	rig.max_distance = maxf(30000.0, _whole_view())
	rig.ground = _rig_ground
	(rig.get_child(0) as Camera3D).far = maxf(70000.0, rig.max_distance * 2.2)
	(rig.get_child(0) as Camera3D).near = 0.3
	_build_car()
	_lap("_build_car()")
	_build_hud()
	build = Build.new()
	build.name = "Build"
	build.set("s", self)
	add_child(build)
	build.call("setup")
	traffic = Traffic.new()
	traffic.set("s", self)
	if traffic_cap > 0:
		traffic.set("n", traffic_cap)
	if traffic_zone > 0.0:
		traffic.set("ZONE", traffic_zone)
	traffic.call("setup")
	_lap("traffic")
	var loaded := _load()
	if not loaded:
		_go_to(0)  # from Hollywood, toward Downtown
		_park_car(_xz(start_car.x, start_car.y))
	_update_sun()
	_stream(true)
	traffic.call("refresh", true)
	_lap("stream")
	built_ok = true
	_say(welcome)
	set_meta("opened_ms", Time.get_ticks_msec() - opened_from)


var _t0 := 0
var timings := {}  # how long each part of opening took (ms)


func _lap(what: String) -> void:
	var now := Time.get_ticks_msec()
	timings[what] = now - _t0 if _t0 > 0 else 0
	_t0 = now


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and built_ok:
		save()


# ---------------------------------------------------------------- reading the data

func _unzip(file: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(data_dir + file).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


func _read_ground() -> void:
	var b := _unzip("ground.bin.gz")
	if b.slice(0, 4).get_string_from_ascii() != "GRD2":
		push_error("ground.bin.gz is in the old whole-region form: run tools/ground_tiles.py on the data")
		return
	gx = b.decode_s32(4)
	gz = b.decode_s32(8)
	x0 = b.decode_float(12)
	z0 = b.decode_float(16)
	cell = b.decode_float(20)
	square = b.decode_float(24)
	nx = b.decode_s32(28)
	nz = b.decode_s32(32)
	cstep = b.decode_s32(36)
	cgx = b.decode_s32(40)
	cgz = b.decode_s32(44)
	var o := 48
	g_has = b.slice(o, o + nx * nz)
	o += nx * nz
	c_hdm = b.slice(o, o + cgx * cgz * 2)
	o += cgx * cgz * 2
	c_cover = b.slice(o, o + cgx * cgz)
	_per = int(round(square / cell))
	_per_inv = 1.0 / _per


## A square's ground (loaded the first time it's wanted; empty where the region has none).
func _gtile(k: int) -> PackedByteArray:
	if k == _gt_last_k:
		return _gt_last
	_gt_tick += 1
	var t: PackedByteArray
	if _gt.has(k):
		t = _gt[k]
	else:
		t = PackedByteArray()
		if k >= 0 and k < g_has.size() and g_has[k] == 1:
			t = _unzip("ground/g%d.bin.gz" % k)
		_gt[k] = t
		if _gt.size() > GT_KEEP:
			_gt_forget()
	_gt_used[k] = _gt_tick
	_gt_last_k = k
	_gt_last = t
	return t


func _gt_forget() -> void:
	var ks := _gt_used.keys()
	ks.sort_custom(func(a, b): return int(_gt_used[a]) < int(_gt_used[b]))
	for q in range(0, int(ks.size() / 4.0)):
		_gt.erase(ks[q])
		_gt_used.erase(ks[q])
	_gt_last_k = -1


## Longitude and latitude to the map's metres (east and south of its origin; Los Angeles: 34.0875 N, 118.285 W).
func _xz(lon: float, lat: float) -> Vector2:
	return Vector2((lon - lon0) * 111320.0 * cos(deg_to_rad(lat0)), -(lat - lat0) * 110574.0)


## The ground's height at a point of the grid.
func _h(i: int, j: int) -> float:
	i = clampi(i, 0, gx - 1)
	j = clampi(j, 0, gz - 1)
	var si := mini(int(i * _per_inv), nx - 1)
	var sj := mini(int(j * _per_inv), nz - 1)
	var t := _gtile(si + sj * nx)
	if t.is_empty():
		return ground_far(x0 + i * cell, z0 + j * cell)  # beyond the region's outline: the coarse grid
	return t.decode_s16(((j - sj * _per) * (_per + 1) + (i - si * _per)) * 2) * 0.1


## Whether a cover is the sea, or a river (14 to 16; fields and vineyards come after, 17 and 18).
static func is_water(cv: int) -> bool:
	return cv >= SEA and cv <= SEA + 2


## The coarse grid's height and cover (every cstep-th point of the 8 m grid).
func _ch(ci: int, cj: int) -> float:
	return c_hdm.decode_s16((clampi(cj, 0, cgz - 1) * cgx + clampi(ci, 0, cgx - 1)) * 2) * 0.1


func _cc(ci: int, cj: int) -> int:
	return c_cover[clampi(cj, 0, cgz - 1) * cgx + clampi(ci, 0, cgx - 1)]


## What covers a grid point.
func cover_ij(i: int, j: int) -> int:
	i = clampi(i, 0, gx - 1)
	j = clampi(j, 0, gz - 1)
	var si := mini(int(i * _per_inv), nx - 1)
	var sj := mini(int(j * _per_inv), nz - 1)
	var t := _gtile(si + sj * nx)
	if t.is_empty():
		return _cc(roundi(i / float(cstep)), roundi(j / float(cstep)))
	return t[(_per + 1) * (_per + 1) * 2 + (j - sj * _per) * (_per + 1) + (i - si * _per)]


func _read_map() -> void:
	map = JSON.parse_string(_unzip("map.json.gz").get_string_from_utf8())
	if map.has("origin"):
		lat0 = float(map["origin"][0])
		lon0 = float(map["origin"][1])


## The road network: every road's line and heights, kind, width and lanes; which squares it runs through;
## where road ends meet; the signals.
func _read_network() -> void:
	var b := _unzip("network.bin.gz")
	nr = b.decode_s32(4)
	var npts := b.decode_s32(8)
	var ncut := b.decode_s32(12)
	var nrun := b.decode_s32(16)
	var nsig := b.decode_s32(24)
	var nsq := b.decode_s32(28)
	var cursor := [32]  # (a lambda can't move a local on; it can move what's in an array)
	var take := func(count: int) -> PackedByteArray:
		var out := b.slice(cursor[0], cursor[0] + count * 4)
		cursor[0] += count * 4
		return out
	r_kind = (take.call(nr) as PackedByteArray).to_int32_array()
	r_w = (take.call(nr) as PackedByteArray).to_float32_array()
	r_lanes = (take.call(nr) as PackedByteArray).to_int32_array()
	r_one = (take.call(nr) as PackedByteArray).to_int32_array()
	r_flags = (take.call(nr) as PackedByteArray).to_int32_array()
	r_name = (take.call(nr) as PackedByteArray).to_int32_array()
	r_ref = (take.call(nr) as PackedByteArray).to_int32_array()
	r_poff = (take.call(nr + 1) as PackedByteArray).to_int32_array()
	r_coff = (take.call(nr + 1) as PackedByteArray).to_int32_array()
	all_pts = (take.call(npts * 2) as PackedByteArray).to_vector2_array()
	all_ys = (take.call(npts) as PackedByteArray).to_float32_array()
	all_cuts = (take.call(ncut) as PackedByteArray).to_float32_array()  # (the count is of numbers, two a cut)
	run_off = (take.call(nsq + 1) as PackedByteArray).to_int32_array()
	run_flat = (take.call(nrun * 3) as PackedByteArray).to_int32_array()
	end_off = (take.call(nr * 2 + 1) as PackedByteArray).to_int32_array()
	end_list = (take.call(end_off[nr * 2]) as PackedByteArray).to_int32_array()
	sig_of = (take.call(nr * 2) as PackedByteArray).to_int32_array()
	var sg := (take.call(nsig * 6) as PackedByteArray).to_float32_array()
	for i in nsig:
		var o := i * 6
		var k := int(sg[o + 5])
		_signals.append({"p": Vector2(sg[o], sg[o + 1]), "axis": Vector2(sg[o + 2], sg[o + 3]), "w": sg[o + 4], "sq": k})
		if not _sig_sq.has(k):
			_sig_sq[k] = []
		(_sig_sq[k] as Array).append(i)
	var nm: Dictionary = JSON.parse_string(_unzip("names.json.gz").get_string_from_utf8())
	names = nm["names"]
	kinds = nm["kinds"]
	lane_km = nm.get("lane_km", {})
	_rd.resize(nr)


## A road as a Dictionary: {k, w, pts, ys, nor, b, t, slide, n, ref, lanes, o, cuts}. Made the first time it's asked for.
func road(ri: int) -> Dictionary:
	var r: Variant = _rd[ri]
	if r != null:
		return r
	var a := r_poff[ri]
	var e := r_poff[ri + 1]
	var pts := all_pts.slice(a, e)
	var nor := PackedVector2Array()
	nor.resize(pts.size())
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		nor[i] = Vector2(-d.y, d.x)
	var fl := r_flags[ri]
	var rec := {"k": str(kinds[r_kind[ri]]), "w": r_w[ri], "pts": pts, "ys": all_ys.slice(a, e), "nor": nor, "b": (fl & 1) != 0, "t": (fl & 2) != 0,
		"slide": (fl & 4) != 0, "n": str(names[r_name[ri]]), "ref": str(names[r_ref[ri]]), "lanes": r_lanes[ri],
		"o": "yes" if r_one[ri] == 1 else ("-1" if r_one[ri] == -1 else ""), "cuts": all_cuts.slice(r_coff[ri] * 2, r_coff[ri + 1] * 2)}
	_rd[ri] = rec
	return rec


func kind_of(ri: int) -> String:
	return str(kinds[r_kind[ri]])


## The road ends that meet a road's end (side 1) or start (side 0), as road * 2 + side, itself included.
func ends_of(ri: int, side: int) -> PackedInt32Array:
	var e := ri * 2 + side
	return end_list.slice(end_off[e], end_off[e + 1])


## [road, from point, to point] for each road that runs through a square.
func runs_in(k: int) -> Array:
	var out: Array = []
	for q in range(run_off[k], run_off[k + 1]):
		out.append([run_flat[q * 3], run_flat[q * 3 + 1], run_flat[q * 3 + 2]])
	return out


## The 32 m cells a square's road segments cross, for driving on.
func _ensure_hash(k: int) -> void:
	if _hashed.has(k):
		return
	_hashed[k] = true
	for q in range(run_off[k], run_off[k + 1]):
		var ri := run_flat[q * 3]
		if (r_flags[ri] & 2) != 0:
			continue
		var a := r_poff[ri]
		for i in range(run_flat[q * 3 + 1], run_flat[q * 3 + 2]):
			var mid := (all_pts[a + i] + all_pts[a + i + 1]) / 2.0
			var key := Vector2i(floori(mid.x / 32.0), floori(mid.y / 32.0))
			if not _hash.has(key):
				_hash[key] = []
			(_hash[key] as Array).append(Vector2i(ri, i))


func _segs_near(key: Vector2i) -> Array:
	_ensure_hash(_square_of(Vector2((key.x + 0.5) * 32.0, (key.y + 0.5) * 32.0)))
	return _hash.get(key, [])


## The towers: buildings over 40 m, all of them, drawn everywhere.
func _read_towers() -> void:
	towers = _read_bld(_unzip("towers.bin.gz"), 0, Vector2.ZERO, false)
	var meta: PackedInt32Array = towers["meta"]
	for n in int(towers["count"]):
		var k := meta[n * b_stride + 5]
		if not _towers_sq.has(k):
			_towers_sq[k] = []
		(_towers_sq[k] as Array).append(n)


## Buildings from bytes: a count, a vertex count, 11 numbers each, then the vertices (int16 decimetres from
## the square's corner, or float32 metres).
func _read_bld(b: PackedByteArray, at: int, corner: Vector2, rel: bool) -> Dictionary:
	var nb := b.decode_s32(at)
	var nv := b.decode_s32(at + 4)
	at += 8
	var meta := b.slice(at, at + nb * 4 * b_stride).to_int32_array()
	at += nb * 4 * b_stride
	var verts := PackedVector2Array()
	if rel:
		verts.resize(nv)
		for q in nv:
			verts[q] = corner + Vector2(b.decode_s16(at + q * 4), b.decode_s16(at + q * 4 + 2)) * 0.1
		at += nv * 4
	else:
		verts = b.slice(at, at + nv * 8).to_vector2_array()
		at += nv * 8
	return {"count": nb, "meta": meta, "verts": verts, "end": at}


## A square's own file: its buildings and its pools.
func _read_tile(k: int) -> Dictionary:
	var b: PackedByteArray
	if FileAccess.file_exists(data_dir + "tiles/t%d.bin.gz" % k):
		b = _unzip("tiles/t%d.bin.gz" % k)
	else:
		# A square beyond the region's outline (past the county line, out at sea): nothing built on it.
		b = PackedByteArray()
		b.resize(28)
		b.encode_s32(4, k)
		b.encode_float(8, x0 + (k % nx) * square)
		b.encode_float(12, z0 + floori(float(k) / nx) * square)
	var corner := Vector2(b.decode_float(8), b.decode_float(12))
	var d := _read_bld(b, 16, corner, true)
	var at := int(d["end"])
	var pools: Array = []
	var np := b.decode_s32(at)
	at += 4
	for q in np:
		var cnt := b.decode_s32(at)
		var y := b.decode_float(at + 4)
		pools.append([b.slice(at + 8, at + 8 + cnt * 8).to_vector2_array(), y])
		at += 8 + cnt * 8
	d["pools"] = pools
	return d


func _square_of(p: Vector2) -> int:
	var i := clampi(floori((p.x - x0) / square), 0, nx - 1)
	var j := clampi(floori((p.y - z0) / square), 0, nz - 1)
	return i + j * nx


## The height of the ground (graded under the roads) at a place.
func ground(x: float, z: float) -> float:
	var fx := clampf((x - x0) / cell, 0.0, gx - 1.001)
	var fz := clampf((z - z0) / cell, 0.0, gz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var per := _per
	var si := mini(int(i * _per_inv), nx - 1)
	var sj := mini(int(j * _per_inv), nz - 1)
	var t := _gtile(si + sj * nx)
	if t.is_empty():
		return ground_far(x, z)
	var k := ((j - sj * per) * (per + 1) + (i - si * per)) * 2
	var g2 := (per + 1) * 2
	return lerpf(lerpf(t.decode_s16(k), t.decode_s16(k + 2), tx), lerpf(t.decode_s16(k + g2), t.decode_s16(k + g2 + 2), tx), tz) * 0.1


## The ground's height from the coarse grid (96 m): for what needs it everywhere at once and only roughly (labels).
func ground_far(x: float, z: float) -> float:
	var fx := clampf((x - x0) / (cell * cstep), 0.0, cgx - 1.001)
	var fz := clampf((z - z0) / (cell * cstep), 0.0, cgz - 1.001)
	var i := int(fx)
	var j := int(fz)
	return lerpf(lerpf(_ch(i, j), _ch(i + 1, j), fx - i), lerpf(_ch(i, j + 1), _ch(i + 1, j + 1), fx - i), fz - j)


func cover_at(x: float, z: float) -> int:
	return cover_ij(roundi((x - x0) / cell), roundi((z - z0) / cell))


## The top of what can be driven on at a place, for something now at height y: a road or a bridge
## within reach (the highest not far above y), else the ground.
func surface(p: Vector2, y: float) -> float:
	var best := -INF
	var key := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for seg: Vector2i in _segs_near(key + Vector2i(dx, dz)):
				var r: Dictionary = road(seg.x)
				var pts: PackedVector2Array = r["pts"]
				var a := pts[seg.y]
				var b := pts[seg.y + 1]
				var ab := b - a
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
				if p.distance_to(a + ab * t) > float(r["w"]) / 2.0 + 0.3:
					continue
				var ys: PackedFloat32Array = r["ys"]
				var top := lerpf(ys[seg.y], ys[seg.y + 1], t) + float(LIFT.get(str(r["k"]), 0.1)) + 0.05
				if top <= y + 1.6 and top > best:
					best = top
	return best if best > -INF else ground(p.x, p.y)


# ---------------------------------------------------------------- the ground

func _environment() -> void:
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55  # the rest neutral, so the city isn't tinted blue by the sky
	env.ambient_light_color = Color(0.8, 0.78, 0.74)
	env.fog_enabled = true
	env.fog_density = haze  # a little haze over the basin
	env.fog_light_color = Color(0.78, 0.82, 0.88)
	env.fog_sky_affect = 0.3
	sky_mat.sky_top_color = Color(0.32, 0.5, 0.78)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.86)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1200.0
	add_child(sun)


func _update_sun() -> void:
	var up := sin(PI * (hour - 6.8) / 10.4)  # December: the sun up from about a quarter to seven to five
	var day := clampf(up * 3.0, 0.0, 1.0)
	# Light travels along the light's -Z, and yaw 0 looks north: so at noon the sun stands due south and its light runs north,
	# in the morning it is in the south-east, in the afternoon the south-west. (Until 22 Dec this read 180 - ..., which put
	# the sun in the north and had it rise in the west.)
	sun.rotation_degrees = Vector3(-maxf(up, 0.02) * 34.0, -(hour - 12.0) * 15.0, 0.0)
	sun.light_energy = day * 1.2
	sun.light_color = Color(1.0, 0.75, 0.55).lerp(Color(1, 0.97, 0.92), clampf(up * 2.0, 0.0, 1.0))
	sun.visible = day > 0.01
	sky_mat.sky_energy_multiplier = lerpf(0.05, 1.0, day)
	env.ambient_light_energy = lerpf(0.2, 1.0, day)
	env.fog_light_color = Color(0.07, 0.08, 0.12).lerp(Color(0.78, 0.82, 0.88), day)
	var dark := clampf(1.0 - day * 1.6, 0.0, 1.0)
	bmat.set_shader_parameter("night", dark)
	lamp_mat.emission_energy_multiplier = dark * 6.0


## The colour of the ground at a grid point: what covers it, shaded a little by how steep it is.
func _ground_col(i: int, j: int) -> Color:
	var h := _h(i, j)
	return _col_of(cover_ij(i, j), i, j, h, _h(i + 1, j) - h, _h(i, j + 1) - h)


## The colour of the ground at grid point i, j: covered by `cv`, rising `east` and `south` to the next points.
func _col_of(cv: int, i: int, j: int, _h0: float, east: float, south: float) -> Color:
	var c: Color = COVER_COL[cv]
	if is_water(cv):
		var w := float(((i * 73856093) ^ (j * 19349663)) & 1023) / 1023.0
		var o := c * (0.97 + w * 0.06)
		o.a = 1.0
		return o
	var shade := clampf(1.0 - (east * 0.5 - south * 0.3) / cell, 0.75, 1.15)
	var n := float(((i * 73856093) ^ (j * 19349663)) & 1023) / 1023.0  # a little speckle, so a field isn't one flat colour
	var out := c * (shade - 0.02 + n * 0.04)
	if cv == 13:
		out = out.lerp(Color(0.42, 0.37, 0.3), float(((i * 31) ^ (j * 17)) % 7) / 14.0)  # the slide: broken, slumped ground
	out.a = 1.0
	return out


## The far ground's colour at a coarse grid point (as _ground_col, its slope from the coarse neighbours).
func _coarse_col(ci: int, cj: int) -> Color:
	var cv := _cc(ci, cj)
	var c: Color = COVER_COL[cv]
	var i := ci * cstep
	var j := cj * cstep
	var n := float(((i * 73856093) ^ (j * 19349663)) & 1023) / 1023.0
	if is_water(cv):
		var o := c * (0.97 + n * 0.06)
		o.a = 1.0
		return o
	var h := _ch(ci, cj)
	var east := (_ch(ci + 1, cj) - h) / cstep
	var south := (_ch(ci, cj + 1) - h) / cstep
	var shade := clampf(1.0 - (east * 0.5 - south * 0.3) / cell, 0.75, 1.15)
	var out := c * (shade - 0.02 + n * 0.04)
	if cv == 13:
		out = out.lerp(Color(0.42, 0.37, 0.3), float(((i * 31) ^ (j * 17)) % 7) / 14.0)
	out.a = 1.0
	return out


## A piece of the ground as a mesh, every `step` grid points, `count` cells across; with a skirt round its
## edges (so no gap shows against the coarser ground beside it). `skip` (for the far ground): squares not to cover.
func _ground_mesh(i0: int, j0: int, count: int, step: int, skirt: bool, skip := {}) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var side := int(count / float(step)) + 1
	var drop := 0.25 if step == 1 else 0.9
	var coarse := step == cstep and i0 % cstep == 0 and j0 % cstep == 0  # the far ground: from the coarse grid alone
	var own := step == 1 and count == _per and i0 % _per == 0 and j0 % _per == 0
	var p1 := _per + 1
	var t := PackedByteArray()
	if own:
		t = _gtile(int(i0 / float(_per)) + int(j0 / float(_per)) * nx).duplicate()
		own = not t.is_empty()
	for jj in side:
		for ii in side:
			var i := mini(i0 + ii * step, gx - 1)
			var j := mini(j0 + jj * step, gz - 1)
			if coarse:
				var ci := int(i0 / float(cstep)) + ii
				var cj := int(j0 / float(cstep)) + jj
				var ch := _ch(ci, cj)
				verts.append(Vector3(x0 + i * cell, ch - drop, z0 + j * cell))
				var cdx := (_ch(ci + 1, cj) - _ch(ci - 1, cj)) / cstep
				var cdz := (_ch(ci, cj + 1) - _ch(ci, cj - 1)) / cstep
				norms.append(Vector3(-cdx, 2.0 * cell, -cdz).normalized())
				cols.append(_coarse_col(ci, cj))
				continue
			if own:
				# A square's own ground: read straight from its file, the next square's only at its far edges.
				var li := ii
				var lj := jj
				var q := lj * p1 + li
				var oh := t.decode_s16(q * 2) * 0.1
				var hl := t.decode_s16((q - 1) * 2) * 0.1 if li > 0 else _h(i - 1, j)
				var hr := t.decode_s16((q + 1) * 2) * 0.1 if li < _per else _h(i + 1, j)
				var hu := t.decode_s16((q - p1) * 2) * 0.1 if lj > 0 else _h(i, j - 1)
				var hd := t.decode_s16((q + p1) * 2) * 0.1 if lj < _per else _h(i, j + 1)
				verts.append(Vector3(x0 + i * cell, oh - drop, z0 + j * cell))
				norms.append(Vector3(-(hr - hl), 2.0 * cell, -(hd - hu)).normalized())
				cols.append(_col_of(t[p1 * p1 * 2 + q], i, j, oh, hr - oh, hd - oh))
				continue
			var h := _h(i, j)
			verts.append(Vector3(x0 + i * cell, h - drop, z0 + j * cell))
			var hx := _h(i + 1, j) - _h(i - 1, j)
			var hz := _h(i, j + 1) - _h(i, j - 1)
			norms.append(Vector3(-hx, 2.0 * cell, -hz).normalized())
			cols.append(_ground_col(i, j))
	var per := int(square / cell)
	for jj in side - 1:
		for ii in side - 1:
			if not skip.is_empty():
				var sq := floori(float(i0 + ii * step) / per) + floori(float(j0 + jj * step) / per) * nx
				if skip.has(sq):
					continue
			var a := jj * side + ii
			idx.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	if skirt:
		var rim: Array[int] = []
		for ii in side:
			rim.append(ii)
		for jj in range(1, side):
			rim.append(jj * side + side - 1)
		for ii in range(side - 2, -1, -1):
			rim.append((side - 1) * side + ii)
		for jj in range(side - 2, -1, -1):
			rim.append(jj * side)
		var first := verts.size()
		for q in rim:
			verts.append(verts[q] - Vector3(0, 8.0, 0))
			norms.append(norms[q])
			cols.append(cols[q].darkened(0.2))
		for q in rim.size() - 1:
			var a := rim[q]
			var b := rim[q + 1]
			idx.append_array([a, b, first + q, b, first + q + 1, first + q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	if idx.is_empty():
		return m
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The ground everywhere, coarsely, in blocks of squares; each block leaves out the squares drawn in detail.
func _coarse_ground() -> void:
	for k in nx * nz:
		var i := k % nx
		var j := floori(float(k) / nx)
		squares.append({"detail": null, "centre": Vector2(x0 + (i + 0.5) * square, z0 + (j + 0.5) * square), "banners": 0})
	var per := int(square / cell)
	var bx := ceili(float(nx) / BLOCK)
	var bz := ceili(float(nz) / BLOCK)
	var focus := _focus()
	for bj in bz:
		for bi in bx:
			var blk := {"mi": null, "i0": bi * BLOCK * per, "j0": bj * BLOCK * per, "dirty": false,
				"centre": Vector2(x0 + (bi + 0.5) * BLOCK * square, z0 + (bj + 0.5) * BLOCK * square)}
			_blocks.append(blk)
			if focus.distance_to(blk["centre"]) < _far_reach():
				_rebuild_block(blk)


## How far off the far ground is drawn: beyond the fog at street level; all of it from high enough (a county's blocks
## aren't all made at once).
func _far_reach() -> float:
	return FAR_GROUND + float(rig.distance) * 1.5 if rig != null else FAR_GROUND


## The far ground's blocks come and go with where you're looking: made within reach (nearest first, a few each frame:
## _far_todo), let go well beyond it.
func _far_blocks_step() -> void:
	var focus := _focus()
	var reach := _far_reach()
	_far_todo.clear()
	for blk in _blocks:
		var d := focus.distance_to(blk["centre"])
		if blk["mi"] == null and d < reach:
			blk["dirty"] = true
			_far_todo.append([d, blk])
		elif blk["mi"] != null and d > reach + 8000.0:
			(blk["mi"] as Node).queue_free()
			blk["mi"] = null
			blk["dirty"] = false
	_far_todo.sort_custom(func(a, b): return float(a[0]) < float(b[0]))


var _far_todo: Array = []  # [distance, block]: far blocks to make, nearest first


func _rebuild_block(blk: Dictionary) -> void:
	var per := int(square / cell)
	var i0 := int(blk["i0"])
	var j0 := int(blk["j0"])
	var skip := {}
	var bi := int(i0 / float(per))
	var bj := int(j0 / float(per))
	for j in range(bj, mini(bj + BLOCK, nz)):
		for i in range(bi, mini(bi + BLOCK, nx)):
			if squares[i + j * nx]["detail"] != null:
				skip[i + j * nx] = true
	if blk["mi"] == null:
		var mi := MeshInstance3D.new()
		mi.name = "Ground_%d_%d" % [bi, bj]
		mi.material_override = mat
		add_child(mi)
		blk["mi"] = mi
	(blk["mi"] as MeshInstance3D).mesh = _ground_mesh(i0, j0, BLOCK * per, COARSE, false, skip)
	blk["dirty"] = false


func _block_of(k: int) -> Dictionary:
	var bx := ceili(float(nx) / BLOCK)
	return _blocks[floori(float(k % nx) / BLOCK) + floori(floorf(float(k) / nx) / BLOCK) * bx]


# ---------------------------------------------------------------- drawing a square in detail

## Squares near where you're looking are drawn in detail (a few each frame); far ones let go.
func _stream(all_now := false) -> void:
	var focus := _focus()
	var reach := detail_reach + clampf(float(rig.distance) - 600.0, 0.0, 1200.0)
	var want: Array = []
	var ci := floori((focus.x - x0) / square)
	var cj := floori((focus.y - z0) / square)
	var span := ceili((reach + FAR - NEAR) / square) + 1
	for j in range(maxi(cj - span, 0), mini(cj + span + 1, nz)):
		for i in range(maxi(ci - span, 0), mini(ci + span + 1, nx)):
			var k := i + j * nx
			if g_has[k] != 1:
				continue  # beyond the region's outline (the county line): the far ground covers it
			var sq: Dictionary = squares[k]
			var d := focus.distance_to(sq["centre"])
			if d < reach and sq["detail"] == null and not _queue.has(k):
				want.append([d, k])
	for k in _detailed.keys():
		var sq: Dictionary = squares[k]
		if focus.distance_to(sq["centre"]) > reach + (FAR - NEAR):
			_let_go(k)
	want.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	_queue.clear()
	for w in want:
		_queue.append(int(w[1]))
	if all_now:
		while not _queue.is_empty():
			_detail(_queue.pop_front())
		for blk in _blocks:
			if bool(blk["dirty"]):
				_rebuild_block(blk)


var _detailed := {}  # squares drawn in detail


func _focus() -> Vector2:
	if car != null and car.visible and mode == "drive":
		return Vector2(car.position.x, car.position.z)
	if rig == null:
		return _xz(start_car.x, start_car.y)  # (before the camera is made: where you start)
	return Vector2(rig.position.x, rig.position.z)


func _let_go(k: int) -> void:
	var sq: Dictionary = squares[k]
	(sq["detail"] as Node).queue_free()
	sq["detail"] = null
	sq["tile"] = null
	banner_count -= int(sq["banners"])
	sq["banners"] = 0
	_detailed.erase(k)
	_block_of(k)["dirty"] = _block_of(k)["mi"] != null


func _detail(k: int) -> void:
	var sq: Dictionary = squares[k]
	if sq["detail"] != null:
		return
	var tile := _read_tile(k)
	var root := Node3D.new()
	root.name = "Square_%d" % k
	var per := int(square / cell)
	var g := MeshInstance3D.new()
	g.mesh = _ground_mesh((k % nx) * per, floori(float(k) / nx) * per, per, 1, true)
	g.material_override = mat
	root.add_child(g)
	var bt := Tri.new()
	_draw_roads(bt, k)
	_draw_pools(bt, tile)
	metro.call("draw_square", bt, k)
	root.add_child(bt.commit(mat))
	var bb := Tri.new()
	_draw_bld(bb, tile, -1, k)
	build.call("draw_added", bb, k, false)
	root.add_child(bb.commit(bmat))
	_furniture(root, k)
	sq["banners"] = _square_banners(root, k, tile) if banners else 0
	banner_count += int(sq["banners"])
	add_child(root)
	sq["detail"] = root
	sq["tile"] = tile
	_detailed[k] = true
	_block_of(k)["dirty"] = _block_of(k)["mi"] != null


func _draw_pools(bt: Tri, tile: Dictionary) -> void:
	for pl in tile["pools"]:
		var poly: PackedVector2Array = pl[0]
		var y := float(pl[1]) + 0.12
		var tris := Geometry2D.triangulate_polygon(poly)
		for t in range(0, tris.size(), 3):
			bt.v.append_array([_v3(poly[tris[t]], y), _v3(poly[tris[t + 1]], y), _v3(poly[tris[t + 2]], y)])
			for z in 3:
				bt.n.append(Vector3.UP)
				bt.c.append(Color(0.25, 0.62, 0.78))
		for q in poly.size():
			var a := poly[q]
			var b := poly[(q + 1) % poly.size()]
			bt.quad(_v3(a, y + 0.25), _v3(b, y + 0.25), _v3(b, y), _v3(a, y), Color(0.85, 0.84, 0.8))


## Triangles gathered into one mesh.
class Tri:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()  # used only by the buildings' Tri (see wall_uv)
	var uv2 := PackedVector2Array()

	## Triangles with their own UVs: for the buildings, whose walls carry windows.
	func add(pts: Array, nn: Vector3, col: Color, uvs: Array, kind: float) -> void:
		for k in pts.size():
			v.append(pts[k])
			n.append(nn)
			c.append(col)
			uv.append(uvs[k])
			uv2.append(Vector2(kind, 0.0))

	func wall_uv(a: Vector3, b: Vector3, top: float, bottom: float, out: Vector3, col: Color, u0: float, u1: float, foot: float, kind: float) -> void:
		var p0 := Vector3(a.x, bottom, a.z)
		var p1 := Vector3(b.x, bottom, b.z)
		var p2 := Vector3(b.x, top, b.z)
		var p3 := Vector3(a.x, top, a.z)
		var t0 := Vector2(u0, bottom - foot)
		var t1 := Vector2(u1, bottom - foot)
		var t2 := Vector2(u1, top - foot)
		var t3 := Vector2(u0, top - foot)
		add([p0, p1, p2, p0, p2, p3], out, col, [t0, t1, t2, t0, t2, t3], kind)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
		var nn := (b - a).cross(e - a)
		if nn.length_squared() < 1e-10:
			nn = (d - b).cross(e - b)
		nn = nn.normalized()
		if nn.y < -0.01:
			nn = -nn
		v.append_array([a, b, d, a, d, e])
		for k in 6:
			n.append(nn)
			c.append(col)

	func wall(a: Vector3, b: Vector3, top: float, bottom: float, out: Vector3, col: Color) -> void:
		var p0 := Vector3(a.x, bottom, a.z)
		var p1 := Vector3(b.x, bottom, b.z)
		var p2 := Vector3(b.x, top, b.z)
		var p3 := Vector3(a.x, top, a.z)
		v.append_array([p0, p1, p2, p0, p2, p3])
		for k in 6:
			n.append(out)
			c.append(col)

	func commit(m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.material_override = m
		if v.is_empty():
			return mi
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		if not uv.is_empty():
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_TEX_UV2] = uv2
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = am
		return mi


## What the camera settles on: the ground, or while driving the car's own height, so on a bridge or a high freeway it stays
## up with the car instead of sinking toward the ground under the deck (19 Dec: the camera went under the Sixth Street
## Viaduct).
func _rig_ground(x: float, z: float) -> float:
	if mode == "drive" and car != null:
		return car.position.y
	return ground(x, z)


const PIER_COL := Color(0.5, 0.49, 0.47)


## A block standing on the plan: centre c, half-sizes hu along u and hv along v, from top down to bottom; its four sides
## and its underside.
func _pillar(bt: Tri, c: Vector2, u: Vector2, v: Vector2, hu: float, hv: float, top: float, bottom: float, col: Color) -> void:
	var o := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for q in 4:
		var p0: Vector2 = c + u * hu * o[q].x + v * hv * o[q].y
		var p1: Vector2 = c + u * hu * o[(q + 1) % 4].x + v * hv * o[(q + 1) % 4].y
		bt.wall(_v3(p0, 0), _v3(p1, 0), top, bottom, _v3((p0 + p1) / 2.0 - c, 0).normalized(), col)
	var k := [c + u * hu + v * hv, c - u * hu + v * hv, c - u * hu - v * hv, c + u * hu - v * hv]
	bt.quad(_v3(k[0], bottom), _v3(k[1], bottom), _v3(k[2], bottom), _v3(k[3], bottom), col.darkened(0.25))


var _no_piers: Array = []  # [from, to, reach]: stretches of bridge with no piers of the scene's own (the viaduct's bents, the hung spans)
var _no_piers_made := false


func _pierless(p: Vector2) -> bool:
	if not _no_piers_made:
		_no_piers_made = true
		for lm in map.get("landmarks", []):
			if str(lm["kind"]) in ["suspension", "cablestay"]:
				# A suspension bridge hangs from its cables between its anchorages; a cable-stayed one between its towers.
				var a := Vector2(float(lm["from"][0]), float(lm["from"][1]))
				var e := Vector2(float(lm["to"][0]), float(lm["to"][1]))
				var u := (e - a).normalized()
				var mid := a.distance_to(e) / 2.0
				var reach := float(lm["span"]) / 2.0 + (154.0 if str(lm["kind"]) == "suspension" else 0.0)
				_no_piers.append([a + u * maxf(mid - reach, 0.0), a + u * minf(mid + reach, mid * 2.0), float(lm.get("half", 12.0)) + 8.0])
			for z: Array in lm.get("nopiers", []):
				# A structure that stands on its own piers (Portland's bridges): [x0, z0, x1, z1, reach].
				_no_piers.append([Vector2(float(z[0]), float(z[1])), Vector2(float(z[2]), float(z[3])), float(z[4])])
			if str(lm["kind"]) == "arches":
				var raw: Array = lm.get("path", [])
				for k in range(0, raw.size() - 5, 3):
					_no_piers.append([Vector2(float(raw[k]), float(raw[k + 1])), Vector2(float(raw[k + 3]), float(raw[k + 4])), 25.0])
	for z in _no_piers:
		var a: Vector2 = z[0]
		var ab: Vector2 = z[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1.0), 0.0, 1.0)
		if p.distance_to(a + ab * t) < float(z[2]):
			return true
	return false


func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _draw_roads(bt: Tri, k: int) -> void:
	for run in runs_in(k):
		if (r_flags[int(run[0])] & 2) != 0:
			continue
		var r := road(int(run[0]))
		var kind := str(r["k"])
		var pts: PackedVector2Array = r["pts"]
		var ys: PackedFloat32Array = r["ys"]
		var nor: PackedVector2Array = r["nor"]
		var w := float(r["w"])
		var half := w / 2.0
		var lift := float(LIFT.get(kind, 0.1))
		var col: Color = ROAD_COL.get(kind, ROAD_COL["residential"])
		var bridge := bool(r["b"])
		var fwy := kind in ["motorway", "motorway_link", "trunk", "trunk_link"]
		var walks := sidewalks and kind in WALKS and not bridge
		for i in range(int(run[1]), int(run[2])):
			var a := pts[i]
			var b := pts[i + 1]
			var na := nor[i]
			var nb := nor[i + 1]
			var ya := ys[i] + lift
			var yb := ys[i + 1] + lift
			var patch := col
			if bool(r["slide"]) and kind not in ["footway", "path", "track", "steps"]:
				patch = col.lightened(0.12 * float((i * 7 + int(run[0])) % 3)) if i % 3 != 0 else col.darkened(0.25)
			bt.quad(_v3(a + na * half, ya), _v3(a - na * half, ya), _v3(b - nb * half, yb), _v3(b + nb * half, yb), patch)
			var spans := _open_spans(r, i)
			if walks:
				# Sidewalks, a kerb above the road, stopping at the kerb of any road that meets this one.
				for sp: Vector2 in spans:
					var p0 := a.lerp(b, sp.x)
					var p1 := a.lerp(b, sp.y)
					var n0 := na.lerp(nb, sp.x).normalized()
					var n1 := na.lerp(nb, sp.y).normalized()
					var y0 := lerpf(ya, yb, sp.x)
					var y1 := lerpf(ya, yb, sp.y)
					for sgn: float in [-1.0, 1.0]:
						bt.quad(_v3(p0 + n0 * sgn * half, y0 + 0.15), _v3(p0 + n0 * sgn * (half + 2.4), y0 + 0.15),
							_v3(p1 + n1 * sgn * (half + 2.4), y1 + 0.15), _v3(p1 + n1 * sgn * half, y1 + 0.15), Color(0.72, 0.71, 0.67))
						bt.wall(_v3(p0 + n0 * sgn * half, 0), _v3(p1 + n1 * sgn * half, 0), y0 + 0.15, y0 - 0.05, _v3(-n0 * sgn, 0), Color(0.62, 0.61, 0.58))
						bt.wall(_v3(p0 + n0 * sgn * (half + 2.4), 0), _v3(p1 + n1 * sgn * (half + 2.4), 0), y0 + 0.15, y0 - 1.5, _v3(n0 * sgn, 0), Color(0.6, 0.59, 0.55))
			if bridge:
				# The deck: its edges, its underside, its parapets; a pier where it's high enough to need one.
				for sgn: float in [-1.0, 1.0]:
					var ea := a + na * sgn * half
					var eb := b + nb * sgn * half
					bt.wall(_v3(ea, 0), _v3(eb, 0), ya, ya - 1.4, _v3(na * sgn, 0), Color(0.62, 0.61, 0.58))
					bt.quad(_v3(ea, ya + 0.9), _v3(eb, yb + 0.9), _v3(eb, yb), _v3(ea, ya), Color(0.72, 0.71, 0.68))
				bt.quad(_v3(a + na * half, ya - 1.4), _v3(a - na * half, ya - 1.4), _v3(b - nb * half, yb - 1.4), _v3(b + nb * half, yb - 1.4), Color(0.45, 0.44, 0.42))
				var gy := ground(a.x, a.y)
				if i % 4 == 2 and ya - gy > 4.0 and not _pierless(a):
					# A bent: a cap beam across under the deck on concrete columns (one under a narrow deck).
					var dir := (b - a).normalized()
					var cap := ya - 2.8
					var cols: Array = [a] if half < 5.0 else [a + na * half * 0.55, a - na * half * 0.55]
					for c in cols:
						_pillar(bt, c, dir, na, 1.1, 1.1, cap, gy - 0.5, PIER_COL)
					_pillar(bt, a, dir, na, 0.9, maxf(half * 0.92, 1.3), ya - 1.4, cap, PIER_COL)
			elif not walks:
				# A verge down the sides, so a road on a slope doesn't float.
				for sgn: float in [-1.0, 1.0]:
					bt.wall(_v3(a + na * sgn * half, 0), _v3(b + nb * sgn * half, 0), ya, ys[i] - 1.5, _v3(na * sgn, 0), col.darkened(0.2))
			# Lane lines: a freeway's every 3.66 m, dashed, with solid edge lines; a two-way street's centre line.
			if fwy and i % 2 == 0:
				var lanes := maxi(int(r["lanes"]), 1)
				var left := -half + 0.6
				var seg := b - a
				var dash := minf(3.0, seg.length())
				for l in range(1, lanes):
					var off := left + l * 3.66
					_paint(bt, a, na, a + seg.normalized() * dash, nb, -off, 0.12, ya + 0.02, Color(0.92, 0.92, 0.88))
			if fwy:
				_paint(bt, a, na, b, nb, -(-half + 0.6), 0.15, ya + 0.02, Color(0.95, 0.85, 0.3))
				_paint(bt, a, na, b, nb, -(half - 2.4), 0.15, ya + 0.02, Color(0.92, 0.92, 0.88))
			elif kind in ["primary", "secondary", "tertiary", "unclassified", "trunk"] or (kind == "residential" and int(r["lanes"]) >= 3):
				_street_lines(bt, r, i, a, b, na, nb, ya, yb, spans)


## The parts of a stretch of road (as shares of it, from and to) that aren't inside a junction.
func _open_spans(r: Dictionary, i: int) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(0.0, 1.0)]
	var cuts: PackedFloat32Array = r["cuts"]
	if cuts.is_empty():
		return out
	_len(r)
	var cum: PackedFloat32Array = r["cum"]
	var s0 := cum[i]
	var s1 := cum[i + 1]
	var length := maxf(s1 - s0, 0.001)
	for c in range(0, cuts.size(), 2):
		var lo := (cuts[c] - cuts[c + 1] - s0) / length
		var hi := (cuts[c] + cuts[c + 1] - s0) / length
		if hi <= 0.0 or lo >= 1.0:
			continue
		var next: Array[Vector2] = []
		for sp in out:
			if hi <= sp.x or lo >= sp.y:
				next.append(sp)
				continue
			if lo > sp.x:
				next.append(Vector2(sp.x, lo))
			if hi < sp.y:
				next.append(Vector2(hi, sp.y))
		out = next
	return out


## A street's lines, by its lanes: a double yellow down the middle (or a centre turn lane between two
## yellow lines, on a street with an odd number of lanes), and broken white lines between the lanes
## each way. One-way streets: broken white lines between their lanes.
func _street_lines(bt: Tri, r: Dictionary, i: int, a: Vector2, b: Vector2, na: Vector2, nb: Vector2, ya: float, yb: float, spans: Array[Vector2]) -> void:
	var total := maxi(int(r["lanes"]), 1)
	var one_way := str(r["o"]) in ["yes", "-1"]
	var yellow := Color(0.95, 0.8, 0.25)
	var white := Color(0.92, 0.92, 0.88)
	var dashed := i % 2 == 0
	for sp in spans:
		var p0 := a.lerp(b, sp.x)
		var p1 := a.lerp(b, sp.y)
		var y := lerpf(ya, yb, sp.x) + 0.02
		var dash_end := p0 + (p1 - p0).normalized() * minf(3.0, p0.distance_to(p1))
		if one_way:
			if dashed:
				for k in range(1, total):
					_paint(bt, p0, na, dash_end, nb, (k - total / 2.0) * 3.3, 0.12, y, white)
			continue
		var per := clampi(total >> 1, 1, 8)
		var middle := (total - per * 2) * 3.3 / 2.0
		if middle > 0.1:
			for sgn: float in [-1.0, 1.0]:
				_paint(bt, p0, na, p1, nb, sgn * middle, 0.14, y, yellow)
		elif str(r["k"]) != "residential":
			for sgn: float in [-1.0, 1.0]:
				_paint(bt, p0, na, p1, nb, sgn * 0.15, 0.1, y, yellow)
		if dashed:
			for k in range(1, per):
				for sgn: float in [-1.0, 1.0]:
					_paint(bt, p0, na, dash_end, nb, sgn * (middle + 3.3 * k), 0.12, y, white)


## A painted line `off` metres to the right of a segment's middle (the left is +normal), `w` wide.
func _paint(bt: Tri, a: Vector2, na: Vector2, b: Vector2, nb: Vector2, off: float, w: float, y: float, col: Color) -> void:
	var pa := a - na * off
	var pb := b - nb * off
	bt.quad(_v3(pa + na * w / 2.0, y), _v3(pa - na * w / 2.0, y), _v3(pb - nb * w / 2.0, y), _v3(pb + nb * w / 2.0, y), col)


## Buildings from a square's file (k its square) or the towers (k -2): drawn as they are now, changed where
## something was done to them, and not at all where they've come down (la_build.gd keeps what was done).
func _draw_bld(bt: Tri, d: Dictionary, only: int, k := -1) -> void:
	var meta: PackedInt32Array = d["meta"]
	var verts: PackedVector2Array = d["verts"]
	var list: Array = range(int(d["count"])) if only < 0 else _towers_sq.get(only, [])
	var edits: Dictionary = build.state.get("edits", {}) if build != null else {}
	for n: int in list:
		if not edits.is_empty():
			var key := ("t:%d" % n) if k == -2 else ("%d:%d" % [k, n])
			if edits.has(key):
				if build.hidden(key):
					continue
				var changed: PackedInt32Array = build.changed_meta(key, meta, n * b_stride)
				if not changed.is_empty():
					_draw_one(bt, changed, verts, 0)
					continue
		_draw_one(bt, meta, verts, n)


func _draw_one(bt: Tri, meta: PackedInt32Array, verts: PackedVector2Array, n: int) -> void:
	var none := Vector2.ZERO
	var m := n * b_stride
	var top_h := meta[m + 3] / 100.0
	var start := meta[m]
	var cnt := meta[m + 1]
	var base := meta[m + 2] / 100.0
	var packed := meta[m + 4]
	var col := _unpack(packed)
	var low := meta[m + 6] / 100.0
	var shape := meta[m + 7]
	var rise := meta[m + 8] / 100.0 if shape != 0 else 0.0
	var kind := float(meta[m + 10])
	var poly := verts.slice(start, start + cnt)
	var area := 0.0
	var mid := Vector2.ZERO
	for q in cnt:
		area += poly[q].cross(poly[(q + 1) % cnt])
		mid += poly[q]
	mid /= cnt
	# Every outline is taken the same way round. Walls and roofs are wound by the outline's order, and a face wound
	# backwards is one the renderer takes for a back: it turns its normal about, so the building got no sun on any side,
	# and with shade worked out from the picture (SSAO, in Kettle Driver's high picture) stood black. One outline in
	# fourteen in Downtown came the other way round (22 Dec).
	if area < 0.0:
		poly.reverse()
	var turn := 1.0
	var top := base + top_h
	var eaves := top - rise
	var bottom := base + low if low > 0.0 else base - 0.6
	var along := 0.0
	for q in cnt:
		var a := poly[q]
		var b := poly[(q + 1) % cnt]
		var e := (b - a).normalized()
		var out := Vector3(e.y, 0.0, -e.x) * turn
		var shade := 0.9 + 0.1 * absf(out.x)
		var length := a.distance_to(b)
		# Windows start a little in from each corner.
		bt.wall_uv(_v3(a, 0), _v3(b, 0), eaves, bottom, out, col * shade, along + 0.6, along + length + 0.6, base, kind if length > 3.0 else 0.0)
		along += length + 1.3
	var roof := col.darkened(0.12)
	if meta[m + 9] != -1:
		roof = _unpack(meta[m + 9])
	if shape == 0 or rise <= 0.0:
		var tris := Geometry2D.triangulate_polygon(poly)
		for t in range(0, tris.size(), 3):
			bt.add([_v3(poly[tris[t]], eaves), _v3(poly[tris[t + 1]], eaves), _v3(poly[tris[t + 2]], eaves)], Vector3.UP, roof, [none, none, none], 0.0)
		if low > 0.0:
			for t in range(0, tris.size(), 3):  # (the underside: wound the other way, to face down)
				bt.add([_v3(poly[tris[t]], bottom), _v3(poly[tris[t + 2]], bottom), _v3(poly[tris[t + 1]], bottom)], Vector3.DOWN, col.darkened(0.3), [none, none, none], 0.0)
	else:
		# A pyramid (hipped and gabled roofs too, near enough), or a dome: rings drawn in toward the middle.
		var rings := 1 if shape == 1 else 6
		for j in rings:
			var f0 := float(j) / rings
			var f1 := float(j + 1) / rings
			var s0 := 1.0 - f0 if shape == 1 else cos(PI / 2.0 * f0)
			var s1 := 1.0 - f1 if shape == 1 else cos(PI / 2.0 * f1)
			var y0 := eaves + rise * (f0 if shape == 1 else sin(PI / 2.0 * f0))
			var y1 := eaves + rise * (f1 if shape == 1 else sin(PI / 2.0 * f1))
			for q in cnt:
				var a := poly[q]
				var b := poly[(q + 1) % cnt]
				var p00 := _v3(mid + (a - mid) * s0, y0)
				var p01 := _v3(mid + (b - mid) * s0, y0)
				var p11 := _v3(mid + (b - mid) * s1, y1)
				var p10 := _v3(mid + (a - mid) * s1, y1)
				var nn := (p01 - p00).cross(p10 - p00).normalized()
				if nn.y < 0.0:
					nn = -nn
				bt.add([p00, p01, p11, p00, p11, p10], nn, roof, [none, none, none, none, none, none], 0.0)


func _unpack(packed: int) -> Color:
	return Color(((packed >> 16) & 255) / 255.0, ((packed >> 8) & 255) / 255.0, (packed & 255) / 255.0)


## The towers, everywhere at once: the skyline is seen from the hills, and from the beach.
func _skyline() -> void:
	var bt := Tri.new()
	_draw_bld(bt, towers, -1, -2)
	if build != null:
		build.call("draw_added", bt, -1, true)
	var mi := bt.commit(bmat)
	mi.name = "Skyline"
	add_child(mi)
	_sky_mi = mi


var _sky_mi: MeshInstance3D


## The skyline again, after a tower was changed (or one over 40 m was built).
func _redo_skyline() -> void:
	if _sky_mi != null:
		_sky_mi.queue_free()
	_skyline()


## The freeways, everywhere, plainly: so they show from far off as they do from a plane. (Close by, each
## square's roads are drawn in full over them.)
func _far_freeways() -> void:
	var bt := Tri.new()
	for ri in nr:
		var kind := kind_of(ri)
		if (r_flags[ri] & 2) != 0 or kind not in ["motorway", "trunk"]:
			continue
		var a := r_poff[ri]
		var e := r_poff[ri + 1]
		var half := r_w[ri] / 2.0
		var col: Color = ROAD_COL[kind]
		var i := a
		while i < e - 1:
			var j := mini(i + 3, e - 1)
			var p := all_pts[i]
			var q := all_pts[j]
			var d := (q - p).normalized()
			var nn := Vector2(-d.y, d.x) * half
			bt.quad(_v3(p + nn, all_ys[i] + 0.04), _v3(p - nn, all_ys[i] + 0.04), _v3(q - nn, all_ys[j] + 0.04), _v3(q + nn, all_ys[j] + 0.04), col)
			i = j
	var mi := bt.commit(mat)
	mi.name = "FarFreeways"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_water() -> void:
	var bt := Tri.new()
	for w in map["water"]:
		var flat: Array = w["p"]
		var poly := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			poly.append(Vector2(float(flat[i]), float(flat[i + 1])))
		var y := float(w["y"])
		var tris := Geometry2D.triangulate_polygon(poly)
		for t in range(0, tris.size(), 3):
			bt.v.append_array([_v3(poly[tris[t]], y), _v3(poly[tris[t + 1]], y), _v3(poly[tris[t + 2]], y)])
			for z in 3:
				bt.n.append(Vector3.UP)
				bt.c.append(Color(0.24, 0.4, 0.5))
	var mi := bt.commit(mat)
	mi.name = "Water"
	add_child(mi)
	# The landmarks, always drawn: they're what you look for from the hills.
	landmarks = landmarks_script.new()
	landmarks.s = self
	var lt := Tri.new()
	var lg := Tri.new()
	landmarks.set("glow", lg)
	landmarks.call("build", lt)
	var lmi := lt.commit(mat)
	lmi.name = "Landmarks"
	add_child(lmi)
	var lgi := lg.commit(glow_mat)
	lgi.name = "Signs"
	add_child(lgi)


## Piers, breakwaters, runways: always drawn.
func _build_coast() -> void:
	var bt := Tri.new()
	var rock := Color(0.5, 0.47, 0.42)
	var wood := Color(0.55, 0.46, 0.36)
	var deck_col := Color(0.62, 0.58, 0.52)
	for pr in map.get("piers", []):
		var flat: Array = pr["p"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if pts.size() < 2:
			continue
		var kind := str(pr["k"])
		var line := int(pr.get("line", 0)) == 1 or pts.size() < 3
		var wet := bool(pr.get("wet", false))
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		if kind == "pier":
			var deck := 7.5 if str(pr["n"]) == "Santa Monica Pier" else (1.0 if line and length < 140.0 and wet else 4.0)
			if not wet:
				deck = float(pr["y"]) + 0.6
			if line:
				var w := float(pr["w"]) if float(pr["w"]) > 0.5 else 2.6
				for i in pts.size() - 1:
					var a := pts[i]
					var b := pts[i + 1]
					var d := (b - a).normalized()
					var nn := Vector2(-d.y, d.x) * w / 2.0
					bt.quad(_v3(a + nn, deck), _v3(a - nn, deck), _v3(b - nn, deck), _v3(b + nn, deck), deck_col if deck > 2.0 else wood)
					if deck > 2.0:
						var s := 0.0
						var seg := a.distance_to(b)
						while s < seg:
							var p := a + d * s
							for sgn: float in [-1.0, 1.0]:
								var c := p + nn * sgn * 0.8
								bt.wall(_v3(c - d * 0.3, 0), _v3(c + d * 0.3, 0), deck, -0.5, _v3(d, 0), wood.darkened(0.3))
							s += 9.0
			else:
				var tris := Geometry2D.triangulate_polygon(pts)
				for t in range(0, tris.size(), 3):
					bt.v.append_array([_v3(pts[tris[t]], deck), _v3(pts[tris[t + 1]], deck), _v3(pts[tris[t + 2]], deck)])
					for z in 3:
						bt.n.append(Vector3.UP)
						bt.c.append(deck_col)
				for i in pts.size():
					var a := pts[i]
					var b := pts[(i + 1) % pts.size()]
					bt.quad(_v3(a, deck + 1.0), _v3(b, deck + 1.0), _v3(b, deck - 1.2), _v3(a, deck - 1.2), wood)
				# Piles under it, on a grid.
				var box := Rect2(pts[0], Vector2.ZERO)
				for q in pts:
					box = box.expand(q)
				var x := box.position.x
				while x < box.end.x:
					var z := box.position.y
					while z < box.end.y:
						var c := Vector2(x, z)
						if Geometry2D.is_point_in_polygon(c, pts) and ground(c.x, c.y) < deck - 2.0:
							bt.wall(_v3(c + Vector2(-0.3, 0), 0), _v3(c + Vector2(0.3, 0), 0), deck - 1.2, -1.0, Vector3(0, 0, 1), wood.darkened(0.35))
							bt.wall(_v3(c + Vector2(0, -0.3), 0), _v3(c + Vector2(0, 0.3), 0), deck - 1.2, -1.0, Vector3(1, 0, 0), wood.darkened(0.35))
						z += 8.0
					x += 8.0
		elif kind in ["breakwater", "groyne"]:
			var w := float(pr["w"]) if float(pr["w"]) > 1.0 else (16.0 if kind == "breakwater" else 7.0)
			var top := 4.2 if kind == "breakwater" else 2.4
			if line:
				for i in pts.size() - 1:
					var a := pts[i]
					var b := pts[i + 1]
					var d := (b - a).normalized()
					var nn := Vector2(-d.y, d.x)
					var shade := rock * (0.9 + 0.2 * float((i * 37) % 5) / 5.0)
					shade.a = 1.0
					bt.quad(_v3(a + nn * w * 0.2, top), _v3(a - nn * w * 0.2, top), _v3(b - nn * w * 0.2, top), _v3(b + nn * w * 0.2, top), shade)
					for sgn: float in [-1.0, 1.0]:
						bt.quad(_v3(a + nn * sgn * w * 0.2, top), _v3(b + nn * sgn * w * 0.2, top), _v3(b + nn * sgn * w * 0.6, -1.0), _v3(a + nn * sgn * w * 0.6, -1.0), shade.darkened(0.1))
	for rw in map.get("runways", []):
		var flat: Array = rw["p"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		var runway := str(rw["k"]) == "runway"
		var w := float(rw["w"])
		var total := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var d := (b - a).normalized()
			var nn := Vector2(-d.y, d.x)
			var ya := ground(a.x, a.y) + 0.06
			var yb := ground(b.x, b.y) + 0.06
			bt.quad(_v3(a + nn * w / 2.0, ya), _v3(a - nn * w / 2.0, ya), _v3(b - nn * w / 2.0, yb), _v3(b + nn * w / 2.0, yb), Color(0.27, 0.27, 0.28) if runway else Color(0.31, 0.31, 0.32))
			var seg := a.distance_to(b)
			var s := 0.0
			while s < seg:
				var p := a + d * s
				var y := lerpf(ya, yb, s / seg) + 0.02
				if runway:
					if fmod(total + s, 60.0) < 36.0:
						var q := p + d * minf(30.0, seg - s)
						bt.quad(_v3(p + nn * 0.45, y), _v3(p - nn * 0.45, y), _v3(q - nn * 0.45, y), _v3(q + nn * 0.45, y), Color(0.92, 0.92, 0.9))
				else:
					var q := p + d * minf(10.0, seg - s)
					bt.quad(_v3(p + nn * 0.15, y), _v3(p - nn * 0.15, y), _v3(q - nn * 0.15, y), _v3(q + nn * 0.15, y), Color(0.9, 0.75, 0.2))
				s += 10.0 if not runway else 60.0
			total += seg
		if runway and pts.size() >= 2:
			# Threshold bars at each end.
			for e in 2:
				var at := pts[0] if e == 0 else pts[pts.size() - 1]
				var into := (pts[1] - pts[0]).normalized() if e == 0 else (pts[pts.size() - 2] - pts[pts.size() - 1]).normalized()
				var nn := Vector2(-into.y, into.x)
				var y := ground(at.x, at.y) + 0.09
				for bar in range(-7, 8):
					if bar == 0:
						continue
					var c := at + into * 8.0 + nn * bar * (w / 16.0)
					bt.quad(_v3(c + nn * 0.9, y), _v3(c - nn * 0.9, y), _v3(c - nn * 0.9 + into * 45.0, y), _v3(c + nn * 0.9 + into * 45.0, y), Color(0.93, 0.93, 0.9))
	var mi := bt.commit(mat)
	mi.name = "Coast"
	add_child(mi)


# ---------------------------------------------------------------- along the streets: trees, lights, signals

func _furniture_meshes() -> void:
	var t := Tri.new()
	_prism(t, Vector3.ZERO, 0.18, 3.0, 6, Color(0.36, 0.27, 0.2))
	_blob(t, Vector3(0, 4.6, 0), 2.6, 2.2, Color(0.27, 0.42, 0.22))
	_tree_mesh = _to_mesh(t, mat)
	var f := Tri.new()
	if conifers:
		# A Douglas fir: a tall trunk, its crown in four tiers narrowing to the top (scaled 0.7 to 1.4 each).
		_prism(f, Vector3.ZERO, 0.3, 6.0, 5, Color(0.33, 0.25, 0.19))
		for q in 4:
			_cone(f, Vector3(0, 4.0 + q * 4.2, 0), 3.4 - q * 0.65, 6.5, 7, Color(0.13, 0.27, 0.17).lightened(q * 0.03))
	else:
		_prism(f, Vector3.ZERO, 0.22, 3.5, 5, Color(0.36, 0.27, 0.2))
		_blob(f, Vector3(0, 5.2, 0), 3.4, 2.6, Color(0.25, 0.36, 0.2))
	_forest_mesh = _to_mesh(f, mat)
	# A grove's tree: an orange tree, low, round and dark, its crown nearly to the ground (twelve triangles: a grove is
	# thousands of them).
	var gt := Tri.new()
	var leaf := Color(0.15, 0.31, 0.13)
	for q in 6:
		var a0 := TAU * q / 6.0
		var a1 := TAU * (q + 1) / 6.0
		var p0 := Vector3(cos(a0) * 2.5, 1.6, sin(a0) * 2.5)
		var p1 := Vector3(cos(a1) * 2.5, 1.6, sin(a1) * 2.5)
		var out := Vector3(cos((a0 + a1) / 2.0), 0.6, sin((a0 + a1) / 2.0)).normalized()
		gt.v.append_array([p0, p1, Vector3(0, 4.3, 0), p1, p0, Vector3(0, 0.5, 0)])
		for z in 3:
			gt.n.append(out)
			gt.c.append(leaf)
		for z in 3:
			gt.n.append(Vector3(out.x, -0.5, out.z).normalized())
			gt.c.append(leaf.darkened(0.25))
	_grove_mesh = _to_mesh(gt, mat)
	var p := Tri.new()
	_prism(p, Vector3.ZERO, 0.2, 14.0, 6, Color(0.5, 0.42, 0.33))
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var tip := Vector3(0, 13.2, 0) + d * 3.2
		p.quad(Vector3(0, 14.2, 0) + d.cross(Vector3.UP) * 0.35, Vector3(0, 14.2, 0) - d.cross(Vector3.UP) * 0.35, tip - d.cross(Vector3.UP) * 0.1, tip + d.cross(Vector3.UP) * 0.1, Color(0.28, 0.45, 0.22))
	_palm_mesh = _to_mesh(p, mat)
	var l := Tri.new()
	_prism(l, Vector3.ZERO, 0.1, 8.5, 6, Color(0.42, 0.44, 0.45))
	_box3(l, Vector3(0.9, 8.4, 0), Vector3(1.8, 0.12, 0.12), Color(0.42, 0.44, 0.45))
	_lamp_mesh = _to_mesh(l, mat)
	var head := Tri.new()
	_box3(head, Vector3(1.7, 8.25, 0), Vector3(0.7, 0.22, 0.38), Color(1, 1, 1))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = head.v
	arr[Mesh.ARRAY_NORMAL] = head.n
	_lamp_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_lamp_mesh.surface_set_material(1, lamp_mat)
	# A banner on a street light's bracket, toward the street: printed on both faces, so neither reads backwards.
	_banner_mesh = ArrayMesh.new()
	if not banners:
		return
	banner_mat = _poster_material("banner_zora.png")
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	var buv := PackedVector2Array()
	for face: float in [1.0, -1.0]:
		var z := 0.02 * face
		var corners := [Vector3(0.12, 7.9, z), Vector3(1.62, 7.9, z), Vector3(1.62, 4.9, z), Vector3(0.12, 4.9, z)]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)] if face > 0.0 else [Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]
		var order := [0, 1, 2, 0, 2, 3] if face > 0.0 else [0, 2, 1, 0, 3, 2]
		for idx in order:
			bv.append(corners[idx])
			bn.append(Vector3(0, 0, face))
			buv.append(uvs[idx])
	var barr := []
	barr.resize(Mesh.ARRAY_MAX)
	barr[Mesh.ARRAY_VERTEX] = bv
	barr[Mesh.ARRAY_NORMAL] = bn
	barr[Mesh.ARRAY_TEX_UV] = buv
	_banner_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, barr)
	_banner_mesh.surface_set_material(0, banner_mat)


func _to_mesh(t: Tri, m: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = t.v
	arr[Mesh.ARRAY_NORMAL] = t.n
	arr[Mesh.ARRAY_COLOR] = t.c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, m)
	return am


func new_tri() -> Tri:
	return Tri.new()


func _prism(t: Tri, at: Vector3, r: float, h: float, sides: int, col: Color) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := at + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := at + Vector3(cos(a1), 0, sin(a1)) * r
		t.wall(p0, p1, at.y + h, at.y, Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0)), col)


## A cone from a ring of radius r at `at` up to a point h above it.
func _cone(t: Tri, at: Vector3, r: float, h: float, sides: int, col: Color) -> void:
	var top := at + Vector3(0, h, 0)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := at + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := at + Vector3(cos(a1), 0, sin(a1)) * r
		var out := Vector3(cos((a0 + a1) / 2.0), r / h, sin((a0 + a1) / 2.0)).normalized()
		t.v.append_array([p0, p1, top])
		for z in 3:
			t.n.append(out)
			t.c.append(col)


## A rounded crown: a double cone of eight sides.
func _blob(t: Tri, at: Vector3, r: float, h: float, col: Color) -> void:
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var p0 := at + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := at + Vector3(cos(a1), 0, sin(a1)) * r
		var top := at + Vector3(0, h, 0)
		var bottom := at - Vector3(0, h * 0.6, 0)
		var out := Vector3(cos((a0 + a1) / 2.0), 0.6, sin((a0 + a1) / 2.0)).normalized()
		t.v.append_array([p0, p1, top, p1, p0, bottom])
		for z in 3:
			t.n.append(out)
			t.c.append(col)
		for z in 3:
			t.n.append(Vector3(out.x, -0.5, out.z).normalized())
			t.c.append(col.darkened(0.15))


func _box3(t: Tri, c: Vector3, size: Vector3, col: Color) -> void:
	var h := size / 2.0
	var corners := [Vector2(-h.x, -h.z), Vector2(h.x, -h.z), Vector2(h.x, h.z), Vector2(-h.x, h.z)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var mid := (a + b) / 2.0
		t.wall(Vector3(c.x + a.x, 0, c.z + a.y), Vector3(c.x + b.x, 0, c.z + b.y), c.y + h.y, c.y - h.y, Vector3(mid.x, 0, mid.y).normalized(), col)
	t.quad(Vector3(c.x - h.x, c.y + h.y, c.z - h.z), Vector3(c.x + h.x, c.y + h.y, c.z - h.z), Vector3(c.x + h.x, c.y + h.y, c.z + h.z), Vector3(c.x - h.x, c.y + h.y, c.z + h.z), col)


## The trees, street lights and signals of one square.
## The trees of a square's woods: where the ground is wood (forest, woodland, orchard), one about every 16 m by 16 m
## (some gaps), set off their grid a little, each its own height and turn.
func _woods(k: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var t := _gtile(k)
	if t.is_empty():
		return out
	var p1 := _per + 1
	var i0 := (k % nx) * _per
	var j0 := floori(float(k) / nx) * _per
	for lj in range(1, _per, 2):
		for li in range(1, _per, 2):
			var q := lj * p1 + li
			if t[p1 * p1 * 2 + q] != 3:
				continue
			var roll := ((i0 + li) * 73856093) ^ ((j0 + lj) * 19349663)
			if roll & 7 < 2:
				continue  # a gap
			var x := x0 + (i0 + li) * cell + float((roll >> 4) & 15) - 7.5
			var z := z0 + (j0 + lj) * cell + float((roll >> 8) & 15) - 7.5
			var sc := 0.7 + float((roll >> 12) & 15) / 15.0 * 0.7
			var b := Basis(Vector3.UP, float((roll >> 16) & 255) / 255.0 * TAU).scaled(Vector3(sc, sc, sc))
			out.append(Transform3D(b, Vector3(x, ground(x, z) - 0.3, z)))
	return out


## The trees of a square's groves: where the ground is planted grove (cover 20), one on every point of the 8 m grid, in
## straight rows both ways, each a little different in size. (Only a region drawn as it once was has any: the Arroyo
## Avenue corridor, 1931.)
func _groves(k: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if not groves:
		return out
	var t := _gtile(k)
	if t.is_empty():
		return out
	var p1 := _per + 1
	var base := p1 * p1 * 2
	var i0 := (k % nx) * _per
	var j0 := floori(float(k) / nx) * _per
	for lj in _per:
		for li in _per:
			if t[base + lj * p1 + li] != 20:
				continue
			var roll := ((i0 + li) * 73856093) ^ ((j0 + lj) * 19349663)
			var x := x0 + (i0 + li) * cell
			var z := z0 + (j0 + lj) * cell
			var sc := 0.85 + float((roll >> 12) & 15) / 15.0 * 0.3
			out.append(Transform3D(Basis(Vector3.UP, float((roll >> 16) & 255) / 255.0 * TAU).scaled(Vector3(sc, sc, sc)), Vector3(x, ground(x, z) - 0.2, z)))
	return out


func _furniture(root: Node3D, k: int) -> void:
	var trees: Array[Transform3D] = []
	var palms: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	var posters: Array[Transform3D] = []
	for run in runs_in(k):
		if kind_of(int(run[0])) not in ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street", "trunk"] or (r_flags[int(run[0])] & 3) != 0:
			continue
		var r := road(int(run[0]))
		var kind := str(r["k"])
		var pts: PackedVector2Array = r["pts"]
		var ys: PackedFloat32Array = r["ys"]
		var nor: PackedVector2Array = r["nor"]
		var half := float(r["w"]) / 2.0
		var roll := int(run[0]) * 2654435761
		var palm_street := palm_streets and ((roll >> 8) % 4 == 0 or kind in ["primary", "secondary"] and (roll >> 9) % 2 == 0)
		var main := kind in ["primary", "secondary", "trunk"]
		var since_tree := 0.0
		var since_lamp := 0.0
		for i in range(int(run[1]), int(run[2])):
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			var step := 18.0 if palm_street else 13.0
			var clear := _open_spans(r, i)
			var d := 0.0
			while d < seg:
				var f := d / seg
				var in_junction := true
				for sp in clear:
					if f >= sp.x and f <= sp.y:
						in_junction = false
				if in_junction:
					d += 4.0
					continue
				var p := a.lerp(b, f)
				var nn := nor[i].lerp(nor[i + 1], f).normalized()
				var y := lerpf(ys[i], ys[i + 1], f) + float(LIFT.get(kind, 0.1)) + 0.15
				if since_tree + d >= step:
					since_tree = -d
					for sgn: float in [-1.0, 1.0]:
						var q := p + nn * sgn * (half + 1.5)
						var turn := float((roll + i * 7 + int(sgn)) % 628) / 100.0
						var size := 0.85 + float(((roll >> 3) + i) % 30) / 100.0
						var tf := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(q.x, y, q.y))
						if palm_street:
							palms.append(tf)
						else:
							trees.append(tf)
				if main and street_lamps and since_lamp + d >= 34.0:
					since_lamp = -d
					var sgn := 1.0 if (i % 2 == 0) else -1.0
					var q := p + nn * sgn * (half + 0.7)
					var facing := atan2(-nn.x * sgn, -nn.y * sgn) + PI / 2.0
					lamps.append(Transform3D(Basis(Vector3.UP, facing), Vector3(q.x, y, q.y)))
					if banners:
						posters.append(lamps[lamps.size() - 1])
				d += 4.0
			since_tree += seg
			since_lamp += seg
	var woods := _woods(k)
	for group in [[trees, _tree_mesh], [palms, _palm_mesh], [lamps, _lamp_mesh], [posters, _banner_mesh], [woods, _forest_mesh], [_groves(k), _grove_mesh]]:
		var list: Array = group[0]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = group[1]
		mm.instance_count = list.size()
		for n in list.size():
			mm.set_instance_transform(n, list[n])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		root.add_child(mmi)
	# Signals: a mast at two corners of each junction, a head facing each way through.
	var housing := Tri.new()
	var lamps_by: Array = [Tri.new(), Tri.new(), Tri.new(), Tri.new()]
	for si: int in (_sig_sq.get(k, []) if signals_on else []):
		var sg: Dictionary = _signals[si]
		var at: Vector2 = sg["p"]
		var axis: Vector2 = sg["axis"]
		var across := Vector2(-axis.y, axis.x)
		var y := ground(at.x, at.y)
		var reach := float(sg["w"]) / 2.0 + 2.5
		for way in 2:
			var along := axis if way == 0 else across
			var side := across if way == 0 else -axis
			for sgn: float in [-1.0, 1.0]:
				var foot := at + along * sgn * reach + side * sgn * reach
				_prism(housing, Vector3(foot.x, y, foot.y), 0.14, 6.2, 6, Color(0.3, 0.32, 0.3))
				var head := foot - side * sgn * 3.5
				var arm := (foot + head) / 2.0
				_box3(housing, Vector3(arm.x, y + 6.0, arm.y), Vector3(absf(side.x) * 3.5 + 0.12, 0.12, absf(side.y) * 3.5 + 0.12), Color(0.3, 0.32, 0.3))
				_box3(housing, Vector3(head.x, y + 5.2, head.y), Vector3(0.4, 1.1, 0.4), Color(0.16, 0.17, 0.15))
				# The lamps face the traffic coming toward this corner along `along`.
				var face := head + along * sgn * 0.22
				_box3(lamps_by[way * 2], Vector3(face.x, y + 5.5, face.y), Vector3(0.26, 0.26, 0.26), Color.WHITE)
				_box3(lamps_by[way * 2 + 1], Vector3(face.x, y + 4.9, face.y), Vector3(0.26, 0.26, 0.26), Color.WHITE)
	if not housing.v.is_empty():
		root.add_child(housing.commit(mat))
		for n in 4:
			var lt: Tri = lamps_by[n]
			var mi := lt.commit(sig_mats[n])
			root.add_child(mi)


# ---------------------------------------------------------------- Mayor Zora's banners

## A poster as a material (the image is read straight from the file, so nothing needs importing first).
func _poster_material(file: String) -> StandardMaterial3D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(data_dir + file))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.25  # lit from below at night, a little
	return m


## The owner, 8 Dec: "authoritarian banners throughout the city that say 'Hail Mayor Zora'", and at City Hall
## "ALL FOR ONE AND ONE FOR ZORA". Besides those on the street lights: a tall drop banner on a building or two in
## every square drawn in detail (more downtown and in Hollywood), on the face of each that's longest (see
## _square_banners); and here, the long one across the front of City Hall that looks onto Grand Park.
func _build_banners() -> void:
	var park := Vector2(3600.0, 3640.0)
	for a in map["named"]:
		if str(a["n"]) == "Gloria Molina Grand Park":
			park = Vector2(float(a["p"][0]), float(a["p"][1]))
	var hall := Vector2(3893.0, 3736.0)
	var best := -1
	var best_area := 0.0
	var meta: PackedInt32Array = towers["meta"]
	for n: int in _towers_sq.get(_square_of(hall), []):
		var m := n * b_stride
		var poly := _poly_in(towers, n)
		var mid := Vector2.ZERO
		for q in poly:
			mid += q
		mid /= poly.size()
		var h := meta[m + 3] / 100.0
		if mid.distance_to(hall) > 30.0 or h < 90.0 or h > 115.0:
			continue  # the tower's shaft, above the wings and below its stepped top
		var area := absf(_area_of(poly))
		if area > best_area:
			best_area = area
			best = n
	if best >= 0:
		var poly := _poly_in(towers, best)
		var m := best * b_stride
		var toward := (park - hall).normalized()
		var pick: Array = []
		var score := -INF
		for q in poly.size():
			var e := _edge_of(poly, q)
			var sc := (e[2] as Vector2).dot(toward) * a_len(e)
			if sc > score:
				score = sc
				pick = e
		var a: Vector2 = pick[0]
		var b: Vector2 = pick[1]
		# On the plane of the tower's front, spanning the whole front of the building across the wings, high on them.
		var w := 35.0
		var top := meta[m + 2] / 100.0 + 42.0
		var hall_mat := _poster_material("banner_city_hall.png")
		var hq := _Quads.new()
		hq.add((a + b) / 2.0, pick[2], w, top - w * 2.0 / 6.0, top, false)
		var hm := hq.commit(hall_mat)
		hm.name = "CityHallBanner"
		add_child(hm)
		city_hall_banner = hm


## A square's drop banners, on its buildings 20 to 160 m tall (its own, and its towers). Returns how many.
func _square_banners(root: Node3D, k: int, tile: Dictionary) -> int:
	var centre: Vector2 = squares[k]["centre"]
	var busy := centre.distance_to(Vector2(2900, 4300)) < 1800.0 or centre.distance_to(Vector2(-4300, -1500)) < 1400.0
	var want := 8 if busy else 3
	var picks: Array = []
	for src: Dictionary in [tile, towers]:
		var meta: PackedInt32Array = src["meta"]
		var list: Array = range(int(src["count"])) if src == tile else _towers_sq.get(k, [])
		for n: int in list:
			if build.hidden(("%d:%d" % [k, n]) if src == tile else ("t:%d" % n)):
				continue
			var m := n * b_stride
			var h := meta[m + 3] / 100.0
			if h < 20.0 or h > 160.0 or meta[m + 6] > 0 or meta[m + 10] == 0:
				continue
			picks.append([float(((n + k * 7919) * 2654435761) & 0xffff), n, src])
	picks.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	var faces := _Quads.new()
	var count := 0
	for pk in picks.slice(0, want):
		var src: Dictionary = pk[2]
		var meta: PackedInt32Array = src["meta"]
		var m := int(pk[1]) * b_stride
		var poly := _poly_in(src, int(pk[1]))
		var edge := _longest_edge(poly)
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var h := meta[m + 3] / 100.0
		var base := meta[m + 2] / 100.0
		# A drop banner as tall as it can be, up to two-thirds of the building, at the poster's shape (1:2).
		var tall := clampf(h * 0.66, 12.0, 60.0)
		var w := minf(tall / 2.0, a.distance_to(b) * 0.8)
		tall = w * 2.0
		var top_y := base + h - 1.5
		faces.add((a + b) / 2.0, edge[2], w / 2.0, top_y - tall, top_y, false)
		count += 1
		# A long face gets a pair.
		if a.distance_to(b) > w * 4.0:
			var along := (b - a).normalized()
			for sgn: float in [-1.0, 1.0]:
				faces.add((a + b) / 2.0 + along * sgn * w * 1.4, edge[2], w / 2.0, top_y - tall, top_y, false)
			count += 2
	if count > 0:
		var mi := faces.commit(banner_mat)
		mi.name = "ZoraBanners"
		root.add_child(mi)
	return count


var city_hall_banner: MeshInstance3D


func a_len(e: Array) -> float:
	return (e[0] as Vector2).distance_to(e[1])


func _poly_in(d: Dictionary, n: int) -> PackedVector2Array:
	var meta: PackedInt32Array = d["meta"]
	var m := n * b_stride
	return (d["verts"] as PackedVector2Array).slice(meta[m], meta[m] + meta[m + 1])


func _area_of(poly: PackedVector2Array) -> float:
	var area := 0.0
	for q in poly.size():
		area += poly[q].cross(poly[(q + 1) % poly.size()])
	return area / 2.0


## An edge of a footprint: [from, to, its outward normal].
func _edge_of(poly: PackedVector2Array, q: int) -> Array:
	var a := poly[q]
	var b := poly[(q + 1) % poly.size()]
	var e := (b - a).normalized()
	var out := Vector2(e.y, -e.x) * (1.0 if _area_of(poly) > 0.0 else -1.0)
	return [a, b, out]


func _longest_edge(poly: PackedVector2Array) -> Array:
	var best: Array = _edge_of(poly, 0)
	for q in poly.size():
		var e := _edge_of(poly, q)
		if a_len(e) > a_len(best):
			best = e
	return best


## Flat posters on walls: each a quad standing out a little from the wall, its picture the right way round.
class _Quads:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()

	func add(mid: Vector2, out: Vector2, half_w: float, y0: float, y1: float, _two_sided: bool) -> void:
		var along := Vector2(-out.y, out.x)  # seen from outside, this runs right to left
		var at := mid + out * 0.35
		var left := at + along * half_w
		var right := at - along * half_w
		var q := [Vector3(left.x, y1, left.y), Vector3(right.x, y1, right.y), Vector3(right.x, y0, right.y), Vector3(left.x, y0, left.y)]
		var t := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k in [0, 1, 2, 0, 2, 3]:
			v.append(q[k])
			n.append(Vector3(out.x, 0.0, out.y))
			uv.append(t[k])

	func commit(m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		if v.is_empty():
			return mi
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = am
		mi.material_override = m
		return mi


# ---------------------------------------------------------------- names over the map

func _build_labels() -> void:
	_labels = Node3D.new()
	_labels.name = "Labels"
	add_child(_labels)
	# Over City Hall, where the mayor works.
	if banners:
		_label("Office of the Mayor · Mayor %s" % mayor, Vector2(3893.0, 3736.0), 160.0, 30, Color(1.0, 0.85, 0.5), 4000.0)
		var sign_up: Label3D = _labels.get_child(_labels.get_child_count() - 1)
		sign_up.pixel_size = 0.3
		sign_up.visibility_range_begin = 0.0
		sign_up.no_depth_test = true
	for p in map["places"]:
		var kind := str(p["k"])
		if kind not in ["neighbourhood", "suburb", "quarter", "peak", "viewpoint", "attraction", "museum"]:
			continue
		var at := Vector2(float(p["p"][0]), float(p["p"][1]))
		var big := kind in ["neighbourhood", "suburb", "quarter"]
		_label(str(p["n"]), at, 60.0 if big else 25.0, 46 if big else 30, Color(1, 0.97, 0.85) if big else Color(0.85, 1, 0.9), 5000.0 if big else 1800.0)
	for lm in map.get("landmarks", []):
		_label(str(lm["n"]), Vector2(float(lm["c"][0]), float(lm["c"][1])), 70.0 if str(lm["kind"]) in ["spire", "bonaventure"] else 55.0, 30, Color(1.0, 0.92, 0.7), 4000.0)
	var landmark_names: Array = map.get("landmarks", []).map(func(l): return str(l["n"]))
	for a in map["named"]:
		if float(a["a"]) < 20000.0 or landmark_names.has(str(a["n"])):
			continue
		_label(str(a["n"]), Vector2(float(a["p"][0]), float(a["p"][1])), 30.0, 30, Color(0.9, 1.0, 0.85), 2500.0)
	# Freeway numbers, once a kilometre or so along each.
	var seen := {}
	for ri in nr:
		if kind_of(ri) != "motorway" or r_ref[ri] == 0:
			continue
		var ref := str(names[r_ref[ri]])
		var mid := all_pts[(r_poff[ri] + r_poff[ri + 1]) >> 1]
		var key := "%s_%d_%d" % [ref, floori(mid.x / 900.0), floori(mid.y / 900.0)]
		if seen.has(key):
			continue
		seen[key] = true
		_label(ref.split(";")[0], mid, 18.0, 28, Color(1.0, 1.0, 1.0), 2200.0)


func _label(text: String, at: Vector2, up: float, size: int, col: Color, reach: float) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = size
	lb.pixel_size = 0.25 if size > 40 else 0.12
	lb.outline_size = 10
	lb.modulate = col
	lb.no_depth_test = size > 40
	lb.visibility_range_end = reach
	if size > 40:
		lb.visibility_range_begin = 700.0  # a district's name is for seeing it from afar, not for standing in
	else:
		lb.visibility_range_begin = 90.0  # and a place's, for finding it, not for filling the screen beside it
	lb.position = Vector3(at.x, ground_far(at.x, at.y) + up, at.y)  # (the coarse ground: a label floats over it anyway)
	_labels.add_child(lb)


# ---------------------------------------------------------------- a car to drive, and the traffic

func _car_node(col: Color) -> Node3D:
	var n := Node3D.new()
	var parts := [[Vector3(1.85, 0.7, 4.7), 0.55, col], [Vector3(1.7, 0.55, 2.5), 1.15, col.darkened(0.1)], [Vector3(1.72, 0.4, 2.3), 1.2, Color(0.15, 0.18, 0.22)]]
	for part in parts:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position.y = part[1]
		var m := StandardMaterial3D.new()
		m.albedo_color = part[2]
		mi.material_override = m
		n.add_child(mi)
	return n


func _build_car() -> void:
	car = _car_node(Color(0.7, 0.12, 0.1))
	car.name = "YourCar"
	add_child(car)
	var lb := Label3D.new()
	lb.text = "you"
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 30
	lb.pixel_size = 0.03
	lb.outline_size = 8
	lb.position.y = 3.2
	car.add_child(lb)


## Puts the car on the nearest road to a place.
func _park_car(p: Vector2) -> void:
	var best := Vector2i(-1, -1)
	var gap := INF
	var c0 := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			for seg: Vector2i in _segs_near(c0 + Vector2i(dx, dz)):
				if kind_of(seg.x) in ["footway", "path", "steps", "track", "service", "pedestrian"]:
					continue
				var q := all_pts[r_poff[seg.x] + seg.y]
				if q.distance_to(p) < gap:
					gap = q.distance_to(p)
					best = seg
	if best.x < 0:
		car.position = Vector3(p.x, ground(p.x, p.y), p.y)
		return
	var r := road(best.x)
	var pts: PackedVector2Array = r["pts"]
	var a := pts[best.y]
	var b := pts[best.y + 1]
	car.position = Vector3(a.x, (r["ys"] as PackedFloat32Array)[best.y] + float(LIFT.get(str(r["k"]), 0.1)) + 0.05, a.y)
	car.rotation.y = atan2(-(b - a).x, -(b - a).y)
	car_speed = 0.0


func drive_step(delta: float, throttle: float, steer: float) -> void:
	var top := 34.0
	if throttle > 0.0:
		car_speed = move_toward(car_speed, top, 4.5 * throttle * delta)
	elif throttle < 0.0:
		car_speed = move_toward(car_speed, -6.0, 9.0 * -throttle * delta)
	else:
		car_speed = move_toward(car_speed, 0.0, 1.5 * delta)
	car.rotation.y += steer * delta * clampf(absf(car_speed) / 6.0, 0.0, 1.0) * (1.6 if absf(car_speed) < 15.0 else 0.8) * signf(car_speed)
	var heading := Vector2(-sin(car.rotation.y), -cos(car.rotation.y))
	var p := Vector2(car.position.x, car.position.z) + heading * car_speed * delta
	p.x = clampf(p.x, x0 + 5.0, x0 + nx * square - 5.0)
	p.y = clampf(p.y, z0 + 5.0, z0 + nz * square - 5.0)
	var y := surface(p, car.position.y)
	if y > car.position.y + 1.6:
		car_speed = 0.0  # a wall of earth or a kerb too high: stop
		return
	# Another car: you stop against it (backing away, or turning off it, is free).
	var here := Vector2(car.position.x, car.position.z)
	var room: float = traffic.call("room_at", p, heading, y)
	if room < 0.0 and room < float(traffic.call("room_at", here, heading, car.position.y)) - 0.001:
		car_speed = 0.0
		return
	car.position = Vector3(p.x, lerpf(car.position.y, y, minf(1.0, delta * 12.0)) if y < car.position.y - 0.5 else y, p.y)


func toggle_drive() -> void:
	if mode == "drive":
		mode = "free"
		car_speed = 0.0
		rig.follow_target = null
		_say("Out of the car. The camera's yours again.")
	else:
		mode = "drive"
		rig.distance = 22.0
		rig.pitch_deg = -14.0
		_say("Driving: W/↑ go, S/↓ brake and reverse, A/D or ←/→ steer. Roads, bridges and freeways are at their real sizes. V to get out.")


func _len(r: Dictionary) -> float:
	if not r.has("len"):
		var pts: PackedVector2Array = r["pts"]
		var cum := PackedFloat32Array([0.0])
		for i in pts.size() - 1:
			cum.append(cum[i] + pts[i].distance_to(pts[i + 1]))
		r["cum"] = cum
		r["len"] = cum[cum.size() - 1]
	return float(r["len"])


func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))


func _dirs(r: Dictionary) -> Array:
	var o := str(r["o"])
	if o == "yes" or str(r["k"]) in ["motorway", "motorway_link"]:
		return [1]
	if o == "-1":
		return [-1]
	return [1, -1]


## The traffic moves on, the trains run, and the lights change.
func _traffic_step(delta: float) -> void:
	_sig_t += delta
	traffic.call("set_player", Vector2(car.position.x, car.position.z), car.position.y, mode == "drive")
	traffic.call("step", delta)
	metro.call("step", delta)
	_show_signals()


## Is the light green for traffic coming to a junction along a road (from its end `side`: 1 its end, 0 its start)?
func _green_for(sig: int, ri: int, side: int) -> bool:
	var ph := _phase()
	if ph == 1:
		return false
	var pts: PackedVector2Array = road(ri)["pts"]
	var dir := (pts[pts.size() - 1] - pts[pts.size() - 2]) if side == 1 else (pts[0] - pts[1])
	var on_a := absf(dir.normalized().dot(_signals[sig]["axis"])) > 0.7
	return on_a == (ph == 0)


## A junction's lights: a 34-second cycle, one way through green for 15 s, then all red, then the other.
func _phase() -> int:
	var t := fmod(_sig_t, 34.0)
	return 0 if t < 15.0 else (1 if t < 17.0 else (2 if t < 32.0 else 1))


func _show_signals() -> void:
	var ph := _phase()
	sig_mats[0].emission_energy_multiplier = 2.5 if ph != 0 else 0.0  # the first way's red
	sig_mats[1].emission_energy_multiplier = 2.5 if ph == 0 else 0.0  # its green
	sig_mats[2].emission_energy_multiplier = 2.5 if ph != 2 else 0.0  # the other way's red
	sig_mats[3].emission_energy_multiplier = 2.5 if ph == 2 else 0.0


# ---------------------------------------------------------------- the screen, the keys, the clock

func _hud_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_layer = layer
	_hud_top = _hud_label(17)
	_hud_top.position = Vector2(16, 12)
	layer.add_child(_hud_top)
	_hud_msg = _hud_label(15)
	_hud_msg.position = Vector2(16, 96)
	_hud_msg.size = Vector2(620, 80)
	_hud_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(_hud_msg)
	_hud_right = _hud_label(14)
	_hud_right.anchor_left = 1.0
	_hud_right.anchor_right = 1.0
	_hud_right.offset_left = -560.0
	_hud_right.offset_right = -16.0
	_hud_right.offset_top = 12.0
	_hud_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(_hud_right)
	_hud_keys = _hud_label(14)
	_hud_keys.text = HELP
	_hud_keys.anchor_top = 1.0
	_hud_keys.anchor_bottom = 1.0
	_hud_keys.offset_left = 16.0
	_hud_keys.offset_top = -112.0
	_hud_keys.offset_bottom = -12.0
	_hud_keys.offset_right = 900.0
	layer.add_child(_hud_keys)


func _say(text: String) -> void:
	_hud_msg.text = text
	_msg_t = 8.0


## Where a place is: the nearest neighbourhood, in a city; out of one, the nearest town, then the nearest peak or
## island (a county is mostly country: the mountains, the desert, the islands).
func neighbourhood(p: Vector2) -> String:
	var best := {}
	var gap := {}
	for q in map["places"]:
		var k := str(q["k"])
		var g := "n" if k in ["neighbourhood", "suburb", "quarter"] else ("t" if k in ["city", "town", "village", "hamlet"] else ("c" if k in ["peak", "island", "cape"] else ""))
		if g == "":
			continue
		var d := p.distance_to(Vector2(float(q["p"][0]), float(q["p"][1])))
		if d < float(gap.get(g, INF)):
			gap[g] = d
			best[g] = str(q["n"])
	if float(gap.get("n", INF)) < 3000.0:
		return best["n"]
	if float(gap.get("t", INF)) < 8000.0:
		return best["t"]
	if float(gap.get("n", INF)) < 6000.0:
		return best["n"]
	if float(gap.get("c", INF)) < 12000.0:
		return "near " + str(best["c"]) if float(gap["c"]) > 600.0 else str(best["c"])
	return city_name


func _update_hud() -> void:
	var at := Vector2(car.position.x, car.position.z) if mode == "drive" else Vector2(rig.position.x, rig.position.z)
	var y := car.position.y if mode == "drive" else ground(at.x, at.y)
	var on_road := _road_name(at, y)
	_hud_top.text = title_line + "\n%s · %d m (%d ft) above the sea%s\n%s" % [
		neighbourhood(at), roundi(y), roundi(y * 3.2808), (" · " + on_road) if on_road != "" else "",
		("driving, %d mph" % roundi(absf(car_speed) * 2.237)) if mode == "drive" else "free camera"]
	var works: String = build.status_line()
	_hud_right.text = city_line + "\n%s%s\n%d squares of 768 m · %d drawn in detail\n%s cars on the region's roads · %s driven around you · %d trains running\nMap data © OpenStreetMap contributors · heights USGS 3DEP" % [
		build.date_text(), (" · " + works) if works != "" else "", nx * nz, _detailed.size(), _thousands(int(traffic.get("region_cars"))), _thousands(int(traffic.get("live"))), int(metro.get("running"))]


func _thousands(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


func _road_name(p: Vector2, y: float) -> String:
	var key := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	for seg: Vector2i in _segs_near(key):
		var r := road(seg.x)
		var pts: PackedVector2Array = r["pts"]
		var a := pts[seg.y]
		var ab := pts[seg.y + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if p.distance_to(a + ab * t) <= float(r["w"]) / 2.0 + 1.0 and absf((r["ys"] as PackedFloat32Array)[seg.y] - y) < 3.0:
			var called := str(r["n"])
			if str(r["ref"]) != "" and str(r["k"]) in ["motorway", "motorway_link"]:
				called = "%s%s" % [str(r["ref"]).split(";")[0], (" · " + called) if called != "" else ""]
			if called != "":
				var lanes := int(r["lanes"])
				return "%s%s" % [called, (", %d lanes" % lanes) if lanes > 0 else ""]
	return ""


func _view_to(at: Vector3, yaw: float, pitch: float, dist: float) -> void:
	rig.position = Vector3(at.x, ground(at.x, at.z), at.z)
	rig.yaw_deg = yaw
	rig.pitch_deg = pitch
	rig.distance = dist
	rig._apply()
	_far_blocks_step()  # the far ground round where you've gone, nearest first


## How far up the whole region is seen from (O).
func _whole_view() -> float:
	return maxf(nx, nz) * square * 0.6


## Goes to one of the places on the number keys.
func _go_to(q: int) -> void:
	var pl: Array = places[q]
	var at := _xz(float(pl[1]), float(pl[2]))
	if mode == "drive":
		toggle_drive()
	_view_to(Vector3(at.x, 0, at.y), float(pl[3]), float(pl[4]), float(pl[5]))
	env.fog_density = haze * clampf(2500.0 / float(pl[5]), 0.06, 1.0)
	if _hud_msg != null:
		_say(str(pl[0]))


func _process(delta: float) -> void:
	if mode == "drive":
		var throttle := 0.0
		var steer := 0.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			throttle = 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			throttle = -1.0
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			steer = 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			steer = -1.0
		drive_step(delta, throttle, steer)
		rig.position = rig.position.lerp(car.position, minf(1.0, delta * 6.0))
		rig.yaw_deg = rad_to_deg(lerp_angle(deg_to_rad(rig.yaw_deg), car.rotation.y, minf(1.0, delta * 2.5)))
		rig._apply()
	_traffic_step(delta)
	build.call("frame", delta)
	hour = build.hour()
	if absf(hour - _sun_hour) > 0.02:
		_sun_hour = hour
		_update_sun()
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.4
		_stream()
		_update_hud()
		# The basin's haze thins as you rise above it, so the whole region can be seen from high up.
		env.fog_density = haze * clampf(2500.0 / maxf(float(rig.distance), 1.0), 0.06, 1.0)
		# The camera's near plane goes out as it rises (so the depth buffer holds the far ground without flicker).
		(rig.get_child(0) as Camera3D).near = clampf(float(rig.distance) * 0.001, 0.3, 60.0)
		_far_blocks_step()
	if not _queue.is_empty():
		_detail(_queue.pop_front())
	else:
		var t0 := Time.get_ticks_usec()
		for blk in _blocks:  # a block over squares just drawn in detail or let go: its holes
			if bool(blk["dirty"]) and blk["mi"] != null:
				_rebuild_block(blk)
				break
		while not _far_todo.is_empty() and Time.get_ticks_usec() - t0 < 5000:
			var blk: Dictionary = _far_todo.pop_front()[1]
			if bool(blk["dirty"]):
				_rebuild_block(blk)
	if _msg_t > 0.0:
		_msg_t -= delta
		if _msg_t <= 0.0:
			_hud_msg.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if build.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_V, KEY_ENTER:
			toggle_drive()
		KEY_T:
			build.advance(180.0)
			hour = build.hour()
			_update_sun()
			_say(build.date_text())
		KEY_L:
			labels_on = not labels_on
			_labels.visible = labels_on
		KEY_H:
			_hud_keys.visible = not _hud_keys.visible
		KEY_O:
			mode = "free"
			_view_to(Vector3(x0 + nx * square / 2.0, 0, z0 + nz * square / 2.0 - 2500.0), 0.0, -62.0, maxf(30000.0, _whole_view()))
			env.fog_density = haze * 0.06
		KEY_G:
			var lines: Array[String] = []
			for q in places.size():
				lines.append("%d %s" % [(q + 1) % 10, places[q][0]])
			_say("Go to: " + " · ".join(lines))
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			var kc := (event as InputEventKey).physical_keycode
			_go_to(9 if kc == KEY_0 else int(kc - KEY_1))
		KEY_F9:
			if get_node_or_null("Bench") == null:  # the benchmark (la_bench.gd): about 45 s, the report shown and saved
				var bench: Node = load("res://expansions/los-angeles-today/la_bench.gd").start(self)
				bench.name = "Bench"
		KEY_F5:
			if save():
				_say("Saved.")
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- saving

func save() -> bool:
	var data := {"version": SAVE_VERSION, "cam": [rig.position.x, rig.position.z, rig.yaw_deg, rig.pitch_deg, rig.distance],
		"car": [car.position.x, car.position.y, car.position.z, car.rotation.y], "mode": mode, "hour": hour, "labels": labels_on, "build": build.save_state()}
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path)) == OK


func _load() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (data is Dictionary) or int((data as Dictionary).get("version", 0)) != SAVE_VERSION:
		var aside := "%s.unreadable-%d.json" % [save_path.get_basename(), int(Time.get_unix_time_from_system())]
		DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(aside))
		return false
	var d: Dictionary = data
	var cam: Array = d["cam"]
	_view_to(Vector3(float(cam[0]), 0, float(cam[1])), float(cam[2]), float(cam[3]), float(cam[4]))
	var c: Array = d["car"]
	car.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	car.rotation.y = float(c[3])
	if d.has("build"):
		build.load_state(d["build"])
		_redo_skyline()
	else:
		build.state["t_min"] = float(d.get("hour", 15.0)) * 60.0
	hour = build.hour()
	labels_on = bool(d.get("labels", true))
	_labels.visible = labels_on
	if str(d.get("mode", "free")) == "drive":
		toggle_drive()
	return true
