extends "res://expansions/los-angeles-today/la.gd"
## Portland, today: a fourth playable scenario, the city and its suburbs at real scale (owner, 19 Dec: "Can you do the
## same build-out for Portland, OR and its suburbs? Probably about the same footprint." And: "attention to detail on the
## bridge and famous landmarks." And: "Don't forget Mt. Adams.").
##
## It runs on the Los Angeles scenario's engine (la.gd and the scripts beside it): the same squares drawn in detail as
## they're needed, roads and their traffic, the light rail, the clock, the crews and the building tools. Only what makes
## it Portland is set here; the region's data is in data/ (made by tools/region.json with los-angeles-today/tools).


func _init() -> void:
	data_dir = "res://expansions/portland-today/data/"
	save_path = "user://portland_today.json"
	mayor = ""
	banners = false
	palm_streets = false
	conifers = true
	landmarks_script = preload("res://expansions/portland-today/pdx_landmarks.gd")
	city_name = "Portland"
	title_line = "PORTLAND, TODAY · Forest Grove and McMinnville to Gresham, Vancouver to Oregon City · prototype"
	city_line = "City of Portland, Oregon"
	welcome = "Welcome to Portland.\nForest Grove and McMinnville to Troutdale, Vancouver to Oregon City. Keys 1–0 go to places. Map data © OpenStreetMap contributors; heights from the USGS 3DEP survey."
	haze = 0.000022  # clearer than the Los Angeles basin's: the mountains show
	start_car = Vector2(-122.6789, 45.5183)  # SW Broadway, beside Pioneer Courthouse Square
	places = [
		["Downtown and the waterfront", -122.6745, 45.5160, 285.0, -24.0, 1100.0],
		["The Willamette's bridges, from the Eastside", -122.6650, 45.5195, 95.0, -20.0, 1500.0],
		["St. Johns Bridge and Cathedral Park", -122.7650, 45.5840, 40.0, -18.0, 900.0],
		["The Fremont Bridge and the Pearl", -122.6835, 45.5385, 200.0, -20.0, 900.0],
		["OHSU, the aerial tram and South Waterfront", -122.6720, 45.4990, 300.0, -22.0, 900.0],
		["Washington Park and Pittock Mansion", -122.7160, 45.5200, 240.0, -26.0, 1100.0],
		["Forest Grove and Hagg Lake", -123.2050, 45.4800, 200.0, -18.0, 2600.0],
		["McMinnville, at the end of 99W", -123.1980, 45.2100, 330.0, -22.0, 1300.0],
		["Vancouver and the Interstate Bridge", -122.6740, 45.6150, 180.0, -20.0, 1200.0],
		["Oregon City and Willamette Falls", -122.6180, 45.3525, 330.0, -22.0, 1000.0],
	]


# ---------------------------------------------------------------- the land beyond: the Cascades and their volcanoes

## The mountains seen from Portland, with their real heights (USGS): Mount Hood to the east, St. Helens (its crater open
## to the north since 1980), Adams and Rainier to the north-east, Jefferson to the south-east (owner, 19 Dec: "And Mt.
## Adams. Don't forget Mt. Adams.").
const PEAKS := [["Mount Hood", -121.6959, 45.3736, 3429.0], ["Mount St. Helens", -122.1944, 46.1912, 2549.0],
	["Mount Adams", -121.4909, 46.2024, 3743.0], ["Mount Jefferson", -121.7995, 44.6743, 3199.0], ["Mount Rainier", -121.7603, 46.8523, 4392.0]]

var far_vp: SubViewport
var far_cam: Camera3D
var far_mat: ShaderMaterial
var far_sun_seen := Vector3.ZERO
var _far_labels: Array[Label3D] = []
var far_heights := {}  # each volcano's highest point as drawn (the checks hold it to the USGS's)
var _far_t := 0.0


func _ready() -> void:
	super._ready()
	_build_far()
	_build_tram()


func _process(delta: float) -> void:
	super._process(delta)
	_far_step(delta)
	_tram_step(delta)


# ---------------------------------------------------------------- the aerial tram's two cars

var _tram: Dictionary = {}
var _tram_cars: Array[Node3D] = []
var tram_t := 0.0
const TRAM_TRIP := 150.0  # seconds up or down (3,300 ft at 22 mph, easing in and out)
const TRAM_WAIT := 30.0


func _build_tram() -> void:
	for lm in map.get("landmarks", []):
		if str(lm["kind"]) == "tram":
			_tram = lm
	if _tram.is_empty():
		return
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.8, 0.82, 0.85)
	silver.metallic = 0.6
	silver.roughness = 0.35
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.25, 0.32, 0.38)
	glass.roughness = 0.2
	for k in 2:
		var car_node := Node3D.new()
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 2.1
		cap.height = 6.6
		body.mesh = cap
		body.rotation.z = PI / 2.0
		body.scale = Vector3(1.0, 1.0, 0.85)
		body.material_override = silver
		car_node.add_child(body)
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(5.4, 1.1, 3.62)
		band.mesh = bm
		band.position.y = 0.5
		band.material_override = glass
		car_node.add_child(band)
		var hanger := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.4, 3.2, 0.4)
		hanger.mesh = hm
		hanger.position.y = 3.6
		hanger.material_override = silver
		car_node.add_child(hanger)
		var carriage := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(3.0, 0.6, 0.8)
		carriage.mesh = cm
		carriage.position.y = 5.3
		carriage.material_override = silver
		car_node.add_child(carriage)
		add_child(car_node)
		_tram_cars.append(car_node)
	_tram_step(0.0)


## Where on its rope a car is, `f` of the way from the lower station to the upper (sagging between supports, as the
## ropes are drawn in pdx_landmarks.gd), on track `side` (metres right of the line).
func tram_point(f: float, side: float) -> Vector3:
	var low := Vector3(float(_tram["lower"][0]), float(_tram["lower"][2]), float(_tram["lower"][1]))
	var top := Vector3(float(_tram["upper"][0]), float(_tram["upper"][2]), float(_tram["upper"][1]))
	var tw := Vector3(float(_tram["tower"][0]), float(_tram["tower"][2]), float(_tram["tower"][1]))
	var u := Vector2(top.x - low.x, top.z - low.z).normalized()
	var nn := Vector3(-u.y, 0, u.x) * side
	var cut := Vector2(tw.x - low.x, tw.z - low.z).length() / Vector2(top.x - low.x, top.z - low.z).length()
	var a := low
	var e := tw
	var g := f / cut
	if f > cut:
		a = tw
		e = top
		g = (f - cut) / (1.0 - cut)
	return a.lerp(e, g) + nn + Vector3(0, 6.0 - 9.0 * sin(PI * g), 0)


func _tram_step(delta: float) -> void:
	if _tram.is_empty():
		return
	tram_t = fmod(tram_t + delta, 2.0 * (TRAM_TRIP + TRAM_WAIT))
	var q := tram_t
	var f := 0.0
	if q < TRAM_TRIP:
		f = smoothstep(0.0, 1.0, q / TRAM_TRIP)
	elif q < TRAM_TRIP + TRAM_WAIT:
		f = 1.0
	elif q < 2.0 * TRAM_TRIP + TRAM_WAIT:
		f = 1.0 - smoothstep(0.0, 1.0, (q - TRAM_TRIP - TRAM_WAIT) / TRAM_TRIP)
	for k in 2:
		var fk := f if k == 0 else 1.0 - f
		var side := -3.6 if k == 0 else 3.6
		var p := tram_point(clampf(fk, 0.0, 1.0), side)
		var ahead := tram_point(clampf(fk + 0.01, 0.0, 1.0), side) - tram_point(clampf(fk - 0.01, 0.0, 1.0), side)
		_tram_cars[k].position = p - Vector3(0, 5.6, 0)
		_tram_cars[k].rotation.y = atan2(-ahead.z, ahead.x)


## The land beyond the region (tools/build_far.py: the survey's tiles, coarse over the country round it, fine round each
## volcano), drawn in a world of its own by a camera that moves with the scene's, and shown behind the region: it's
## 50 to 165 km off, past where the scene's own camera draws.
func _build_far() -> void:
	var f := FileAccess.open(data_dir + "far.bin.gz", FileAccess.READ)
	if f == null:
		return
	var raw := f.get_buffer(f.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "FAR1":
		return
	far_vp = SubViewport.new()
	far_vp.own_world_3d = true
	far_vp.size = get_viewport().get_visible_rect().size
	far_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(far_vp)
	var fenv := Environment.new()
	fenv.background_mode = Environment.BG_SKY
	fenv.sky = env.sky
	var we := WorldEnvironment.new()
	we.environment = fenv
	far_vp.add_child(we)
	far_cam = Camera3D.new()
	far_cam.near = 40.0
	far_cam.far = 400000.0
	far_vp.add_child(far_cam)
	far_cam.current = true
	far_mat = ShaderMaterial.new()
	far_mat.shader = load("res://expansions/portland-today/far.gdshader")
	var n_patches := raw.decode_s32(4)
	var o := 8
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for k in n_patches:
		var px0 := raw.decode_float(o)
		var pz0 := raw.decode_float(o + 4)
		var pstep := raw.decode_float(o + 8)
		var pnx := raw.decode_s32(o + 12)
		var pnz := raw.decode_s32(o + 16)
		o += 20
		var h := PackedFloat32Array()
		h.resize(pnx * pnz)
		for q in pnx * pnz:
			h[q] = float(raw.decode_s16(o + q * 2))
		o += pnx * pnz * 2
		for pk in PEAKS:
			var at: Vector2 = _xz(float(pk[1]), float(pk[2]))
			var ci := int(round((at.x - px0) / pstep))
			var cj := int(round((at.y - pz0) / pstep))
			var reach := int(ceil(600.0 / pstep))
			for jj in range(maxi(cj - reach, 0), mini(cj + reach + 1, pnz)):
				for ii in range(maxi(ci - reach, 0), mini(ci + reach + 1, pnx)):
					far_heights[pk[0]] = maxf(float(far_heights.get(pk[0], -1.0)), h[jj * pnx + ii])
		var base := verts.size()
		for j in pnz:
			for i in pnx:
				var y := h[j * pnx + i]
				var ok := y > -30000.0
				verts.append(Vector3(px0 + i * pstep, y if ok else 0.0, pz0 + j * pstep))
				var hl := h[j * pnx + maxi(i - 1, 0)]
				var hr := h[j * pnx + mini(i + 1, pnx - 1)]
				var hu := h[maxi(j - 1, 0) * pnx + i]
				var hd := h[mini(j + 1, pnz - 1) * pnx + i]
				if hl < -30000.0 or hr < -30000.0 or hu < -30000.0 or hd < -30000.0 or not ok:
					norms.append(Vector3.UP)
				else:
					norms.append(Vector3(hl - hr, 2.0 * pstep, hu - hd).normalized())
				cols.append(_far_col(y, norms[norms.size() - 1].y, i * 7919 + j * 104729 + k))
		for j in pnz - 1:
			for i in pnx - 1:
				var a := j * pnx + i
				if h[a] < -30000.0 or h[a + 1] < -30000.0 or h[a + pnx] < -30000.0 or h[a + pnx + 1] < -30000.0:
					continue
				idx.append_array([base + a, base + a + 1, base + a + pnx, base + a + 1, base + a + pnx + 1, base + a + pnx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = far_mat
	mi.extra_cull_margin = 16384.0  # its vertices are moved down in the shader: never culled for being out of its box
	far_vp.add_child(mi)
	for pk in PEAKS:
		var lb := Label3D.new()
		lb.text = "%s · %s m (%s ft)" % [pk[0], _thousands(int(pk[3])), _thousands(int(float(pk[3]) / 0.3048))]
		lb.font_size = 22
		lb.outline_size = 8
		lb.fixed_size = true
		lb.pixel_size = 0.0012
		lb.no_depth_test = true
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.modulate = Color(1.0, 0.97, 0.9)
		lb.set_meta("at", Vector3(_xz(float(pk[1]), float(pk[2])).x, float(pk[3]) + 450.0, _xz(float(pk[1]), float(pk[2])).y))
		far_vp.add_child(lb)
		_far_labels.append(lb)
	# Shown behind the region: the scene's own background is the canvas, and this the canvas's lowest layer.
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	var shown := TextureRect.new()
	shown.texture = far_vp.get_texture()
	shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shown)
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	_far_step(1.0)


## December: snow down to about 1,300 m (lower on the shaded, gentler slopes), rock where it's too steep to hold, forest
## below, farmland and towns in the valleys.
func _far_col(y: float, up: float, seed_v: int) -> Color:
	var n := float(seed_v % 997) / 997.0
	var steep := up < 0.72
	if y > 1300.0 + n * 400.0 - (0.0 if steep else 150.0):
		return Color(0.42, 0.41, 0.42) if (steep and n < 0.55) else Color(0.95, 0.96, 0.98)
	if y > 260.0:
		return Color(0.13, 0.22, 0.15).lerp(Color(0.2, 0.28, 0.2), n)
	return Color(0.3, 0.38, 0.26).lerp(Color(0.45, 0.45, 0.36), n)


func _far_step(delta: float) -> void:
	if far_vp == null:
		return
	var cam := rig.get_child(0) as Camera3D
	var size := get_viewport().get_visible_rect().size
	if Vector2(far_vp.size) != size:
		far_vp.size = Vector2i(size)
	far_cam.global_transform = cam.global_transform
	far_cam.fov = cam.fov
	var day := clampf(sun.light_energy, 0.0, 1.2)
	far_mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
	far_mat.set_shader_parameter("sun_col", Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b) * day * 0.85)
	var amb: Color = sky_mat.sky_horizon_color
	far_mat.set_shader_parameter("ambient", Vector3(amb.r, amb.g, amb.b) * 0.42)
	var hz: Color = env.fog_light_color
	far_mat.set_shader_parameter("haze_col", Vector3(hz.r, hz.g, hz.b))
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = 0.5
		for lb in _far_labels:
			var at: Vector3 = lb.get_meta("at")
			var d := Vector2(at.x - cam.global_position.x, at.z - cam.global_position.z).length()
			lb.position = Vector3(at.x, at.y - d * d / (2.0 * 7.33e6), at.z)
			lb.visible = labels_on
