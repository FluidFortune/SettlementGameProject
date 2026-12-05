extends Node
## Planning and building in the Hill Valley Scenario (owner, 5 Dec 2026): backroads, neighbourhood
## roads, boulevards, the freeway, and zones.
##
## Nothing is built at once. A plan is drawn, shown with what it would take down, and approved;
## then crews do the work in stages, in working hours, on weekdays:
##   roads:   surveyed -> graded -> paved -> open
##   freeway: cleared -> graded -> piers -> deck -> paved -> open, section by section
##   ramps and end pieces the same; a loose end gets a temporary roadway down to the street grid.
## Crews that come to town bring families who need houses; jobs in shops and warehouses bring more;
## families moved out of the freeway's way need new homes. Houses in your zones are started only
## while families are waiting for them.

const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")

const ROADS := {
	"backroad": {"label": "Backroad", "w": 8.0, "days": [1.0, 2.0, 2.0]},
	"street": {"label": "Neighbourhood road", "w": 10.0, "days": [1.0, 3.0, 3.0]},
	"boulevard": {"label": "Boulevard", "w": 26.0, "days": [2.0, 6.0, 7.0]},
}
const ROAD_STAGES := ["planned", "being surveyed", "being graded", "being paved", "open"]
const FWY_STAGES := ["planned", "being cleared", "being graded", "piers going up", "deck going on", "being paved", "open"]
const FWY_DAYS := [5.0, 6.0, 10.0, 12.0, 5.0]  # per section of up to 96 m
const RAMP_DAYS := [3.0, 5.0, 8.0, 4.0]  # cleared, graded, built up, paved
const TEMP_DAYS := [1.0, 3.0]  # cleared, graded (then open, gravel)
const DECK := 7.0
const FWY_W := 30.0
const FWY_CLEAR := 22.0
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

var s  # the scene (larkin.gd)
var tool := ""
var points: Array[Vector2] = []
var plan := {}  # the plan waiting for approval
var _bar: HBoxContainer
var _panel: PanelContainer
var _panel_text: Label
var _ok_btn: Button
var _finish_btn: Button
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _works: Node3D
var _works_dirty := true
var _works_t := 0.0
var _crew_nodes: Array = []  # road crews: {men[], machine}
var _builder_nodes: Array = []
var _fwy_cars: Array = []
var _mouse := Vector2.ZERO


func setup() -> void:
	for key in ["works", "freeways", "zones", "road_crews", "builders"]:
		if not s.state.has(key):
			s.state[key] = []
	if not s.state.has("waiting"):
		s.state["waiting"] = 0.0
	if not s.state.has("seq"):
		s.state["seq"] = 1
	while (s.state["road_crews"] as Array).size() < ROAD_CREWS:
		s.state["road_crews"].append({"item": "", "arrived": false})
	while (s.state["builders"] as Array).size() < BUILDER_CREWS:
		s.state["builders"].append({"item": "", "arrived": false})
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.vertex_color_use_as_albedo = true
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_mat.no_depth_test = false
	_ghost = MeshInstance3D.new()
	_ghost.name = "PlanGhost"
	_ghost.material_override = _ghost_mat
	add_child(_ghost)
	_build_ui()
	_build_crew_nodes()


# ---------------------------------------------------------------- the build bar and the plan panel

func _build_ui() -> void:
	var layer: CanvasLayer = s.hud_layer
	_bar = HBoxContainer.new()
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bar.position = Vector2(16, -94)
	_bar.add_theme_constant_override("separation", 6)
	_bar.visible = false
	layer.add_child(_bar)
	for key in ["backroad", "street", "boulevard"]:
		s._button(_bar, str(ROADS[key]["label"]), pick_tool.bind(key))
	s._button(_bar, "Freeway", pick_tool.bind("freeway"))
	for key in ZONES:
		s._button(_bar, str(ZONES[key]["label"]), pick_tool.bind(key))
	_finish_btn = s._button(_bar, "Finish route (Enter)", finish_route)
	_finish_btn.visible = false
	s._button(_bar, "Drop plan (Esc)", cancel)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.position = Vector2(-300, 175)
	_panel.custom_minimum_size = Vector2(600, 0)
	_panel.visible = false
	layer.add_child(_panel)
	var vb := VBoxContainer.new()
	_panel.add_child(vb)
	_panel_text = Label.new()
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_text.add_theme_font_size_override("font_size", 15)
	vb.add_child(_panel_text)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_ok_btn = s._button(hb, "Approve and build", approve)
	s._button(hb, "Drop it", cancel)


func toggle_bar() -> void:
	_bar.visible = not _bar.visible
	s.build_btn.text = "Build ◂ (B)" if _bar.visible else "Build ▸ (B)"
	if not _bar.visible:
		cancel()
	else:
		s._say("Pick what to build, then click on the ground. Nothing is built until you approve it, and then it takes crews time.")


func pick_tool(t: String) -> void:
	cancel()
	tool = t
	_finish_btn.visible = t == "freeway"
	match t:
		"freeway":
			s._say("Freeway: click along the route you want (as many points as you like). Enter or 'Finish route' when done; Backspace takes the last point back.")
		"residential", "commercial", "industrial":
			s._say("%s: click one corner, then the opposite corner." % str(ZONES[t]["label"]))
		_:
			s._say("%s: click where it starts, then where it ends. It runs straight north-south or east-west." % str(ROADS[t]["label"]))


func cancel() -> void:
	tool = "" if plan.is_empty() and points.is_empty() else tool
	points.clear()
	plan = {}
	_panel.visible = false
	_ghost.mesh = null


func handle_input(event: InputEvent) -> bool:
	if tool == "":
		return false
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if plan.is_empty():
			_draw_ghost()
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_ESCAPE:
				cancel()
				tool = ""
				_finish_btn.visible = false
				return true
			KEY_ENTER, KEY_KP_ENTER:
				if tool == "freeway" and plan.is_empty():
					finish_route()
					return true
			KEY_BACKSPACE:
				if not points.is_empty() and plan.is_empty():
					points.pop_back()
					_draw_ghost()
				return true
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if not plan.is_empty():
			return true
		_mouse = (event as InputEventMouseButton).position
		var p := pick()
		if p.x == INF:
			return true
		click(Vector2(p.x, p.z))
		return true
	return false


## Where the mouse points on the ground.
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


func _snap(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 8.0), snappedf(p.y, 8.0))


## A road runs straight along one axis: the end follows the start's line.
func _axis_end(a: Vector2, b: Vector2) -> Vector2:
	b = _snap(b)
	if absf(b.x - a.x) > absf(b.y - a.y):
		return Vector2(b.x, a.y)
	return Vector2(a.x, b.y)


## Applies a click to whatever tool is in hand (also used by the checks).
func click(p: Vector2) -> void:
	if tool in ROADS or tool in ZONES:
		if points.is_empty():
			points.append(_snap(p))
			_draw_ghost()
		else:
			var b := _axis_end(points[0], p) if tool in ROADS else _snap(p)
			points.append(b)
			if tool in ROADS:
				_plan_road(points[0], b)
			else:
				_plan_zone(points[0], b)
	elif tool == "freeway":
		points.append(Vector2(p.x, p.y))
		_draw_ghost()


func finish_route() -> void:
	if tool != "freeway" or points.size() < 2:
		s._say("A freeway needs at least two points.")
		return
	_plan_freeway(points.duplicate())


# ---------------------------------------------------------------- what a plan would take down

func _doomed_along(segs: Array) -> Dictionary:
	var hit: Array = []
	var blocked_by := ""
	for b in s.state["buildings"]:
		var c := Vector2(float(b["x"]), float(b["z"]))
		var r := maxf(float(b["w"]), float(b["d"])) * 0.45
		for sg in segs:
			var q := Geometry2D.get_closest_point_to_segment(c, sg[0], sg[1])
			if q.distance_to(c) < float(sg[2]) + r:
				if str(b["type"]) in PROTECTED:
					blocked_by = str(b.get("name", b["type"]))
				elif str(b["type"]) not in ["stadium", "drive_in_lot"] or q.distance_to(c) < float(sg[2]):
					hit.append(b)
				break
	return {"hit": hit, "blocked_by": blocked_by}


func _describe_hits(hit: Array) -> String:
	var houses := 0
	var lived := 0
	var shops := 0
	var named: Array = []
	for b in hit:
		match str(b["kind"]):
			"house", "lot":
				if str(b.get("use", "house")) == "house":
					houses += 1
					if int(b["stage"]) == 6:
						lived += 1
				else:
					shops += 1
			"shop":
				shops += 1
			_:
				var nm := str(b.get("name", ""))
				if nm != "":
					named.append(nm)
	if hit.is_empty():
		return "Nothing stands in the way."
	var parts: Array = []
	if houses > 0:
		parts.append("%d house%s (%d with families, who'll need new homes)" % [houses, "" if houses == 1 else "s", lived])
	if shops > 0:
		parts.append("%d shop%s or business%s" % [shops, "" if shops == 1 else "s", "" if shops == 1 else "es"])
	if not named.is_empty():
		parts.append(", ".join(named))
	return "It would take down " + "; ".join(parts) + "."


# ---------------------------------------------------------------- planning roads, zones, the freeway

func _plan_road(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 16.0:
		points.resize(1)
		s._say("Too short: click further away.")
		return
	var info: Dictionary = ROADS[tool]
	var w: float = info["w"]
	var dm := _doomed_along([[a, b, w / 2.0 + 3.0]])
	var days := 0.0
	for d in info["days"]:
		days += float(d) * maxf(1.0, length / 100.0)
	plan = {"type": "road", "kind": tool, "a": a, "b": b, "w": w, "hit": dm["hit"]}
	_show_plan("%s, %d m (%s).\n%s\nAbout %d working days for one road crew: surveyed, graded, then paved." % [
		info["label"], int(length), _direction(a, b), _describe_hits(dm["hit"]), int(ceil(days))], dm["blocked_by"])


func _direction(a: Vector2, b: Vector2) -> String:
	return "east–west" if absf(b.x - a.x) > absf(b.y - a.y) else "north–south"


func _plan_zone(a: Vector2, b: Vector2) -> void:
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
	if r.size.x < 80.0 or r.size.y < 60.0:
		points.resize(1)
		s._say("Too small for a zone: at least 80 by 60 m.")
		return
	var lay := _lay_out_zone(tool, r, true)
	plan = {"type": "zone", "kind": tool, "rect": r}
	var what: String = {"residential": "house lots", "commercial": "shop lots", "industrial": "warehouse lots"}[tool]
	_show_plan("%s, %d by %d m (%.0f acres): %d new street%s and %d %s.\nStreets are built first; then %s." % [
		ZONES[tool]["label"], int(r.size.x), int(r.size.y), r.get_area() / 4047.0, int(lay["roads"]), "" if int(lay["roads"]) == 1 else "s",
		int(lay["lots"]), what,
		"houses go up while families are looking for homes" if tool == "residential" else "the buildings go up, and their jobs bring families who need houses"], "")


func _plan_freeway(pts: Array) -> void:
	var segs: Array = []
	for k in pts.size() - 1:
		segs.append([pts[k], pts[k + 1], FWY_CLEAR])
	var parts := _freeway_parts(pts)
	var clear_segs: Array = segs.duplicate()
	for p in parts:
		clear_segs.append([p["a"], p["b"], float(p["w"]) / 2.0 + 3.0])
	var dm := _doomed_along(clear_segs)
	var length := 0.0
	for k in pts.size() - 1:
		length += (pts[k] as Vector2).distance_to(pts[k + 1])
	var sections := 0
	for k in pts.size() - 1:
		sections += ceili((pts[k] as Vector2).distance_to(pts[k + 1]) / 96.0)
	var inter := floori(parts.filter(func(p): return str(p["role"]) == "ramp").size() / 4.0)
	var ends: Array = []
	for p in parts:
		if str(p["role"]) == "temporary":
			ends.append("a temporary roadway down to %s" % str(p["to"]))
		elif str(p["role"]) == "end" and str(p.get("to", "")) != "":
			ends.append("an end piece onto %s" % str(p["to"]))
	plan = {"type": "freeway", "points": pts, "parts": parts, "hit": dm["hit"]}
	var crew_days := sections * 38.0
	_show_plan("Freeway, %.1f miles in %d sections, raised %d m on piers.\n%d interchange%s with ramps. At the ends: %s.\n%s\nRoughly %d crew-working-days; with %d road crews, about %d months." % [
		length / 1609.0, sections, int(DECK), inter, "" if inter == 1 else "s", ", ".join(ends) if not ends.is_empty() else "end pieces",
		_describe_hits(dm["hit"]), int(crew_days), ROAD_CREWS, ceili(crew_days / ROAD_CREWS / 21.0)], dm["blocked_by"])


## Ramps where the route crosses a main road; an end piece at each end, and a temporary roadway
## if an end piece doesn't come down onto a road.
func _freeway_parts(pts: Array) -> Array:
	var parts: Array = []
	var total := 0.0
	var at := []  # distance along the route of each point
	for k in pts.size():
		at.append(total)
		if k < pts.size() - 1:
			total += (pts[k] as Vector2).distance_to(pts[k + 1])
	var crossings: Array = []
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		for r in s.state["roads"]:
			if str(r["kind"]) not in ["arterial", "boulevard", "highway"] or not s.is_open(r):
				continue
			var x: Variant = Geometry2D.segment_intersects_segment(a, b, Vector2(float(r["a"][0]), float(r["a"][1])), Vector2(float(r["b"][0]), float(r["b"][1])))
			if x == null:
				continue
			var along := float(at[k]) + a.distance_to(x as Vector2)
			if along < 200.0 or along > total - 200.0:
				continue
			var near := false
			for c in crossings:
				if absf(float(c["along"]) - along) < 260.0:
					near = true
			if not near:
				crossings.append({"p": x, "dir": (b - a).normalized(), "along": along, "road": str(r["name"]) if str(r["name"]) != "" else "a road"})
	for c in crossings:
		var p: Vector2 = c["p"]
		var d: Vector2 = c["dir"]
		var side := Vector2(-d.y, d.x)
		for sgn: float in [-1.0, 1.0]:
			for way: float in [-1.0, 1.0]:
				var off: Vector2 = side * sgn * (FWY_W / 2.0 + 3.5)
				parts.append({"role": "ramp", "a": p + d * way * 130.0 + off, "b": p + d * way * 16.0 + off, "w": 7.0, "top": "a", "to": c["road"]})
	for e in [0, 1]:
		var end_p: Vector2 = pts[0] if e == 0 else pts[-1]
		var nxt: Vector2 = pts[1] if e == 0 else pts[-2]
		var d := (end_p - nxt).normalized()
		var foot := end_p + d * 130.0
		var near := _nearest_road(foot)
		var part := {"role": "end", "a": end_p, "b": foot, "w": FWY_W, "top": "a", "to": ""}
		if near["dist"] < 16.0:
			part["to"] = near["name"]
			parts.append(part)
		else:
			parts.append(part)
			if near["dist"] < 900.0:
				parts.append({"role": "temporary", "a": foot, "b": near["p"], "w": 9.0, "to": near["name"]})
	return parts


func _nearest_road(p: Vector2) -> Dictionary:
	var best := {"dist": INF, "p": p, "name": ""}
	for r in s.state["roads"]:
		if str(r["kind"]) in ["rail"] or not s.is_open(r):
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, Vector2(float(r["a"][0]), float(r["a"][1])), Vector2(float(r["b"][0]), float(r["b"][1])))
		var dd := q.distance_to(p)
		if dd < float(best["dist"]):
			best = {"dist": dd, "p": q, "name": str(r["name"]) if str(r["name"]) != "" else "the street grid"}
	return best


func _show_plan(text: String, blocked_by: String) -> void:
	if blocked_by != "":
		text += "\nIt can't go this way: it runs through %s, which the town won't give up." % blocked_by
	_panel_text.text = text
	_ok_btn.disabled = blocked_by != ""
	_panel.visible = true
	_draw_ghost()


# ---------------------------------------------------------------- approving a plan

func _next_seq() -> int:
	var n := int(s.state["seq"])
	s.state["seq"] = n + 1
	return n


func approve() -> void:
	if plan.is_empty() or _ok_btn.disabled:
		return
	var seq := _next_seq()
	match str(plan["type"]):
		"road":
			var r: Dictionary = s._road(_road_name(str(plan["kind"])), str(plan["kind"]), plan["a"].x, plan["a"].y, plan["b"].x, plan["b"].y, float(plan["w"]))
			r["status"] = "building"
			r["stage"] = 0
			r["prog"] = 0.0
			r["seq"] = seq
			r["days"] = ROADS[str(plan["kind"])]["days"]
			_doom(plan["hit"], str(r["id"]))
			s._say("Approved. A road crew will survey it first; it opens when it's paved.")
		"zone":
			_lay_out_zone(str(plan["kind"]), plan["rect"], false, seq)
			s._say("Zoned. Its streets will be built first.")
		"freeway":
			_approve_freeway(seq)
	plan = {}
	points.clear()
	_panel.visible = false
	_ghost.mesh = null
	_works_dirty = true
	_assign()


func _road_name(kind: String) -> String:
	var names := ["Maple", "Elm", "Oak", "Sycamore", "Walnut", "Chestnut", "Birch", "Hickory", "Linden", "Poplar", "Juniper", "Laurel"]
	var n := int(s.state["seq"])
	var base: String = names[n % names.size()]
	return base + {"backroad": " Lane", "street": " Street", "boulevard": " Boulevard"}.get(kind, " Road")


func _approve_freeway(seq: int) -> void:
	var pts: Array = plan["points"]
	var fid := "fwy_%d" % seq
	var items: Array = []
	var order := 0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n := ceili(a.distance_to(b) / 96.0)
		for i in n:
			var p0 := a.lerp(b, float(i) / n)
			var p1 := a.lerp(b, float(i + 1) / n)
			items.append(_work(fid, "section", p0, p1, FWY_W, seq, order))
			order += 1
	for p in plan["parts"]:
		var it := _work(fid, str(p["role"]), p["a"], p["b"], float(p["w"]), seq, order)
		it["to"] = str(p.get("to", ""))
		items.append(it)
		order += 1
	# Each building in the way goes with the nearest piece of work.
	for b in plan["hit"]:
		var c := Vector2(float(b["x"]), float(b["z"]))
		var best: Dictionary = items[0]
		var bd := INF
		for it in items:
			var q := Geometry2D.get_closest_point_to_segment(c, _v(it["a"]), _v(it["b"]))
			if q.distance_to(c) < bd:
				bd = q.distance_to(c)
				best = it
		b["doomed"] = str(best["id"])
	s.state["freeways"].append({"id": fid, "points": pts.map(func(p): return [p.x, p.y]), "seq": seq, "name": "the Larkin Hollow Freeway" if (s.state["freeways"] as Array).is_empty() else "freeway %d" % ((s.state["freeways"] as Array).size() + 1)})
	s._say("The freeway is approved: %d pieces of work. Crews clear the way first; families in its path will be moved out and need new homes." % items.size())


func _work(fid: String, role: String, a: Vector2, b: Vector2, w: float, seq: int, order: int) -> Dictionary:
	var it := {"id": "w_%d_%d" % [seq, order], "fwy": fid, "role": role, "a": [a.x, a.y], "b": [b.x, b.y], "w": w,
		"stage": 0, "prog": 0.0, "seq": seq, "order": order}
	s.state["works"].append(it)
	s.mark_band(s.road_cells, a, b, w / 2.0 + 2.0, true)
	return it


func _doom(hit: Array, item_id: String) -> void:
	for b in hit:
		b["doomed"] = item_id


func _v(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Lays a zone out: its streets (built first) and its lots (planned, started as they're wanted).
func _lay_out_zone(kind: String, r: Rect2, dry: bool, seq := 0) -> Dictionary:
	var zid := "zone_%d" % seq
	var roads := 0
	var lots := 0
	var rows: Array = []
	var cells: Dictionary = s.road_cells.duplicate() if dry else s.road_cells
	var spacing := 64.0 if kind == "residential" else (72.0 if kind == "commercial" else 90.0)
	var z := snappedf(r.position.y + spacing / 2.0, 8.0)
	while z < r.end.y - 20.0:
		if not s._near_road_line(z, false, r.position.x, r.end.x, 30.0):
			rows.append(z)
		z += spacing
	var street_ids: Array = []
	for zz in rows:
		roads += 1
		if not dry:
			var rd: Dictionary = s._road(_road_name("street"), "street", r.position.x, zz, r.end.x, zz, 10.0)
			rd["status"] = "building"
			rd["stage"] = 0
			rd["prog"] = 0.0
			rd["seq"] = seq
			rd["days"] = ROADS["street"]["days"]
			street_ids.append(str(rd["id"]))
		else:
			s.mark_band(cells, Vector2(r.position.x, zz), Vector2(r.end.x, zz), 7.5, true)
	if r.size.x > 220.0:
		var x := snappedf(r.get_center().x, 8.0)
		if not s._near_road_line(x, true, r.position.y, r.end.y, 40.0):
			roads += 1
			if not dry:
				var rd2: Dictionary = s._road(_road_name("street"), "street", x, r.position.y, x, r.end.y, 10.0)
				rd2["status"] = "building"
				rd2["stage"] = 0
				rd2["prog"] = 0.0
				rd2["seq"] = seq
				rd2["days"] = ROADS["street"]["days"]
			else:
				s.mark_band(cells, Vector2(x, r.position.y), Vector2(x, r.end.y), 7.5, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 7 + r.position.y * 13)
	for i in rows.size():
		var zz: float = rows[i]
		for side: int in [-1, 1]:
			var xx := r.position.x + 6.0
			while xx < r.end.x - 10.0:
				var w := 0.0
				var d := 0.0
				var type := "ranch_house"
				var use := "house"
				match kind:
					"residential":
						type = ["ranch_house", "split_level", "cape_cod"][rng.randi() % 3]
						var fp: Array = s._house_type(type)["footprint"]
						w = float(fp[0]); d = float(fp[1])
					"commercial":
						use = "shop"; w = [12.0, 14.0, 16.0][rng.randi() % 3]; d = 18.0
					_:
						use = "warehouse"; w = 30.0; d = 20.0
				var c := Vector2(xx + w / 2.0, zz + side * (5.0 + (8.0 if use == "house" else 5.0) + d / 2.0))
				var ok: bool = _free_in(cells, c, w + 4.0, d + 4.0) and r.has_point(c)
				if ok:
					lots += 1
					if not dry:
						var rec: Dictionary = s._house_rec(type, c, Vector2(0, -side), -1, s.HOUSE_COLORS)
						rec["kind"] = "lot"
						rec["estate"] = zid
						rec["use"] = use
						rec["street"] = street_ids[i]
						rec["lot"] = lots
						rec["sell_days"] = rng.randf_range(6.0, 20.0)
						rec["seq"] = seq
						if use != "house":
							rec["w"] = w; rec["d"] = d; rec["h"] = 4.0 if use == "shop" else 8.0
							rec["col"] = (s.PALETTE["brick"] as Color).to_html(false) if use == "shop" else (s.PALETTE["corrugated_metal"] as Color).to_html(false)
							rec["col2"] = "b03030" if use == "shop" else "5a5d60"
						s._block(rec)
					else:
						s.mark_band(cells, c - Vector2(w / 2.0, 0), c + Vector2(w / 2.0, 0), d / 2.0, true)
					xx += w + (10.0 if use == "house" else 4.0)
				else:
					xx += 6.0
	if not dry:
		s.state["zones"].append({"id": zid, "kind": kind, "rect": [r.position.x, r.position.y, r.size.x, r.size.y], "seq": seq})
	return {"roads": roads, "lots": lots}


func _free_in(cells: Dictionary, c: Vector2, w: float, d: float) -> bool:
	for cj in range(floori((c.y - d / 2.0) / s.CELL), floori((c.y + d / 2.0) / s.CELL) + 1):
		for ci in range(floori((c.x - w / 2.0) / s.CELL), floori((c.x + w / 2.0) / s.CELL) + 1):
			var key := Vector2i(ci, cj)
			if cells.has(key) or s.blocked.has(key):
				return false
	return float(s.creek.distance_to_creek(c.x, c.y)) > maxf(w, d) / 2.0 + 12.0


# ---------------------------------------------------------------- the work itself

## Everything a road crew can work on, in the order it was approved.
func _road_jobs() -> Array:
	var jobs: Array = []
	for r in s.state["roads"]:
		if str(r.get("status", "open")) == "building":
			jobs.append(r)
	for it in s.state["works"]:
		if int(it["stage"]) < _last_stage(it):
			jobs.append(it)
	jobs.sort_custom(func(a, b): return [int(a.get("seq", 0)), int(a.get("order", 0))] < [int(b.get("seq", 0)), int(b.get("order", 0))])
	return jobs


func _last_stage(it: Dictionary) -> int:
	match str(it.get("role", "")):
		"section":
			return 6
		"temporary":
			return 3
		"ramp", "end":
			return 5
	return 4


func _days(it: Dictionary, stage: int) -> float:
	var length := _v(it["a"]).distance_to(_v(it["b"]))
	match str(it.get("role", "")):
		"section":
			return FWY_DAYS[stage]
		"ramp", "end":
			return RAMP_DAYS[stage] * maxf(1.0, length / 120.0)
		"temporary":
			return TEMP_DAYS[stage] * maxf(1.0, length / 100.0)
	return float((it["days"] as Array)[stage]) * maxf(1.0, length / 100.0)


func _by_id(id: String) -> Dictionary:
	for r in s.state["roads"]:
		if str(r["id"]) == id:
			return r
	for it in s.state["works"]:
		if str(it["id"]) == id:
			return it
	for b in s.state["buildings"]:
		if str(b["id"]) == id:
			return b
	return {}


func _assign() -> void:
	var taken := {}
	var jobs := _road_jobs()
	var ids := jobs.map(func(j): return str(j["id"]))
	for c in s.state["road_crews"]:
		if str(c["item"]) != "" and ids.has(str(c["item"])):
			taken[str(c["item"])] = true
		else:
			c["item"] = ""
	for c in s.state["road_crews"]:
		if str(c["item"]) != "":
			continue
		for j in jobs:
			if not taken.has(str(j["id"])):
				c["item"] = str(j["id"])
				taken[str(j["id"])] = true
				if not bool(c["arrived"]):
					c["arrived"] = true
					s.state["waiting"] = float(s.state["waiting"]) + ROAD_CREW_SIZE * 0.5
					s._say("A road crew comes to town: %d men, about %d families looking for houses." % [ROAD_CREW_SIZE, ROAD_CREW_SIZE / 2], true)
				break
	_assign_builders()


func _zone_lots() -> Array:
	return (s.state["buildings"] as Array).filter(func(b): return str(b["kind"]) == "lot" and b.has("estate"))


func _assign_builders() -> void:
	var lots := _zone_lots()
	var taken := {}
	for c in s.state["builders"]:
		var l := _by_id(str(c["item"]))
		if l.is_empty() or int(l["stage"]) >= 5:
			c["item"] = ""
		else:
			taken[str(c["item"])] = true
	var going := 0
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
				var street := _by_id(str(l.get("street", "")))
				if not street.is_empty() and str(street.get("status", "open")) != "open":
					continue
				# Houses are started only for families who are waiting; shops and warehouses as the town grows.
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


## Called by the scene for each half hour of game time.
func advance_step(minutes: float, working: bool) -> void:
	var changed := false
	if working:
		for c in s.state["road_crews"]:
			var it := _by_id(str(c["item"]))
			if it.is_empty():
				continue
			var st := int(it.get("stage", 0))
			if st == 0:
				st = 1
				it["stage"] = 1
				changed = true
			it["prog"] = float(it["prog"]) + minutes / (_days(it, st - 1) * 9.0 * 60.0)
			if float(it["prog"]) >= 1.0:
				it["prog"] = 0.0
				it["stage"] = st + 1
				changed = true
				if st == 1:
					_clear_for(it)
				if int(it["stage"]) >= _last_stage(it):
					_opened(it)
		for c in s.state["builders"]:
			var l := _by_id(str(c["item"]))
			if l.is_empty():
				continue
			var st2 := int(l["stage"])
			l["prog"] = float(l["prog"]) + minutes / (s.STAGE_DAYS[st2] * 9.0 * 60.0)
			if float(l["prog"]) >= 1.0:
				l["prog"] = 0.0
				l["stage"] = st2 + 1
				s._dirty[str(l["zone"])] = true
				changed = true
				if int(l["stage"]) == 5 and str(l["use"]) != "house":
					l["stage"] = 6
					var fams := 2.0 if str(l["use"]) == "shop" else 6.0
					s.state["waiting"] = float(s.state["waiting"]) + fams
					s._say("A new %s opens; its jobs bring %d families looking for houses." % [str(l["use"]), int(fams)], true)
	# Finished houses in the zones sell to families who are waiting.
	for l in _zone_lots():
		if int(l["stage"]) == 5 and str(l["use"]) == "house" and float(s.state["waiting"]) >= 1.0:
			l["prog"] = float(l["prog"]) + minutes / (float(l.get("sell_days", 10.0)) * 1440.0)
			if float(l["prog"]) >= 1.0:
				l["stage"] = 6
				l["prog"] = 0.0
				s.state["waiting"] = float(s.state["waiting"]) - 1.0
				s._dirty[str(l["zone"])] = true
				changed = true
	if changed:
		_works_dirty = true
		_assign()
	elif working and int(Time.get_ticks_msec() / 1000) % 2 == 0:
		_assign_builders()


## The first stage done: whatever was in the way comes down.
func _clear_for(it: Dictionary) -> void:
	var gone: Array = []
	var families := 0
	for b in s.state["buildings"]:
		if str(b.get("doomed", "")) == str(it["id"]):
			gone.append(b)
			if str(b["kind"]) == "house" or (str(b["kind"]) == "lot" and int(b["stage"]) == 6 and str(b.get("use", "house")) == "house"):
				families += 1
	for b in gone:
		(s.state["buildings"] as Array).erase(b)
		s._dirty[str(b["zone"])] = true
	if str(it.get("role", "")) != "" or str(it.get("kind", "")) in ROADS:
		s.state["cleared"].append([float(it["a"][0]), float(it["a"][1]), float(it["b"][0]), float(it["b"][1]), float(it["w"]) / 2.0 + (FWY_CLEAR - FWY_W / 2.0 if str(it.get("role", "")) == "section" else 4.0)])
	s.state["waiting"] = float(s.state["waiting"]) + families
	s._index_records()
	for w in s.state["works"]:
		s.mark_band(s.road_cells, _v(w["a"]), _v(w["b"]), float(w["w"]) / 2.0 + 2.0, true)
	s._build_trees()
	if not gone.is_empty():
		s._say("%d building%s taken down%s." % [gone.size(), "" if gone.size() == 1 else "s", (", %d famil%s moved out and looking for homes" % [families, "y" if families == 1 else "ies"]) if families > 0 else ""], true)


func _opened(it: Dictionary) -> void:
	if it.has("kind") and str(it["kind"]) in ROADS:
		it["status"] = "open"
		it.erase("stage")
		it.erase("prog")
		s._build_static()
		s._build_graph()
		s._say("%s is open." % str(it["name"]), true)
	elif str(it.get("role", "")) == "temporary":
		s._say("A temporary roadway is open: the freeway's end now reaches %s." % str(it.get("to", "the grid")), true)
	# A road out of town brings people who want to live here and drive to work elsewhere.
	var draw := {"section": 1.5, "ramp": 2.0, "end": 3.0}.get(str(it.get("role", "")), 0.0) as float
	if draw > 0.0:
		s.state["waiting"] = float(s.state["waiting"]) + draw


# ---------------------------------------------------------------- drawing the works and the plan

func frame(delta: float, running: bool) -> void:
	_works_t -= delta
	if _works_dirty and _works_t <= 0.0:
		_works_dirty = false
		_works_t = 0.5
		_draw_works()
	_place_crews()
	if running:
		_move_fwy_cars(delta)


func _deck_y(p: Vector2) -> float:
	return float(s.ground(p.x, p.y)) + DECK


func _draw_works() -> void:
	if _works:
		_works.queue_free()
	_works = Node3D.new()
	_works.name = "Works"
	add_child(_works)
	var bt := Batch.new()
	var glow := Batch.new()
	for r in s.state["roads"]:
		if str(r.get("status", "open")) == "building":
			_draw_road_work(bt, r)
	for it in s.state["works"]:
		match str(it["role"]):
			"section":
				_draw_section(bt, glow, it)
			"ramp", "end":
				_draw_ramp(bt, it)
			"temporary":
				_draw_temporary(bt, it)
	for z in s.state["zones"]:
		var r := Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
		var col: Color = ZONES[str(z["kind"])]["color"]
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			var a: Vector2 = corners[k]
			var b: Vector2 = corners[(k + 1) % 4]
			var n := int(a.distance_to(b) / 12.0)
			for i in n:
				var p := a.lerp(b, (i + 0.5) / n)
				bt.box(Vector3(p.x, s.ground(p.x, p.y), p.y), Vector3(0.25, 1.4, 0.25), 0.0, col)
	_works.add_child(bt.commit(s._mat, "Works"))
	_works.add_child(glow.commit(s._glow_mat, "WorkLights"))


func _strip(bt: Batch, a: Vector2, b: Vector2, w: float, col: Color, y_of: Callable, lift := 0.15, from := 0.0, to := 1.0) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var side := Vector2(-dir.y, dir.x)
	var t := from * length
	while t < to * length - 0.01:
		var e := minf(t + 8.0, to * length)
		var p0 := a + dir * t
		var p1 := a + dir * e
		var y0: float = y_of.call(p0, t / length) + lift
		var y1: float = y_of.call(p1, e / length) + lift
		var l0 := p0 - side * w / 2.0
		var r0 := p0 + side * w / 2.0
		var l1 := p1 - side * w / 2.0
		var r1 := p1 + side * w / 2.0
		bt.quad(Vector3(l0.x, y0, l0.y), Vector3(r0.x, y0, r0.y), Vector3(r1.x, y1, r1.y), Vector3(l1.x, y1, l1.y), Vector3.UP, col)
		t = e


func _on_ground(p: Vector2, _f: float) -> float:
	return float(s.ground(p.x, p.y))


func _stakes(bt: Batch, a: Vector2, b: Vector2, half: float) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var side := Vector2(-dir.y, dir.x)
	var t := 0.0
	while t <= length:
		for sgn: float in [-1.0, 1.0]:
			var p: Vector2 = a + dir * t + side * sgn * half
			bt.box(Vector3(p.x, s.ground(p.x, p.y), p.y), Vector3(0.12, 1.1, 0.12), 0.0, Color(0.95, 0.45, 0.1))
		t += 10.0


const CLAY := Color(0.62, 0.45, 0.32)
const CONCRETE := Color(0.74, 0.73, 0.7)
const ASPHALT := Color(0.24, 0.24, 0.25)


func _draw_road_work(bt: Batch, r: Dictionary) -> void:
	var a := _v(r["a"])
	var b := _v(r["b"])
	var w := float(r["w"])
	var st := int(r.get("stage", 0))
	var f := float(r.get("prog", 0.0))
	if st == 0:
		_stakes(bt, a, b, w / 2.0)
		return
	_stakes(bt, a, b, w / 2.0 + 1.0)
	if st == 1:
		_strip(bt, a, b, w, CLAY, _on_ground, 0.1, 0.0, f)
		return
	_strip(bt, a, b, w + 2.0, CLAY, _on_ground, 0.1)
	if st == 3:
		_strip(bt, a, b, w, ASPHALT, _on_ground, 0.16, 0.0, f)


func _draw_section(bt: Batch, glow: Batch, it: Dictionary) -> void:
	var a := _v(it["a"])
	var b := _v(it["b"])
	var st := int(it["stage"])
	var f := float(it["prog"])
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var side := Vector2(-dir.y, dir.x)
	var yaw := atan2(dir.x, dir.y)
	if st <= 1:
		_stakes(bt, a, b, FWY_CLEAR)
		if st == 0:
			return
	if st >= 2 and st < 6:
		_strip(bt, a, b, FWY_CLEAR * 2.0, CLAY, _on_ground, 0.1, 0.0, f if st == 2 else 1.0)
	if st >= 3:
		var n := maxi(1, int(length / 24.0))
		var built := n if st > 3 else int(n * f + 0.999)
		for i in built:
			var p := a + dir * (length * (i + 0.5) / n)
			var gy: float = s.ground(p.x, p.y)
			var hgt := DECK - 1.2
			if st == 3 and i == built - 1:
				hgt *= clampf(n * f - i, 0.2, 1.0)
			for sgn: float in [-1.0, 1.0]:
				var q: Vector2 = p + side * sgn * 8.0
				bt.box(Vector3(q.x, gy - 0.5, q.y), Vector3(1.6, hgt + 0.5, 1.6), yaw, CONCRETE)
			if st > 3 or i < built - 1:
				bt.box_b(Vector3(p.x, gy + DECK - 1.6, p.y), Vector3(20.0, 0.9, 1.8), Basis(Vector3.UP, yaw), CONCRETE)
	if st >= 4:
		var to := f if st == 4 else 1.0
		var t := 0.0
		while t < to * length - 0.01:
			var e := minf(t + 8.0, to * length)
			var mid := a + dir * ((t + e) / 2.0)
			var y := _deck_y(mid) - 0.6
			bt.box_b(Vector3(mid.x, y, mid.y), Vector3(FWY_W, 1.2, e - t + 0.05), Basis(Vector3.UP, yaw), CONCRETE.darkened(0.05))
			if st >= 5:
				for sgn: float in [-1.0, 1.0]:
					var q: Vector2 = mid + side * sgn * (FWY_W / 2.0 - 0.3)
					bt.box_b(Vector3(q.x, y + 1.0, q.y), Vector3(0.5, 0.9, e - t + 0.05), Basis(Vector3.UP, yaw), CONCRETE)
			t = e
	if st >= 5:
		var to2 := f if st == 5 else 1.0
		var deck_top := func(p: Vector2, _ff: float) -> float: return _deck_y(p)
		_strip(bt, a, b, FWY_W - 1.2, ASPHALT, deck_top, 0.15, 0.0, to2)
		if st == 6:
			_strip(bt, a, b, 1.2, CONCRETE, deck_top, 0.5)  # the median barrier
			var t2 := 0.0
			while t2 < length:
				for lane: float in [-10.5, -6.5, 6.5, 10.5]:
					var p0: Vector2 = a + dir * t2 + side * lane
					var p1: Vector2 = a + dir * minf(t2 + 4.0, length) + side * lane
					var y0 := _deck_y(p0) + 0.3
					var y1 := _deck_y(p1) + 0.3
					bt.quad(Vector3(p0.x - side.x * 0.1, y0, p0.y - side.y * 0.1), Vector3(p0.x + side.x * 0.1, y0, p0.y + side.y * 0.1),
						Vector3(p1.x + side.x * 0.1, y1, p1.y + side.y * 0.1), Vector3(p1.x - side.x * 0.1, y1, p1.y - side.y * 0.1), Vector3.UP, Color(0.92, 0.92, 0.9))
				t2 += 12.0
			var lp := a + dir * (length / 2.0)
			var ly := _deck_y(lp)
			bt.box(Vector3(lp.x, ly, lp.y), Vector3(0.25, 9.0, 0.25), 0.0, Color(0.5, 0.52, 0.55))
			glow.box(Vector3(lp.x, ly + 9.0, lp.y), Vector3(0.7, 0.3, 0.7), 0.0, Color(1.0, 0.9, 0.65))


## A ramp or an end piece: from the deck at one end down to the ground at the other, on fill.
func _draw_ramp(bt: Batch, it: Dictionary) -> void:
	var a := _v(it["a"])
	var b := _v(it["b"])
	var w := float(it["w"])
	var st := int(it["stage"])
	var f := float(it["prog"])
	var slope := func(p: Vector2, frac: float) -> float: return float(s.ground(p.x, p.y)) + DECK * (1.0 - frac)
	if st <= 1:
		_stakes(bt, a, b, w / 2.0 + 2.0)
		if st == 0:
			return
	if st >= 2:
		_strip(bt, a, b, w + 4.0, CLAY, _on_ground, 0.1, 0.0, f if st == 2 else 1.0)
	if st >= 3:
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(length, 0.01)
		var yaw := atan2(dir.x, dir.y)
		var to := f if st == 3 else 1.0
		var t := 0.0
		while t < to * length - 0.01:
			var e := minf(t + 8.0, to * length)
			var mid := a + dir * ((t + e) / 2.0)
			var gy: float = s.ground(mid.x, mid.y)
			var top: float = slope.call(mid, ((t + e) / 2.0) / length)
			if top - gy > 0.3:
				bt.box_b(Vector3(mid.x, (gy + top) / 2.0 - 0.3, mid.y), Vector3(w + 1.0, top - gy + 0.6, e - t + 0.05), Basis(Vector3.UP, yaw), CONCRETE if str(it["role"]) == "ramp" else Color(0.55, 0.5, 0.4))
			t = e
	if st >= 4:
		_strip(bt, a, b, w, ASPHALT, slope, 0.35, 0.0, f if st == 4 else 1.0)


func _draw_temporary(bt: Batch, it: Dictionary) -> void:
	var a := _v(it["a"])
	var b := _v(it["b"])
	var st := int(it["stage"])
	var f := float(it["prog"])
	if st <= 1:
		_stakes(bt, a, b, 5.5)
		if st == 0:
			return
	_strip(bt, a, b, 10.0, CLAY if st == 2 else Color(0.7, 0.62, 0.45), _on_ground, 0.12, 0.0, f if st == 2 else 1.0)
	if st == 3:
		# Striped barrels along a roadway that's only here until something better is built.
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(length, 0.01)
		var side := Vector2(-dir.y, dir.x)
		var t := 0.0
		while t < length:
			for sgn: float in [-1.0, 1.0]:
				var p: Vector2 = a + dir * t + side * sgn * 5.8
				var gy: float = s.ground(p.x, p.y)
				bt.prism(Vector3(p.x, gy, p.y), 0.35, 0.5, 6, Color(0.95, 0.45, 0.1))
				bt.prism(Vector3(p.x, gy + 0.5, p.y), 0.35, 0.3, 6, Color(0.95, 0.95, 0.95))
			t += 14.0


func _draw_ghost() -> void:
	var bt := Batch.new()
	var good := Color(0.3, 0.8, 1.0, 0.45)
	var bad := Color(1.0, 0.2, 0.15, 0.55)
	var pts: Array = points.duplicate()
	if plan.is_empty() and tool != "":
		var m := pick()
		if m.x != INF:
			var mp := Vector2(m.x, m.z)
			if tool in ROADS and not points.is_empty():
				mp = _axis_end(points[0], mp)
			elif tool in ZONES or tool in ROADS:
				mp = _snap(mp)
			pts.append(mp)
	var lift := func(p: Vector2, _f: float) -> float: return float(s.ground(p.x, p.y)) + 0.4
	if tool in ZONES and pts.size() >= 2:
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
		var col: Color = ZONES[tool]["color"]
		col.a = 0.35
		var z := r.position.y
		while z < r.end.y:
			_strip(bt, Vector2(r.position.x, z), Vector2(r.end.x, z), 0.1, col, lift)
			_strip(bt, Vector2(r.position.x, z + 4.0), Vector2(r.end.x, z + 4.0), 8.0, col, lift)
			z += 8.0
	else:
		var w := FWY_CLEAR * 2.0 if tool == "freeway" else (float(ROADS[tool]["w"]) if tool in ROADS else 10.0)
		for k in pts.size() - 1:
			_strip(bt, pts[k], pts[k + 1], w, good, lift)
		for p in pts:
			bt.prism(Vector3(p.x, s.ground(p.x, p.y), p.y), 1.5, 4.0, 8, Color(1, 1, 1, 0.8))
	if not plan.is_empty():
		for b in plan.get("hit", []):
			bt.box(Vector3(float(b["x"]), s.ground(float(b["x"]), float(b["z"])) - 0.2, float(b["z"])), Vector3(float(b["w"]) + 1.0, float(b["h"]) + 4.0, float(b["d"]) + 1.0), float(b["yaw"]), bad)
		for p in plan.get("parts", []):
			_strip(bt, p["a"], p["b"], float(p["w"]), Color(1.0, 0.85, 0.3, 0.5) if str(p["role"]) != "temporary" else Color(0.9, 0.6, 0.3, 0.5), lift)
	var mi: MeshInstance3D = bt.commit(_ghost_mat, "g")
	_ghost.mesh = mi.mesh
	mi.free()


# ---------------------------------------------------------------- crews and freeway traffic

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
		var mach := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 2.6, 5.0)
		mach.mesh = bm
		mach.material_override = machine_mat
		root.add_child(mach)
		_crew_nodes.append({"men": men, "machine": mach})
	for k in BUILDER_CREWS:
		var men2: Array = []
		for m in BUILDER_SIZE:
			var p2: Node3D = s._person(Color(0.3, 0.38, 0.55), Color(0.3, 0.2, 0.12))
			root.add_child(p2)
			men2.append(p2)
		_builder_nodes.append({"men": men2})


func _place_crews() -> void:
	var on: bool = s.working_hours()
	var t := Time.get_ticks_msec() / 1000.0
	var crews: Array = s.state["road_crews"]
	for k in _crew_nodes.size():
		var it := _by_id(str(crews[k]["item"])) if k < crews.size() else {}
		var show := on and not it.is_empty()
		var nd: Dictionary = _crew_nodes[k]
		(nd["machine"] as Node3D).visible = show
		for m in (nd["men"] as Array).size():
			(nd["men"][m] as Node3D).visible = show
		if not show:
			continue
		var a := _v(it["a"])
		var b := _v(it["b"])
		var st := int(it.get("stage", 1))
		var f := clampf(float(it.get("prog", 0.0)), 0.05, 0.95)
		var at := a.lerp(b, f)
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		for m in (nd["men"] as Array).size():
			var p := at + dir * (m % 4 - 1.5) * 3.0 + side * (m / 4 * 6.0 - 3.0)
			var man: Node3D = nd["men"][m]
			man.position = Vector3(p.x, s.ground(p.x, p.y), p.y)
			man.rotation.y = t * 0.4 + m
		var mach: MeshInstance3D = nd["machine"]
		var mp := at + side * 12.0
		mach.position = Vector3(mp.x, float(s.ground(mp.x, mp.y)) + 1.3, mp.y)
		mach.rotation.y = atan2(dir.x, dir.y) + sin(t * 0.5) * 0.2
		# A tall crane for the piers and deck, low machines for the ground work.
		mach.scale = Vector3(0.6, 6.0, 0.6) if str(it.get("role", "")) == "section" and st in [3, 4] else Vector3.ONE
		if mach.scale.y > 1.0:
			mach.position.y = float(s.ground(mp.x, mp.y)) + 7.8
	var builders: Array = s.state["builders"]
	for k in _builder_nodes.size():
		var l := _by_id(str(builders[k]["item"])) if k < builders.size() else {}
		var show2 := on and not l.is_empty()
		for m in (_builder_nodes[k]["men"] as Array).size():
			var man2: Node3D = _builder_nodes[k]["men"][m]
			man2.visible = show2
			if show2:
				var bs := Basis(Vector3.UP, float(l["yaw"]))
				var p3 := Vector3(float(l["x"]), 0, float(l["z"])) + bs * Vector3(-float(l["w"]) / 2.0 + m * float(l["w"]) / 3.0, 0, -1.5 + (m % 2) * 3.0)
				man2.position = Vector3(p3.x, s.ground(p3.x, p3.z), p3.z)
				man2.rotation.y = t * 0.3 + m


func _open_route(fwy: Dictionary) -> Array:
	var secs: Array = []
	for it in s.state["works"]:
		if str(it["fwy"]) == str(fwy["id"]) and str(it["role"]) == "section":
			secs.append(it)
	secs.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	return secs


func _move_fwy_cars(delta: float) -> void:
	var want := 0
	var routes: Array = []
	for fwy in s.state["freeways"]:
		var secs := _open_route(fwy)
		var open := secs.filter(func(it): return int(it["stage"]) >= 6)
		if open.size() >= 2:
			routes.append(secs)
			want += open.size() * 2
	while _fwy_cars.size() < mini(want, 60):
		var node: Node3D = s._car_node(s.CAR_COLORS.values()[randi() % 12])
		add_child(node)
		_fwy_cars.append({"node": node, "route": randi() % maxi(1, routes.size()), "i": 0, "t": randf(), "dir": 1.0 if randf() < 0.5 else -1.0, "v": randf_range(18.0, 25.0), "placed": false})
	for c in _fwy_cars:
		var node: Node3D = c["node"]
		if routes.is_empty():
			node.visible = false
			continue
		var secs: Array = routes[int(c["route"]) % routes.size()]
		if not bool(c["placed"]):
			var opened: Array = []
			for i in secs.size():
				if int(secs[i]["stage"]) >= 6:
					opened.append(i)
			c["i"] = opened[randi() % opened.size()]
			c["placed"] = true
		var it: Dictionary = secs[int(c["i"])]
		var a := _v(it["a"])
		var b := _v(it["b"])
		var length := maxf(a.distance_to(b), 1.0)
		c["t"] = float(c["t"]) + float(c["dir"]) * float(c["v"]) * delta / length
		if float(c["t"]) > 1.0 or float(c["t"]) < 0.0:
			var ni := int(c["i"]) + (1 if float(c["t"]) > 1.0 else -1)
			if ni < 0 or ni >= secs.size() or int(secs[ni]["stage"]) < 6:
				c["dir"] = -float(c["dir"])
				c["t"] = clampf(float(c["t"]), 0.0, 1.0)
			else:
				c["i"] = ni
				c["t"] = 0.0 if float(c["t"]) > 1.0 else 1.0
			continue
		var dir := (b - a) / length * float(c["dir"])
		var side := Vector2(-dir.y, dir.x)
		var p := a.lerp(b, float(c["t"])) + side * 8.5
		node.visible = true
		node.position = Vector3(p.x, _deck_y(p) + 0.15, p.y)
		node.rotation.y = atan2(-dir.x, -dir.y)


func status_line() -> String:
	var going := 0
	var lived := 0
	for l in _zone_lots():
		if str(l["use"]) == "house":
			if int(l["stage"]) == 6:
				lived += 1
			elif int(l["stage"]) >= 0:
				going += 1
	var road_jobs := _road_jobs().size()
	var busy := (s.state["road_crews"] as Array).filter(func(c): return str(c["item"]) != "").size()
	var fw := ""
	for fwy in s.state["freeways"]:
		var secs := _open_route(fwy)
		var open := secs.filter(func(it): return int(it["stage"]) >= 6).size()
		fw = "Freeway: %d of %d sections open · " % [open, secs.size()]
	return "%sRoad work: %d jobs, %d crews on them\nFamilies looking for a home: %d · Your zones: %d houses lived in, %d going up" % [
		fw, road_jobs, busy, int(float(s.state["waiting"])), lived, going]
