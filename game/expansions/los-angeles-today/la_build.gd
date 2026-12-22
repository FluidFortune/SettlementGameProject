extends Node
## Building in Los Angeles: look at a building, take it down, renovate it, rebuild on its lot, or build on
## open ground (the owner, 9 Dec: "how do I actually PLAY it? Like to add/subtract/renovate/rebuild?").
##
## The city itself is the map's and is never changed on disk. What you do is kept in the save as changes laid
## over it: buildings gone, buildings renovated (their colour, floors, use), buildings added, cleared lots,
## parks. When a square is drawn, its buildings are drawn as changed.
##
## Nothing happens at once. A plan is shown (what it takes down, what goes up, about how many homes and jobs)
## and approved; then a crew works it in stages, on weekdays from 7 am to 3:30 pm, and the clock runs:
##   taking down:  fenced off -> being taken down -> being hauled away   (a lot is left, fenced, bare)
##   renovating:   scaffolding going up -> being renovated -> scaffolding coming down
##   building:     being dug out -> foundations -> going up -> being finished   (a tower crane over 4 floors)
##   rebuilding:   taking down, then building
## There are 12 crews; a project waits for one when all are busy.

const CREWS := 12
const SPEEDS := [0.0, 1.0, 10.0, 60.0, 360.0, 1440.0]  # game minutes a second
const SPEED_NAMES := ["paused", "1 min/s", "10 min/s", "1 hour/s", "6 hours/s", "1 day/s"]
const STEP := 30.0  # the work goes on in half hours
const WORK_FROM := 7.0
const WORK_TO := 15.5
const WORK_DAY := (WORK_TO - WORK_FROM) * 60.0
const START_UNIX := 1797206400  # Monday 14 December 2026, midnight: the scenario's day 0
const STOREY := 3.4
const KINDS := ["sheds and garages", "a house", "shops", "offices", "flats"]
## What can be built: [label, kind (the walls' look), floors min / default / max, storey height, roof, households per
## 100 m² of floor, jobs per 100 m² of floor].
const TYPES := {
	"houses": {"label": "Houses", "kind": 1, "floors": [1, 2, 2], "storey": 3.1, "roof": 1, "homes": 0.0, "jobs": 0.0},
	"apartments": {"label": "Apartments", "kind": 4, "floors": [3, 5, 12], "storey": 3.1, "roof": 0, "homes": 1.15, "jobs": 0.0},
	"mixed": {"label": "Shops with flats above", "kind": 4, "floors": [3, 6, 12], "storey": 3.2, "roof": 0, "homes": 1.0, "jobs": 3.0},
	"offices": {"label": "Offices", "kind": 3, "floors": [3, 10, 24], "storey": 3.8, "roof": 0, "homes": 0.0, "jobs": 4.0},
	"tower": {"label": "Tower on a podium", "kind": 3, "floors": [20, 40, 80], "storey": 3.9, "roof": 0, "homes": 0.6, "jobs": 2.5},
	"shops": {"label": "Shops", "kind": 2, "floors": [1, 1, 3], "storey": 5.0, "roof": 0, "homes": 0.0, "jobs": 2.5},
	"warehouse": {"label": "Warehouse", "kind": 0, "floors": [1, 1, 2], "storey": 9.0, "roof": 0, "homes": 0.0, "jobs": 0.6},
	"park": {"label": "Park", "kind": -1, "floors": [0, 0, 0], "storey": 0.0, "roof": 0, "homes": 0.0, "jobs": 0.0},
}
const TYPE_ORDER := ["houses", "apartments", "mixed", "offices", "tower", "shops", "warehouse", "park"]
## Facades to choose from: [name, colour].
const FACADES := [["white stucco", Color(0.93, 0.91, 0.86)], ["sand stucco", Color(0.86, 0.79, 0.66)], ["terracotta", Color(0.78, 0.5, 0.36)],
	["sage", Color(0.66, 0.72, 0.6)], ["sky blue", Color(0.6, 0.72, 0.82)], ["slate", Color(0.42, 0.46, 0.5)], ["brick", Color(0.62, 0.34, 0.26)],
	["blue glass", Color(0.42, 0.55, 0.66)], ["green glass", Color(0.4, 0.58, 0.55)], ["charcoal", Color(0.25, 0.26, 0.28)], ["pink", Color(0.9, 0.7, 0.7)],
	["pale yellow", Color(0.93, 0.87, 0.62)]]
const USES := [[1, "a house"], [4, "flats"], [2, "shops"], [3, "offices"], [0, "sheds and garages"]]
const TILE_ROOF := Color(0.66, 0.34, 0.24)
const DIRT := Color(0.56, 0.46, 0.34)
const FENCE := Color(0.62, 0.63, 0.64)
const CONCRETE := Color(0.7, 0.69, 0.66)
const CRANE := Color(0.95, 0.78, 0.15)
const SEL := Color(0.3, 0.9, 1.0, 0.9)
const HOVER := Color(1.0, 0.85, 0.3, 0.9)
const LOT_OK := Color(0.3, 0.8, 1.0, 0.35)
const LOT_BAD := Color(1.0, 0.25, 0.2, 0.45)

var s  # the scene (la.gd)
var state := {}
var tool := ""  # "" (the bar is shut), "select", "build"
var selection: Array[String] = []
var plan := {}
var _hover := ""
var _hover_t := 0.0
var _press := Vector2(-1, -1)
var _press_at := Vector3.INF
var _mouse := Vector2.ZERO
var _dragging := false
var _acc := 0.0
var _bar: HFlowContainer
var _bar_btn: Button
var _panel: PanelContainer
var _panel_text: Label
var _choices: VBoxContainer
var _ok_btn: Button
var _speed_btn: Button
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _ghost_stale := false
var _sites: Node3D
var _sites_stale := true
var _site_marks := {}  # project id -> how far along it was when last drawn
var _tile_cache := {}  # square -> its file, for squares not drawn in detail


func setup() -> void:
	for pair in [["t_min", 15.0 * 60.0], ["speed", 1], ["seq", 1], ["edits", {}], ["added", []], ["lots", []], ["parks", []], ["projects", []], ["next_id", 1]]:
		if not state.has(pair[0]):
			state[pair[0]] = pair[1]
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.vertex_color_use_as_albedo = true
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_mat.no_depth_test = true
	_ghost = MeshInstance3D.new()
	_ghost.name = "BuildGhost"
	_ghost.material_override = _ghost_mat
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)
	_sites = Node3D.new()
	_sites.name = "Sites"
	add_child(_sites)
	_build_ui()


## The state to save, and to take back on loading.
func save_state() -> Dictionary:
	return state


func load_state(d: Dictionary) -> void:
	state = d
	setup_defaults()
	set_speed(int(state["speed"]))
	_sites_stale = true


func setup_defaults() -> void:
	for pair in [["t_min", 15.0 * 60.0], ["speed", 1], ["seq", 1], ["edits", {}], ["added", []], ["lots", []], ["parks", []], ["projects", []], ["next_id", 1]]:
		if not state.has(pair[0]):
			state[pair[0]] = pair[1]


# ---------------------------------------------------------------- the clock

func hour() -> float:
	return fmod(float(state["t_min"]) / 60.0, 24.0)


func day() -> int:
	return floori(float(state["t_min"]) / 1440.0)


func weekday() -> int:
	return day() % 7  # 0 Monday


func working_hours() -> bool:
	var h := hour()
	return weekday() < 5 and h >= WORK_FROM and h < WORK_TO


func date_text() -> String:
	var day0: int = START_UNIX if int(s.get("day0_unix")) == 0 else int(s.get("day0_unix"))  # (a scenario set in another year: its own)
	var d := Time.get_date_dict_from_unix_time(day0 + day() * 86400)
	var wd: String = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][weekday()]
	var mo: String = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(d["month"]) - 1]
	var h := hour()
	return "%s %d %s %d · %d:%02d · %s" % [wd, int(d["day"]), mo, int(d["year"]), int(h), int(fmod(h, 1.0) * 60.0), SPEED_NAMES[int(state["speed"])]]


func set_speed(i: int) -> void:
	state["speed"] = clampi(i, 0, SPEEDS.size() - 1)
	_speed_btn.text = "Time: %s (P, −/+)" % SPEED_NAMES[int(state["speed"])]


## Moves the clock on by some minutes, and the work with it (in half-hour steps).
func advance(minutes: float) -> void:
	var before := float(state["t_min"])
	_acc += minutes
	state["t_min"] = before + minutes
	var t := before
	while _acc >= STEP:
		_acc -= STEP
		t += STEP
		_work_step(STEP, t)


func frame(delta: float) -> void:
	var rate: float = SPEEDS[int(state["speed"])]
	if rate > 0.0:
		advance(rate * delta)
	if _ghost_stale:
		_ghost_stale = false
		_draw_ghost()
	if _sites_stale:
		_sites_stale = false
		_draw_sites()
	_hover_t -= delta
	if tool == "select" and _hover_t <= 0.0 and plan.is_empty() and not _dragging:
		_hover_t = 0.12
		var hit := pick(_mouse)
		var key := str(hit.get("key", ""))
		if key != _hover:
			_hover = key
			_ghost_stale = true


# ---------------------------------------------------------------- the city's buildings, as changed

## A building's key: "<square>:<n>" in a square's file, "t:<n>" among the towers, "a:<id>" one that was built here.
func info(key: String) -> Dictionary:
	var parts := key.split(":")
	var meta: PackedInt32Array
	var verts: PackedVector2Array
	var n := 0
	if parts[0] == "a":
		for a in state["added"]:
			if str(a["id"]) == parts[1]:
				return _added_info(a)
		return {}
	if parts[0] == "t":
		meta = s.towers["meta"]
		verts = s.towers["verts"]
		n = int(parts[1])
	else:
		var tile := tile_of(int(parts[0]))
		if tile.is_empty():
			return {}
		meta = tile["meta"]
		verts = tile["verts"]
		n = int(parts[1])
	var m: int = n * s.b_stride
	if m + 10 >= meta.size():
		return {}
	var out := {"key": key, "poly": verts.slice(meta[m], meta[m] + meta[m + 1]), "base": meta[m + 2] / 100.0, "h": meta[m + 3] / 100.0,
		"col": meta[m + 4], "sq": meta[m + 5], "mh": meta[m + 6] / 100.0, "rs": meta[m + 7], "rh": meta[m + 8] / 100.0, "rcol": meta[m + 9], "kind": meta[m + 10]}
	var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
	if e.has("col"):
		out["col"] = int(e["col"])
	if e.has("h"):
		out["h"] = float(e["h"])
	if e.has("kind"):
		out["kind"] = int(e["kind"])
	return out


func _added_info(a: Dictionary) -> Dictionary:
	var flat: Array = a["poly"]
	var poly := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		poly.append(Vector2(float(flat[i]), float(flat[i + 1])))
	var out := {"key": "a:%s" % str(a["id"]), "poly": poly, "base": float(a["base"]), "h": float(a["h"]), "col": int(a["col"]), "sq": int(a["sq"]),
		"mh": float(a.get("mh", 0.0)), "rs": int(a.get("rs", 0)), "rh": float(a.get("rh", 0.0)), "rcol": int(a.get("rcol", -1)), "kind": int(a["kind"])}
	var e: Dictionary = (state["edits"] as Dictionary).get(out["key"], {})
	for f in ["col", "h", "kind"]:
		if e.has(f):
			out[f] = e[f]
	return out


func tile_of(k: int) -> Dictionary:
	var sq: Dictionary = s.squares[k]
	if sq.get("tile") != null:
		return sq["tile"]
	if not _tile_cache.has(k):
		if _tile_cache.size() > 24:
			_tile_cache.clear()
		_tile_cache[k] = s._read_tile(k)
	return _tile_cache[k]


## Not drawn with its square: gone, or being worked on (its site draws it).
func hidden(key: String) -> bool:
	var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
	return e.has("gone") or e.has("busy")


## How a square's building is drawn now: its numbers, changed where it was renovated (or null if unchanged).
func changed_meta(key: String, meta: PackedInt32Array, m: int) -> PackedInt32Array:
	var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
	if e.is_empty():
		return PackedInt32Array()
	var out := meta.slice(m, m + int(s.b_stride))
	if e.has("col"):
		out[4] = int(e["col"])
	if e.has("h"):
		out[3] = int(round(float(e["h"]) * 100.0))
	if e.has("kind"):
		out[10] = int(e["kind"])
	return out


## The buildings built here, in a square (those over 40 m are drawn with the skyline instead).
func draw_added(bt, k: int, tall: bool) -> void:
	for a in state["added"]:
		var i := _added_info(a)
		if (k >= 0 and int(i["sq"]) != k) or hidden(str(i["key"])) or (float(i["h"]) > 40.0) != tall:
			continue
		draw_building(bt, i, i["poly"])


## Draws a building from its numbers (as `info` gives them) on a footprint.
func draw_building(bt, i: Dictionary, poly: PackedVector2Array, h_scale := 1.0, col_override := Color(-1, 0, 0)) -> void:
	var meta := PackedInt32Array([0, poly.size(), int(round(float(i["base"]) * 100.0)), int(round(float(i["h"]) * h_scale * 100.0)),
		int(i["col"]) if col_override.r < 0.0 else _pack(col_override), int(i["sq"]), int(round(float(i["mh"]) * 100.0)),
		int(i["rs"]) if h_scale >= 0.999 else 0, int(round(float(i["rh"]) * 100.0)), int(i["rcol"]), int(i["kind"])])
	s._draw_one(bt, meta, poly, 0)


func _pack(c: Color) -> int:
	return (int(c.r * 255.0) << 16) | (int(c.g * 255.0) << 8) | int(c.b * 255.0)


## Redraws the squares (and the skyline) these buildings are in.
func refresh(keys: Array) -> void:
	var squares := {}
	var sky := false
	for key: String in keys:
		var i := info(key)
		if i.is_empty():
			continue
		squares[int(i["sq"])] = true
		if key.begins_with("t:") or float(i["h"]) > 40.0:
			sky = true
	for k: int in squares:
		if s.squares[k]["detail"] != null:
			s._let_go(k)
			s._detail(k)
	if sky:
		s._redo_skyline()


# ---------------------------------------------------------------- picking

## What's under a point on the screen: {key, at (the point hit), ground (a point on the ground)}.
func pick(screen: Vector2) -> Dictionary:
	var cam: Camera3D = s.get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := 0.0
	var prev := 0.0
	for step in 1400:
		var p := o + d * t
		var g: float = s.ground(p.x, p.z)
		var k: int = s._square_of(Vector2(p.x, p.z))
		if p.y < g + 400.0:
			var key := _building_at(k, Vector2(p.x, p.z), p.y)
			if key != "":
				return {"key": key, "at": p, "ground": Vector3(p.x, g, p.z)}
		if p.y <= g:
			var lo := prev
			var hi := t
			for q in 18:
				var mid := (lo + hi) / 2.0
				var r := o + d * mid
				if r.y <= float(s.ground(r.x, r.z)):
					hi = mid
				else:
					lo = mid
			var at := o + d * hi
			return {"key": "", "at": at, "ground": at}
		prev = t
		t += 1.5 + t * 0.004
		if t > 12000.0:
			break
	return {}


## The building whose walls hold a point (at height y), in a square drawn in detail.
func _building_at(k: int, p: Vector2, y: float) -> String:
	if k < 0 or s.squares[k]["detail"] == null:
		return ""
	var tile: Dictionary = s.squares[k]["tile"]
	var grid := _grid(tile)
	var cell := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	var meta: PackedInt32Array = tile["meta"]
	var verts: PackedVector2Array = tile["verts"]
	for n: int in grid.get(cell, []):
		var key := "%d:%d" % [k, n]
		if (state["edits"] as Dictionary).has(key):
			var i := info(key)
			if hidden(key) and not _busy_drawn(key):
				continue
			if _holds(i["poly"], float(i["base"]), float(i["h"]), p, y):
				return key
			continue
		var m: int = n * s.b_stride
		if _holds(verts.slice(meta[m], meta[m] + meta[m + 1]), meta[m + 2] / 100.0, meta[m + 3] / 100.0, p, y):
			return key
	for n: int in s._towers_sq.get(k, []):
		var key := "t:%d" % n
		var i := info(key)
		if hidden(key) and not _busy_drawn(key):
			continue
		if _holds(i["poly"], float(i["base"]), float(i["h"]), p, y):
			return key
	for a in state["added"]:
		if int(a["sq"]) != k:
			continue
		var i := _added_info(a)
		if hidden(str(i["key"])):
			continue
		if _holds(i["poly"], float(i["base"]), float(i["h"]), p, y):
			return str(i["key"])
	return ""


func _busy_drawn(key: String) -> bool:
	return (state["edits"] as Dictionary).get(key, {}).has("busy") and not (state["edits"] as Dictionary).get(key, {}).has("gone")


func _holds(poly: PackedVector2Array, base: float, h: float, p: Vector2, y: float) -> bool:
	if y < base - 1.0 or y > base + h + 0.5:
		return false
	return Geometry2D.is_point_in_polygon(p, poly)


## A square's buildings by 16 m cell (made when first wanted).
func _grid(tile: Dictionary) -> Dictionary:
	if tile.has("grid"):
		return tile["grid"]
	var grid := {}
	var meta: PackedInt32Array = tile["meta"]
	var verts: PackedVector2Array = tile["verts"]
	for n in int(tile["count"]):
		var m: int = n * s.b_stride
		var box := Rect2(verts[meta[m]], Vector2.ZERO)
		for q in range(meta[m], meta[m] + meta[m + 1]):
			box = box.expand(verts[q])
		for cj in range(floori(box.position.y / 16.0), floori(box.end.y / 16.0) + 1):
			for ci in range(floori(box.position.x / 16.0), floori(box.end.x / 16.0) + 1):
				var c := Vector2i(ci, cj)
				if not grid.has(c):
					grid[c] = []
				(grid[c] as Array).append(n)
	tile["grid"] = grid
	return grid


## The buildings (in squares drawn in detail) whose middles are inside a polygon on the ground.
func buildings_in(poly: PackedVector2Array) -> Array[String]:
	var out: Array[String] = []
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	for k: int in s._detailed:
		var centre: Vector2 = s.squares[k]["centre"]
		if not Rect2(centre - Vector2(s.square, s.square) / 2.0, Vector2(s.square, s.square)).intersects(box):
			continue
		var tile: Dictionary = s.squares[k]["tile"]
		var meta: PackedInt32Array = tile["meta"]
		var verts: PackedVector2Array = tile["verts"]
		for n in int(tile["count"]):
			var m: int = n * s.b_stride
			var c := Vector2.ZERO
			for q in range(meta[m], meta[m] + meta[m + 1]):
				c += verts[q]
			c /= meta[m + 1]
			var key := "%d:%d" % [k, n]
			if box.has_point(c) and Geometry2D.is_point_in_polygon(c, poly) and not hidden(key):
				out.append(key)
		for n: int in s._towers_sq.get(k, []):
			var key := "t:%d" % n
			var i := info(key)
			if not hidden(key) and Geometry2D.is_point_in_polygon(_mid(i["poly"]), poly):
				out.append(key)
	for a in state["added"]:
		var i := _added_info(a)
		if not hidden(str(i["key"])) and Geometry2D.is_point_in_polygon(_mid(i["poly"]), poly):
			out.append(str(i["key"]))
	return out


func _mid(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	return c / maxf(poly.size(), 1.0)


# ---------------------------------------------------------------- the bar and the panel

func _build_ui() -> void:
	var layer: CanvasLayer = s.hud_layer
	_bar_btn = _button(null, "Build ▸ (B)", toggle_bar)
	_bar_btn.anchor_top = 1.0
	_bar_btn.anchor_bottom = 1.0
	_bar_btn.offset_left = 16.0
	_bar_btn.offset_top = -150.0
	_bar_btn.offset_bottom = -118.0
	layer.add_child(_bar_btn)
	_bar = HFlowContainer.new()
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_left = 130.0
	_bar.offset_top = -150.0
	_bar.offset_bottom = -118.0
	_bar.offset_right = 1100.0
	_bar.add_theme_constant_override("h_separation", 6)
	_bar.visible = false
	layer.add_child(_bar)
	_button(_bar, "Select (click; drag for an area)", pick_tool.bind("select"))
	_button(_bar, "Build on open ground (drag a lot)", pick_tool.bind("build"))
	_button(_bar, "Projects", show_projects)
	_speed_btn = _button(_bar, "", func(): set_speed((int(state["speed"]) + 1) % SPEEDS.size()))
	_button(_bar, "Drop (Esc)", escape)
	set_speed(int(state["speed"]))
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -330.0
	_panel.offset_right = 330.0
	_panel.offset_top = 150.0
	_panel.visible = false
	layer.add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_panel_text = Label.new()
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_text.custom_minimum_size = Vector2(640, 0)
	_panel_text.add_theme_font_size_override("font_size", 15)
	box.add_child(_panel_text)
	_choices = VBoxContainer.new()
	box.add_child(_choices)
	var row := HBoxContainer.new()
	box.add_child(row)
	_ok_btn = _button(row, "Approve (Enter)", approve)
	_button(row, "Drop it (Esc)", drop)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(action)
	if parent != null:
		parent.add_child(b)
	return b


func bar_open() -> bool:
	return _bar.visible


func toggle_bar() -> void:
	_bar.visible = not _bar.visible
	_bar_btn.text = "Build ◂ (B)" if _bar.visible else "Build ▸ (B)"
	if _bar.visible:
		pick_tool("select")
		s._say("Click a building to see what it is and what can be done with it; drag across an area to pick everything in it. " +
			"Or build on open ground. Nothing changes until you approve it, and then it takes a crew time: speed the clock up with + (P pauses).")
	else:
		drop_tool()


func pick_tool(t: String) -> void:
	drop()
	tool = t
	if t == "build":
		s._say("Drag out a lot on open ground (it lines up with the nearest street). Anything standing on it would come down first.")


func drop() -> void:
	plan = {}
	_panel.visible = false
	_clear_choices()
	_ghost_stale = true


func drop_tool() -> void:
	drop()
	selection.clear()
	tool = ""
	_hover = ""
	_ghost_stale = true


func escape() -> void:
	if not plan.is_empty():
		drop()
		if not selection.is_empty():
			_show_selection()
	elif not selection.is_empty():
		selection.clear()
		_panel.visible = false
		_ghost_stale = true
	else:
		drop_tool()


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()


func _say_panel(text: String, can_ok: bool, ok_text := "Approve (Enter)") -> void:
	_panel_text.text = text
	_ok_btn.visible = can_ok
	_ok_btn.disabled = not can_ok
	_ok_btn.text = ok_text
	_panel.visible = true


# ---------------------------------------------------------------- input

func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		match key:
			KEY_B:
				toggle_bar()
				return true
			KEY_P:
				set_speed(0 if int(state["speed"]) > 0 else 1)
				s._say("Time %s." % ("stopped" if int(state["speed"]) == 0 else "running"))
				return true
			KEY_EQUAL, KEY_KP_ADD:
				set_speed(int(state["speed"]) + 1)
				s._say("Time: %s." % SPEED_NAMES[int(state["speed"])])
				return true
			KEY_MINUS, KEY_KP_SUBTRACT:
				set_speed(int(state["speed"]) - 1)
				s._say("Time: %s." % SPEED_NAMES[int(state["speed"])])
				return true
		if not _bar.visible:
			return false
		match key:
			KEY_ESCAPE:
				escape()
				return true
			KEY_ENTER, KEY_KP_ENTER:
				approve()
				return true
			KEY_DELETE, KEY_BACKSPACE:
				if not selection.is_empty() and plan.is_empty():
					plan_bulldoze()
				return true
		return false
	if tool == "" or not _bar.visible:
		return false
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if _press.x >= 0.0 and _mouse.distance_to(_press) > 8.0:
			_dragging = true
			_ghost_stale = true
		return false
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		_mouse = mb.position
		if mb.pressed:
			if not plan.is_empty():
				return true
			_press = mb.position
			_dragging = false
			var hit := pick(mb.position)
			_press_at = hit.get("ground", Vector3.INF)
			return true
		if _press.x < 0.0:
			return false
		var from := _press
		_press = Vector2(-1, -1)
		if _dragging:
			_dragging = false
			drag(from, mb.position, mb.shift_pressed)
		else:
			click(mb.position, mb.shift_pressed)
		return true
	return false


## A click: picks the building under it (shift adds to what's picked).
func click(screen: Vector2, add := false) -> void:
	if tool != "select":
		return
	var hit := pick(screen)
	var key := str(hit.get("key", ""))
	if key == "":
		if not add:
			selection.clear()
			_panel.visible = false
		_ghost_stale = true
		return
	select([key], add)


func select(keys: Array, add := false) -> void:
	if not add:
		selection.clear()
	for k: String in keys:
		if not selection.has(k):
			selection.append(k)
		elif add and keys.size() == 1:
			selection.erase(k)
	plan = {}
	_ghost_stale = true
	if selection.is_empty():
		_panel.visible = false
	else:
		_show_selection()


## A drag: everything in the area (select), or a lot (build).
func drag(a: Vector2, b: Vector2, add := false) -> void:
	if tool == "select":
		var corners := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
		var poly := PackedVector2Array()
		for c: Vector2 in corners:
			var hit := pick(c)
			if not hit.has("ground"):
				s._say("Drag across the ground, not the sky.")
				return
			var g: Vector3 = hit["ground"]
			poly.append(Vector2(g.x, g.z))
		var keys := buildings_in(poly)
		if keys.size() > 2500:
			s._say("That's %d buildings: pick a smaller area (up to 2,500 at a time)." % keys.size())
			return
		select(keys, add)
		if keys.is_empty():
			s._say("No buildings there.")
	elif tool == "build":
		var p1 := pick(b)
		if _press_at == Vector3.INF or not p1.has("ground"):
			return
		var g1: Vector3 = p1["ground"]
		plan_build(lot_from(Vector2(_press_at.x, _press_at.z), Vector2(g1.x, g1.z)), "apartments")


## A lot dragged from one corner to the other, lined up with the nearest street.
func lot_from(a: Vector2, b: Vector2) -> PackedVector2Array:
	var u := street_dir(a)
	var v := Vector2(-u.y, u.x)
	var du := (b - a).dot(u)
	var dv := (b - a).dot(v)
	return PackedVector2Array([a, a + u * du, a + u * du + v * dv, a + v * dv])


## The direction of the nearest street to a place (east-west if none is near).
func street_dir(p: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var gap := 90.0
	var key := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			for sg: Vector2i in s._segs_near(key + Vector2i(dx, dz)):
				if s.kind_of(sg.x) in ["footway", "path", "steps", "track", "service"]:
					continue
				var a: Vector2 = s.all_pts[s.r_poff[sg.x] + sg.y]
				var b: Vector2 = s.all_pts[s.r_poff[sg.x] + sg.y + 1]
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				if d < gap:
					gap = d
					best = (b - a).normalized()
	return best


# ---------------------------------------------------------------- what a building is

func describe(i: Dictionary) -> String:
	var poly: PackedVector2Array = i["poly"]
	var area := absf(_area(poly))
	var h := float(i["h"])
	var floors := floors_of(i)
	var what: String = KINDS[clampi(int(i["kind"]), 0, 4)]
	what = what.left(1).to_upper() + what.substr(1)
	var street := street_name(_mid(poly))
	var where: String = s.neighbourhood(_mid(poly))
	var lines := "%s%s, %d floor%s, %d m tall, on a footprint of %s m²." % ["Built here: " if str(i["key"]).begins_with("a:") else "", what,
		floors, "" if floors == 1 else "s", int(round(h)), s._thousands(int(area))]
	lines += "\n%s%s." % [("On " + street + ", ") if street != "" else "", where]
	var hh := homes_jobs(i)
	if hh.x > 0 or hh.y > 0:
		lines += " About %s." % _homes_jobs_text(hh)
	var e: Dictionary = (state["edits"] as Dictionary).get(str(i["key"]), {})
	if e.has("renovated"):
		lines += " Renovated %s." % str(e["renovated"])
	return lines


func floors_of(i: Dictionary) -> int:
	var rise := float(i["rh"]) if int(i["rs"]) != 0 else 0.0
	return maxi(1, int(round((float(i["h"]) - rise - float(i["mh"])) / STOREY)))


## About how many households live in a building and how many work there.
func homes_jobs(i: Dictionary) -> Vector2i:
	var area := absf(_area(i["poly"]))
	var floor_area := area * floors_of(i)
	match int(i["kind"]):
		1:
			return Vector2i(maxi(1, int(floor_area / 260.0)), 0)
		4:
			return Vector2i(maxi(1, int(floor_area * 0.85 / 85.0)), 0)
		2:
			return Vector2i(0, maxi(1, int(floor_area / 40.0)))
		3:
			return Vector2i(0, maxi(1, int(floor_area * 0.8 / 20.0)))
	return Vector2i(0, int(floor_area / 300.0))


func _homes_jobs_text(v: Vector2i) -> String:
	var parts: Array[String] = []
	if v.x > 0:
		parts.append("%s household%s" % [s._thousands(v.x), "" if v.x == 1 else "s"])
	if v.y > 0:
		parts.append("%s job%s" % [s._thousands(v.y), "" if v.y == 1 else "s"])
	return " and ".join(parts) if not parts.is_empty() else "nobody"


func street_name(p: Vector2) -> String:
	var best := ""
	var gap := 70.0
	var key := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for sg: Vector2i in s._segs_near(key + Vector2i(dx, dz)):
				var nm := str(s.names[s.r_name[sg.x]])
				if nm == "" or s.kind_of(sg.x) in ["footway", "path", "steps", "track", "service"]:
					continue
				var a: Vector2 = s.all_pts[s.r_poff[sg.x] + sg.y]
				var b: Vector2 = s.all_pts[s.r_poff[sg.x] + sg.y + 1]
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				if d < gap:
					gap = d
					best = nm
	return best


func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for q in poly.size():
		a += poly[q].cross(poly[(q + 1) % poly.size()])
	return a / 2.0


## The panel for what's picked: what it is, and what can be done.
func _show_selection() -> void:
	_clear_choices()
	plan = {}
	var busy := 0
	for key in selection:
		if (state["edits"] as Dictionary).get(key, {}).has("busy"):
			busy += 1
	var text := ""
	if selection.size() == 1:
		text = describe(info(selection[0]))
	else:
		var hj := Vector2i.ZERO
		var floor_area := 0.0
		for key in selection:
			var i := info(key)
			hj += homes_jobs(i)
			floor_area += absf(_area(i["poly"])) * floors_of(i)
		text = "%d buildings picked: %s m² of floor space; about %s." % [selection.size(), s._thousands(int(floor_area)), _homes_jobs_text(hj)]
	if busy > 0:
		text += "\n%s already being worked on." % ("It's" if selection.size() == 1 else "%d of them are" % busy)
		_say_panel(text, false)
		return
	_say_panel(text, false)
	var row := HBoxContainer.new()
	_choices.add_child(row)
	_button(row, "Take down (Delete)", plan_bulldoze)
	_button(row, "Renovate…", plan_renovate.bind({}))
	_button(row, "Rebuild…", plan_rebuild.bind("apartments", -1))


# ---------------------------------------------------------------- plans

func plan_bulldoze() -> void:
	if selection.is_empty():
		return
	_clear_choices()
	var hj := Vector2i.ZERO
	var volume := 0.0
	var area := 0.0
	var lot := PackedVector2Array()
	for key in selection:
		var i := info(key)
		hj += homes_jobs(i)
		var a := absf(_area(i["poly"]))
		area += a
		volume += a * float(i["h"])
		lot.append_array(i["poly"])
	var days := _demolish_days(volume, area)
	plan = {"type": "bulldoze", "targets": selection.duplicate(), "lot": Geometry2D.convex_hull(lot) if selection.size() > 1 else (info(selection[0])["poly"] as PackedVector2Array),
		"days": days}
	_say_panel("Take down %s: %s m² of footprint. About %s move out.\nA crew fences it off, takes it down and hauls it away: about %d working days. A bare lot is left, fenced, ready for whatever comes next." % [
		"this building" if selection.size() == 1 else "these %d buildings" % selection.size(), s._thousands(int(area)), _homes_jobs_text(hj), int(_sum(days))], true)
	_ghost_stale = true


func _demolish_days(volume: float, area: float) -> Array:
	return [["fenced off", 1.0], ["being taken down", clampf(volume / 3000.0, 2.0, 220.0)], ["being hauled away", clampf(area / 400.0, 1.0, 30.0)]]


func _build_days(type: String, floors: int, area: float) -> Array:
	if type == "park":
		return [["being graded", 3.0], ["being planted", 5.0 + area / 1500.0]]
	var deep := 20.0 if floors > 10 else 0.0
	return [["being dug out", 3.0 + area / 300.0 + deep], ["foundations", 5.0 + floors * 0.6], ["going up", floors * (3.0 if floors > 4 else 4.0)], ["being finished", 8.0 + floors * 1.5]]


func _sum(days: Array) -> float:
	var t := 0.0
	for d in days:
		t += float(d[1])
	return t


## Renovating what's picked: its facade, floors added, its use.
func plan_renovate(spec: Dictionary) -> void:
	if selection.is_empty():
		return
	var first := info(selection[0])
	var sp := spec.duplicate()
	if not sp.has("facade"):
		sp["facade"] = _nearest_facade(s._unpack(int(first["col"])))
	if not sp.has("add"):
		sp["add"] = 0
	if not sp.has("use"):
		sp["use"] = _use_index(int(first["kind"]))
	_clear_choices()
	_row("Facade", str(FACADES[int(sp["facade"])][0]), func(d: int): sp["facade"] = posmod(int(sp["facade"]) + d, FACADES.size()); plan_renovate(sp))
	_row("Floors added", str(int(sp["add"])), func(d: int): sp["add"] = clampi(int(sp["add"]) + d, 0, 6); plan_renovate(sp))
	_row("Use", str(USES[int(sp["use"])][1]), func(d: int): sp["use"] = posmod(int(sp["use"]) + d, USES.size()); plan_renovate(sp))
	var floors := 0
	var hj0 := Vector2i.ZERO
	var hj1 := Vector2i.ZERO
	for key in selection:
		var i := info(key)
		floors = maxi(floors, floors_of(i))
		hj0 += homes_jobs(i)
		var j := i.duplicate()
		j["h"] = float(i["h"]) + int(sp["add"]) * STOREY
		j["kind"] = USES[int(sp["use"])][0]
		hj1 += homes_jobs(j)
	var days := [["scaffolding going up", 2.0 + floors * 0.3], ["being renovated", 6.0 + floors * 2.0 + int(sp["add"]) * 12.0], ["scaffolding coming down", 1.0 + floors * 0.2]]
	plan = {"type": "renovate", "targets": selection.duplicate(), "spec": sp, "days": days}
	var change := "" if hj0 == hj1 else " Afterwards: about %s (now %s)." % [_homes_jobs_text(hj1), _homes_jobs_text(hj0)]
	_say_panel("Renovate %s: %s facade%s, as %s. About %d working days.%s" % [
		"this building" if selection.size() == 1 else "these %d buildings" % selection.size(), str(FACADES[int(sp["facade"])][0]),
		(", %d floor%s added" % [int(sp["add"]), "" if int(sp["add"]) == 1 else "s"]) if int(sp["add"]) > 0 else "", str(USES[int(sp["use"])][1]),
		int(_sum(days)), change], true)
	_ghost_stale = true


func _use_index(kind: int) -> int:
	for q in USES.size():
		if int(USES[q][0]) == kind:
			return q
	return 0


func _nearest_facade(c: Color) -> int:
	var best := 0
	var gap := INF
	for q in FACADES.size():
		var f: Color = FACADES[q][1]
		var d := Vector3(f.r - c.r, f.g - c.g, f.b - c.b).length()
		if d < gap:
			gap = d
			best = q
	return best


## A row of choices: label, ◀ value ▶.
func _row(label: String, value: String, change: Callable) -> void:
	var row := HBoxContainer.new()
	_choices.add_child(row)
	var l := Label.new()
	l.text = label + ":"
	l.custom_minimum_size = Vector2(120, 0)
	row.add_child(l)
	_button(row, "◀", change.bind(-1))
	var v := Label.new()
	v.text = value
	v.custom_minimum_size = Vector2(200, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(v)
	_button(row, "▶", change.bind(1))


## Rebuilding on the picked buildings' lot.
func plan_rebuild(type: String, floors: int, facade := -1) -> void:
	if selection.is_empty():
		return
	var lot := PackedVector2Array()
	for key in selection:
		lot.append_array(info(key)["poly"])
	if selection.size() > 1:
		lot = Geometry2D.convex_hull(lot)
		lot.remove_at(lot.size() - 1)
	else:
		lot = info(selection[0])["poly"]
	_plan_new(lot, type, floors, facade, selection.duplicate())


func plan_build(lot: PackedVector2Array, type: String, floors := -1, facade := -1) -> void:
	var targets := buildings_in(lot)
	_plan_new(lot, type, floors, facade, targets)


## What would go up on a lot (and what would come down first).
func _plan_new(lot: PackedVector2Array, type: String, floors: int, facade: int, targets: Array) -> void:
	var t: Dictionary = TYPES[type]
	var fl: Array = t["floors"]
	if floors < 0:
		floors = int(fl[1])
	floors = clampi(floors, int(fl[0]), int(fl[2]))
	if facade < 0:
		facade = {"houses": 0, "apartments": 1, "mixed": 2, "offices": 7, "tower": 7, "shops": 0, "warehouse": 5, "park": 0}[type]
	var area := absf(_area(lot))
	var why := _lot_problem(lot, targets, not selection.is_empty() and targets == selection)
	var parts := layout(lot, type, floors, facade)
	var hj := Vector2i.ZERO
	for p in parts:
		hj += homes_jobs(p)
	var hj_gone := Vector2i.ZERO
	var volume := 0.0
	var footprint := 0.0
	for key: String in targets:
		var i := info(key)
		hj_gone += homes_jobs(i)
		footprint += absf(_area(i["poly"]))
		volume += absf(_area(i["poly"])) * float(i["h"])
	var days := []
	if not targets.is_empty():
		days.append_array(_demolish_days(volume, footprint))
	days.append_array(_build_days(type, floors, area))
	plan = {"type": "build", "targets": targets, "lot": lot, "build": type, "floors": floors, "facade": facade, "parts": parts, "days": days}
	_clear_choices()
	var sel := selection.duplicate()
	var rebuild := not sel.is_empty() and targets == sel
	var again := func(tp: String, f: int, fa: int) -> void:
		if rebuild:
			plan_rebuild(tp, f, fa)
		else:
			plan_build(lot, tp, f, fa)
	_row("Build", str(t["label"]), func(d: int): var nt: String = TYPE_ORDER[posmod(TYPE_ORDER.find(type) + d, TYPE_ORDER.size())]; again.call(nt, -1, -1))
	if type != "park":
		_row("Floors", "%d%s" % [floors, " (the tower; a 4-floor podium below)" if type == "tower" else ""], func(d: int): again.call(type, floors + d * (5 if type == "tower" else 1), facade))
		_row("Facade", str(FACADES[facade][0]), func(d: int): again.call(type, floors, posmod(facade + d, FACADES.size())))
	var text := "%s on a lot of %s m²%s." % [
		str(t["label"]) if type != "houses" else "%d houses" % parts.size(), s._thousands(int(area)),
		(", %d floors (%d m)" % [floors, int(_tallest(parts))]) if type != "park" else ""]
	if type != "park":
		text += " About %s." % _homes_jobs_text(hj)
	if not targets.is_empty():
		text += "\nFirst it takes down %d building%s%s." % [targets.size(), "" if targets.size() == 1 else "s",
			"" if hj_gone == Vector2i.ZERO else ": about %s move out" % _homes_jobs_text(hj_gone)]
	text += "\nAbout %d working days in all." % int(_sum(days))
	if why != "":
		text += "\n" + why
	_say_panel(text, why == "")
	_ghost_stale = true


func _tallest(parts: Array) -> float:
	var h := 0.0
	for p in parts:
		h = maxf(h, float(p["h"]) + float(p["mh"]))
	return h


## Why a lot can't be built on, or "". (Rebuilding on buildings' own footprints, a street the map draws under
## one of them doesn't count: the building is already there.)
func _lot_problem(lot: PackedVector2Array, targets: Array, rebuild := false) -> String:
	var area := absf(_area(lot))
	if area < 60.0:
		return "That's too small to build on (at least 60 m²)."
	if area > 250000.0:
		return "That's too big a lot (25 hectares at most)."
	for q in lot:
		if q.x < s.x0 or q.y < s.z0 or q.x > s.x0 + s.nx * s.square or q.y > s.z0 + s.nz * s.square:
			return "That's off the map."
		if s.is_water(s.cover_at(q.x, q.y)):
			return "That's in the sea."
	for key: String in targets:
		if (state["edits"] as Dictionary).get(key, {}).has("busy"):
			return "Something there is already being worked on."
	# Not across a street: a lot is a block, or part of one.
	var shrunk := Geometry2D.offset_polygon(lot, -2.0)
	if shrunk.is_empty():
		return ""
	var inner: PackedVector2Array = shrunk[0]
	var box := Rect2(lot[0], Vector2.ZERO)
	for q in lot:
		box = box.expand(q)
	var seen := {}
	for j in range(floori((box.position.y - s.z0) / s.square), floori((box.end.y - s.z0) / s.square) + 1):
		for i in range(floori((box.position.x - s.x0) / s.square), floori((box.end.x - s.x0) / s.square) + 1):
			if i < 0 or j < 0 or i >= s.nx or j >= s.nz:
				continue
			for run in s.runs_in(i + j * s.nx):
				var ri := int(run[0])
				if seen.has(ri) or s.kind_of(ri) in ["footway", "path", "steps", "track", "service", "pedestrian"] or (s.r_flags[ri] & 2) != 0:
					continue
				seen[ri] = true
				var line: PackedVector2Array = s.all_pts.slice(s.r_poff[ri], s.r_poff[ri + 1])
				for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, inner):
					if rebuild and _under_targets(part, targets):
						continue
					var nm := str(s.names[s.r_name[ri]])
					return "It can't be built across a street%s: keep the lot within a block." % ((" (" + nm + ")") if nm != "" else "")
	return ""


## Does a stretch of street lie under the buildings being rebuilt (all of it, give or take its ends)?
func _under_targets(part: PackedVector2Array, targets: Array) -> bool:
	var feet: Array[PackedVector2Array] = []
	for key: String in targets:
		var grown := Geometry2D.offset_polygon(info(key)["poly"], 3.0)
		feet.append(grown[0] if not grown.is_empty() else (info(key)["poly"] as PackedVector2Array))
	for q in part.size() - 1:
		for f in [0.25, 0.5, 0.75]:
			var p := part[q].lerp(part[q + 1], f)
			var under := false
			for poly in feet:
				if Geometry2D.is_point_in_polygon(p, poly):
					under = true
					break
			if not under:
				return false
	return true


## What goes up on a lot: one building, a tower on its podium, a row of houses, or (for a park) nothing.
func layout(lot: PackedVector2Array, type: String, floors: int, facade: int) -> Array:
	var t: Dictionary = TYPES[type]
	var col: Color = FACADES[facade][1]
	var base := INF
	for q in lot:
		base = minf(base, s.ground(q.x, q.y))
	var sq: int = s._square_of(_mid(lot))
	var out: Array = []
	if type == "park":
		return out
	var inset := 2.0 if type in ["apartments", "mixed", "offices", "tower"] else 0.5
	var foot := lot
	var shrunk := Geometry2D.offset_polygon(lot, -inset)
	if not shrunk.is_empty() and absf(_area(shrunk[0])) > 40.0:
		foot = shrunk[0]
	var storey: float = t["storey"]
	match type:
		"houses":
			var u := (lot[1] - lot[0]).normalized()
			if lot.size() >= 3:
				var longest := 0.0
				for q in lot.size():
					var e := lot[(q + 1) % lot.size()] - lot[q]
					if e.length() > longest:
						longest = e.length()
						u = e.normalized()
			var v := Vector2(-u.y, u.x)
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for q in lot:
				var l := Vector2(q.dot(u), q.dot(v))
				lo = Vector2(minf(lo.x, l.x), minf(lo.y, l.y))
				hi = Vector2(maxf(hi.x, l.x), maxf(hi.y, l.y))
			var a := lo.x + 3.0
			var n := 0
			while a + 11.0 <= hi.x - 2.0:
				var b := lo.y + 3.0
				while b + 13.0 <= hi.y - 2.0:
					var c := u * (a + 5.5) + v * (b + 6.5)
					var house := PackedVector2Array([c - u * 5.5 - v * 6.5, c + u * 5.5 - v * 6.5, c + u * 5.5 + v * 6.5, c - u * 5.5 + v * 6.5])
					var inside := true
					for q in house:
						if not Geometry2D.is_point_in_polygon(q, lot):
							inside = false
					if inside:
						var hc: Color = FACADES[(facade + n * 3) % 6][1]
						out.append({"poly": house, "base": s.ground(c.x, c.y), "h": floors * storey + 2.6, "col": _pack(hc), "sq": sq, "mh": 0.0, "rs": 1, "rh": 2.6,
							"rcol": _pack(TILE_ROOF if n % 3 != 2 else Color(0.42, 0.4, 0.38)), "kind": 1})
						n += 1
					b += 18.0
				a += 16.0
			if out.is_empty():
				out.append({"poly": foot, "base": base, "h": floors * storey + 2.6, "col": _pack(col), "sq": sq, "mh": 0.0, "rs": 1, "rh": 2.6, "rcol": _pack(TILE_ROOF), "kind": 1})
		"mixed":
			out.append({"poly": foot, "base": base, "h": 4.8, "col": _pack(col.lightened(0.1)), "sq": sq, "mh": 0.0, "rs": 0, "rh": 0.0, "rcol": -1, "kind": 2})
			out.append({"poly": foot, "base": base, "h": 4.8 + (floors - 1) * storey, "col": _pack(col), "sq": sq, "mh": 4.8, "rs": 0, "rh": 0.0, "rcol": -1, "kind": 4})
		"tower":
			var podium := 4 * 4.5
			out.append({"poly": foot, "base": base, "h": podium, "col": _pack(col.lightened(0.15)), "sq": sq, "mh": 0.0, "rs": 0, "rh": 0.0, "rcol": -1, "kind": 2})
			var c := _mid(foot)
			var u := (foot[1] - foot[0]).normalized()
			var v := Vector2(-u.y, u.x)
			var half := 21.0
			var tower := PackedVector2Array([c - u * half - v * half, c + u * half - v * half, c + u * half + v * half, c - u * half + v * half])
			var fits := true
			for q in tower:
				if not Geometry2D.is_point_in_polygon(q, foot):
					fits = false
			if not fits:
				var smaller := Geometry2D.offset_polygon(foot, -4.0)
				tower = smaller[0] if not smaller.is_empty() else foot
			out.append({"poly": tower, "base": base, "h": podium + floors * storey, "col": _pack(col), "sq": sq, "mh": podium, "rs": 0, "rh": 0.0, "rcol": -1, "kind": 3})
		_:
			out.append({"poly": foot, "base": base, "h": floors * storey + (1.0 if type == "warehouse" else 0.6), "col": _pack(col), "sq": sq, "mh": 0.0, "rs": 0, "rh": 0.0,
				"rcol": -1, "kind": int(t["kind"])})
	return out


# ---------------------------------------------------------------- approving and the work

func approve() -> void:
	if plan.is_empty() or _ok_btn.disabled:
		return
	var seq := int(state["seq"])
	state["seq"] = seq + 1
	var id := "p%d" % seq
	var proj := {"id": id, "seq": seq, "type": str(plan["type"]), "targets": plan.get("targets", []), "days": plan["days"], "stage": 0, "prog": 0.0,
		"crew": false, "started": float(state["t_min"])}
	var lot: PackedVector2Array = plan.get("lot", PackedVector2Array())
	proj["lot"] = _flat(lot)
	var where := _mid(lot) if lot.size() > 0 else _mid(info(str((plan["targets"] as Array)[0]))["poly"])
	proj["c"] = [where.x, where.y]
	match str(plan["type"]):
		"bulldoze":
			proj["title"] = "Taking down %s" % ("a building" if (plan["targets"] as Array).size() == 1 else "%d buildings" % (plan["targets"] as Array).size())
		"renovate":
			proj["spec"] = plan["spec"]
			proj["title"] = "Renovating %s" % ("a building" if (plan["targets"] as Array).size() == 1 else "%d buildings" % (plan["targets"] as Array).size())
			# Each building keeps its own look until the work starts; what it becomes is worked out now.
			var befores := {}
			for key: String in plan["targets"]:
				var i := info(key)
				befores[key] = [int(i["col"]), float(i["h"]), int(i["kind"])]
			proj["before"] = befores
		"build":
			proj["build"] = plan["build"]
			proj["floors"] = plan["floors"]
			proj["parts"] = _flat_parts(plan["parts"])
			proj["title"] = "%s %s" % ["Rebuilding with" if not (plan["targets"] as Array).is_empty() else "Building", str(TYPES[str(plan["build"])]["label"]).to_lower()]
	for key: String in proj["targets"]:
		var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
		e["busy"] = id
		state["edits"][key] = e
	# A cleared lot built on is a lot no more.
	if str(plan["type"]) == "build":
		for l in (state["lots"] as Array).duplicate():
			if Geometry2D.is_point_in_polygon(_mid(_unflat(l["poly"])), lot):
				(state["lots"] as Array).erase(l)
	(state["projects"] as Array).append(proj)
	var targets: Array = proj["targets"]
	refresh(targets)
	selection.clear()
	drop()
	_assign()
	_sites_stale = true
	s._say("Approved: %s. %s" % [str(proj["title"]).to_lower(), "A crew starts on it at 7 tomorrow morning, or now if it's a working day." if bool(proj["crew"]) else "It waits for a crew."])


func _flat(poly: PackedVector2Array) -> Array:
	var out: Array = []
	for q in poly:
		out.append_array([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
	return out


func _unflat(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out


func _flat_parts(parts: Array) -> Array:
	var out: Array = []
	for p in parts:
		var q: Dictionary = (p as Dictionary).duplicate()
		q["poly"] = _flat(p["poly"])
		out.append(q)
	return out


func _parts_of(proj: Dictionary) -> Array:
	var out: Array = []
	for p in proj.get("parts", []):
		var q: Dictionary = (p as Dictionary).duplicate()
		q["poly"] = _unflat(p["poly"])
		out.append(q)
	return out


## Crews go to projects in the order they were approved.
func _assign() -> void:
	var busy := 0
	for p in state["projects"]:
		if bool(p["crew"]):
			busy += 1
	for p in state["projects"]:
		if busy >= CREWS:
			break
		if not bool(p["crew"]):
			p["crew"] = true
			busy += 1


## Half an hour of the clock: crews at work move their projects on.
func _work_step(minutes: float, at := -1.0) -> void:
	var t := float(state["t_min"]) if at < 0.0 else at
	var h := fmod(t / 60.0, 24.0)
	var wd := floori(t / 1440.0) % 7
	if wd >= 5 or h < WORK_FROM or h >= WORK_TO:
		return
	var finished: Array = []
	for p in state["projects"]:
		if not bool(p["crew"]):
			continue
		var days: Array = p["days"]
		var st := int(p["stage"])
		p["prog"] = float(p["prog"]) + minutes / (float(days[st][1]) * WORK_DAY)
		if float(p["prog"]) >= 1.0:
			p["prog"] = 0.0
			p["stage"] = st + 1
			_stage_done(p, str(days[st][0]))
			if int(p["stage"]) >= days.size():
				finished.append(p)
		var mark := "%d:%d" % [int(p["stage"]), int(float(p["prog"]) * 25.0)]
		if str(_site_marks.get(str(p["id"]), "")) != mark:
			_site_marks[str(p["id"])] = mark
			_sites_stale = true
	for p in finished:
		_finish(p)
	if not finished.is_empty():
		_assign()


## A stage done: the demolition's end leaves the ground bare.
func _stage_done(p: Dictionary, stage: String) -> void:
	if stage == "being hauled away":
		for key: String in p["targets"]:
			var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
			e["gone"] = true
			state["edits"][key] = e


func _finish(p: Dictionary) -> void:
	(state["projects"] as Array).erase(p)
	_site_marks.erase(str(p["id"]))
	var targets: Array = p["targets"]
	match str(p["type"]):
		"bulldoze":
			(state["lots"] as Array).append({"id": str(p["id"]), "poly": p["lot"]})
			s._say("%s: done. A bare lot is left." % str(p["title"]))
		"renovate":
			var sp: Dictionary = p["spec"]
			var befores: Dictionary = p["before"]
			for key: String in targets:
				var was: Array = befores.get(key, [0, 0.0, 0])
				var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
				e.erase("busy")
				e["col"] = _pack(FACADES[int(sp["facade"])][1])
				e["h"] = float(was[1]) + int(sp["add"]) * STOREY
				e["kind"] = int(USES[int(sp["use"])][0])
				e["renovated"] = date_text().get_slice(" · ", 0)
				state["edits"][key] = e
			s._say("%s: done." % str(p["title"]))
		"build":
			for key: String in targets:
				var e: Dictionary = (state["edits"] as Dictionary).get(key, {})
				e["gone"] = true
				state["edits"][key] = e
			if str(p["build"]) == "park":
				(state["parks"] as Array).append({"id": str(p["id"]), "poly": p["lot"]})
			for part in p.get("parts", []):
				var a: Dictionary = (part as Dictionary).duplicate()
				a["id"] = "%d" % int(state["next_id"])
				state["next_id"] = int(state["next_id"]) + 1
				(state["added"] as Array).append(a)
			s._say("%s: done.%s" % [str(p["title"]), "" if str(p["build"]) == "park" else " It's open."])
	var touched := {}
	var tall := false
	for key: String in targets:
		var i := info(key)
		if not i.is_empty():
			touched[int(i["sq"])] = true
			tall = tall or key.begins_with("t:") or float(i["h"]) > 40.0
	for part in p.get("parts", []):
		touched[int(part["sq"])] = true
		tall = tall or float(part["h"]) > 40.0
	for k: int in touched:
		if s.squares[k]["detail"] != null:
			s._let_go(k)
			s._detail(k)
	if tall:
		s._redo_skyline()
	_sites_stale = true


func status_line() -> String:
	var going := 0
	var waiting := 0
	for p in state["projects"]:
		if bool(p["crew"]):
			going += 1
		else:
			waiting += 1
	if going + waiting == 0:
		return ""
	return "%d project%s under way%s" % [going, "" if going == 1 else "s", (", %d waiting for a crew" % waiting) if waiting > 0 else ""]


func show_projects() -> void:
	drop()
	var lines: Array[String] = []
	for p in state["projects"]:
		var days: Array = p["days"]
		var st := mini(int(p["stage"]), days.size() - 1)
		var left := (1.0 - float(p["prog"])) * float(days[st][1])
		for q in range(st + 1, days.size()):
			left += float(days[q][1])
		lines.append("%s (%s): %s, about %d working days to go." % [str(p["title"]), s.neighbourhood(Vector2(float(p["c"][0]), float(p["c"][1]))),
			str(days[st][0]) if bool(p["crew"]) else "waiting for a crew", int(ceil(left))])
	if lines.is_empty():
		lines.append("Nothing under way. Pick a building (or drag across an area) to take it down, renovate it or rebuild; or build on open ground.")
	var done := (state["added"] as Array).size()
	var gone := 0
	for key in state["edits"]:
		if (state["edits"][key] as Dictionary).has("gone"):
			gone += 1
	lines.append("So far: %d building%s taken down, %d built, %d park%s." % [gone, "" if gone == 1 else "s", done, (state["parks"] as Array).size(), "" if (state["parks"] as Array).size() == 1 else "s"])
	_say_panel("\n".join(lines), false)


# ---------------------------------------------------------------- drawing: the plan, the sites, the lots

func _draw_ghost() -> void:
	var t = s.new_tri()
	for key in selection:
		_outline(t, info(key), SEL)
	if _hover != "" and not selection.has(_hover) and tool == "select":
		_outline(t, info(_hover), HOVER)
	if _dragging and _press.x >= 0.0:
		var corners: Array[Vector2] = [_press, Vector2(_mouse.x, _press.y), _mouse, Vector2(_press.x, _mouse.y)]
		var poly := PackedVector2Array()
		for c in corners:
			var hit := pick(c)
			if hit.has("ground"):
				var g: Vector3 = hit["ground"]
				poly.append(Vector2(g.x, g.z))
		if poly.size() == 4:
			if tool == "build" and _press_at != Vector3.INF:
				var g2: Dictionary = pick(_mouse)
				if g2.has("ground"):
					var gm: Vector3 = g2["ground"]
					poly = lot_from(Vector2(_press_at.x, _press_at.z), Vector2(gm.x, gm.z))
			_lot_ghost(t, poly, LOT_OK, 3.0)
	if not plan.is_empty():
		var lot: PackedVector2Array = plan.get("lot", PackedVector2Array())
		if lot.size() >= 3:
			_lot_ghost(t, lot, LOT_OK if not _ok_btn.disabled else LOT_BAD, 2.0)
		for p in plan.get("parts", []):
			_box_ghost(t, p["poly"], float(p["base"]) + float(p["mh"]), float(p["base"]) + float(p["h"]), Color(0.3, 0.8, 1.0, 0.28))
	_ghost.mesh = s._to_mesh(t, _ghost_mat) if t.v.size() > 0 else null


func _outline(t, i: Dictionary, col: Color) -> void:
	if i.is_empty():
		return
	var poly: PackedVector2Array = i["poly"]
	var b := float(i["base"])
	var top := b + float(i["h"])
	for q in poly.size():
		var a := poly[q]
		var e := poly[(q + 1) % poly.size()]
		for y: float in [b + 0.3, top]:
			_line(t, s._v3(a, y), s._v3(e, y), 0.35, col)
		_line(t, s._v3(a, b), s._v3(a, top), 0.3, col)


func _line(t, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var d := b - a
	var side := d.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * w / 2.0
	t.quad(a - side, a + side, b + side, b - side, col)
	var up := Vector3.UP * w / 2.0 if absf(d.normalized().y) < 0.9 else Vector3.FORWARD * w / 2.0
	t.quad(a - up, a + up, b + up, b - up, col)


func _lot_ghost(t, poly: PackedVector2Array, col: Color, h: float) -> void:
	var y := INF
	for q in poly:
		y = minf(y, s.ground(q.x, q.y))
	_box_ghost(t, poly, y, y + h, col)


func _box_ghost(t, poly: PackedVector2Array, y0: float, y1: float, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tris.size(), 3):
		t.v.append_array([s._v3(poly[tris[k]], y1), s._v3(poly[tris[k + 1]], y1), s._v3(poly[tris[k + 2]], y1)])
		for z in 3:
			t.n.append(Vector3.UP)
			t.c.append(col)
	for q in poly.size():
		var a := poly[q]
		var e := poly[(q + 1) % poly.size()]
		t.quad(s._v3(a, y0), s._v3(e, y0), s._v3(e, y1), s._v3(a, y1), col)


## Every project's site, the bare lots and the parks.
func _draw_sites() -> void:
	for c in _sites.get_children():
		c.queue_free()
	var bt = s.new_tri()  # the buildings, with windows
	var t = s.new_tri()  # fences, cranes, scaffolding, dirt
	var trees: Array[Transform3D] = []
	for l in state["lots"]:
		var poly := _unflat(l["poly"])
		_ground_patch(t, poly, DIRT, 0.1)
		_fence(t, poly)
	for pk in state["parks"]:
		var poly := _unflat(pk["poly"])
		_ground_patch(t, poly, Color(0.36, 0.56, 0.28), 0.12)
		_park_trees(poly, trees)
	for p in state["projects"]:
		_draw_site(bt, t, p, trees)
	if bt.v.size() > 0:
		_sites.add_child(bt.commit(s.bmat))
	if t.v.size() > 0:
		_sites.add_child(t.commit(s.mat))
	if not trees.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = s._tree_mesh
		mm.instance_count = trees.size()
		for q in trees.size():
			mm.set_instance_transform(q, trees[q])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		_sites.add_child(mi)


func _draw_site(bt, t, p: Dictionary, trees: Array[Transform3D]) -> void:
	var days: Array = p["days"]
	var st := mini(int(p["stage"]), days.size() - 1)
	var stage := str(days[st][0])
	var f := float(p["prog"]) if bool(p["crew"]) else 0.0
	var lot := _unflat(p["lot"])
	var targets: Array = p["targets"]
	var kind := str(p["type"])
	# What's coming down: whole until the crew starts on it, then lower and lower, then a heap of rubble.
	var demolishing := stage in ["fenced off", "being taken down", "being hauled away"]
	if kind == "renovate":
		for key: String in targets:
			var i := info(key)
			var was: Array = (p["before"] as Dictionary).get(key, [int(i["col"]), float(i["h"]), int(i["kind"])])
			var sp: Dictionary = p["spec"]
			var j := i.duplicate()
			var into := float(st) + f
			var share := clampf(into - 1.0, 0.0, 1.0)  # how far the renovation itself has got
			j["col"] = _pack(s._unpack(int(was[0])).lerp(FACADES[int(sp["facade"])][1], share))
			j["h"] = float(was[1]) + int(sp["add"]) * STOREY * share
			j["kind"] = int(USES[int(sp["use"])][0]) if share >= 1.0 else int(was[2])
			draw_building(bt, j, j["poly"])
			var up := clampf(into, 0.0, 1.0) if st == 0 else (1.0 - f if st == 2 else 1.0)
			_scaffold(t, j["poly"], float(j["base"]), float(j["base"]) + float(j["h"]) * up + 1.0, st == 1)
		return
	if demolishing:
		for key: String in targets:
			var i := info(key)
			if i.is_empty():
				continue
			if stage == "fenced off" or (stage == "being taken down" and f < 1.0):
				var keep := 1.0 if stage == "fenced off" else 1.0 - f * 0.92
				draw_building(bt, i, i["poly"], keep, s._unpack(int(i["col"])).darkened(0.25 if stage != "fenced off" else 0.0))
			if stage == "being taken down" or stage == "being hauled away":
				var heap := (f if stage == "being taken down" else 1.0 - f) * clampf(float(i["h"]) * 0.08, 1.0, 6.0)
				_rubble(t, i["poly"], float(i["base"]), heap)
		_ground_patch(t, lot, DIRT, 0.1)
		_fence(t, lot)
		return
	# Building: a pit, then a slab, then the frame going up (a crane over it), then the finished walls.
	_ground_patch(t, lot, DIRT, 0.1)
	_fence(t, lot)
	var parts := _parts_of(p)
	if str(p.get("build", "")) == "park":
		if stage == "being planted":
			_ground_patch(t, lot, Color(0.4, 0.55, 0.3).lerp(Color(0.36, 0.56, 0.28), f), 0.12)
			var planted: Array[Transform3D] = []
			_park_trees(lot, planted)
			for q in int(planted.size() * f):
				trees.append(planted[q])
		return
	var tallest := 0.0
	for part: Dictionary in parts:
		tallest = maxf(tallest, float(part["h"]))
	for part: Dictionary in parts:
		var poly: PackedVector2Array = part["poly"]
		var b := float(part["base"])
		var h := float(part["h"])
		match stage:
			"being dug out":
				_ground_patch(t, poly, Color(0.42, 0.34, 0.25), 0.14)
			"foundations":
				_ground_patch(t, poly, CONCRETE.lerp(Color(0.6, 0.6, 0.58), f), 0.3 + f * 0.6)
			"going up":
				var j := part.duplicate()
				j["h"] = maxf(h * f, 0.5)
				j["mh"] = minf(float(part["mh"]), float(j["h"]))
				j["kind"] = 0  # a bare frame: no windows yet
				draw_building(bt, j, poly, 1.0, CONCRETE.darkened(0.1))
				_slabs(t, poly, b + float(part["mh"]), b + h * f)
			"being finished":
				var j := part.duplicate()
				draw_building(bt, j, poly, 1.0, CONCRETE.lerp(s._unpack(int(part["col"])), f))
				_scaffold(t, poly, b, b + h * (1.0 - f) + 1.0, false)
	if stage in ["foundations", "going up", "being finished"] and tallest > 4.0 * 3.4 and parts.size() <= 2:
		var c := _mid(lot)
		var top := float(parts[parts.size() - 1]["base"]) + tallest * (f if stage == "going up" else 1.0) + 14.0
		if stage == "foundations":
			top = float(parts[0]["base"]) + 24.0
		_crane(t, c + (lot[0] - c) * 0.6, float(parts[0]["base"]), top, (lot[1] - lot[0]).normalized())


func _ground_patch(t, poly: PackedVector2Array, col: Color, lift: float) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tris.size(), 3):
		var a := poly[tris[k]]
		var b := poly[tris[k + 1]]
		var c := poly[tris[k + 2]]
		t.v.append_array([s._v3(a, s.ground(a.x, a.y) + lift), s._v3(b, s.ground(b.x, b.y) + lift), s._v3(c, s.ground(c.x, c.y) + lift)])
		for z in 3:
			t.n.append(Vector3.UP)
			t.c.append(col)


## A construction fence round a lot: posts every 3 m, a grey mesh 2.2 m high.
func _fence(t, poly: PackedVector2Array) -> void:
	var out := Geometry2D.offset_polygon(poly, 1.5)
	var ring: PackedVector2Array = out[0] if not out.is_empty() else poly
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var n := maxi(1, int(a.distance_to(b) / 3.0))
		for k in n:
			var p0 := a.lerp(b, float(k) / n)
			var p1 := a.lerp(b, float(k + 1) / n)
			var y0: float = s.ground(p0.x, p0.y)
			var y1: float = s.ground(p1.x, p1.y)
			var e := (p1 - p0).normalized()
			var nn := Vector3(e.y, 0, -e.x)
			t.v.append_array([s._v3(p0, y0), s._v3(p1, y1), s._v3(p1, y1 + 2.2), s._v3(p0, y0), s._v3(p1, y1 + 2.2), s._v3(p0, y0 + 2.2)])
			for z in 6:
				t.n.append(nn)
				t.c.append(FENCE)
			s._box3(t, Vector3(p0.x, y0 + 1.15, p0.y), Vector3(0.08, 2.3, 0.08), Color(0.4, 0.4, 0.42))


func _rubble(t, poly: PackedVector2Array, base: float, h: float) -> void:
	if h <= 0.05:
		return
	var c := _mid(poly)
	var r := 0.0
	for q in poly:
		r = maxf(r, q.distance_to(c))
	r = minf(r * 0.8, 40.0)
	s._blob(t, Vector3(c.x, base, c.y), r, h, Color(0.55, 0.52, 0.48))


## Floor slabs and columns of a frame going up.
func _slabs(t, poly: PackedVector2Array, from: float, to: float) -> void:
	var y := from + 3.6
	while y < to:
		for q in poly.size():
			var a := poly[q]
			var b := poly[(q + 1) % poly.size()]
			var e := (b - a).normalized()
			t.wall(s._v3(a + Vector2(e.y, -e.x) * 0.2, 0), s._v3(b + Vector2(e.y, -e.x) * 0.2, 0), y + 0.35, y, Vector3(e.y, 0, -e.x), Color(0.8, 0.79, 0.76))
		y += 3.6


## Scaffolding round a building, up to `top`: poles and boards, green netting while it's being worked on.
func _scaffold(t, poly: PackedVector2Array, base: float, top: float, netting: bool) -> void:
	var out := Geometry2D.offset_polygon(poly, 1.3)
	var ring: PackedVector2Array = out[0] if not out.is_empty() else poly
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var e := (b - a).normalized()
		var nn := Vector3(e.y, 0, -e.x)
		var n := maxi(1, int(a.distance_to(b) / 2.5))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			s._box3(t, Vector3(p.x, (base + top) / 2.0, p.y), Vector3(0.1, top - base, 0.1), Color(0.55, 0.56, 0.58))
		var y := base + 2.0
		while y < top:
			t.wall(s._v3(a, 0), s._v3(b, 0), y + 0.12, y, nn, Color(0.5, 0.42, 0.3))
			y += 2.0
		if netting:
			t.wall(s._v3(a + Vector2(nn.x, nn.z) * 0.1, 0), s._v3(b + Vector2(nn.x, nn.z) * 0.1, 0), top, base + 0.5, nn, Color(0.25, 0.45, 0.3))


## A tower crane: a lattice mast, a jib over the site and a counter-jib with its weights.
func _crane(t, at: Vector2, base: float, top: float, along: Vector2) -> void:
	s._box3(t, Vector3(at.x, (base + top) / 2.0, at.y), Vector3(1.8, top - base, 1.8), CRANE)
	var tip := at + along * 45.0
	var back := at - along * 14.0
	var y := top
	t.wall(s._v3(back, 0), s._v3(tip, 0), y + 1.6, y, Vector3(along.y, 0, -along.x), CRANE)
	t.wall(s._v3(back, 0), s._v3(tip, 0), y + 1.6, y, Vector3(-along.y, 0, along.x), CRANE)
	s._box3(t, Vector3(back.x, y - 1.0, back.y), Vector3(3.0, 2.5, 3.0), Color(0.5, 0.5, 0.52))
	s._box3(t, Vector3(at.x, y + 4.0, at.y), Vector3(1.0, 8.0, 1.0), CRANE)
	s._box3(t, Vector3(at.x + along.x * 2.0, y - 1.5, at.y + along.y * 2.0), Vector3(2.4, 2.4, 2.4), Color(0.85, 0.85, 0.85))


func _park_trees(poly: PackedVector2Array, trees: Array[Transform3D]) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	var x := box.position.x + 6.0
	var n := 0
	while x < box.end.x - 3.0:
		var z := box.position.y + 6.0 + float(n % 2) * 6.0
		while z < box.end.y - 3.0:
			var p := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(p, poly):
				var sc := 0.8 + 0.4 * float((int(x) * 7 + int(z) * 13) % 10) / 10.0
				trees.append(Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(x, s.ground(x, z), z)))
			z += 12.0
		x += 11.0
		n += 1
