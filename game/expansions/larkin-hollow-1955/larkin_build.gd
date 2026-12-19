extends Node
## Planning and building in the Hill Valley Scenario: backroads, neighbourhood roads, boulevards,
## the freeway and its ramps, and zones. (The monorail is in larkin_monorail.gd.)
##
## Nothing is built at once. A plan is drawn, shown with what it would take down, and approved;
## then crews do the work in stages, in working hours, on weekdays:
##   roads:   surveyed -> graded -> paved -> open
##   freeway: cleared -> graded -> piers -> deck -> paved -> open, section by section
##   ramps and end pieces: cleared -> graded -> built up -> paved -> open
##   a loose end gets a temporary roadway (gravel) down to the street grid.
## Roads and freeways go at any angle and bend; a bend has to be wide enough for the road.
## Crews that come to town bring families who need houses; jobs in shops and warehouses bring more;
## families moved out of the way need new homes. Houses in a zone are started only while families
## are waiting, and only once the zone's streets are joined to the town's roads.

const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")
const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")

## "bend": the radius a corner is rounded to, [tight, sweeping].
const ROADS := {
	"backroad": {"label": "Backroad", "w": 8.0, "days": [1.0, 2.0, 2.0], "bend": [10.0, 70.0]},
	"street": {"label": "Neighbourhood road", "w": 10.0, "days": [1.0, 3.0, 3.0], "bend": [12.0, 70.0]},
	"boulevard": {"label": "Boulevard", "w": 26.0, "days": [2.0, 6.0, 7.0], "bend": [30.0, 160.0]},
}
const FWY_BEND := [90.0, 320.0]
const STAGES := {
	"road": ["planned", "being surveyed", "being graded", "being paved"],
	"section": ["planned", "being cleared", "being graded", "piers going up", "deck going on", "being paved"],
	"ramp": ["planned", "being cleared", "being graded", "being built up", "being paved"],
	"end": ["planned", "being cleared", "being graded", "being built up", "being paved"],
	"temporary": ["planned", "being cleared", "being graded"],
}
const FWY_DAYS := [5.0, 6.0, 10.0, 12.0, 5.0]  # per section of up to 96 m
const RAMP_DAYS := [3.0, 5.0, 8.0, 4.0]  # cleared, graded, built up, paved
const TEMP_DAYS := [1.0, 3.0]  # cleared, graded (then open, gravel)
const DECK := 7.0
const FWY_W := 30.0
const FWY_CLEAR := 22.0
const RAMP_W := 7.0
const RAMP_OUT := 18.5  # a ramp's middle runs this far from the freeway's, beside the deck
const MERGE := 84.0  # the lane on the deck beyond a ramp's top, where its traffic leaves or joins the carriageway
const MERGE_KEEP := 36.0  # it's a full lane wide this far from the ramp, then narrows to nothing
const LANE_LINE := 6.9  # the broken line between a carriageway's two lanes, from the freeway's middle
const EDGE_LINE := 10.9  # and the line along its outer edge, with the shoulder beyond
const ROAD_CREWS := 6
const ROAD_CREW_SIZE := 8
const BUILDER_CREWS := 6
const BUILDER_SIZE := 4
const PROTECTED := ["courthouse", "hale_cabin"]
const ZONES := {
	"residential": {"label": "Residential zone", "color": Color(0.3, 0.75, 0.35)},
	"commercial": {"label": "Commercial zone", "color": Color(0.3, 0.5, 0.95)},
	"industrial": {"label": "Industrial zone", "color": Color(0.95, 0.75, 0.2)},
}
const TREES := ["Maple", "Elm", "Oak", "Sycamore", "Walnut", "Chestnut", "Birch", "Hickory", "Linden", "Poplar",
	"Juniper", "Laurel", "Alder", "Aspen", "Hawthorn", "Willow", "Magnolia", "Dogwood", "Locust", "Cypress"]
const CLAY := Color(0.62, 0.45, 0.32)
const FILL := Color(0.55, 0.5, 0.4)
const CONCRETE := Color(0.74, 0.73, 0.7)
const ASPHALT := Color(0.24, 0.24, 0.25)
const PAINT := Color(0.92, 0.92, 0.9)
const GOOD := Color(0.3, 0.8, 1.0, 0.45)
const BAD := Color(1.0, 0.2, 0.15, 0.55)

var s  # the scene (larkin.gd)
var tool := ""
var points: Array[Vector2] = []
var plan := {}  # the plan waiting for approval
var _bar: HFlowContainer
var _panel: PanelContainer
var _panel_text: Label
var _ok_btn: Button
var _finish_btn: Button
var _bends_btn: Button
var _auto_btn: Button
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _ghost_stale := false
var _done: Node3D
var _active: Node3D
var _done_stale := true
var _active_stale := true
var _tick := 0.0
var _crew_nodes: Array = []
var _builder_nodes: Array = []
var _mouse := Vector2.ZERO
var _ramp_on := {}  # the ramp tool: which freeway, and where along it
var _routes := {}  # freeway id -> {path, len, spans, at}
var _joins := {}  # ramp id -> where and how it meets its freeway
var _stations := {}  # record id -> stations along its line, for drawing
var _boxes := {}  # record id -> the box round it
var _jobs := []
var _jobs_stale := true
var _lots: Array = []
var _lots_stale := true
var _last_assign := -INF
var _cut_off := 0  # zones whose streets aren't joined to the town


func setup() -> void:
	var st: Dictionary = s.state
	for key in ["works", "freeways", "zones", "road_crews", "builders", "cleared"]:
		if not st.has(key):
			st[key] = []
	for pair in [["waiting", 0.0], ["seq", 1], ["names", 0], ["sweeping", true], ["auto_ramps", true]]:
		if not st.has(pair[0]):
			st[pair[0]] = pair[1]
	while (st["road_crews"] as Array).size() < ROAD_CREWS:
		st["road_crews"].append({"item": "", "arrived": false})
	while (st["builders"] as Array).size() < BUILDER_CREWS:
		st["builders"].append({"item": "", "arrived": false})
	_tidy()
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.vertex_color_use_as_albedo = true
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost = MeshInstance3D.new()
	_ghost.name = "PlanGhost"
	_ghost.material_override = _ghost_mat
	add_child(_ghost)
	_build_ui()
	_build_crew_nodes()


# ---------------------------------------------------------------- the build bar and the plan panel

func _build_ui() -> void:
	_bar = HFlowContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("h_separation", 6)
	_bar.add_theme_constant_override("v_separation", 6)
	_bar.visible = false
	var stack: VBoxContainer = s.hud_stack
	stack.add_child(_bar)
	stack.move_child(_bar, stack.get_child_count() - 2)
	for key in ["backroad", "street", "boulevard"]:
		s._button(_bar, str(ROADS[key]["label"]), pick_tool.bind(key))
	s._button(_bar, "Freeway", pick_tool.bind("freeway"))
	s._button(_bar, "Ramp", pick_tool.bind("ramp"))
	for key in ZONES:
		s._button(_bar, str(ZONES[key]["label"]), pick_tool.bind(key))
	for key in s.works.TOOLS:
		s._button(_bar, str(s.works.LABELS[key]), pick_tool.bind(key))
	_bends_btn = s._button(_bar, "", toggle_bends)
	_auto_btn = s._button(_bar, "", toggle_auto)
	_finish_btn = s._button(_bar, "Finish route (Enter)", finish_route)
	s._button(_bar, "Drop (Esc)", escape)
	_label_toggles()
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -310.0
	_panel.offset_right = 310.0
	_panel.offset_top = 232.0
	_panel.offset_bottom = 232.0
	_panel.visible = false
	s.hud_layer.add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_panel_text = Label.new()
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_text.custom_minimum_size = Vector2(600, 0)
	_panel_text.add_theme_font_size_override("font_size", 15)
	box.add_child(_panel_text)
	var row := HBoxContainer.new()
	box.add_child(row)
	_ok_btn = s._button(row, "Approve and build (Enter)", approve)
	s._button(row, "Drop it (Esc)", drop)


func _label_toggles() -> void:
	_bends_btn.text = "Bends: %s (C)" % ("sweeping" if bool(s.state["sweeping"]) else "tight")
	_auto_btn.text = "Freeway ramps at main roads: %s" % ("yes" if bool(s.state["auto_ramps"]) else "no, I'll place them")
	_finish_btn.visible = tool in ROADS or tool == "freeway" or tool == "monorail"


func bar_open() -> bool:
	return _bar.visible


func toggle_bar() -> void:
	_bar.visible = not _bar.visible
	s.build_btn.text = "Build ◂ (B)" if _bar.visible else "Build ▸ (B)"
	if _bar.visible:
		s._say("Pick what to build, then click on the ground. Nothing is built until you approve it, and then it takes crews time.")
	else:
		drop_tool()


func toggle_bends() -> void:
	s.state["sweeping"] = not bool(s.state["sweeping"])
	_label_toggles()
	_ghost_stale = true
	s._say("Bends will be %s." % ("long and sweeping" if bool(s.state["sweeping"]) else "tight, keeping the straights straight"))


func toggle_auto() -> void:
	s.state["auto_ramps"] = not bool(s.state["auto_ramps"])
	_label_toggles()
	s._say("A new freeway %s." % ("gets ramps wherever it crosses a main road" if bool(s.state["auto_ramps"]) else "gets no ramps of its own: place them with the Ramp tool"))


func pick_tool(t: String) -> void:
	drop()
	tool = t
	_label_toggles()
	if tool in ROADS:
		s._say("%s: click along the way it should go (two clicks for a straight one). Enter or a double-click to finish; Backspace takes a point back. An end near a road joins it." % str(ROADS[t]["label"]))
	elif tool == "freeway":
		s._say("Freeway: click along the route you want. Enter or a double-click to finish; Backspace takes the last point back.")
	elif tool == "ramp":
		s._say("Ramp: click on a freeway where the ramp should join it, then click where it should come down.")
	elif tool in ZONES:
		s._say("%s: click one corner, then the opposite corner." % str(ZONES[t]["label"]))
	elif s.mono.handles(tool):
		s.mono.picked(tool)
	elif s.works.handles(tool):
		s.works.picked(tool)


## Drops the plan in hand (the tool stays).
func drop() -> void:
	points.clear()
	plan = {}
	_ramp_on = {}
	_panel.visible = false
	_ghost.mesh = null
	s.mono.dropped()
	s.works.dropped()


func drop_tool() -> void:
	drop()
	tool = ""
	_label_toggles()


## Esc: first the plan, then the tool.
func escape() -> void:
	if plan.is_empty() and points.is_empty():
		drop_tool()
	else:
		drop()


func handle_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_B:
			toggle_bar()
			return true
		if not _bar.visible:
			return false
		match key:
			KEY_ESCAPE:
				escape()
				return true
			KEY_ENTER, KEY_KP_ENTER:
				if not plan.is_empty():
					approve()
				else:
					finish_route()
				return true
			KEY_BACKSPACE:
				if not points.is_empty() and plan.is_empty():
					points.remove_at(points.size() - 1)
					_ghost_stale = true
				return true
			KEY_C:
				toggle_bends()
				return true
		return false
	if tool == "":
		return false
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		_ghost_stale = plan.is_empty()
		return false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if not plan.is_empty():
			return true
		_mouse = (event as InputEventMouseButton).position
		var p := pick()
		if p.x != INF:
			click(Vector2(p.x, p.z), (event as InputEventMouseButton).double_click)
		return true
	return false


## Where the mouse points: on the ground, or on a freeway's deck if that's what it's over.
func pick() -> Vector3:
	var cam: Camera3D = s.get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(INF, 0, 0)
	var o := cam.project_ray_origin(_mouse)
	var d := cam.project_ray_normal(_mouse)
	var t := 0.0
	var prev := 0.0
	for i in 800:
		var p := o + d * t
		var g: float = s.ground(p.x, p.z)
		if p.y > g + 2.0 and p.y <= g + DECK + 0.5 and _deck_at(Vector2(p.x, p.z)):
			return Vector3(p.x, g, p.z)
		if p.y <= g:
			var lo := prev
			var hi := t
			for k in 20:
				var mid := (lo + hi) / 2.0
				var q := o + d * mid
				if q.y <= float(s.ground(q.x, q.z)):
					hi = mid
				else:
					lo = mid
			return o + d * hi
		prev = t
		t += 1.0 + t * 0.01
	return Vector3(INF, 0, 0)


func _deck_at(p: Vector2) -> bool:
	for it in s.state["works"]:
		if str(it["role"]) == "section" and int(it["stage"]) >= 4 and box_of(it).has_point(p):
			if Path.nearest(s.path(it), p).y <= FWY_W / 2.0:
				return true
	return false


## A click with the tool in hand (also used by the checks).
func click(p: Vector2, twice := false) -> void:
	if not plan.is_empty():
		return
	if tool in ROADS or tool == "freeway":
		if twice and points.size() >= 2:
			finish_route()
			return
		var q := p if tool == "freeway" else _snap(p)
		if not points.is_empty() and q.distance_to(points[points.size() - 1]) < 4.0:
			return
		points.append(q)
		_ghost_stale = true
	elif tool in ZONES:
		points.append(Vector2(snappedf(p.x, 8.0), snappedf(p.y, 8.0)))
		if points.size() >= 2:
			_plan_zone(points[0], points[1])
		_ghost_stale = true
	elif tool == "ramp":
		_click_ramp(p)
	elif s.mono.handles(tool):
		s.mono.click(tool, p, twice)
	elif s.works.handles(tool):
		s.works.click(tool, p, twice)


func finish_route() -> void:
	if tool == "monorail" and plan.is_empty():
		s.mono.finish()
		return
	if not (tool in ROADS or tool == "freeway") or not plan.is_empty():
		return
	if points.size() < 2:
		s._say("Click at least two points first.")
		return
	if tool == "freeway":
		_plan_freeway(PackedVector2Array(points))
	else:
		_plan_road(PackedVector2Array(points))


## A road's point: onto a road it comes close to, so the two join; else onto the 4 m grid, and
## squared up with the last point (north-south, east-west or the diagonals) if it nearly is.
func _snap(p: Vector2) -> Vector2:
	var near := nearest_road(p, true)
	if float(near["dist"]) < 12.0:
		return near["p"]
	var q := Vector2(snappedf(p.x, 4.0), snappedf(p.y, 4.0))
	if not points.is_empty():
		var last := points[points.size() - 1]
		var v := q - last
		var squared := snappedf(v.angle(), PI / 4.0)
		if absf(angle_difference(v.angle(), squared)) < deg_to_rad(6.0):
			q = last + Vector2.from_angle(squared) * v.length()
	return q


func _bend(pair: Array) -> float:
	return float(pair[1 if bool(s.state["sweeping"]) else 0])


## x is east and y is south on the map.
func _compass(v: Vector2) -> String:
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[posmod(roundi(v.angle() / (PI / 4.0)), 8)]


# ---------------------------------------------------------------- what's there already

## The nearest road to a point: {dist, p, name, id}. Roads still being built count if asked.
func nearest_road(p: Vector2, building := false) -> Dictionary:
	var best := {"dist": INF, "p": p, "name": "", "id": ""}
	for r in s.state["roads"]:
		if str(r["kind"]) == "rail" or not (building or s.is_open(r)):
			continue
		if float(best["dist"]) < 40.0 and not box_of(r).grow(40.0).has_point(p):
			continue
		var line: PackedVector2Array = s.path(r)
		var near := Path.nearest(line, p)
		if near.y < float(best["dist"]):
			best = {"dist": near.y, "p": Path.at(line, near.x), "name": str(r["name"]) if str(r["name"]) != "" else "the street grid", "id": str(r["id"])}
	return best


## Does a line meet the roads that are there (or coming): crossing one, or ending on one?
func _touches(line: PackedVector2Array) -> bool:
	var box := Path.bounds(line, 16.0)
	for r in s.state["roads"]:
		if str(r["kind"]) == "rail" or not box.intersects(box_of(r)):
			continue
		var other: PackedVector2Array = s.path(r)
		if not Path.crossings(line, other).is_empty():
			return true
		var reach := float(r["w"]) / 2.0 + 3.0
		if Path.nearest(other, line[0]).y < reach or Path.nearest(other, line[line.size() - 1]).y < reach:
			return true
		if Path.nearest(line, other[0]).y < 8.0 or Path.nearest(line, other[other.size() - 1]).y < 8.0:
			return true
	return false


## The freeway a point is on or near: {fid, d (distance along its route), side}; empty if none.
func freeway_near(p: Vector2, reach: float) -> Dictionary:
	var best := {}
	var best_off := reach
	for f in s.state["freeways"]:
		var rt := route(str(f["id"]))
		var near := Path.nearest(rt["path"], p)
		if near.y < best_off:
			best_off = near.y
			best = {"fid": str(f["id"]), "d": near.x, "side": near.z}
	return best


## A freeway's route: {path, len, spans: [[from, to, section], ...], at: {section id: [from, to]}},
## in the order it was drawn.
func route(fid: String) -> Dictionary:
	if not _routes.has(fid):
		var sections: Array = []
		for it in s.state["works"]:
			if str(it.get("fwy", "")) == fid and str(it["role"]) == "section":
				sections.append(it)
		sections.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
		var line := PackedVector2Array()
		var spans: Array = []
		var at := {}
		var d := 0.0
		for it in sections:
			var piece: PackedVector2Array = s.path(it)
			var l := Path.length(piece)
			spans.append([d, d + l, it])
			at[str(it["id"])] = [d, d + l]
			for q in piece:
				if line.is_empty() or line[line.size() - 1].distance_to(q) > 0.05:
					line.append(q)
			d += l
		_routes[fid] = {"path": line, "len": d, "spans": spans, "at": at}
	return _routes[fid]


## How a ramp meets its freeway: "d" how far along the route its top is; "side" +1 for the route's
## right, -1 its left; "away" the way along the route its merge lane runs (away from the ramp's
## foot); "lane" the route beside the merge lane, from the ramp's top outwards, and "len" its
## length; "out" which side of that line the lane is on; "box" the ground the lane is over.
func ramp_join(it: Dictionary) -> Dictionary:
	var id := str(it["id"])
	if not _joins.has(id):
		var rt := route(str(it["fwy"]))
		var line: PackedVector2Array = rt["path"]
		var ramp: PackedVector2Array = s.path(it)
		var top := Path.nearest(line, ramp[0])
		var foot := Path.nearest(line, ramp[ramp.size() - 1])
		var away := -1.0 if foot.x > top.x else 1.0
		var lane := Path.slice(line, top.x, clampf(top.x + away * MERGE, 0.0, float(rt["len"])))
		_joins[id] = {"d": top.x, "side": top.z, "away": away, "lane": lane, "len": Path.length(lane), "out": top.z * away,
			"box": Path.bounds(lane, FWY_W / 2.0 + RAMP_W + 3.0)}
	return _joins[id]


## How much of its full width a merge lane has, `along` metres from the ramp's top.
func merge_wide(along: float, total: float) -> float:
	return clampf((total - along) / maxf(total - MERGE_KEEP, 1.0), 0.0, 1.0)


## A line across a merge lane that starts `from` metres out from the freeway's middle at the
## ramp's top and has eased in to `to` by `share` of the way along: where it is `along` metres on.
func merge_ease(from: float, to: float, along: float, total: float, share := 1.0) -> float:
	return lerpf(from, to, smoothstep(0.0, 1.0, clampf(along / maxf(total * share, 0.01), 0.0, 1.0)))


## Where ramps' merge lanes lie along one side of a deck, within one section: [[from, to], ...] as
## shares of the section's length, in order. There the deck's wall and its edge line give way to
## the lane's. Only ramps that have got as far as `stage` count.
func lane_gaps(fid: String, side: float, d0: float, d1: float, stage: int) -> Array:
	var gaps: Array = []
	for it in s.state["works"]:
		if str(it.get("fwy", "")) != fid or str(it["role"]) != "ramp" or int(it["stage"]) < stage:
			continue
		var j := ramp_join(it)
		if float(j["side"]) != side:
			continue
		var a := float(j["d"])
		var b := a + float(j["away"]) * float(j["len"])
		if maxf(a, b) > d0 and minf(a, b) < d1:
			gaps.append([clampf((minf(a, b) - d0) / (d1 - d0), 0.0, 1.0), clampf((maxf(a, b) - d0) / (d1 - d0), 0.0, 1.0)])
	gaps.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	return gaps


func stations_of(rec: Dictionary) -> Dictionary:
	var id := str(rec["id"])
	if not _stations.has(id):
		_stations[id] = Path.stations(s.path(rec), 8.0)
	return _stations[id]


func box_of(rec: Dictionary) -> Rect2:
	var id := str(rec["id"])
	if not _boxes.has(id):
		_boxes[id] = Path.bounds(s.path(rec), float(rec["w"]) / 2.0 + 2.0)
	return _boxes[id]


## What a plan would take down. `bands` is [[line, half-width], ...]. Buildings already coming
## down for something else aren't counted twice.
func doomed(bands: Array) -> Dictionary:
	var hit: Array = []
	var blocked_by := ""
	var boxes: Array[Rect2] = []
	for band in bands:
		boxes.append(Path.bounds(band[0], float(band[1]) + 60.0))
	for b in s.state["buildings"]:
		if b.has("doomed"):
			continue
		var c := Vector2(float(b["x"]), float(b["z"]))
		var r := maxf(float(b["w"]), float(b["d"])) * 0.45
		var big := str(b["type"]) in ["stadium", "drive_in_lot"]
		for i in bands.size():
			if not boxes[i].has_point(c):
				continue
			var off := Path.nearest(bands[i][0], c).y
			if off < float(bands[i][1]) + (0.0 if big else r):
				if str(b["type"]) in PROTECTED:
					blocked_by = str(b.get("name", b["type"]))
				else:
					hit.append(b)
				break
	return {"hit": hit, "blocked_by": blocked_by}


func describe_hits(hit: Array) -> String:
	var houses := 0
	var lived := 0
	var shops := 0
	var empty := 0
	var named: Array = []
	for b in hit:
		var kind := str(b["kind"])
		if kind == "lot" and int(b["stage"]) < 1:
			empty += 1
		elif kind == "house" or (kind == "lot" and str(b.get("use", "house")) == "house"):
			houses += 1
			if int(b["stage"]) == 6:
				lived += 1
		elif kind == "shop" or kind == "lot":
			shops += 1
		elif str(b.get("name", "")) != "":
			named.append(str(b["name"]))
	var parts: Array = []
	if houses > 0:
		parts.append("%d house%s (%d with families, who'll need new homes)" % [houses, "" if houses == 1 else "s", lived])
	if shops > 0:
		parts.append("%d shop%s or other business%s" % [shops, "" if shops == 1 else "s", "" if shops == 1 else "es"])
	if not named.is_empty():
		parts.append(", ".join(named))
	if empty > 0:
		parts.append("%d lot%s not yet built on" % [empty, "" if empty == 1 else "s"])
	if parts.is_empty():
		return "Nothing stands in the way."
	return "It would take " + "; ".join(parts) + "."


# ---------------------------------------------------------------- planning

func _plan_road(pts: PackedVector2Array) -> void:
	var info: Dictionary = ROADS[tool]
	var w: float = info["w"]
	var radius := _bend(info["bend"])
	if Path.tightest(pts, radius) < w / 2.0 + 1.0:
		s._say("That bend is too sharp for a %s. Put the points further apart, make the turn gentler, or take the last point back (Backspace)." % str(info["label"]).to_lower())
		return
	var line := Path.smooth(pts, radius)
	var length := Path.length(line)
	if length < 16.0:
		s._say("Too short: click further away.")
		return
	var dm := doomed([[line, w / 2.0 + 3.0]])
	var days := 0.0
	for d in info["days"]:
		days += float(d) * maxf(1.0, length / 100.0)
	plan = {"type": "road", "kind": tool, "path": line, "w": w, "hit": dm["hit"]}
	var shape := "heading %s" % _compass(pts[1] - pts[0]) if pts.size() == 2 else "with %d bend%s" % [pts.size() - 2, "" if pts.size() == 3 else "s"]
	show_plan("%s, %d m, %s. %s\n%s\nAbout %d working days for one road crew: surveyed, graded, then paved." % [
		info["label"], int(length), shape,
		"It joins the town's roads." if _touches(line) else "It doesn't touch any road yet, so nothing will drive on it until one does.",
		describe_hits(dm["hit"]), ceili(days)], str(dm["blocked_by"]))


func _plan_zone(a: Vector2, b: Vector2) -> void:
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
	if r.size.x < 80.0 or r.size.y < 60.0:
		points.resize(1)
		s._say("Too small for a zone: at least 80 by 60 m. Click the opposite corner again.")
		return
	var lay := _zone_layout(tool, r)
	var bands: Array = []
	var joined := false
	for line in lay["streets"]:
		bands.append([line, 8.0])
		joined = joined or _touches(line)
	var dm := doomed(bands)
	plan = {"type": "zone", "kind": tool, "rect": r, "lay": lay, "hit": dm["hit"]}
	var what: String = {"residential": "house lots", "commercial": "shop lots", "industrial": "warehouse lots"}[tool]
	var streets := (lay["streets"] as Array).size()
	show_plan("%s, %d by %d m (%.0f acres): %d new street%s and %d %s.\n%s %s\nStreets are built first; then %s." % [
		ZONES[tool]["label"], int(r.size.x), int(r.size.y), r.get_area() / 4047.0, streets, "" if streets == 1 else "s",
		(lay["lots"] as Array).size(), what, describe_hits(dm["hit"]),
		"" if joined else "Its streets don't touch any road: nothing can be built there until you build a road to them.",
		"houses go up while families are looking for homes" if tool == "residential" else "the buildings go up, and their jobs bring families who need houses"],
		str(dm["blocked_by"]))


## A zone laid out: its streets (lines) and its lots, which keep clear of what's there.
func _zone_layout(kind: String, r: Rect2) -> Dictionary:
	var streets: Array = []
	var rows: Array[float] = []
	var extra := {}  # ground the plan itself takes up
	var spacing := 64.0 if kind == "residential" else (72.0 if kind == "commercial" else 90.0)
	var z := snappedf(r.position.y + spacing / 2.0, 8.0)
	while z < r.end.y - 20.0:
		var row := PackedVector2Array([Vector2(r.position.x, z), Vector2(r.end.x, z)])
		if not _line_taken(row, 30.0):
			rows.append(z)
			streets.append(row)
			s.mark_line(extra, row, 7.5)
		z += spacing
	if r.size.x > 220.0:
		var mid_x := snappedf(r.get_center().x, 8.0)
		var column := PackedVector2Array([Vector2(mid_x, r.position.y), Vector2(mid_x, r.end.y)])
		if not _line_taken(column, 40.0):
			streets.append(column)
			s.mark_line(extra, column, 7.5)
	var lots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 7 + r.position.y * 13)
	for i in rows.size():
		for side: int in [-1, 1]:
			var x := r.position.x + 6.0
			while x < r.end.x - 10.0:
				var w := 30.0
				var d := 20.0
				var type := "ranch_house"
				var use := "warehouse"
				if kind == "residential":
					use = "house"
					type = ["ranch_house", "split_level", "cape_cod"][rng.randi() % 3]
					var fp: Array = s._house_type(type)["footprint"]
					w = float(fp[0])
					d = float(fp[1])
				elif kind == "commercial":
					use = "shop"
					w = [12.0, 14.0, 16.0][rng.randi() % 3]
					d = 18.0
				var c := Vector2(x + w / 2.0, rows[i] + side * (5.0 + (8.0 if use == "house" else 5.0) + d / 2.0))
				if r.has_point(c) and _free_in(extra, c, w + 4.0, d + 4.0):
					lots.append({"c": c, "w": w, "d": d, "type": type, "use": use, "side": side, "row": i, "sell": rng.randf_range(6.0, 20.0)})
					s.mark_line(extra, PackedVector2Array([c - Vector2(w / 2.0, 0), c + Vector2(w / 2.0, 0)]), d / 2.0)
					x += w + (10.0 if use == "house" else 4.0)
				else:
					x += 6.0
	return {"streets": streets, "lots": lots}


## Is there already a road along most of this line (so a new street there would double it)?
func _line_taken(line: PackedVector2Array, within: float) -> bool:
	var box := Path.bounds(line, within)
	var near: Array = []
	for r in s.state["roads"]:
		if str(r["kind"]) != "rail" and box.intersects(box_of(r)):
			near.append(s.path(r))
	if near.is_empty():
		return false
	var total := Path.length(line)
	var taken := 0
	var count := 0
	var d := 8.0
	while d < total:
		var p := Path.at(line, d)
		count += 1
		for other in near:
			if Path.nearest(other, p).y < within:
				taken += 1
				break
		d += 16.0
	return count > 0 and taken * 2 > count


func _free_in(extra: Dictionary, c: Vector2, w: float, d: float) -> bool:
	var cell: float = s.CELL
	for cj in range(floori((c.y - d / 2.0) / cell), floori((c.y + d / 2.0) / cell) + 1):
		for ci in range(floori((c.x - w / 2.0) / cell), floori((c.x + w / 2.0) / cell) + 1):
			var key := Vector2i(ci, cj)
			if extra.has(key) or s.road_cells.has(key) or s.blocked.has(key):
				return false
	return float(s.creek.distance_to_creek(c.x, c.y)) > maxf(w, d) / 2.0 + 12.0


func _plan_freeway(pts: PackedVector2Array) -> void:
	var radius := _bend(FWY_BEND)
	if Path.tightest(pts, radius) < 60.0:
		s._say("That bend is too sharp for a freeway. Put the points further apart, make the turn gentler, or take the last point back (Backspace).")
		return
	var line := Path.smooth(pts, radius, 10.0)
	var total := Path.length(line)
	if total < 300.0:
		s._say("Too short for a freeway: at least 300 m.")
		return
	var parts := _freeway_parts(line)
	var bands: Array = [[line, FWY_CLEAR]]
	var ramps := 0
	var ends: Array = []
	var at_roads: Array = []
	for p in parts:
		bands.append([p["path"], float(p["w"]) / 2.0 + 3.0])
		if p.has("lane"):
			bands.append([p["lane"], RAMP_W / 2.0 + 4.0])
		match str(p["role"]):
			"ramp":
				ramps += 1
				if not at_roads.has(p["to"]):
					at_roads.append(p["to"])
			"temporary":
				ends.append("a temporary roadway down to %s" % str(p["to"]))
			"end":
				if str(p["to"]) != "":
					ends.append("an end piece onto %s" % str(p["to"]))
	var dm := doomed(bands)
	var sections := maxi(1, ceili(total / 96.0))
	var crew_days := sections * 38.0 + ramps * 20.0 + 50.0
	plan = {"type": "freeway", "path": line, "parts": parts, "hit": dm["hit"]}
	var ramp_text := "No ramps of its own: place them with the Ramp tool."
	if bool(s.state["auto_ramps"]):
		ramp_text = "It crosses no main road, so it gets no ramps of its own: place them with the Ramp tool." if ramps == 0 else "Ramps on and off at %s." % " and ".join(at_roads)
	show_plan("Freeway, %.1f miles in %d sections, raised %d m on piers%s.\n%s At the ends: %s.\n%s\nRoughly %d crew-working-days; with %d road crews, about %d months." % [
		total / 1609.0, sections, int(DECK), "" if pts.size() == 2 else ", with %d bend%s" % [pts.size() - 2, "" if pts.size() == 3 else "s"],
		ramp_text, ", ".join(ends) if not ends.is_empty() else "end pieces down to the ground",
		describe_hits(dm["hit"]), int(crew_days), ROAD_CREWS, ceili(crew_days / ROAD_CREWS / 21.0)], str(dm["blocked_by"]))


## What a freeway needs besides its sections: ramps where it crosses a main road (if wanted), an
## end piece at each end, and a temporary roadway if an end piece doesn't come down onto a road.
## Each part has a "key": where along the route it belongs, which sets the order of work.
func _freeway_parts(line: PackedVector2Array) -> Array:
	var parts: Array = []
	var total := Path.length(line)
	if bool(s.state["auto_ramps"]):
		var taken: Array[float] = []
		for r in s.state["roads"]:
			if str(r["kind"]) not in ["arterial", "boulevard", "highway"] or not s.is_open(r):
				continue
			var crossed: PackedVector2Array = s.path(r)
			for x in Path.crossings(line, crossed):
				if x.x < 136.0 + MERGE or x.x > total - 136.0 - MERGE or x.z < 0.5:
					continue  # too near an end, or crossed at too much of a slant
				var clash := false
				for t in taken:
					if absf(t - x.x) < 260.0:
						clash = true
				if clash:
					continue
				taken.append(x.x)
				var to := str(r["name"]) if str(r["name"]) != "" else "a main road"
				for side: float in [1.0, -1.0]:
					# The ramps run beside the deck and come down where that line meets the road crossed.
					var beside := Path.offset(line, side * RAMP_OUT)
					var foot_d := -1.0
					for y in Path.crossings(beside, crossed):
						if foot_d < 0.0 or absf(y.x - x.x) < absf(foot_d - x.x):
							foot_d = y.x
					if foot_d < 0.0:
						continue
					for way: float in [1.0, -1.0]:
						var top_d := foot_d + way * 124.0
						if top_d < 20.0 or top_d > Path.length(beside) - 20.0:
							continue
						parts.append({"role": "ramp", "path": Path.slice(beside, top_d, foot_d), "w": RAMP_W, "to": to, "key": maxf(top_d, foot_d) + 0.5,
							"lane": Path.slice(beside, top_d, clampf(top_d + way * MERGE, 0.0, Path.length(beside)))})
	for e in 2:
		var loc := Path.locate(line, 0.0 if e == 0 else total)
		var top := loc[0]
		var foot := top + (-loc[1] if e == 0 else loc[1]) * 130.0
		var near := nearest_road(foot)
		var key := -2.0 if e == 0 else total + 1.0
		if float(near["dist"]) < 16.0:
			parts.append({"role": "end", "path": PackedVector2Array([top, near["p"]]), "w": FWY_W, "to": near["name"], "key": key})
		else:
			parts.append({"role": "end", "path": PackedVector2Array([top, foot]), "w": FWY_W, "to": "", "key": key})
			if float(near["dist"]) < 900.0:
				parts.append({"role": "temporary", "path": PackedVector2Array([foot, near["p"]]), "w": 9.0, "to": near["name"], "key": key + 0.5})
	return parts


func _click_ramp(p: Vector2) -> void:
	if points.is_empty():
		var near := freeway_near(p, 45.0)
		if near.is_empty():
			s._say("Click on a freeway first (planned, being built or open): that's where the ramp will join it.")
			return
		_ramp_on = near
		points.append(Path.at(route(str(near["fid"]))["path"], float(near["d"])))
		_ghost_stale = true
		s._say("Now click where the ramp should come down: on a road, or where you mean to build one. Which side you click decides which carriageway it serves.")
	else:
		_plan_ramp(p)


func _plan_ramp(click_at: Vector2) -> void:
	var line: PackedVector2Array = route(str(_ramp_on["fid"]))["path"]
	var loc := Path.locate(line, float(_ramp_on["d"]))
	var normal := Vector2(-loc[1].y, loc[1].x)
	var foot := click_at
	var near := nearest_road(foot, true)
	var onto := float(near["dist"]) < 25.0
	if onto:
		foot = near["p"]
	var side := 1.0 if (foot - loc[0]).dot(normal) >= 0.0 else -1.0
	var top := loc[0] + normal * side * RAMP_OUT
	var travel := loc[1] * side  # the way that carriageway is going
	var leaves := (foot - top).dot(travel) > 0.0  # its foot is further on: a way off
	if Path.nearest(line, foot).y < FWY_W / 2.0 + 12.0:
		s._say("The ramp's foot has to be clear of the freeway: click further out to the side.")
		return
	var lane_end := float(_ramp_on["d"]) + (-side if leaves else side) * MERGE
	if lane_end < 10.0 or lane_end > Path.length(line) - 10.0:
		s._say("Too near the end of the freeway for a merge lane (it needs %d m of deck beyond the ramp's top): join it further along." % int(MERGE))
		return
	var reach := top.distance_to(foot)
	if reach < 90.0 or reach > 420.0:
		s._say("A ramp needs 90 to 420 m to come down (that was %d m). Click again." % int(reach))
		return
	# It leaves the deck heading along the freeway, then swings round to its foot.
	var lead := top + (travel if leaves else -travel) * minf(reach * 0.55, 110.0)
	var ramp := PackedVector2Array()
	for k in 17:
		var f := k / 16.0
		ramp.append(top.lerp(lead, f).lerp(lead.lerp(foot, f), f))
	if tightest_turn(ramp) < 16.0:
		s._say("The ramp would have to turn too sharply. Put its foot further along the freeway, or further out.")
		return
	# It and its merge lane have to keep clear of the other ramps' lanes on that side.
	var top_d := float(_ramp_on["d"])
	for it in s.state["works"]:
		if str(it.get("fwy", "")) != str(_ramp_on["fid"]) or str(it["role"]) != "ramp":
			continue
		var j := ramp_join(it)
		if float(j["side"]) != side:
			continue
		var theirs := float(j["d"]) + float(j["away"]) * float(j["len"])
		if minf(maxf(top_d, lane_end), maxf(float(j["d"]), theirs)) - maxf(minf(top_d, lane_end), minf(float(j["d"]), theirs)) > 1.0 \
				or _in_lane(line, ramp, float(j["d"]), float(j["away"]), float(j["len"])) \
				or _in_lane(line, s.path(it), top_d, signf(lane_end - top_d), absf(lane_end - top_d)):
			s._say("Another ramp's merge lane is in the way on that side. Join the freeway further along.")
			return
	# Its merge lane takes ground beside the deck too.
	var strip := Path.offset(Path.slice(line, float(_ramp_on["d"]), lane_end), (side if lane_end > float(_ramp_on["d"]) else -side) * RAMP_OUT)
	var dm := doomed([[ramp, RAMP_W / 2.0 + 3.0], [strip, RAMP_W / 2.0 + 4.0]])
	plan = {"type": "ramp", "fid": str(_ramp_on["fid"]), "path": ramp, "lane": strip, "to": str(near["name"]) if onto else "", "hit": dm["hit"]}
	var days := 0.0
	for d in RAMP_DAYS:
		days += float(d) * maxf(1.0, Path.length(ramp) / 120.0)
	show_plan("A way %s the %sbound side, %d m, with %d m of merge lane on the deck, %s\n%s\nAbout %d working days: cleared, graded, built up, paved." % [
		"off" if leaves else "onto", _compass(travel), int(Path.length(ramp)), int(MERGE),
		("coming down onto %s." % str(near["name"])) if onto else "coming down where there's no road yet: build one to its foot, or nothing can use it.",
		describe_hits(dm["hit"]), ceili(days)], str(dm["blocked_by"]))


## The tightest turn in a line, as a radius (metres).
func tightest_turn(line: PackedVector2Array) -> float:
	var worst := INF
	for i in range(1, line.size() - 1):
		var a := line[i] - line[i - 1]
		var b := line[i + 1] - line[i]
		var turn := absf(a.angle_to(b))
		if turn > 0.001:
			worst = minf(worst, (a.length() + b.length()) / 2.0 / turn)
	return worst


## Does a ramp's line come onto a merge lane? The lane starts `d` along the route `line` and runs
## `total` metres the way `away` (+1 with the route, -1 against it).
func _in_lane(line: PackedVector2Array, ramp: PackedVector2Array, d: float, away: float, total: float) -> bool:
	for q in ramp:
		var on := Path.nearest(line, q)
		var along := (on.x - d) * away
		if along > 0.0 and along < total and on.y < FWY_W / 2.0 + (RAMP_W + 0.5) * merge_wide(along, total) + RAMP_W / 2.0 + 1.0:
			return true
	return false


func show_plan(text: String, blocked_by: String) -> void:
	if blocked_by != "":
		text += "\nIt can't go this way: it runs through %s, which the town won't give up." % blocked_by
	_panel_text.text = text
	_ok_btn.disabled = blocked_by != ""
	_panel.visible = true
	_ghost_stale = true


func can_approve() -> bool:
	return not plan.is_empty() and not _ok_btn.disabled


# ---------------------------------------------------------------- approving a plan

func next_seq() -> int:
	var n := int(s.state["seq"])
	s.state["seq"] = n + 1
	return n


func approve() -> void:
	if not can_approve():
		return
	var seq := next_seq()
	match str(plan["type"]):
		"road":
			var kind := str(plan["kind"])
			var r: Dictionary = s.add_road(_name(kind), kind, plan["path"], float(plan["w"]))
			_start_road(r, seq, ROADS[kind]["days"])
			_doom(plan["hit"], [r])
			s._say("Approved. A road crew will survey it first; it opens when it's paved.")
		"zone":
			_approve_zone(seq)
		"freeway":
			_approve_freeway(seq)
		"ramp":
			var it := work(str(plan["fid"]), "ramp", plan["path"], RAMP_W, seq, 0, str(plan["to"]))
			it["hand"] = true
			_lane_band(it, plan["lane"])
			_doom(plan["hit"], [it])
			s._say("The ramp is approved. It opens when it's paved%s." % ("" if str(plan["to"]) != "" else "; remember it needs a road at its foot"))
		_:
			if str(plan["type"]).begins_with("works_"):
				s.works.approve(plan, seq)
			else:
				s.mono.approve(plan, seq)
	plan = {}
	points.clear()
	_ramp_on = {}
	s.mono.dropped()
	_panel.visible = false
	_ghost.mesh = null
	stale()
	_assign()


func _name(kind: String) -> String:
	var n := int(s.state["names"])
	s.state["names"] = n + 1
	var tail: String = {"backroad": "Lane", "street": "Street", "boulevard": "Boulevard"}.get(kind, "Road")
	var lap := floori(float(n) / TREES.size())
	var base: String = TREES[n % TREES.size()]
	return "%s %s" % [base, tail] if lap == 0 else "%s %s %s" % [["North", "South", "East", "West"][(lap - 1) % 4], base, tail]


func _start_road(r: Dictionary, seq: int, days: Array) -> void:
	r["status"] = "building"
	r["stage"] = 0
	r["prog"] = 0.0
	r["seq"] = seq
	r["days"] = days.duplicate()


## Each building in the way goes with the nearest piece of the work, and comes down when that piece is cleared.
func _doom(hit: Array, items: Array) -> void:
	for b in hit:
		var c := Vector2(float(b["x"]), float(b["z"]))
		var best: Dictionary = items[0]
		var gap := INF
		for it in items:
			var off := Path.nearest(s.path(it), c).y
			if off < gap:
				gap = off
				best = it
		b["doomed"] = str(best["id"])


func _approve_zone(seq: int) -> void:
	var kind := str(plan["kind"])
	var lay: Dictionary = plan["lay"]
	var zid := "zone_%d" % seq
	var made: Array = []
	for line in lay["streets"]:
		var road: Dictionary = s.add_road(_name("street"), "street", line, 10.0)
		_start_road(road, seq, ROADS["street"]["days"])
		made.append(road)
	if not made.is_empty():
		_doom(plan["hit"], made)
	var count := 0
	for lot in lay["lots"]:
		count += 1
		var rec: Dictionary = s._house_rec(str(lot["type"]), lot["c"], Vector2(0, -int(lot["side"])), -1, s.HOUSE_COLORS)
		rec["kind"] = "lot"
		rec["estate"] = zid
		rec["use"] = str(lot["use"])
		rec["street"] = str(made[int(lot["row"])]["id"])
		rec["lot"] = count
		rec["sell_days"] = float(lot["sell"])
		rec["seq"] = seq
		if str(lot["use"]) != "house":
			rec["w"] = float(lot["w"])
			rec["d"] = float(lot["d"])
			rec["h"] = 4.0 if str(lot["use"]) == "shop" else 8.0
			rec["col"] = (s.PALETTE["brick"] as Color).to_html(false) if str(lot["use"]) == "shop" else (s.PALETTE["corrugated_metal"] as Color).to_html(false)
			rec["col2"] = "b03030" if str(lot["use"]) == "shop" else "5a5d60"
			s._block(rec)
	var rect: Rect2 = plan["rect"]
	s.state["zones"].append({"id": zid, "kind": kind, "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "seq": seq})
	_lots_stale = true
	s._say("Zoned. Its streets will be built first.")


func _approve_freeway(seq: int) -> void:
	var line: PackedVector2Array = plan["path"]
	var fid := "fwy_%d" % seq
	var total := Path.length(line)
	var n := maxi(1, ceili(total / 96.0))
	# Everything in the order it's to be built: from the first end, along the route, to the last.
	var todo: Array = []
	for k in n:
		todo.append({"role": "section", "path": Path.slice(line, total * k / n, total * (k + 1) / n), "w": FWY_W, "to": "", "key": total * (k + 1) / n})
	todo.append_array(plan["parts"])
	todo.sort_custom(func(a, b): return float(a["key"]) < float(b["key"]))
	var items: Array = []
	for i in todo.size():
		var it := work(fid, str(todo[i]["role"]), todo[i]["path"], float(todo[i]["w"]), seq, i, str(todo[i]["to"]))
		if todo[i].has("lane"):
			_lane_band(it, todo[i]["lane"])
		items.append(it)
	_doom(plan["hit"], items)
	var count := (s.state["freeways"] as Array).size()
	s.state["freeways"].append({"id": fid, "points": Path.to_list(line), "seq": seq,
		"name": "the Larkin Hollow Freeway" if count == 0 else "freeway %d" % (count + 1)})
	s._say("The freeway is approved: %d pieces of work, starting from the end you clicked first. Crews clear the way before anything goes up; families in its path will be moved out and need new homes." % items.size())


## A piece of work for the road crews, along a line. (The monorail's pieces are made here too.)
func work(fid: String, role: String, line: PackedVector2Array, w: float, seq: int, order: int, to := "") -> Dictionary:
	var it := {"id": "w_%d_%d" % [seq, order], "fwy": fid, "role": role, "a": [line[0].x, line[0].y],
		"b": [line[line.size() - 1].x, line[line.size() - 1].y], "w": w, "stage": 0, "prog": 0.0, "seq": seq, "order": order, "to": to}
	if line.size() > 2:
		it["pts"] = Path.to_list(line)
	s.state["works"].append(it)
	s.index(it)
	s.mark_line(s.road_cells, line, w / 2.0 + 2.0)
	return it


## A ramp's merge lane takes ground too (`strip` runs down its middle): it's cleared with the
## ramp, and nothing else may be planned on it.
func _lane_band(it: Dictionary, strip: PackedVector2Array) -> void:
	it["bands"] = [[Path.to_list(strip), RAMP_W / 2.0 + 4.0]]
	s.mark_line(s.road_cells, strip, RAMP_W / 2.0 + 4.0)


## Ramps approved before there were merge lanes get theirs: the ground is marked as taken, and
## whatever stands in a lane's way comes down (now, if the ramp's own ground is already cleared).
func _tidy() -> void:
	var gone := 0
	for it in s.state["works"]:
		if str(it["role"]) != "ramp" or it.has("bands"):
			continue
		var j := ramp_join(it)
		if float(j["len"]) < 6.0:
			continue
		var strip := Path.offset(j["lane"], float(j["out"]) * RAMP_OUT)
		_lane_band(it, strip)
		var hit: Array = doomed([[strip, RAMP_W / 2.0 + 4.0]])["hit"]
		if int(it["stage"]) == 0:
			_doom(hit, [it])
			continue
		for b in hit:
			(s.state["buildings"] as Array).erase(b)
			if int(b["stage"]) == 6 and (str(b["kind"]) == "house" or (str(b["kind"]) == "lot" and str(b.get("use", "house")) == "house")):
				s.state["waiting"] = float(s.state["waiting"]) + 1.0
			gone += 1
		s.state["cleared"].append({"pts": Path.to_list(strip), "half": RAMP_W / 2.0 + 4.0})
		s.mark_cleared((s.state["cleared"] as Array)[-1])
	if gone > 0:
		s.reindex()
		var note := "The freeway's ramps have merge lanes now: %d building%s in their way %s been taken down." % [gone, "" if gone == 1 else "s", "has" if gone == 1 else "have"]
		s._load_note = note if str(s._load_note) == "" else "%s %s" % [s._load_note, note]


## Something changed: the drawings, the job list and the lot list are worked out again.
func stale() -> void:
	_done_stale = true
	_active_stale = true
	_jobs_stale = true
	_lots_stale = true


# ---------------------------------------------------------------- the work itself

## Everything a road crew can work on, in the order it was approved.
func jobs() -> Array:
	if _jobs_stale:
		_jobs_stale = false
		_jobs = []
		for r in s.state["roads"]:
			if str(r.get("status", "open")) == "building":
				_jobs.append(r)
		for it in s.state["works"]:
			if int(it["stage"]) < last_stage(it):
				_jobs.append(it)
		_jobs.sort_custom(func(a, b): return [int(a.get("seq", 0)), int(a.get("order", 0))] < [int(b.get("seq", 0)), int(b.get("order", 0))])
	return _jobs


func last_stage(it: Dictionary) -> int:
	match str(it.get("role", "")):
		"section":
			return 6
		"ramp", "end":
			return 5
		"temporary":
			return 3
	return 4  # a road, a monorail beam, a station


func _days(it: Dictionary, done: int) -> float:
	var length := Path.length(s.path(it))
	match str(it.get("role", "")):
		"section":
			return FWY_DAYS[done]
		"ramp", "end":
			return RAMP_DAYS[done] * maxf(1.0, length / 120.0)
		"temporary":
			return TEMP_DAYS[done] * maxf(1.0, length / 100.0)
		"beam", "station":
			return s.mono.days(it, done)
	return float((it["days"] as Array)[done]) * maxf(1.0, length / 100.0)


func stage_name(it: Dictionary) -> String:
	var role := str(it.get("role", "road"))
	if role == "beam" or role == "station":
		return s.mono.stage_name(it)
	var names: Array = STAGES[role]
	return names[clampi(int(it.get("stage", 0)), 0, names.size() - 1)]


func _title(it: Dictionary) -> String:
	match str(it.get("role", "road")):
		"section":
			return "A freeway section"
		"ramp":
			return "A ramp"
		"end":
			return "An end piece"
		"temporary":
			return "A temporary roadway"
		"beam":
			return "Monorail beam"
		"station":
			return s.mono.station_name(it)
	return str(it.get("name", "A road"))


func _assign() -> void:
	var todo := jobs()
	var taken := {}
	var open := {}
	for j in todo:
		open[str(j["id"])] = true
	for c in s.state["road_crews"]:
		if str(c["item"]) != "" and open.has(str(c["item"])):
			taken[str(c["item"])] = true
		else:
			c["item"] = ""
	for c in s.state["road_crews"]:
		if str(c["item"]) != "":
			continue
		for j in todo:
			if not taken.has(str(j["id"])):
				c["item"] = str(j["id"])
				taken[str(j["id"])] = true
				if not bool(c["arrived"]):
					c["arrived"] = true
					s.state["waiting"] = float(s.state["waiting"]) + ROAD_CREW_SIZE * 0.5
					s._say("A road crew comes to town: %d men, about %d families looking for houses." % [ROAD_CREW_SIZE, int(ROAD_CREW_SIZE * 0.5)], true)
				break
	_assign_builders()


func zone_lots() -> Array:
	if _lots_stale:
		_lots_stale = false
		_lots = (s.state["buildings"] as Array).filter(func(b): return str(b["kind"]) == "lot" and b.has("estate"))
	return _lots


func _assign_builders() -> void:
	_last_assign = float(s.state["t_min"])
	s.traffic.ensure()
	var lots := zone_lots()
	var taken := {}
	for c in s.state["builders"]:
		var held: Dictionary = s.rec(str(c["item"]))
		if held.is_empty() or int(held["stage"]) >= 5:
			c["item"] = ""
		else:
			taken[str(c["item"])] = true
	var going := 0
	var stuck := {}
	for l in lots:
		if str(l["use"]) == "house" and int(l["stage"]) >= 0 and int(l["stage"]) <= 5:
			going += 1
	for c in s.state["builders"]:
		if str(c["item"]) != "":
			continue
		var best: Dictionary = {}
		for l in lots:
			var st := int(l["stage"])
			if st >= 5 or taken.has(str(l["id"])):
				continue
			if st < 0:
				# Not before its street is open and joined to the town's roads; and a house only for a family that's waiting.
				var street: Dictionary = s.rec(str(l.get("street", "")))
				if not street.is_empty():
					if str(street.get("status", "open")) != "open":
						continue
					if not s.traffic.joined.has(str(street["id"])):
						stuck[str(l["estate"])] = true
						continue
				if str(l["use"]) == "house" and float(s.state["waiting"]) < going + 1:
					continue
			if best.is_empty() or st > int(best["stage"]) or (st == int(best["stage"]) and int(l["lot"]) < int(best["lot"])):
				best = l
		if best.is_empty():
			continue
		c["item"] = str(best["id"])
		taken[str(best["id"])] = true
		if int(best["stage"]) < 0:
			best["stage"] = 0
			best["prog"] = 0.0
			s._dirty[str(best["zone"])] = true
			if str(best["use"]) == "house":
				going += 1
		if not bool(c["arrived"]):
			c["arrived"] = true
			s.state["waiting"] = float(s.state["waiting"]) + BUILDER_SIZE * 0.5
	_cut_off = stuck.size()


## Called by the scene for each half hour of game time.
func advance_step(minutes: float, working: bool) -> void:
	var changed := false
	if working:
		for c in s.state["road_crews"]:
			var it: Dictionary = s.rec(str(c["item"]))
			if it.is_empty():
				continue
			var st := int(it.get("stage", 0))
			if st == 0:
				st = 1
				it["stage"] = 1
				changed = true
			it["prog"] = float(it["prog"]) + minutes / (_days(it, st - 1) * 540.0)
			if float(it["prog"]) >= 1.0:
				it["prog"] = 0.0
				it["stage"] = st + 1
				changed = true
				if st == 1:
					_clear_for(it)
				if st + 1 >= last_stage(it):
					_opened(it)
		for c in s.state["builders"]:
			var l: Dictionary = s.rec(str(c["item"]))
			if l.is_empty():
				continue
			var st := int(l["stage"])
			l["prog"] = float(l["prog"]) + minutes / (float(s.STAGE_DAYS[st]) * 540.0)
			if float(l["prog"]) >= 1.0:
				l["prog"] = 0.0
				l["stage"] = st + 1
				s._dirty[str(l["zone"])] = true
				changed = true
				if st == 0:
					s.trees_stale = true  # graded: the trees on the lot are gone
				if int(l["stage"]) == 5 and str(l["use"]) != "house":
					l["stage"] = 6
					var families := 2.0 if str(l["use"]) == "shop" else 6.0
					s.state["waiting"] = float(s.state["waiting"]) + families
					s._say("A new %s opens; its jobs bring %d families looking for houses." % [str(l["use"]), int(families)], true)
	# Finished houses in the zones sell to families who are waiting.
	for l in zone_lots():
		if int(l["stage"]) == 5 and str(l["use"]) == "house" and float(s.state["waiting"]) >= 1.0:
			l["prog"] = float(l["prog"]) + minutes / (float(l.get("sell_days", 10.0)) * 1440.0)
			if float(l["prog"]) >= 1.0:
				l["stage"] = 6
				l["prog"] = 0.0
				s.state["waiting"] = float(s.state["waiting"]) - 1.0
				s._dirty[str(l["zone"])] = true
				changed = true
	if changed:
		stale()
		_assign()
	elif working and float(s.state["t_min"]) - _last_assign >= 60.0:
		_assign_builders()


## The first stage done: whatever was in the way comes down.
func _clear_for(it: Dictionary) -> void:
	var gone: Array = []
	var families := 0
	for b in s.state["buildings"]:
		if str(b.get("doomed", "")) == str(it["id"]):
			gone.append(b)
			if int(b["stage"]) == 6 and (str(b["kind"]) == "house" or (str(b["kind"]) == "lot" and str(b.get("use", "house")) == "house")):
				families += 1
	for b in gone:
		(s.state["buildings"] as Array).erase(b)
		s._dirty[str(b["zone"])] = true
	var role := str(it.get("role", ""))
	# A beam down the middle of a road has nothing to clear; one that crosses open ground between two roads has.
	if role != "beam" or it.has("py"):
		var half := FWY_CLEAR if role == "section" else (5.0 if role == "beam" else float(it["w"]) / 2.0 + 4.0)
		if it.has("pts"):
			s.state["cleared"].append({"pts": it["pts"], "half": half})
		else:
			s.state["cleared"].append([float(it["a"][0]), float(it["a"][1]), float(it["b"][0]), float(it["b"][1]), half])
		s.mark_cleared((s.state["cleared"] as Array)[-1])
		for band in it.get("bands", []):  # a station's lot and towers
			s.state["cleared"].append({"pts": band[0], "half": float(band[1])})
			s.mark_cleared((s.state["cleared"] as Array)[-1])
		s.trees_stale = true
	s.state["waiting"] = float(s.state["waiting"]) + families
	if not gone.is_empty():
		s.reindex()
		_lots_stale = true
		s._say("%d building%s taken down%s." % [gone.size(), "" if gone.size() == 1 else "s", (", %d famil%s moved out and looking for homes" % [families, "y" if families == 1 else "ies"]) if families > 0 else ""], true)


func _opened(it: Dictionary) -> void:
	var role := str(it.get("role", ""))
	if role == "":
		it["status"] = "open"
		it.erase("stage")
		it.erase("prog")
		s.streets_stale = true
		s.traffic.mark_dirty()
		s._say("%s is open." % str(it["name"]), true)
		return
	if role == "beam" or role == "station":
		s.mono.opened(it)
		return
	s.traffic.mark_dirty()
	if role == "temporary":
		s._say("A temporary roadway is open: the freeway's end now reaches %s." % str(it.get("to", "the grid")), true)
	# A road out of town brings people who want to live here and drive to work elsewhere.
	var draw: float = {"section": 1.5, "ramp": 2.0, "end": 3.0}.get(role, 0.0)
	s.state["waiting"] = float(s.state["waiting"]) + draw


# ---------------------------------------------------------------- the Kettle on the works

## The top of whatever's been built at a place, if the Kettle (now at height y) could be on it:
## an open section's deck, an open ramp with its merge lane, or an end piece. -INF if there's
## nothing, or it's out of reach above.
func surface(p: Vector2, y: float) -> float:
	var best := -INF
	for it in s.state["works"]:
		var role := str(it["role"])
		var slope := 0.0
		if role == "section" and int(it["stage"]) >= 6:
			slope = 0.0
		elif (role == "ramp" or role == "end") and int(it["stage"]) >= 5:
			slope = 1.0
		else:
			continue
		if role == "ramp":
			var j := ramp_join(it)
			if (j["box"] as Rect2).has_point(p):
				var line: PackedVector2Array = route(str(it["fwy"]))["path"]
				var on := Path.nearest(line, p)
				var along := (on.x - float(j["d"])) * float(j["away"])
				if on.z == float(j["side"]) and along >= -1.0 and along <= float(j["len"]) and on.y >= FWY_W / 2.0 - 0.7 \
						and on.y <= FWY_W / 2.0 + (RAMP_W + 0.5) * merge_wide(maxf(along, 0.0), float(j["len"])) - 0.4:
					var c := Path.at(line, on.x)
					var lane_top := float(s.ground(c.x, c.y)) + DECK + 0.12
					if lane_top <= y + 1.2 and lane_top > best:
						best = lane_top
		if not box_of(it).has_point(p):
			continue
		var path: PackedVector2Array = s.path(it)
		var near := Path.nearest(path, p)
		if near.y > float(it["w"]) / 2.0 + 0.05:
			continue
		var q := Path.at(path, near.x)
		var top := float(s.ground(q.x, q.y)) + DECK * (1.0 - slope * near.x / maxf(Path.length(path), 0.01)) + 0.12
		if top <= y + 1.2 and top > best:
			best = top
	return best


# ---------------------------------------------------------------- drawing the works and the plan

func frame(delta: float, running: bool) -> void:
	if _ghost_stale:
		_ghost_stale = false
		_draw_ghost()
	_tick -= delta
	if _done_stale:
		_done_stale = false
		_done = _redraw(_done, "WorksDone", true)
	# What's being worked on is drawn again every second or so while crews are at it, so it's seen to go up.
	if _active_stale or (_tick <= 0.0 and running and s.working_hours() and not jobs().is_empty()):
		_active_stale = false
		_tick = 1.0
		_active = _redraw(_active, "WorksUnderWay", false)
	_place_crews()


func _redraw(old: Node3D, title: String, finished: bool) -> Node3D:
	if old:
		old.queue_free()
	var root := Node3D.new()
	root.name = title
	add_child(root)
	var bt := Batch.new()
	var glow := Batch.new()
	if not finished:
		for r in s.state["roads"]:
			if str(r.get("status", "open")) == "building":
				_draw_road_work(bt, r)
	for it in s.state["works"]:
		if (int(it["stage"]) >= last_stage(it)) != finished:
			continue
		match str(it["role"]):
			"section":
				_draw_section(bt, glow, it)
			"ramp", "end":
				_draw_ramp(bt, it)
			"temporary":
				_draw_temporary(bt, it)
			_:
				s.mono.draw(bt, glow, it)
	if finished:
		for z in s.state["zones"]:
			var rect := Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
			var col: Color = ZONES[str(z["kind"])]["color"]
			var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
			for k in 4:
				var a: Vector2 = corners[k]
				var b: Vector2 = corners[(k + 1) % 4]
				var n := int(a.distance_to(b) / 12.0)
				for i in n:
					var p := a.lerp(b, (i + 0.5) / n)
					bt.box(Vector3(p.x, s.ground(p.x, p.y), p.y), Vector3(0.25, 1.4, 0.25), 0.0, col)
	root.add_child(bt.commit(s._mat, "Works"))
	root.add_child(glow.commit(s._glow_mat, "WorkLights"))
	return root


## Draws along a line (given as its stations): a ribbon `w` wide whose middle is `off` to the right
## of the line. Its height runs from `h0` at the start to `h1` at the end, as a share of the deck's
## height above the ground, plus `lift`. `thick` > 0 makes it a slab that thick; < 0 a block down
## to the ground. Only the part between `from` and `upto` (shares of the length) is drawn.
func run(bt: Batch, st: Dictionary, off: float, w: float, col: Color, h0: float, h1: float, lift: float, upto := 1.0, thick := 0.0, from := 0.0, under := false) -> void:
	var pts: PackedVector2Array = st["p"]
	var nor: PackedVector2Array = st["n"]
	var along: PackedFloat32Array = st["s"]
	if pts.size() < 2:
		return
	var total := maxf(along[along.size() - 1], 0.001)
	var lo := from * total
	var hi := upto * total
	for i in pts.size() - 1:
		var d0 := along[i]
		var d1 := along[i + 1]
		if d1 <= lo or d0 >= hi or d1 - d0 < 0.001:
			continue
		var f0 := clampf((lo - d0) / (d1 - d0), 0.0, 1.0)
		var f1 := clampf((hi - d0) / (d1 - d0), 0.0, 1.0)
		var p0 := pts[i].lerp(pts[i + 1], f0)
		var p1 := pts[i].lerp(pts[i + 1], f1)
		var n0 := nor[i].lerp(nor[i + 1], f0)
		var n1 := nor[i].lerp(nor[i + 1], f1)
		var g0: float = s.ground(p0.x, p0.y)
		var g1: float = s.ground(p1.x, p1.y)
		var y0 := g0 + DECK * lerpf(h0, h1, lerpf(d0, d1, f0) / total) + lift
		var y1 := g1 + DECK * lerpf(h0, h1, lerpf(d0, d1, f1) / total) + lift
		var l0 := p0 + n0 * (off - w / 2.0)
		var r0 := p0 + n0 * (off + w / 2.0)
		var l1 := p1 + n1 * (off - w / 2.0)
		var r1 := p1 + n1 * (off + w / 2.0)
		if thick == 0.0:
			bt.quad(Vector3(l0.x, y0, l0.y), Vector3(r0.x, y0, r0.y), Vector3(r1.x, y1, r1.y), Vector3(l1.x, y1, l1.y), Vector3.UP, col)
		elif thick > 0.0:
			bt.span(l0, r0, l1, r1, y0, y1, y0 - thick, y1 - thick, col, under)
		else:
			bt.span(l0, r0, l1, r1, y0, y1, g0 - 0.4, g1 - 0.4, col)


func _stakes(bt: Batch, line: PackedVector2Array, half: float) -> void:
	var total := Path.length(line)
	var d := 0.0
	while d <= total:
		var loc := Path.locate(line, d)
		for sgn: float in [-1.0, 1.0]:
			var p := loc[0] + Vector2(-loc[1].y, loc[1].x) * sgn * half
			bt.box(Vector3(p.x, s.ground(p.x, p.y), p.y), Vector3(0.12, 1.1, 0.12), 0.0, Color(0.95, 0.45, 0.1))
		d += 10.0


func _draw_road_work(bt: Batch, r: Dictionary) -> void:
	var line: PackedVector2Array = s.path(r)
	var st := stations_of(r)
	var w := float(r["w"])
	var stage := int(r.get("stage", 0))
	var f := float(r.get("prog", 0.0))
	_stakes(bt, line, w / 2.0 + (0.0 if stage == 0 else 1.0))
	if stage == 1:
		run(bt, st, 0.0, w, CLAY, 0.0, 0.0, 0.1, f)
	elif stage >= 2:
		run(bt, st, 0.0, w + 2.0, CLAY, 0.0, 0.0, 0.1)
		if stage == 3:
			run(bt, st, 0.0, w, ASPHALT, 0.0, 0.0, 0.16, f)


func _draw_section(bt: Batch, glow: Batch, it: Dictionary) -> void:
	var line: PackedVector2Array = s.path(it)
	var st := stations_of(it)
	var total := Path.length(line)
	var stage := int(it["stage"])
	var f := float(it["prog"])
	if stage <= 1:
		_stakes(bt, line, FWY_CLEAR)
		if stage == 0:
			return
	if stage >= 2 and stage < 6:
		run(bt, st, 0.0, FWY_CLEAR * 2.0, CLAY, 0.0, 0.0, 0.1, f if stage == 2 else 1.0)
	if stage >= 3:
		var n := maxi(1, int(total / 24.0))
		var up := float(n) if stage > 3 else f * n
		for i in n:
			if float(i) >= up:
				break
			var loc := Path.locate(line, total * (i + 0.5) / n)
			var normal := Vector2(-loc[1].y, loc[1].x)
			var gy: float = s.ground(loc[0].x, loc[0].y)
			var yaw := atan2(loc[1].x, loc[1].y)
			var rise := clampf(up - i, 0.15, 1.0) * (DECK - 1.2)
			for sgn: float in [-1.0, 1.0]:
				var q := loc[0] + normal * sgn * 8.0
				bt.box(Vector3(q.x, gy - 0.5, q.y), Vector3(1.6, rise + 0.5, 1.6), yaw, CONCRETE)
			if up - i >= 1.0:
				bt.box_b(Vector3(loc[0].x, gy + DECK - 1.6, loc[0].y), Vector3(20.0, 0.9, 1.8), Basis(Vector3.UP, yaw), CONCRETE)
	if stage >= 4:
		run(bt, st, 0.0, FWY_W, CONCRETE.darkened(0.05), 1.0, 1.0, 0.0, f if stage == 4 else 1.0, 1.2, 0.0, true)
	if stage >= 5:
		var paved := f if stage == 5 else 1.0
		var at: Array = route(str(it["fwy"]))["at"].get(str(it["id"]), [0.0, total])
		for sgn: float in [-1.0, 1.0]:
			# The wall along the deck's edge, left open where a ramp's lane joins.
			_run_gapped(bt, st, sgn * (FWY_W / 2.0 - 0.3), 0.5, CONCRETE, 0.9, 0.9, paved, lane_gaps(str(it["fwy"]), sgn, float(at[0]), float(at[1]), 4))
		run(bt, st, 0.0, FWY_W - 1.2, ASPHALT, 1.0, 1.0, 0.12, paved)
	if stage >= 6:
		run(bt, st, 0.0, 1.2, CONCRETE, 1.0, 1.0, 0.75, 1.0, 0.63)  # the barrier down the middle
		# Two lanes each way and a shoulder: a broken line between the lanes, a solid one each side.
		var span: Array = route(str(it["fwy"]))["at"].get(str(it["id"]), [0.0, total])
		var d := 2.0
		while d < total - 4.0:
			for lane: float in [-LANE_LINE, LANE_LINE]:
				run(bt, st, lane, 0.2, PAINT, 1.0, 1.0, 0.16, (d + 4.0) / total, 0.0, d / total)
			d += 12.0
		for sgn: float in [-1.0, 1.0]:
			run(bt, st, sgn * 2.9, 0.2, PAINT, 1.0, 1.0, 0.16)
			_run_gapped(bt, st, sgn * EDGE_LINE, 0.2, PAINT, 0.16, 0.0, 1.0, lane_gaps(str(it["fwy"]), sgn, float(span[0]), float(span[1]), 5))
		var mid := Path.at(line, total / 2.0)
		var ly := float(s.ground(mid.x, mid.y)) + DECK
		bt.box(Vector3(mid.x, ly, mid.y), Vector3(0.25, 9.0, 0.25), 0.0, Color(0.5, 0.52, 0.55))
		glow.box(Vector3(mid.x, ly + 9.0, mid.y), Vector3(0.7, 0.3, 0.7), 0.0, Color(1.0, 0.9, 0.65))


## A ribbon along a deck (see `run`), left out where `gaps` are.
func _run_gapped(bt: Batch, st: Dictionary, off: float, w: float, col: Color, lift: float, thick: float, upto: float, gaps: Array) -> void:
	var from := 0.0
	for gap in gaps:
		var to := minf(float(gap[0]), upto)
		if to > from:
			run(bt, st, off, w, col, 1.0, 1.0, lift, to, thick, from)
		from = maxf(from, float(gap[1]))
	if from < upto:
		run(bt, st, off, w, col, 1.0, 1.0, lift, upto, thick, from)


## A ramp or an end piece: from the deck at its top down to the ground at its foot, on fill. A
## ramp's top carries on as a merge lane on the deck.
func _draw_ramp(bt: Batch, it: Dictionary) -> void:
	var line: PackedVector2Array = s.path(it)
	var st := stations_of(it)
	var w := float(it["w"])
	var stage := int(it["stage"])
	var f := float(it["prog"])
	var ramp := str(it["role"]) == "ramp"
	if stage <= 1:
		_stakes(bt, line, w / 2.0 + 2.0)
		if stage == 0:
			return
	if stage >= 2 and stage < 5:
		run(bt, st, 0.0, w + 4.0, CLAY, 0.0, 0.0, 0.1, f if stage == 2 else 1.0)
	if stage >= 3:
		run(bt, st, 0.0, w + 1.0, CONCRETE if ramp else FILL, 1.0, 0.0, 0.0, f if stage == 3 else 1.0, -1.0)
		if ramp:
			_draw_merge_lane(bt, ramp_join(it), stage, f)
	if stage >= 4:
		run(bt, st, 0.0, w, ASPHALT, 1.0, 0.0, 0.12, f if stage == 4 else 1.0)
	if stage >= 5:
		for sgn: float in [-1.0, 1.0]:
			run(bt, st, sgn * (w / 2.0 + 0.25), 0.4, CONCRETE, 1.0, 0.0, 0.8, 0.86, 0.8)
		if ramp:
			for sgn: float in [-1.0, 1.0]:
				run(bt, st, sgn * 2.9, 0.2, PAINT, 1.0, 0.0, 0.17, 0.94)
		else:
			# An end piece carries the carriageways' lines most of the way down.
			var total := Path.length(line)
			var d := 2.0
			while d < total * 0.8:
				for lane: float in [-LANE_LINE, LANE_LINE]:
					run(bt, st, lane, 0.2, PAINT, 1.0, 0.0, 0.17, (d + 4.0) / total, 0.0, d / total)
				d += 12.0
			for sgn: float in [-1.0, 1.0]:
				run(bt, st, sgn * EDGE_LINE, 0.2, PAINT, 1.0, 0.0, 0.17, 0.8)


## The lane on the deck beyond a ramp's top: the deck widened by the ramp's width for a way, then
## narrowing to nothing, with the lines that show traffic where to leave or join the carriageway.
func _draw_merge_lane(bt: Batch, j: Dictionary, stage: int, f: float) -> void:
	var lane: PackedVector2Array = j["lane"]
	var total := float(j["len"])
	if total < 6.0:
		return
	var st := Path.stations(lane, 4.0)
	var pts: PackedVector2Array = st["p"]
	var nor: PackedVector2Array = st["n"]
	var along: PackedFloat32Array = st["s"]
	# The lane was cut from the route heading away from the ramp, which may be against the route's own heading.
	var out := float(j["out"])
	var built := (f if stage == 3 else 1.0) * total
	var paved := (f if stage == 4 else (1.0 if stage > 4 else 0.0)) * total
	var slab := CONCRETE.darkened(0.05)
	var inner := FWY_W / 2.0 - 0.6
	var full := FWY_W / 2.0 + RAMP_W + 0.5
	for i in pts.size() - 1:
		if along[i] >= built:
			break
		var cut := clampf((built - along[i]) / maxf(along[i + 1] - along[i], 0.001), 0.0, 1.0)
		var a0 := along[i]
		var a1 := lerpf(along[i], along[i + 1], cut)
		var p0 := pts[i]
		var p1 := pts[i].lerp(pts[i + 1], cut)
		var n0 := nor[i] * out
		var n1 := nor[i].lerp(nor[i + 1], cut) * out
		var wide0 := lerpf(FWY_W / 2.0, full, merge_wide(a0, total))
		var wide1 := lerpf(FWY_W / 2.0, full, merge_wide(a1, total))
		var y0 := float(s.ground(p0.x, p0.y)) + DECK
		var y1 := float(s.ground(p1.x, p1.y)) + DECK
		bt.span(p0 + n0 * inner, p0 + n0 * wide0, p1 + n1 * inner, p1 + n1 * wide1, y0, y1, y0 - 1.2, y1 - 1.2, slab, true)
		if a0 < paved:
			_strip(bt, p0, n0, p1, n1, inner, wide0 - 0.45, inner, wide1 - 0.45, y0 + 0.12, y1 + 0.12, ASPHALT)
		if stage < 5:
			continue
		bt.span(p0 + n0 * (wide0 - 0.45), p0 + n0 * (wide0 - 0.05), p1 + n1 * (wide1 - 0.45), p1 + n1 * (wide1 - 0.05), y0 + 0.8, y1 + 0.8, y0, y1, CONCRETE)
		# The lines. The carriageway's edge line carries on, solid beside the nose where the ramp
		# and the carriageway part, then broken where traffic may cross it.
		if a0 < total * 0.5 or int(a0 / 4.0) % 2 == 0:
			_strip(bt, p0, n0, p1, n1, EDGE_LINE - 0.1, EDGE_LINE + 0.1, EDGE_LINE - 0.1, EDGE_LINE + 0.1, y0 + 0.17, y1 + 0.17, PAINT)
		# The ramp's inner line closes on it over the first half...
		if a0 < total * 0.5:
			var g0 := merge_ease(RAMP_OUT - 2.9, EDGE_LINE, a0, total, 0.5)
			var g1 := merge_ease(RAMP_OUT - 2.9, EDGE_LINE, a1, total, 0.5)
			_strip(bt, p0, n0, p1, n1, g0 - 0.1, g0 + 0.1, g1 - 0.1, g1 + 0.1, y0 + 0.17, y1 + 0.17, PAINT)
			# ...with the ground between them barred off.
			if i % 2 == 1 and g0 - EDGE_LINE > 1.2:
				_strip(bt, p0, n0, p0 + (p1 - p0).normalized() * 0.5, n0, EDGE_LINE + 0.3, g0 - 0.3, EDGE_LINE + 0.3, g0 - 0.3, y0 + 0.17, y0 + 0.17, PAINT)
		# ...and its outer line swings in to become the carriageway's edge line again.
		var o0 := merge_ease(RAMP_OUT + 2.9, EDGE_LINE, a0, total)
		var o1 := merge_ease(RAMP_OUT + 2.9, EDGE_LINE, a1, total)
		_strip(bt, p0, n0, p1, n1, o0 - 0.1, o0 + 0.1, o1 - 0.1, o1 + 0.1, y0 + 0.17, y1 + 0.17, PAINT)
	# Two piers under the widest part.
	if stage >= 3:
		for at: float in [9.0, 30.0]:
			if at > built or at > total - 4.0:
				continue
			var loc := Path.locate(lane, at)
			var q: Vector2 = loc[0] + Vector2(-loc[1].y, loc[1].x) * out * (full - 2.0)
			var gy: float = s.ground(q.x, q.y)
			bt.box(Vector3(q.x, gy - 0.5, q.y), Vector3(1.3, DECK - 0.7, 1.3), atan2(loc[1].x, loc[1].y), CONCRETE)


## A flat strip between two cross-sections: at each, from `a` to `b` metres out along its normal.
func _strip(bt: Batch, p0: Vector2, n0: Vector2, p1: Vector2, n1: Vector2, a0: float, b0: float, a1: float, b1: float, y0: float, y1: float, col: Color) -> void:
	var q0 := p0 + n0 * a0
	var q1 := p0 + n0 * b0
	var q2 := p1 + n1 * b1
	var q3 := p1 + n1 * a1
	bt.quad(Vector3(q0.x, y0, q0.y), Vector3(q1.x, y0, q1.y), Vector3(q2.x, y1, q2.y), Vector3(q3.x, y1, q3.y), Vector3.UP, col)


func _draw_temporary(bt: Batch, it: Dictionary) -> void:
	var line: PackedVector2Array = s.path(it)
	var st := stations_of(it)
	var stage := int(it["stage"])
	var f := float(it["prog"])
	if stage <= 1:
		_stakes(bt, line, 5.5)
		if stage == 0:
			return
	run(bt, st, 0.0, 10.0, CLAY if stage == 2 else Color(0.7, 0.62, 0.45), 0.0, 0.0, 0.12, f if stage == 2 else 1.0)
	if stage == 3:
		# Striped barrels along a roadway that's only here until something better is built.
		var total := Path.length(line)
		var d := 0.0
		while d < total:
			var loc := Path.locate(line, d)
			for sgn: float in [-1.0, 1.0]:
				var p := loc[0] + Vector2(-loc[1].y, loc[1].x) * sgn * 5.8
				var gy: float = s.ground(p.x, p.y)
				bt.prism(Vector3(p.x, gy, p.y), 0.35, 0.5, 6, Color(0.95, 0.45, 0.1))
				bt.prism(Vector3(p.x, gy + 0.5, p.y), 0.35, 0.3, 6, Color(0.95, 0.95, 0.95))
			d += 14.0


func _draw_ghost() -> void:
	var bt := Batch.new()
	if not plan.is_empty():
		_ghost_plan(bt)
	elif tool != "":
		_ghost_points(bt)
	var made := bt.commit(_ghost_mat, "g")
	_ghost.mesh = made.mesh
	made.free()


func ghost_line(bt: Batch, line: PackedVector2Array, w: float, col: Color) -> void:
	if line.size() >= 2:
		run(bt, Path.stations(line, 8.0), 0.0, w, col, 0.0, 0.0, 0.4)


func _ghost_rect(bt: Batch, r: Rect2, col: Color) -> void:
	var z := r.position.y + 4.0
	while z < r.end.y:
		ghost_line(bt, PackedVector2Array([Vector2(r.position.x, z), Vector2(r.end.x, z)]), 4.0, col)
		z += 8.0


## The plan so far, with the next point where the mouse is.
func _ghost_points(bt: Batch) -> void:
	var m := pick()
	var pts := PackedVector2Array(points)
	if tool in ROADS or tool == "freeway":
		if m.x != INF:
			var next := Vector2(m.x, m.z) if tool == "freeway" else _snap(Vector2(m.x, m.z))
			if pts.is_empty() or next.distance_to(pts[pts.size() - 1]) >= 4.0:
				pts.append(next)
		var w := FWY_CLEAR * 2.0 if tool == "freeway" else float(ROADS[tool]["w"])
		var radius := _bend(FWY_BEND if tool == "freeway" else ROADS[tool]["bend"])
		var sharp := Path.tightest(pts, radius) < (60.0 if tool == "freeway" else w / 2.0 + 1.0)
		ghost_line(bt, Path.smooth(pts, radius), w, BAD if sharp else GOOD)
		for p in pts:
			bt.prism(Vector3(p.x, s.ground(p.x, p.y), p.y), 1.5, 4.0, 8, Color(1, 1, 1, 0.8))
	elif tool in ZONES:
		if m.x != INF:
			pts.append(Vector2(snappedf(m.x, 8.0), snappedf(m.z, 8.0)))
		if pts.size() >= 2:
			var col: Color = ZONES[tool]["color"]
			col.a = 0.35
			_ghost_rect(bt, Rect2(Vector2(minf(pts[0].x, pts[1].x), minf(pts[0].y, pts[1].y)), (pts[1] - pts[0]).abs()), col)
	elif tool == "ramp":
		if not pts.is_empty():
			bt.prism(Vector3(pts[0].x, float(s.ground(pts[0].x, pts[0].y)) + DECK, pts[0].y), 2.0, 5.0, 8, Color(1, 1, 1, 0.8))
			if m.x != INF:
				ghost_line(bt, PackedVector2Array([pts[0], Vector2(m.x, m.z)]), RAMP_W, GOOD)
	elif s.mono.handles(tool) and m.x != INF:
		s.mono.ghost(bt, tool, Vector2(m.x, m.z))
	elif s.works.handles(tool) and m.x != INF:
		s.works.ghost(bt, tool, Vector2(m.x, m.z))


func _ghost_plan(bt: Batch) -> void:
	match str(plan["type"]):
		"road":
			ghost_line(bt, plan["path"], float(plan["w"]), GOOD)
		"ramp":
			ghost_line(bt, plan["path"], RAMP_W + 4.0, GOOD)
			ghost_line(bt, plan["lane"], RAMP_W, Color(1.0, 0.85, 0.3, 0.5))
		"freeway":
			ghost_line(bt, plan["path"], FWY_CLEAR * 2.0, GOOD)
			for p in plan["parts"]:
				ghost_line(bt, p["path"], float(p["w"]), Color(0.9, 0.6, 0.3, 0.5) if str(p["role"]) == "temporary" else Color(1.0, 0.85, 0.3, 0.5))
				if p.has("lane"):
					ghost_line(bt, p["lane"], RAMP_W, Color(1.0, 0.85, 0.3, 0.5))
		"zone":
			var col: Color = ZONES[str(plan["kind"])]["color"]
			col.a = 0.3
			_ghost_rect(bt, plan["rect"], col)
			for line in plan["lay"]["streets"]:
				ghost_line(bt, line, 10.0, GOOD)
		_:
			if str(plan["type"]).begins_with("works_"):
				s.works.ghost_plan(bt, plan)
			else:
				s.mono.ghost_plan(bt, plan)
	for b in plan.get("hit", []):
		bt.box(Vector3(float(b["x"]), s.ground(float(b["x"]), float(b["z"])) - 0.2, float(b["z"])), Vector3(float(b["w"]) + 1.0, float(b["h"]) + 4.0, float(b["d"]) + 1.0), float(b["yaw"]), BAD)


# ---------------------------------------------------------------- the crews

func _build_crew_nodes() -> void:
	var root := Node3D.new()
	root.name = "BuildCrews"
	add_child(root)
	var machine_mat := StandardMaterial3D.new()
	machine_mat.albedo_color = Color(0.95, 0.75, 0.1)
	for k in ROAD_CREWS:
		var men: Array = []
		for m in ROAD_CREW_SIZE:
			var p: Node3D = s._person(Color(0.4, 0.42, 0.45) if m % 3 else Color(0.85, 0.6, 0.2), Color(0.95, 0.95, 0.9) if m == 0 else Color(0.3, 0.2, 0.12))
			root.add_child(p)
			men.append(p)
		var machine := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 2.6, 5.0)
		machine.mesh = bm
		machine.material_override = machine_mat
		root.add_child(machine)
		_crew_nodes.append({"men": men, "machine": machine})
	for k in BUILDER_CREWS:
		var hands: Array = []
		for m in BUILDER_SIZE:
			var p: Node3D = s._person(Color(0.3, 0.38, 0.55), Color(0.3, 0.2, 0.12))
			root.add_child(p)
			hands.append(p)
		_builder_nodes.append({"men": hands})


func _place_crews() -> void:
	var on: bool = s.working_hours()
	var t := Time.get_ticks_msec() / 1000.0
	var crews: Array = s.state["road_crews"]
	for k in _crew_nodes.size():
		var it: Dictionary = s.rec(str(crews[k]["item"])) if k < crews.size() else {}
		var at_work := on and not it.is_empty()
		var nd: Dictionary = _crew_nodes[k]
		var machine: MeshInstance3D = nd["machine"]
		var men: Array = nd["men"]
		machine.visible = at_work
		for m in men.size():
			(men[m] as Node3D).visible = at_work
		if not at_work:
			continue
		var line: PackedVector2Array = s.path(it)
		var loc := Path.locate(line, clampf(float(it.get("prog", 0.0)), 0.05, 0.95) * Path.length(line))
		var normal := Vector2(-loc[1].y, loc[1].x)
		for m in men.size():
			var p := loc[0] + loc[1] * ((m % 4) - 1.5) * 3.0 + normal * (floorf(m / 4.0) * 6.0 - 3.0)
			var man: Node3D = men[m]
			man.position = Vector3(p.x, s.ground(p.x, p.y), p.y)
			man.rotation.y = t * 0.4 + m
		var mp := loc[0] + normal * 12.0
		var gy: float = s.ground(mp.x, mp.y)
		# A tall crane for piers, decks, beams and stations; low machines for the ground work.
		var tall := str(it.get("role", "")) in ["section", "beam", "station"] and int(it.get("stage", 1)) in [3, 4]
		machine.scale = Vector3(0.6, 6.0, 0.6) if tall else Vector3.ONE
		machine.position = Vector3(mp.x, gy + (7.8 if tall else 1.3), mp.y)
		machine.rotation.y = atan2(loc[1].x, loc[1].y) + sin(t * 0.5) * 0.2
	var builders: Array = s.state["builders"]
	for k in _builder_nodes.size():
		var l: Dictionary = s.rec(str(builders[k]["item"])) if k < builders.size() else {}
		var at_work := on and not l.is_empty()
		var hands: Array = _builder_nodes[k]["men"]
		for m in hands.size():
			var man: Node3D = hands[m]
			man.visible = at_work
			if at_work:
				var bs := Basis(Vector3.UP, float(l["yaw"]))
				var p := Vector3(float(l["x"]), 0, float(l["z"])) + bs * Vector3(-float(l["w"]) / 2.0 + m * float(l["w"]) / 3.0, 0, -1.5 + (m % 2) * 3.0)
				man.position = Vector3(p.x, s.ground(p.x, p.z), p.z)
				man.rotation.y = t * 0.3 + m


# ---------------------------------------------------------------- the readout

func status_line() -> String:
	var going := 0
	var lived := 0
	for l in zone_lots():
		if str(l["use"]) == "house":
			if int(l["stage"]) == 6:
				lived += 1
			elif int(l["stage"]) >= 0:
				going += 1
	var lines: Array = []
	for f in s.state["freeways"]:
		var open := 0
		var spans: Array = route(str(f["id"]))["spans"]
		for sp in spans:
			if int(sp[2]["stage"]) >= 6:
				open += 1
		var ramps := 0
		var in_use := 0
		for it in s.state["works"]:
			if str(it.get("fwy", "")) == str(f["id"]) and str(it["role"]) == "ramp":
				ramps += 1
				if s.traffic.live.has(str(it["id"])):
					in_use += 1
		lines.append("Freeway: %d of %d sections open, %d of %d ramps in use" % [open, spans.size(), in_use, ramps])
	var busy: Array = []
	for c in s.state["road_crews"]:
		var it: Dictionary = s.rec(str(c["item"]))
		if not it.is_empty():
			busy.append("%s: %s (%d%%)" % [_title(it), stage_name(it), int(float(it.get("prog", 0.0)) * 100.0)])
	lines.append("Road work: %d jobs, %d crews on them" % [jobs().size(), busy.size()])
	if not busy.is_empty():
		lines.append(str(busy[0]) + ("" if busy.size() == 1 else " · " + str(busy[1])))
	lines.append("Families looking for a home: %d · Your zones: %d houses lived in, %d going up" % [int(float(s.state["waiting"])), lived, going])
	if _cut_off > 0:
		lines.append("%d zone%s cut off: build a road from the town to its streets" % [_cut_off, "" if _cut_off == 1 else "s"])
	return "\n".join(lines)
