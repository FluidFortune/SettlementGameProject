extends Node3D
## How one building record appears in the world, including construction in
## progress: stakes and string, a pile of delivered logs, a frame going up.
## Rebuilt whenever the record changes in a way that shows.

const PICK_LAYER := 3

var building_id := ""
var _key := ""
var _materials := {}


## Redraws if anything visible changed. firewood_fraction fills the woodshed;
## extra carries garden growth ("growth": [0..1 per bed]) and crop data ("crops").
func refresh(record: Dictionary, firewood_fraction: float, extra := {}) -> void:
	var c: Dictionary = record.get("construction", {})
	var key := "%s|%s|%s|%s|%d" % [record.get("status", "complete"), c.get("labor_done", 0),
		c.get("timber_delivered", 0), record.get("rotation_y_degrees", 0), roundi(firewood_fraction * 20.0)]
	if record.has("garden"):
		var growth: Array = extra.get("growth", [])
		var beds: Array = record["garden"]["beds"]
		for i in beds.size():
			var g := float(growth[i]) if i < growth.size() else 0.0
			key += "|%s:%s:%d:%d" % [beds[i]["state"], beds[i]["crop"], roundi(g * 12.0), roundi(float(beds[i]["condition"]) * 5.0)]
	key += "|home%s|th%s" % [str(extra.get("is_home", false)), str(extra.get("thatched", false))]
	key += "|w%d|s%d|st%d|h%d" % [roundi(float(extra.get("water_fill", 0.0)) * 10.0), roundi(float(extra.get("snow", 0.0)) * 4.0),
		roundi(float(extra.get("stone_kg", 0.0)) / 100.0), roundi(float(extra.get("hay_kg", 0.0)) / 150.0)]
	if key == _key:
		return
	_key = key
	for child in get_children():
		remove_child(child)
		child.queue_free()

	building_id = str(record.get("id", ""))
	name = building_id
	position = _vec3(record.get("position", {}))
	rotation_degrees = Vector3(0.0, float(record.get("rotation_y_degrees", 0)), 0.0)
	var fp: Dictionary = record.get("footprint", {})
	var w := float(fp.get("width", 6))
	var d := float(fp.get("depth", 5))
	var complete := str(record.get("status", "complete")) == "complete"
	var labor_needed := maxf(float(c.get("labor_needed", 1)), 1.0)
	var built := 1.0 if complete else clampf(float(c.get("labor_done", 0)) / labor_needed, 0.0, 1.0)

	match str(record.get("type", "residential")):
		"hay_rick":
			_hay_rick(w, d, built, float(extra.get("hay_kg", 0.0)), bool(extra.get("thatched", false)))
		"hay_barrack":
			_hay_barrack(w, d, built, float(extra.get("hay_kg", 0.0)))
		"woodshed":
			_woodshed(w, d, built, firewood_fraction if complete else 0.0)
		"root_cellar":
			_root_cellar(w, d, built, float(extra.get("cellar_fill", 0.0)), float(extra.get("snow", 0.0)))
		"rain_barrel":
			_rain_barrel(built, complete, float(extra.get("water_fill", 0.0)))
		"barn":
			_barn(w, d, built)
		"chicken_coop":
			_coop(w, d, built)
		"privy":
			_privy(w, d, built)
		"camp":
			_camp()
		"well":
			_well(built)
		"footbridge":
			_footbridge(w, d, built)
		"log_cabin":
			var fp2: Dictionary = record.get("footprint", {})
			_log_cabin(w, d, float(fp2.get("wall_height", 2.6)), built)
		"trading_post":
			var fp3: Dictionary = record.get("footprint", {})
			_log_cabin(w, d, float(fp3.get("wall_height", 2.4)), built)
			if built >= 1.0:
				_porch(w, d, float(fp3.get("wall_height", 2.4)) + 0.35)
				_signboard(Vector3(w / 2.0 + 0.9, 0.0, d / 2.0 + 1.6), Color(0.78, 0.7, 0.5))
		"store":
			_store(w, d, built)
		"schoolhouse", "schoolroom":
			var fp4: Dictionary = record.get("footprint", {})
			_log_cabin(w, d, float(fp4.get("wall_height", 2.6)), built)
			if built >= 1.0:
				_belfry(float(fp4.get("wall_height", 2.6)) + 0.35)
		"hay_meadow":
			pass  # the grass itself is drawn with the paths (step 48); stakes while it's laid down
		"garden_plot":
			if record.has("garden"):
				_garden_beds(w, d, record["garden"]["beds"], extra.get("growth", []), extra.get("crops", {}))
				_garden_fence(w, d)
			else:
				_garden(w, d, built, complete)
		_:
			_house(record, w, d)
	if bool(extra.get("is_home", false)):
		_barrel(Vector3(-1.8, 0.0, d / 2.0 + 0.7), float(extra.get("water_fill", 0.0)), false)
		_stone_heap(Vector3(-w / 2.0 - 1.6, 0.0, -0.5), float(extra.get("stone_kg", 0.0)))
		_haystack(Vector3(w / 2.0 + 3.5, 0.0, -3.0), float(extra.get("hay_kg", 0.0)))
	elif str(record.get("type", "")) == "log_cabin" and extra.has("hay_kg"):
		_haystack(Vector3(float(extra.get("hay_side", 1.0)) * (w / 2.0 + 4.5), 0.0, -2.0), float(extra.get("hay_kg", 0.0)))
	if not complete and not (str(record.get("type", "")) in ["rain_barrel", "footbridge"]):
		_stakes(w, d)
		_log_pile(w, d, float(c.get("timber_delivered", 0)) - (float(c.get("timber_needed", 0)) * built))
	_pick_area(w, d)


# --- Pieces ------------------------------------------------------------------

func _mat(key: String, color: Color) -> StandardMaterial3D:
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		_materials[key] = m
	return _materials[key]


func _box(size: Vector3, pos: Vector3, mat: StandardMaterial3D, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _house(record: Dictionary, w: float, d: float) -> void:
	var fp: Dictionary = record.get("footprint", {})
	var wall_h := float(fp.get("wall_height", 3))
	_box(Vector3(w - 0.3, wall_h, d - 0.3), Vector3(0, wall_h / 2.0, 0), _mat("chink", Color(0.62, 0.55, 0.45)))
	_log_courses(w, d, wall_h, wall_h, 0.0)
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(w + 0.8, 2.2, d + 0.6)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.material_override = _mat("roof", Color(0.3, 0.22, 0.16))
	roof.position.y = wall_h + 1.1
	add_child(roof)
	_box(Vector3(1.0, 2.0, 0.1), Vector3(0, 1.0, d / 2.0 + 0.05), _mat("door", Color(0.2, 0.13, 0.08)))
	_box(Vector3(0.8, 3.0, 0.8), Vector3(w / 2.0 - 0.8, wall_h + 1.2, 0), _mat("stone", Color(0.5, 0.5, 0.48)))


func _woodshed(w: float, d: float, built: float, wood_fill: float) -> void:
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	var front_h := 2.4
	var back_h := 1.9
	if built > 0.05:
		# Posts rise first.
		var post_scale := clampf(built / 0.3, 0.0, 1.0)
		for corner in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var h := (front_h if corner.y > 0 else back_h) * post_scale
			_box(Vector3(0.18, h, 0.18), Vector3(corner.x * (w / 2.0 - 0.1), h / 2.0, corner.y * (d / 2.0 - 0.1)), timber)
	if built > 0.3:
		# Then the back and side walls, plank by plank.
		var wall := clampf((built - 0.3) / 0.5, 0.0, 1.0)
		var plank := _mat("plank", Color(0.58, 0.42, 0.27))
		_box(Vector3(w, back_h * wall, 0.08), Vector3(0, back_h * wall / 2.0, -d / 2.0 + 0.05), plank)
		for side in [-1.0, 1.0]:
			_box(Vector3(0.08, back_h * wall, d), Vector3(side * (w / 2.0 - 0.05), back_h * wall / 2.0, 0), plank)
	if built >= 0.85:
		# Finally the roof, sloping to the back.
		var slope := rad_to_deg(atan2(front_h - back_h, d))
		_box(Vector3(w + 0.5, 0.1, d + 0.6), Vector3(0, (front_h + back_h) / 2.0 + 0.08, 0),
			_mat("shingle", Color(0.33, 0.25, 0.18)), Vector3(slope, 0, 0))
	if wood_fill > 0.0:
		# Stacked firewood: fills the shed as the woodpile grows.
		var h := 1.7 * clampf(wood_fill, 0.03, 1.0)
		_box(Vector3(w - 0.5, h, d - 0.9), Vector3(0, h / 2.0, -0.25), _mat("firewood", Color(0.45, 0.3, 0.18)))


## Dug first (a pit that deepens), then framed and roofed with timber,
## then covered with earth and turf: a grassy mound with a door at the front.
func _root_cellar(w: float, d: float, built: float, _fill: float, snow := 0.0) -> void:
	var earth := _mat("earth", Color(0.4, 0.32, 0.22))
	var turf := _mat("turf_%d" % roundi(snow * 4.0), Color(0.33, 0.47, 0.24).lerp(Color(0.92, 0.93, 0.96), snow))
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	if built < 0.85:
		var dig := clampf(built / 0.5, 0.0, 1.0)
		# The pit: shown as dark ground, with spoil heaped beside it.
		_box(Vector3(w, 0.05, d), Vector3(0, 0.03, 0), _mat("pit", Color(0.2, 0.15, 0.1).lerp(Color(0.33, 0.24, 0.16), 1.0 - dig)))
		if dig > 0.0:
			var heap := SphereMesh.new()
			heap.radius = 1.2
			heap.height = 1.2 * dig
			var mi := MeshInstance3D.new()
			mi.mesh = heap
			mi.material_override = earth
			mi.position = Vector3(w / 2.0 + 1.4, 0.0, 0.0)
			mi.scale = Vector3(1.0, 1.0, 1.6)
			add_child(mi)
		if built > 0.5:
			# Timber frame going in.
			var frame := clampf((built - 0.5) / 0.35, 0.0, 1.0)
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_box(Vector3(0.2, 1.4 * frame, 0.2), Vector3(corner.x * (w / 2.0 - 0.15), 0.7 * frame, corner.y * (d / 2.0 - 0.15)), timber)
			if frame > 0.6:
				for z in [-d / 2.0 + 0.3, 0.0, d / 2.0 - 0.3]:
					_box(Vector3(w, 0.18, 0.18), Vector3(0, 1.45, z), timber)
		return
	var mound := SphereMesh.new()
	mound.radius = 1.0
	mound.height = 2.0
	var mi2 := MeshInstance3D.new()
	mi2.mesh = mound
	mi2.material_override = turf
	mi2.scale = Vector3(w / 2.0 + 0.6, 1.5, d / 2.0 + 0.6)
	mi2.position.y = -0.2
	add_child(mi2)
	# Stone-faced front with a plank door.
	_box(Vector3(1.6, 1.7, 0.5), Vector3(0, 0.85, d / 2.0 + 0.35), _mat("stone", Color(0.5, 0.5, 0.48)))
	_box(Vector3(0.9, 1.4, 0.08), Vector3(0, 0.7, d / 2.0 + 0.62), _mat("door", Color(0.2, 0.13, 0.08)))
	_box(Vector3(0.15, 0.6, 0.15), Vector3(0.0, 1.9, -0.3), _mat("vent", Color(0.35, 0.27, 0.18)))


## Stone footing first, then log walls course by course, then the roof and
## the big double doors.
func _barn(w: float, d: float, built: float) -> void:
	var stone := _mat("stone", Color(0.5, 0.5, 0.48))
	var foot := clampf(built / 0.15, 0.0, 1.0)
	_box(Vector3(w, 0.5 * foot, d), Vector3(0, 0.25 * foot, 0), stone)
	if built <= 0.15:
		return
	var wall_h := 3.6
	var walls := clampf((built - 0.15) / 0.6, 0.0, 1.0)
	var h := wall_h * walls
	var logs := _mat("barnwall", Color(0.5, 0.35, 0.21))
	# Four walls (leaving the doorway in the front).
	_box(Vector3(w, h, 0.3), Vector3(0, 0.5 + h / 2.0, -d / 2.0 + 0.15), logs)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.3, h, d), Vector3(side * (w / 2.0 - 0.15), 0.5 + h / 2.0, 0), logs)
		_box(Vector3(w / 2.0 - 1.6, h, 0.3), Vector3(side * (w / 4.0 + 0.8), 0.5 + h / 2.0, d / 2.0 - 0.15), logs)
	if built < 0.8:
		return
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(w + 0.9, 2.8, d + 0.8)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.material_override = _mat("roof", Color(0.3, 0.22, 0.16))
	roof.position.y = 0.5 + wall_h + 1.4
	add_child(roof)
	if built >= 1.0:
		var door := _mat("barndoor", Color(0.42, 0.24, 0.14))
		for side in [-1.0, 1.0]:
			_box(Vector3(1.55, 3.0, 0.1), Vector3(side * 0.8, 0.5 + 1.5, d / 2.0 + 0.02), door)
		_box(Vector3(1.0, 0.8, 0.1), Vector3(0, 0.5 + wall_h + 0.6, d / 2.0 + 0.3), _mat("loft", Color(0.15, 0.1, 0.06)))


## Round logs laid in courses, notched at the corners (ends sticking out),
## up to the given height.
func _log_courses(w: float, d: float, wall_h: float, up_to: float, base: float) -> void:
	var log_mat := _mat("logwall", Color(0.55, 0.38, 0.22))
	var r := 0.16
	var courses := int(wall_h / (r * 2.0))
	for k in courses:
		var y := base + r + k * r * 2.0
		if y - r > base + up_to:
			break
		for side in [-1.0, 1.0]:
			# Front and back walls run along x; side walls along z, offset half a log (notching).
			var along_x := CylinderMesh.new()
			along_x.top_radius = r
			along_x.bottom_radius = r
			along_x.height = w + 0.5
			along_x.radial_segments = 8
			var mx := MeshInstance3D.new()
			mx.mesh = along_x
			mx.material_override = log_mat
			mx.rotation_degrees = Vector3(0, 0, 90)
			mx.position = Vector3(0, y + (r if k % 2 == 1 else 0.0) * 0.0, side * (d / 2.0 - r))
			add_child(mx)
			var along_z := CylinderMesh.new()
			along_z.top_radius = r
			along_z.bottom_radius = r
			along_z.height = d + 0.5
			along_z.radial_segments = 8
			var mz := MeshInstance3D.new()
			mz.mesh = along_z
			mz.material_override = log_mat
			mz.rotation_degrees = Vector3(90, 0, 0)
			mz.position = Vector3(side * (w / 2.0 - r), y + r, 0)
			add_child(mz)


## The log cabin goes up in stages: stone footing, wall courses rising,
## rafters and shakes, the stone chimney, then the door and window.
func _log_cabin(w: float, d: float, wall_h: float, built: float) -> void:
	var stone := _mat("stone", Color(0.5, 0.5, 0.48))
	var foot := clampf(built / 0.1, 0.0, 1.0)
	var base := 0.35 * foot
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -1), Vector2(0, 1)]:
		_box(Vector3(0.5, base, 0.5), Vector3(c.x * (w / 2.0 - 0.25), base / 2.0, c.y * (d / 2.0 - 0.25)), stone)
	if built <= 0.1:
		return
	# Walls: courses rise through "notching and laying" and "raising the upper walls".
	var walls := clampf((built - 0.1) / 0.58, 0.0, 1.0)
	if built >= 0.95:
		_box(Vector3(w - 0.3, wall_h, d - 0.3), Vector3(0, base + wall_h / 2.0, 0), _mat("chink", Color(0.62, 0.55, 0.45)))
	_log_courses(w, d, wall_h, wall_h * walls, base)
	if built >= 0.68:
		# Rafters, then shakes.
		var roof_t := clampf((built - 0.68) / 0.16, 0.0, 1.0)
		var timber := _mat("timber", Color(0.5, 0.36, 0.22))
		for k in (5 if roof_t < 0.5 else 0):
			var x := -w / 2.0 + 0.3 + k * (w - 0.6) / 4.0
			for side in [-1.0, 1.0]:
				_box(Vector3(0.12, 0.12, d / 2.0 + 0.6), Vector3(x, base + wall_h + 0.8, side * d / 4.0), timber, Vector3(side * -32.0, 0, 0))
		if roof_t >= 0.5:
			var roof_mesh := PrismMesh.new()
			roof_mesh.size = Vector3(w + 0.8, 2.0, d + 0.9)
			var roof := MeshInstance3D.new()
			roof.mesh = roof_mesh
			roof.material_override = _mat("shakes", Color(0.36, 0.27, 0.19))
			roof.position.y = base + wall_h + 1.0
			roof.scale = Vector3(1.0, 1.0, 1.0) if roof_t >= 1.0 else Vector3(1.0, 1.0, 0.5 + roof_t * 0.5)
			add_child(roof)
	if built >= 0.84:
		var chim := clampf((built - 0.84) / 0.11, 0.0, 1.0)
		var ch_h := (base + wall_h + 2.6) * chim
		_box(Vector3(1.0, ch_h, 0.9), Vector3(w / 2.0 + 0.3, ch_h / 2.0, 0), stone)
	if built >= 0.97:
		_box(Vector3(0.95, 1.9, 0.08), Vector3(-0.6, base + 0.95, d / 2.0 + 0.02), _mat("door", Color(0.2, 0.13, 0.08)))
		_box(Vector3(0.7, 0.6, 0.06), Vector3(1.4, base + 1.4, d / 2.0 + 0.02), _mat("window", Color(0.25, 0.3, 0.32)))


## A plank porch roof on posts along the front (the trading post, the store).
func _porch(w: float, d: float, eave: float) -> void:
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	for k in 3:
		var x := -w / 2.0 + 0.3 + k * (w - 0.6) / 2.0
		_box(Vector3(0.16, eave, 0.16), Vector3(x, eave / 2.0, d / 2.0 + 1.6), timber)
	_box(Vector3(w + 0.4, 0.1, 1.9), Vector3(0, eave + 0.05, d / 2.0 + 0.85), _mat("shakes", Color(0.36, 0.27, 0.19)), Vector3(-8.0, 0, 0))
	_box(Vector3(w, 0.12, 1.7), Vector3(0, 0.3, d / 2.0 + 0.85), _mat("planks", Color(0.55, 0.42, 0.28)))


## A painted board on two posts by the road.
func _signboard(pos: Vector3, color: Color) -> void:
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	for s in [-1.0, 1.0]:
		_box(Vector3(0.1, 2.2, 0.1), pos + Vector3(s * 0.7, 1.1, 0.0), timber)
	_box(Vector3(1.7, 0.55, 0.06), pos + Vector3(0.0, 1.85, 0.0), _mat("sign_%s" % color.to_html(), color))
	_box(Vector3(1.3, 0.12, 0.07), pos + Vector3(0.0, 1.88, 0.0), _mat("sign_letters", Color(0.18, 0.12, 0.08)))


## A small open bell cot on the ridge (the schoolhouse).
func _belfry(ridge_base: float) -> void:
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	var y := ridge_base + 1.8
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(Vector3(0.1, 0.9, 0.1), Vector3(c.x * 0.35, y + 0.45, c.y * 0.35), timber)
	var cap := PrismMesh.new()
	cap.size = Vector3(1.0, 0.5, 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = cap
	mi.material_override = _mat("shakes", Color(0.36, 0.27, 0.19))
	mi.position = Vector3(0, y + 1.15, 0)
	add_child(mi)
	var bell := CylinderMesh.new()
	bell.top_radius = 0.1
	bell.bottom_radius = 0.2
	bell.height = 0.3
	var bi := MeshInstance3D.new()
	bi.mesh = bell
	bi.material_override = _mat("bell", Color(0.42, 0.33, 0.18))
	bi.position = Vector3(0, y + 0.6, 0)
	add_child(bi)


## Reed's store: a frame building, sawn boards painted, a porch and a sign (step 40).
func _store(w: float, d: float, built: float) -> void:
	var stone := _mat("stone", Color(0.5, 0.5, 0.48))
	var foot := clampf(built / 0.1, 0.0, 1.0)
	_box(Vector3(w, 0.4 * foot, d), Vector3(0, 0.2 * foot, 0), stone)
	if built <= 0.1:
		return
	var wall_h := 3.2
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	var frame := clampf((built - 0.1) / 0.3, 0.0, 1.0)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -1), Vector2(0, 1)]:
		_box(Vector3(0.15, wall_h * frame, 0.15), Vector3(c.x * (w / 2.0 - 0.1), 0.4 + wall_h * frame / 2.0, c.y * (d / 2.0 - 0.1)), timber)
	if built < 0.4:
		return
	var boards := clampf((built - 0.4) / 0.35, 0.0, 1.0)
	var h := wall_h * boards
	_box(Vector3(w, h, d), Vector3(0, 0.4 + h / 2.0, 0), _mat("clapboard", Color(0.86, 0.82, 0.72)))
	if built < 0.75:
		return
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(w + 0.7, 1.9, d + 0.7)
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.material_override = _mat("shakes", Color(0.36, 0.27, 0.19))
	roof.position.y = 0.4 + wall_h + 0.95
	add_child(roof)
	if built >= 1.0:
		# A false front facing the road, the porch, door and windows.
		_box(Vector3(w, 1.2, 0.12), Vector3(0, 0.4 + wall_h + 0.6, d / 2.0 + 0.06), _mat("clapboard", Color(0.86, 0.82, 0.72)))
		_box(Vector3(w * 0.7, 0.5, 0.06), Vector3(0, 0.4 + wall_h + 0.6, d / 2.0 + 0.14), _mat("sign_store", Color(0.22, 0.3, 0.22)))
		_porch(w, d, 0.4 + wall_h - 0.2)
		_box(Vector3(1.1, 2.1, 0.08), Vector3(0, 0.4 + 1.05, d / 2.0 + 0.03), _mat("door", Color(0.2, 0.13, 0.08)))
		for s in [-1.0, 1.0]:
			_box(Vector3(1.1, 1.2, 0.06), Vector3(s * w / 3.2, 0.4 + 1.6, d / 2.0 + 0.03), _mat("window", Color(0.25, 0.3, 0.32)))


## A settler family's camp: the covered wagon, a lean-to and a fire ring.
func _camp() -> void:
	var wood := _mat("wagon", Color(0.45, 0.32, 0.2))
	_box(Vector3(1.6, 0.6, 3.4), Vector3(0, 0.9, 0), wood)
	for wx in [-0.85, 0.85]:
		for wz in [-1.2, 1.2]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.55
			wheel.bottom_radius = 0.55
			wheel.height = 0.1
			var wm := MeshInstance3D.new()
			wm.mesh = wheel
			wm.material_override = _mat("wheel", Color(0.3, 0.22, 0.14))
			wm.rotation_degrees = Vector3(0, 0, 90)
			wm.position = Vector3(wx, 0.55, wz)
			add_child(wm)
	var canvas := CylinderMesh.new()
	canvas.top_radius = 0.95
	canvas.bottom_radius = 0.95
	canvas.height = 3.0
	var cm := MeshInstance3D.new()
	cm.mesh = canvas
	cm.material_override = _mat("canvas", Color(0.9, 0.87, 0.78))
	cm.rotation_degrees = Vector3(90, 0, 0)
	cm.position = Vector3(0, 1.25, 0)
	cm.scale = Vector3(0.85, 1.0, 1.0)
	add_child(cm)
	# Lean-to of poles and boughs.
	_box(Vector3(2.4, 0.08, 2.0), Vector3(2.6, 1.0, 0.0), _mat("boughs", Color(0.25, 0.38, 0.22)), Vector3(0, 0, 32))
	_box(Vector3(0.1, 1.6, 0.1), Vector3(3.6, 0.8, -0.9), _mat("timber", Color(0.5, 0.36, 0.22)))
	_box(Vector3(0.1, 1.6, 0.1), Vector3(3.6, 0.8, 0.9), _mat("timber", Color(0.5, 0.36, 0.22)))
	var ring := CylinderMesh.new()
	ring.top_radius = 0.45
	ring.bottom_radius = 0.5
	ring.height = 0.15
	var rm := MeshInstance3D.new()
	rm.mesh = ring
	rm.material_override = _mat("stone", Color(0.5, 0.5, 0.48))
	rm.position = Vector3(-1.8, 0.07, 2.2)
	add_child(rm)


## An outhouse: a narrow plank shed with a sloped roof and a crescent in the door.
## Two log stringers bank to bank, split planks across them (laid as the work
## goes on), sills at each end and a rail on one side. Origin at deck level.
func _footbridge(w: float, d: float, built: float) -> void:
	var log_mat := _mat("bridge_log", Color(0.42, 0.31, 0.21))
	var plank_mat := _mat("bridge_plank", Color(0.6, 0.48, 0.33))
	var sill_mat := _mat("bridge_sill", Color(0.36, 0.27, 0.19))
	for zz in [-d * 0.32, d * 0.32]:
		_box(Vector3(w, 0.24, 0.24), Vector3(0, -0.2, zz), log_mat)
	for xx in [-w / 2.0 + 0.35, w / 2.0 - 0.35]:
		_box(Vector3(0.4, 0.5, d + 0.3), Vector3(xx, -0.5, 0), sill_mat)
	if built > 0.15:
		var n := int(w / 0.3)
		var laid := int(n * clampf((built - 0.15) / 0.6, 0.0, 1.0))
		for i in laid:
			_box(Vector3(0.26, 0.06, d), Vector3(-w / 2.0 + 0.15 + i * 0.3, -0.05, 0), plank_mat, Vector3(0, (i % 3 - 1) * 1.5, 0))
	if built > 0.8:
		for xx in [-w / 2.0 + 0.3, 0.0, w / 2.0 - 0.3]:
			_box(Vector3(0.1, 0.9, 0.1), Vector3(xx, 0.45, d / 2.0 - 0.05), log_mat)
		_box(Vector3(w - 0.4, 0.09, 0.09), Vector3(0, 0.88, d / 2.0 - 0.05), log_mat)


func _privy(w: float, d: float, built: float) -> void:
	var plank := _mat("plank", Color(0.58, 0.42, 0.27))
	if built < 0.4:
		_box(Vector3(w * 0.8, 0.05, d * 0.8), Vector3(0, 0.03, 0), _mat("pit", Color(0.2, 0.15, 0.1)))
		return
	var h := 2.1 * clampf((built - 0.4) / 0.5, 0.2, 1.0)
	_box(Vector3(w, h, d), Vector3(0, h / 2.0, 0), plank)
	if built >= 0.9:
		_box(Vector3(w + 0.25, 0.08, d + 0.3), Vector3(0, h + 0.1, 0), _mat("shingle", Color(0.33, 0.25, 0.18)), Vector3(-10, 0, 0))
		_box(Vector3(0.7, 1.8, 0.05), Vector3(0, 0.95, d / 2.0 + 0.02), _mat("door", Color(0.2, 0.13, 0.08)))
		_box(Vector3(0.12, 0.16, 0.06), Vector3(0, 1.6, d / 2.0 + 0.05), _mat("crescent", Color(0.95, 0.85, 0.5)))


## A stone-lined well: a ring of stone, two posts, a crossbar and a bucket.
func _well(built: float) -> void:
	var stone := _mat("stone", Color(0.5, 0.5, 0.48))
	var dig := clampf(built / 0.6, 0.0, 1.0)
	if dig < 1.0:
		_box(Vector3(1.4, 0.05, 1.4), Vector3(0, 0.03, 0), _mat("pit", Color(0.2, 0.15, 0.1)))
		var heap := SphereMesh.new()
		heap.radius = 0.9
		heap.height = 1.0 * dig
		var mi := MeshInstance3D.new()
		mi.mesh = heap
		mi.material_override = _mat("earth", Color(0.4, 0.32, 0.22))
		mi.position = Vector3(1.8, 0, 0)
		add_child(mi)
		return
	var ring := CylinderMesh.new()
	ring.top_radius = 0.75
	ring.bottom_radius = 0.8
	ring.height = 0.8 * clampf((built - 0.6) / 0.3, 0.1, 1.0)
	var r := MeshInstance3D.new()
	r.mesh = ring
	r.material_override = stone
	r.position.y = ring.height / 2.0
	add_child(r)
	var hole := CylinderMesh.new()
	hole.top_radius = 0.55
	hole.bottom_radius = 0.55
	hole.height = 0.02
	var hm := MeshInstance3D.new()
	hm.mesh = hole
	hm.material_override = _mat("wellwater", Color(0.05, 0.07, 0.08))
	hm.position.y = ring.height + 0.01
	add_child(hm)
	if built >= 0.95:
		var timber := _mat("timber", Color(0.5, 0.36, 0.22))
		for side in [-1.0, 1.0]:
			_box(Vector3(0.12, 1.6, 0.12), Vector3(side * 0.85, 0.8, 0), timber)
		_box(Vector3(1.9, 0.1, 0.1), Vector3(0, 1.55, 0), timber)
		_box(Vector3(0.25, 0.25, 0.25), Vector3(0.2, 1.1, 0), _mat("bucket", Color(0.42, 0.3, 0.18)))


## A little plank house on legs with a ramp.
func _coop(w: float, d: float, built: float) -> void:
	var plank := _mat("plank", Color(0.58, 0.42, 0.27))
	var timber := _mat("timber", Color(0.5, 0.36, 0.22))
	var legs := clampf(built / 0.3, 0.0, 1.0)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(Vector3(0.12, 0.6 * legs, 0.12), Vector3(c.x * (w / 2.0 - 0.1), 0.3 * legs, c.y * (d / 2.0 - 0.1)), timber)
	if built <= 0.3:
		return
	var box_h := 1.2 * clampf((built - 0.3) / 0.5, 0.0, 1.0)
	_box(Vector3(w, box_h, d), Vector3(0, 0.6 + box_h / 2.0, 0), plank)
	if built >= 0.8:
		_box(Vector3(w + 0.3, 0.08, d + 0.4), Vector3(0, 1.9, 0), _mat("shingle", Color(0.33, 0.25, 0.18)), Vector3(12, 0, 0))
		_box(Vector3(0.4, 0.06, 1.2), Vector3(0.4, 0.3, d / 2.0 + 0.5), timber, Vector3(-30, 0, 0))
		_box(Vector3(0.35, 0.4, 0.06), Vector3(0.4, 0.85, d / 2.0 + 0.01), _mat("door", Color(0.2, 0.13, 0.08)))


## A hay rick: a bed of poles on short posts, a stake fence round it, the stack on top.
func _hay_rick(w: float, d: float, built: float, kg: float, thatched := false) -> void:
	var wood := _mat("rick_pole", Color(0.42, 0.32, 0.22))
	var posts := 0
	var total := 8
	for i in total:
		if float(i) / float(total) > built * 1.2:
			break
		var a := TAU * float(i) / float(total)
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.06
		pm.bottom_radius = 0.07
		pm.height = 1.1
		post.mesh = pm
		post.material_override = wood
		post.position = Vector3(cos(a) * w * 0.5, 0.55, sin(a) * d * 0.5)
		add_child(post)
		posts += 1
	if built > 0.4:
		for k in 5:
			var pole := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 0.7, 0.08, 0.1)
			pole.mesh = bm
			pole.material_override = wood
			pole.position = Vector3(0.0, 0.25, (float(k) - 2.0) * d * 0.14)
			add_child(pole)
	if built >= 1.0 and kg >= 30.0:
		var stack := SphereMesh.new()
		var r := clampf(pow(kg / 400.0, 1.0 / 3.0) * 1.1, 0.5, minf(w, d) * 0.48)
		stack.radius = r
		stack.height = r * 2.4
		var mi := MeshInstance3D.new()
		mi.mesh = stack
		mi.material_override = _mat("hay", Color(0.72, 0.62, 0.32))
		mi.position = Vector3(0, 0.3 + r * 0.9, 0)
		add_child(mi)
	if built >= 1.0 and thatched:
		# A thatched cap of rushes on the top, darker than the hay, pegged down.
		var top := 0.3 + (clampf(pow(maxf(kg, 400.0) / 400.0, 1.0 / 3.0) * 1.1, 0.5, minf(w, d) * 0.48) * 2.1 if kg >= 30.0 else 1.2)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.05
		cap.bottom_radius = minf(w, d) * 0.5
		cap.height = 1.1
		var ci := MeshInstance3D.new()
		ci.mesh = cap
		ci.material_override = _mat("thatch", Color(0.48, 0.42, 0.26))
		ci.position = Vector3(0, top + 0.2, 0)
		add_child(ci)


## A hay barrack: four tall posts and a hipped roof that rides on pegs above the hay.
func _hay_barrack(w: float, d: float, built: float, kg: float) -> void:
	var wood := _mat("rick_pole", Color(0.42, 0.32, 0.22))
	var post_h := 6.0
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		if float(i) / 4.0 > built * 1.3:
			break
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.22, post_h * minf(built * 1.5, 1.0), 0.22)
		post.mesh = pm
		post.material_override = wood
		post.position = Vector3(corners[i].x * w * 0.45, pm.size.y / 2.0, corners[i].y * d * 0.45)
		add_child(post)
	if built < 1.0:
		return
	# The hay, square to the posts; the roof sits just above it (and never below head height).
	var hay_h := clampf(kg / 4000.0 * (post_h - 1.2), 0.0, post_h - 1.2)
	if kg >= 30.0:
		var hm := BoxMesh.new()
		hm.size = Vector3(w * 0.82, hay_h, d * 0.82)
		var hi := MeshInstance3D.new()
		hi.mesh = hm
		hi.material_override = _mat("hay", Color(0.72, 0.62, 0.32))
		hi.position = Vector3(0, hay_h / 2.0, 0)
		add_child(hi)
	var roof_y := maxf(hay_h + 0.4, 2.2)
	var roof := CylinderMesh.new()
	roof.radial_segments = 4
	roof.top_radius = 0.05
	roof.bottom_radius = maxf(w, d) * 0.72
	roof.height = 1.4
	var ri := MeshInstance3D.new()
	ri.mesh = roof
	ri.material_override = _mat("thatch", Color(0.48, 0.42, 0.26))
	ri.rotation_degrees = Vector3(0, 45, 0)
	ri.position = Vector3(0, roof_y + 0.7, 0)
	add_child(ri)


## Hay stacked by the house (before there's a barn to put it in).
func _haystack(pos: Vector3, kg: float) -> void:
	if kg < 30.0:
		return
	var stack := SphereMesh.new()
	var r := clampf(pow(kg / 400.0, 1.0 / 3.0) * 1.4, 0.5, 3.0)
	stack.radius = r
	stack.height = r * 2.6
	var mi := MeshInstance3D.new()
	mi.mesh = stack
	mi.material_override = _mat("hay", Color(0.72, 0.62, 0.32))
	mi.position = pos + Vector3(0, r * 0.9, 0)
	add_child(mi)


## Broken stone piled beside the house: more stone, a bigger heap.
func _stone_heap(pos: Vector3, kg: float) -> void:
	if kg < 20.0:
		return
	var stone := _mat("stoneheap", Color(0.55, 0.55, 0.52))
	var n := clampi(int(kg / 60.0), 1, 30)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in n:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.0, 0.25 + 0.05 * sqrt(float(n)))
		var size := rng.randf_range(0.25, 0.45)
		var layer := int(i / 8)
		_box(Vector3(size, size * 0.7, size * 0.9), pos + Vector3(cos(a) * r, size * 0.35 + layer * 0.22, sin(a) * r),
			stone, Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 90), rng.randf_range(-15, 15)))


## An open-topped barrel with iron hoops; the water inside shows how full it is.
func _barrel(pos: Vector3, fill: float, _open_top: bool) -> void:
	var wood := _mat("barrel", Color(0.45, 0.31, 0.18))
	var hoop := _mat("hoop", Color(0.22, 0.22, 0.22))
	var body := CylinderMesh.new()
	body.top_radius = 0.42
	body.bottom_radius = 0.38
	body.height = 0.95
	var mi := MeshInstance3D.new()
	mi.mesh = body
	mi.material_override = wood
	mi.position = pos + Vector3(0, 0.475, 0)
	add_child(mi)
	for y in [0.15, 0.8]:
		var ring := CylinderMesh.new()
		ring.top_radius = 0.43
		ring.bottom_radius = 0.43
		ring.height = 0.05
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.material_override = hoop
		r.position = pos + Vector3(0, y, 0)
		add_child(r)
	if fill > 0.02:
		# Water surface, just below the rim when full.
		var water := CylinderMesh.new()
		water.top_radius = 0.38
		water.bottom_radius = 0.38
		water.height = 0.02
		var wmi := MeshInstance3D.new()
		wmi.mesh = water
		wmi.material_override = _mat("barrelwater", Color(0.2, 0.35, 0.5))
		wmi.position = pos + Vector3(0, 0.1 + 0.85 * clampf(fill, 0.0, 1.0), 0)
		add_child(wmi)


func _rain_barrel(built: float, complete: bool, fill: float) -> void:
	if not complete:
		# Staves and hoops laid out, then standing as it comes together.
		var wood := _mat("barrel", Color(0.45, 0.31, 0.18))
		var n := int(round(8.0 * built))
		for i in n:
			var a := TAU * i / 8.0
			_box(Vector3(0.09, 0.95, 0.03), Vector3(cos(a) * 0.4, 0.48, sin(a) * 0.4), wood, Vector3(0, -rad_to_deg(a), 0))
		return
	_barrel(Vector3.ZERO, fill, true)
	# Downspout from the eaves.
	var spout := _mat("spout", Color(0.35, 0.27, 0.18))
	_box(Vector3(0.12, 2.0, 0.12), Vector3(-0.25, 2.0, -0.35), spout)
	_box(Vector3(0.12, 0.12, 0.4), Vector3(-0.25, 1.05, -0.2), spout)


func _garden(w: float, d: float, built: float, complete: bool) -> void:
	var soil := _mat("soil", Color(0.33, 0.24, 0.16))
	if built > 0.0:
		# The dug area grows row by row.
		var dug := d * built
		_box(Vector3(w, 0.06, dug), Vector3(0, 0.03, -d / 2.0 + dug / 2.0), soil)
		var rows := int(floor(dug / 1.0))
		for r in rows:
			_box(Vector3(w - 0.6, 0.12, 0.35), Vector3(0, 0.08, -d / 2.0 + 0.5 + r * 1.0), _mat("ridge", Color(0.28, 0.2, 0.13)))
	if complete:
		_garden_fence(w, d)


## Four beds with paths between; plants grow, ripen and are lifted.
func _garden_beds(w: float, d: float, beds: Array, growth: Array, crops: Dictionary) -> void:
	_box(Vector3(w, 0.04, d), Vector3(0, 0.02, 0), _mat("path", Color(0.42, 0.36, 0.26)))
	var bw := w / 2.0 - 0.6
	var bd := d / 2.0 - 0.6
	for i in beds.size():
		var cx := (-1.0 if i % 2 == 0 else 1.0) * w / 4.0
		var cz := (-1.0 if i < 2 else 1.0) * d / 4.0
		var bed: Dictionary = beds[i]
		var state := str(bed.get("state", "empty"))
		_box(Vector3(bw, 0.1, bd), Vector3(cx, 0.05, cz), _mat("soil", Color(0.33, 0.24, 0.16)))
		if state == "empty" or state == "lifted":
			for r in 3:
				_box(Vector3(bw - 0.3, 0.08, 0.25), Vector3(cx, 0.12, cz - bd / 2.0 + 0.4 + r * (bd - 0.8) / 2.0),
					_mat("ridge", Color(0.28, 0.2, 0.13)))
			continue
		var crop: Dictionary = crops.get(str(bed.get("crop", "")), {})
		var col: Array = crop.get("color", [0.35, 0.55, 0.28])
		var g := float(growth[i]) if i < growth.size() else 0.5
		var color := Color(float(col[0]), float(col[1]), float(col[2]))
		if state == "ready":
			color = color.lerp(Color(0.72, 0.62, 0.3), 0.5)
		var cond := float(bed.get("condition", 1.0))
		if cond < 0.7:
			color = color.lerp(Color(0.45, 0.38, 0.22), 0.7 - cond)
		var mat := _mat("crop_%s_%s_%d" % [bed.get("crop", ""), state, roundi(cond * 5.0)], color)
		var h := maxf(float(crop.get("height", 0.6)) * g, 0.06)
		var tall := float(crop.get("height", 0.6)) > 1.0
		# Plants about 0.8 m apart, as rows were planted; small beds keep at least 4 × 3.
		var nx := maxi(4, roundi(bw / 0.8))
		var nz := maxi(3, roundi(bd / 0.8))
		var mesh: Mesh
		var lift := h / 2.0
		if tall:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.06
			cyl.bottom_radius = 0.14
			cyl.height = h
			cyl.radial_segments = 6
			mesh = cyl
		else:
			var sph := SphereMesh.new()
			sph.radius = maxf(0.3 * g, 0.05)
			sph.height = maxf(h, 0.06)
			sph.radial_segments = 8
			sph.rings = 4
			mesh = sph
		mesh.surface_set_material(0, mat)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = nx * nz
		var k := 0
		for px in nx:
			for pz in nz:
				var pos := Vector3(cx - bw / 2.0 + bw * (px + 0.5) / nx, 0.1 + lift, cz - bd / 2.0 + bd * (pz + 0.5) / nz)
				mm.set_instance_transform(k, Transform3D(Basis(), pos))
				k += 1
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


## A simple post-and-rail fence keeps the animals out.
func _garden_fence(w: float, d: float) -> void:
	var wood := _mat("fence", Color(0.48, 0.36, 0.24))
	var x := -w / 2.0 - 0.3
	while x <= w / 2.0 + 0.31:
		for z in [-d / 2.0 - 0.3, d / 2.0 + 0.3]:
			_box(Vector3(0.12, 1.1, 0.12), Vector3(x, 0.55, z), wood)
		x += 2.0
	var z2 := -d / 2.0 - 0.3
	while z2 <= d / 2.0 + 0.31:
		for x2 in [-w / 2.0 - 0.3, w / 2.0 + 0.3]:
			_box(Vector3(0.12, 1.1, 0.12), Vector3(x2, 0.55, z2), wood)
		z2 += 2.0
	for rail_y in [0.5, 0.95]:
		_box(Vector3(w + 0.6, 0.07, 0.07), Vector3(0, rail_y, -d / 2.0 - 0.3), wood)
		_box(Vector3(w + 0.6, 0.07, 0.07), Vector3(0, rail_y, d / 2.0 + 0.3), wood)
		_box(Vector3(0.07, 0.07, d + 0.6), Vector3(-w / 2.0 - 0.3, rail_y, 0), wood)
		# Leave a gap on the right side for a gate.
		_box(Vector3(0.07, 0.07, d / 2.0), Vector3(w / 2.0 + 0.3, rail_y, -d / 4.0 - 0.15), wood)


## Corner stakes and string mark out a site.
func _stakes(w: float, d: float) -> void:
	var stake := _mat("stake", Color(0.85, 0.8, 0.65))
	var string := _mat("string", Color(0.95, 0.95, 0.9))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(Vector3(0.08, 0.7, 0.08), Vector3(corner.x * w / 2.0, 0.35, corner.y * d / 2.0), stake)
	_box(Vector3(w, 0.02, 0.02), Vector3(0, 0.55, -d / 2.0), string)
	_box(Vector3(w, 0.02, 0.02), Vector3(0, 0.55, d / 2.0), string)
	_box(Vector3(0.02, 0.02, d), Vector3(-w / 2.0, 0.55, 0), string)
	_box(Vector3(0.02, 0.02, d), Vector3(w / 2.0, 0.55, 0), string)


## Logs waiting to be used, stacked beside the site.
func _log_pile(w: float, d: float, logs: float) -> void:
	var n := clampi(roundi(logs), 0, 24)
	if n <= 0:
		return
	var bark := _mat("log", Color(0.4, 0.29, 0.18))
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.16
	mesh.height = 3.0
	for i in n:
		var row := int(i / 4.0)
		var col := i % 4
		var lg := MeshInstance3D.new()
		lg.mesh = mesh
		lg.material_override = bark
		lg.rotation_degrees = Vector3(0, 0, 90)
		lg.position = Vector3(0, 0.16 + row * 0.3, d / 2.0 + 1.2 + col * 0.34 + (row % 2) * 0.17)
		add_child(lg)


func _pick_area(w: float, d: float) -> void:
	var area := Area3D.new()
	area.collision_layer = 1 << (PICK_LAYER - 1)
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("building_id", building_id)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, 3.0, d)
	shape.shape = box
	shape.position.y = 1.5
	area.add_child(shape)
	add_child(area)


static func _vec3(d: Dictionary) -> Vector3:
	return Vector3(float(d.get("x", 0)), float(d.get("y", 0)), float(d.get("z", 0)))
