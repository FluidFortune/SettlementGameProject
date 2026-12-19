extends Node
## Taking down, renovating and rebuilding the town's buildings one at a time, and putting up new ones on open
## ground beside a road (the owner, 19 Dec: "let's give building tools to both, just start building out").
## The road, zone, freeway and monorail tools are in larkin_build.gd and larkin_monorail.gd; these are on the
## same bar, and go the same way: a plan is shown and approved, then a crew does the work in stages, in
## working hours.
##   taking down:  being emptied -> being taken down -> being cleared   (a wrecking crew; families move out)
##   renovating:   scaffolding going up -> being renovated -> scaffolding coming down   (a renovation crew)
##   rebuilding:   taken down as above, then a new lot that the town's builders build as they build a zone's
## Putting up a house, a shop or a warehouse makes a lot beside the nearest road for the builders, the same way.
## The courthouse (the clock stopped at 10:04) and the Hale cabin are the town's, and stay as they are.

const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")
const TOOLS := ["take_down", "renovate", "rebuild", "place_house", "place_shop", "place_warehouse"]
const LABELS := {"take_down": "Take down", "renovate": "Renovate", "rebuild": "Rebuild", "place_house": "Put up a house",
	"place_shop": "Put up a shop", "place_warehouse": "Put up a warehouse"}
const WRECK_CREWS := 2
const RENO_CREWS := 2
const WORK_DAY := 540.0  # minutes: 7 am to 4 pm
const HOUSES := ["ranch_house", "split_level", "cape_cod", "bungalow", "two_storey_farmhouse"]
const SHOP := {"w": 14.0, "d": 18.0, "h": 4.0}
const WAREHOUSE := {"w": 30.0, "d": 20.0, "h": 8.0}
const FENCE := Color(0.95, 0.55, 0.12)
const PICK := Color(1.0, 0.85, 0.3, 0.45)

var s  # the scene (larkin.gd)
var targets: Array[String] = []
var spec := {}
var _choices: VBoxContainer
var _site: Node3D
var _site_stale := true
var _tick := 0.0


func setup() -> void:
	for key in ["wrecking", "renovations"]:
		if not s.state.has(key):
			s.state[key] = []
	_site = Node3D.new()
	_site.name = "WorksSites"
	add_child(_site)


func handles(t: String) -> bool:
	return t in TOOLS


func picked(t: String) -> void:
	targets.clear()
	spec = {}
	match t:
		"take_down":
			s._say("Take down: click a building (shift-click for more). The families in it will need new homes.")
		"renovate":
			s._say("Renovate: click a house, a shop or a business. Choose its colours and whether it gets another storey.")
		"rebuild":
			s._say("Rebuild: click a building to take down and replace with something new on its lot.")
		_:
			s._say("%s: click beside a road, on open ground. The builders put it up as they do a zone's lots." % str(LABELS[t]))


func dropped() -> void:
	targets.clear()
	spec = {}
	_clear_choices()


func _clear_choices() -> void:
	if _choices != null:
		for c in _choices.get_children():
			c.queue_free()


func _choice_box() -> VBoxContainer:
	if _choices == null:
		_choices = VBoxContainer.new()
		var box: VBoxContainer = s.build._panel.get_child(0)
		box.add_child(_choices)
		box.move_child(_choices, 1)
	return _choices


func _row(label: String, value: String, change: Callable) -> void:
	var row := HBoxContainer.new()
	_choice_box().add_child(row)
	var l := Label.new()
	l.text = label + ":"
	l.custom_minimum_size = Vector2(110, 0)
	row.add_child(l)
	s._button(row, "◀", change.bind(-1))
	var v := Label.new()
	v.text = value
	v.custom_minimum_size = Vector2(220, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(v)
	s._button(row, "▶", change.bind(1))


# ---------------------------------------------------------------- picking

## The building standing at a point, or {}.
func building_at(p: Vector2) -> Dictionary:
	var bid: Variant = s.blocked.get(Vector2i(floori(p.x / s.CELL), floori(p.y / s.CELL)))
	if bid == null:
		return {}
	var b: Dictionary = s.rec(str(bid))
	if b.is_empty() or str(b.get("kind", "")) == "tree":
		return {}
	# The cells hold the building's box; a click must be on the building itself.
	var local := (p - Vector2(float(b["x"]), float(b["z"]))).rotated(float(b["yaw"]))
	if absf(local.x) > float(b["w"]) / 2.0 + 2.0 or absf(local.y) > float(b["d"]) / 2.0 + 2.0:
		return {}
	return b


func name_of(b: Dictionary) -> String:
	var nm := str(b.get("name", ""))
	if nm != "":
		return nm
	match str(b["kind"]):
		"house":
			return "a %s" % str(b["type"]).replace("_", " ")
		"lot":
			var use := str(b.get("use", "house"))
			return ("a new %s" % str(b["type"]).replace("_", " ")) if use == "house" else "a new %s" % use
		"shop":
			return "a shop"
	return "a %s" % str(b["type"]).replace("_", " ")


func _busy(bid: String) -> bool:
	for list in [s.state["wrecking"], s.state["renovations"]]:
		for j in list:
			if (j["targets"] as Array).has(bid):
				return true
	return false


func _lived(b: Dictionary) -> bool:
	var kind := str(b["kind"])
	return int(b.get("stage", 6)) == 6 and (kind == "house" or (kind == "lot" and str(b.get("use", "house")) == "house"))


func click(t: String, p: Vector2, _twice := false) -> void:
	if t.begins_with("place_"):
		_plan_place(t, p)
		return
	var b := building_at(p)
	if b.is_empty():
		s._say("There's no building there.")
		return
	var bid := str(b["id"])
	if str(b["type"]) in s.build.PROTECTED:
		s._say("%s is the town's, and stays as it is." % name_of(b).capitalize())
		return
	if _busy(bid) or b.has("doomed"):
		s._say("%s is already being worked on." % name_of(b).capitalize())
		return
	if int(b.get("stage", 6)) < 5:
		s._say("That's still being built.")
		return
	if t == "take_down" and Input.is_key_pressed(KEY_SHIFT) and not targets.is_empty():
		if targets.has(bid):
			targets.erase(bid)
		else:
			targets.append(bid)
	else:
		targets = [bid]
	match t:
		"take_down":
			_plan_take_down()
		"renovate":
			spec = {"col": -1, "roof": -1, "storey": false}
			_plan_renovate()
		"rebuild":
			spec = {"type": 0 if str(b["kind"]) in ["house", "lot"] and str(b.get("use", "house")) == "house" else HOUSES.size()}
			_plan_rebuild()


# ---------------------------------------------------------------- plans

func _plan_take_down() -> void:
	_clear_choices()
	var hit: Array = []
	var families := 0
	var names: Array[String] = []
	for bid in targets:
		var b: Dictionary = s.rec(bid)
		hit.append(b)
		if _lived(b):
			families += 1
		names.append(name_of(b))
	var days := _wreck_days(hit)
	s.build.plan = {"type": "works_take_down", "targets": targets.duplicate(), "hit": hit, "days": days}
	s.build.show_plan("Take down %s.%s A wrecking crew empties it, takes it down and clears the ground: about %d working days. The lot is left open." % [
		", ".join(names) if names.size() <= 4 else "%d buildings" % names.size(),
		(" %d famil%s move%s out and look%s for new homes in town." % [families, "y" if families == 1 else "ies", "s" if families == 1 else "", "s" if families == 1 else ""]) if families > 0 else "",
		int(ceil(_sum(days)))], "")


func _wreck_days(hit: Array) -> Array:
	var size := 0.0
	for b in hit:
		size += float(b["w"]) * float(b["d"]) * maxf(float(b["h"]), 3.0)
	return [["being emptied", 1.0], ["being taken down", clampf(size / 900.0, 1.0, 20.0)], ["being cleared", clampf(size / 2000.0, 1.0, 6.0)]]


func _sum(days: Array) -> float:
	var t := 0.0
	for d in days:
		t += float(d[1])
	return t


func _palette() -> Array:
	return (s.HOUSE_COLORS as Array) + (s.OLD_HOUSE_COLORS as Array)


func _plan_renovate() -> void:
	var b: Dictionary = s.rec(targets[0])
	var cols := _palette()
	var roofs: Array = s.ROOF_COLORS
	var col_name := "as it is" if int(spec["col"]) < 0 else "#%s" % (cols[int(spec["col"])] as Color).to_html(false)
	_clear_choices()
	_row("Walls", col_name, func(d: int): spec["col"] = posmod(int(spec["col"]) + d, cols.size()); _plan_renovate())
	_row("Roof", "as it is" if int(spec["roof"]) < 0 else "#%s" % (roofs[int(spec["roof"])] as Color).to_html(false),
		func(d: int): spec["roof"] = posmod(int(spec["roof"]) + d, roofs.size()); _plan_renovate())
	_row("Another storey", "yes" if bool(spec["storey"]) else "no", func(_d: int): spec["storey"] = not bool(spec["storey"]); _plan_renovate())
	var days := [["scaffolding going up", 1.0], ["being renovated", 4.0 + (8.0 if bool(spec["storey"]) else 0.0) + float(b["w"]) * float(b["d"]) / 200.0],
		["scaffolding coming down", 1.0]]
	s.build.plan = {"type": "works_renovate", "targets": targets.duplicate(), "spec": spec.duplicate(), "days": days}
	s.build.show_plan("Renovate %s: %s%s%s. A renovation crew, about %d working days; %s." % [name_of(b),
		"new paint" if int(spec["col"]) >= 0 else "the paint as it is", ", a new roof" if int(spec["roof"]) >= 0 else "",
		", another storey" if bool(spec["storey"]) else "", int(ceil(_sum(days))),
		"the family stays in while the work goes on" if _lived(b) else "it stays open"], "")
	s.build._ghost_stale = true


## What can go up in a building's place: the house types, a shop, a warehouse.
func _rebuild_types() -> Array:
	return HOUSES + ["shop", "warehouse"]


func _plan_rebuild() -> void:
	var b: Dictionary = s.rec(targets[0])
	var types := _rebuild_types()
	var t: String = types[int(spec["type"])]
	_clear_choices()
	_row("In its place", t.replace("_", " "), func(d: int): spec["type"] = posmod(int(spec["type"]) + d, types.size()); _plan_rebuild())
	var lot := _new_lot(t, Vector2(float(b["x"]), float(b["z"])), float(b["yaw"]), str(b["id"]))
	var hit: Array = [b]
	var days := _wreck_days(hit)
	var why := "" if not lot.is_empty() else "doesn't fit"
	s.build.plan = {"type": "works_rebuild", "targets": targets.duplicate(), "hit": hit, "days": days, "lot": lot, "new": t}
	s.build.show_plan("Rebuild: take down %s and put up %s on its lot.%s A wrecking crew first (about %d working days); then the town's builders, as they build a zone's lots%s.%s" % [
		name_of(b), ("a " + t.replace("_", " ")) if t != "warehouse" else "a warehouse",
		" The family moves out meanwhile." if _lived(b) else "", int(ceil(_sum(days))),
		" (a house is started once a family is waiting for one)" if t in HOUSES else "",
		"" if why == "" else "\nA %s is too big for this lot: it would run into its neighbours or the road. Pick something smaller." % t.replace("_", " ")], "")
	if why != "":
		s.build._ok_btn.disabled = true
	s.build._ghost_stale = true


## A new lot's record (not yet added): a building of a type at a place, facing the way `yaw` says; {} if it
## doesn't fit (other than over the building `except`, which will be gone).
func _new_lot(t: String, c: Vector2, yaw: float, except := "") -> Dictionary:
	var w := 0.0
	var d := 0.0
	if t in HOUSES:
		var fp: Array = s._house_type(t)["footprint"]
		w = float(fp[0])
		d = float(fp[1])
	else:
		var size: Dictionary = SHOP if t == "shop" else WAREHOUSE
		w = float(size["w"])
		d = float(size["d"])
	var ext: Vector2 = s._extent(w, d, yaw)
	for cj in range(floori((c.y - ext.y - 1.0) / s.CELL), floori((c.y + ext.y + 1.0) / s.CELL) + 1):
		for ci in range(floori((c.x - ext.x - 1.0) / s.CELL), floori((c.x + ext.x + 1.0) / s.CELL) + 1):
			var cell := Vector2i(ci, cj)
			if s.road_cells.has(cell):
				return {}
			if s.blocked.has(cell) and str(s.blocked[cell]) != except:
				return {}
	return {"type": t, "x": c.x, "z": c.y, "yaw": yaw, "w": w, "d": d}


## Putting up a house, a shop or a warehouse on open ground: on the side of the nearest road the click is on,
## its front to the road.
func _plan_place(t: String, p: Vector2) -> void:
	_clear_choices()
	var road: Dictionary = s.build.nearest_road(p)
	if float(road["dist"]) > 60.0:
		s._say("Too far from a road: put it beside one, so it can be reached.")
		return
	var kind := t.trim_prefix("place_")
	var type := kind
	if kind == "house":
		type = HOUSES[int(absf(p.x * 7.0 + p.y * 3.0)) % 3]  # the new kinds: a ranch house, a split-level, a Cape Cod
	var at: Vector2 = road["p"]
	var front := (at - p).normalized() if at.distance_to(p) > 0.5 else Vector2(0, 1)  # from the lot toward the road
	var near_r: Dictionary = s.rec(str(road["id"]))
	var half := float(near_r.get("w", 10.0)) / 2.0 + 4.5
	var depth := 0.0
	if type in HOUSES:
		depth = float((s._house_type(type)["footprint"] as Array)[1])
	else:
		depth = float((SHOP if type == "shop" else WAREHOUSE)["d"])
	var c := at - front * (half + depth / 2.0 + 3.0)
	var yaw := atan2(front.x, front.y)
	var lot := _new_lot(type, c, yaw)
	var where := str(road["name"])
	s.build.plan = {"type": "works_place", "lot": lot, "new": type, "use": kind, "road": str(road["id"])}
	if lot.is_empty():
		s.build.show_plan("There's no room for a %s there on %s." % [type.replace("_", " "), where], "")
		s.build._ok_btn.disabled = true
		return
	s.build.show_plan("Put up %s on %s. The town's builders build it as they do a zone's lots%s." % [
		("a " + type.replace("_", " ")) if kind == "house" else "a " + kind, where,
		": a house is started once a family is waiting for one" if kind == "house" else "; its jobs bring families who'll want houses"], "")
	s.build._ghost_stale = true


# ---------------------------------------------------------------- approving

func approve(plan: Dictionary, seq: int) -> void:
	match str(plan["type"]):
		"works_take_down", "works_rebuild":
			var job := {"id": "w%d" % seq, "seq": seq, "kind": str(plan["type"]).trim_prefix("works_"), "targets": plan["targets"], "days": plan["days"],
				"stage": 0, "prog": 0.0, "crew": false}
			if plan.has("lot"):
				job["lot"] = plan["lot"]
			(s.state["wrecking"] as Array).append(job)
			s._say("Approved. A wrecking crew will come for it." if job["kind"] == "take_down" else "Approved. It comes down first; then the builders put up what's in its place.")
		"works_renovate":
			(s.state["renovations"] as Array).append({"id": "v%d" % seq, "seq": seq, "targets": plan["targets"], "days": plan["days"], "spec": plan["spec"],
				"stage": 0, "prog": 0.0, "crew": false})
			s._say("Approved. A renovation crew will come for it.")
		"works_place":
			_make_lot(plan["lot"], str(plan["use"]), seq, "placed_%d" % seq)
			s._say("Approved. The builders will put it up.")
	targets.clear()
	_clear_choices()
	_assign()
	_site_stale = true


## A lot for the town's builders, as a zone's lots are.
func _make_lot(lot: Dictionary, use: String, seq: int, estate: String) -> Dictionary:
	var c := Vector2(float(lot["x"]), float(lot["z"]))
	var front := Vector2(sin(float(lot["yaw"])), cos(float(lot["yaw"])))
	var t := str(lot["type"])
	var rec: Dictionary = s._house_rec(t if t in HOUSES else "ranch_house", c, front, -1, s.HOUSE_COLORS)
	rec["kind"] = "lot"
	rec["estate"] = estate
	rec["use"] = use
	rec["lot"] = seq
	rec["sell_days"] = 10.0
	rec["seq"] = seq
	if use != "house":
		rec["w"] = float(lot["w"])
		rec["d"] = float(lot["d"])
		rec["h"] = float((SHOP if use == "shop" else WAREHOUSE)["h"])
		rec["col"] = (s.PALETTE["brick"] as Color).to_html(false) if use == "shop" else (s.PALETTE["corrugated_metal"] as Color).to_html(false)
		rec["col2"] = "b03030" if use == "shop" else "5a5d60"
		s._block(rec)
	s.build._lots_stale = true
	s._dirty[str(rec["zone"])] = true
	return rec


## Crews to jobs, in the order they were approved.
func _assign() -> void:
	for pair in [["wrecking", WRECK_CREWS], ["renovations", RENO_CREWS]]:
		var busy := 0
		for j in s.state[pair[0]]:
			if bool(j["crew"]):
				busy += 1
		for j in s.state[pair[0]]:
			if busy >= int(pair[1]):
				break
			if not bool(j["crew"]):
				j["crew"] = true
				busy += 1


# ---------------------------------------------------------------- the work

## Called by the scene for each half hour of game time.
func advance_step(minutes: float, working: bool) -> void:
	if not working:
		return
	var done: Array = []
	for list_name in ["wrecking", "renovations"]:
		for j in s.state[list_name]:
			if not bool(j["crew"]):
				continue
			var days: Array = j["days"]
			var st := int(j["stage"])
			j["prog"] = float(j["prog"]) + minutes / (float(days[st][1]) * WORK_DAY)
			if float(j["prog"]) >= 1.0:
				j["prog"] = 0.0
				j["stage"] = st + 1
				_stage_done(j, str(days[st][0]))
				_site_stale = true
				if int(j["stage"]) >= days.size():
					done.append([list_name, j])
	for pair in done:
		(s.state[pair[0]] as Array).erase(pair[1])
		_finished(pair[1])
	if not done.is_empty():
		_assign()


func _stage_done(j: Dictionary, stage: String) -> void:
	match stage:
		"being taken down":
			var families := 0
			var zones := {}
			for bid: String in j["targets"]:
				var b: Dictionary = s.rec(bid)
				if b.is_empty():
					continue
				if _lived(b):
					families += 1
				zones[str(b["zone"])] = true
				(s.state["buildings"] as Array).erase(b)
				var c := Vector2(float(b["x"]), float(b["z"]))
				var along := Vector2(cos(-float(b["yaw"])), sin(-float(b["yaw"]))) * float(b["w"]) / 2.0
				(s.state["cleared"] as Array).append([c.x - along.x, c.y - along.y, c.x + along.x, c.y + along.y, float(b["d"]) / 2.0 + 3.0])
				s.mark_cleared((s.state["cleared"] as Array)[-1])
			for z: String in zones:
				s._dirty[z] = true
			s.state["waiting"] = float(s.state["waiting"]) + families
			s.reindex()
			s.trees_stale = true
			s.build._lots_stale = true
			s.build.stale()
			s._say("Taken down%s." % ((", %d famil%s looking for new homes" % [families, "y" if families == 1 else "ies"]) if families > 0 else ""), true)
		"being renovated":
			var sp: Dictionary = j["spec"]
			for bid: String in j["targets"]:
				var b: Dictionary = s.rec(bid)
				if b.is_empty():
					continue
				if int(sp["col"]) >= 0:
					b["col"] = (_palette()[int(sp["col"])] as Color).to_html(false)
				if int(sp["roof"]) >= 0:
					b["col2"] = ((s.ROOF_COLORS as Array)[int(sp["roof"])] as Color).to_html(false)
				if bool(sp["storey"]):
					b["h"] = float(b["h"]) + (2.9 if str(b["kind"]) in ["house", "lot"] else 3.4)
				b["renovated"] = int(float(s.state["t_min"]) / 1440.0)
				s._dirty[str(b["zone"])] = true


func _finished(j: Dictionary) -> void:
	if str(j.get("kind", "")) == "rebuild" and not (j.get("lot", {}) as Dictionary).is_empty():
		var lot: Dictionary = j["lot"]
		var t := str(lot["type"])
		_make_lot(lot, "house" if t in HOUSES else t, int(j["seq"]), "rebuilt_%d" % int(j["seq"]))
		s.build._assign()
		s._say("The old building is gone; the builders will put up the new one.", true)
	elif j.has("spec"):
		s._say("The renovation is finished.", true)


func status_line() -> String:
	var parts: Array[String] = []
	var down := (s.state["wrecking"] as Array).size()
	var reno := (s.state["renovations"] as Array).size()
	if down > 0:
		parts.append("%d building%s coming down" % [down, "" if down == 1 else "s"])
	if reno > 0:
		parts.append("%d being renovated" % reno)
	return " · ".join(parts)


# ---------------------------------------------------------------- drawing

func frame(delta: float, running: bool) -> void:
	_tick -= delta
	if _site_stale or (_tick <= 0.0 and running and s.working_hours() and not ((s.state["wrecking"] as Array).is_empty() and (s.state["renovations"] as Array).is_empty())):
		_site_stale = false
		_tick = 1.0
		_draw_sites()


## The building under the mouse, outlined (with the tool in hand).
func ghost(bt: Batch, t: String, p: Vector2) -> void:
	if t.begins_with("place_"):
		return
	var b := building_at(p)
	if not b.is_empty():
		_box(bt, b, 1.5, PICK)
	for bid in targets:
		var tb: Dictionary = s.rec(bid)
		if not tb.is_empty():
			_box(bt, tb, 1.5, Color(0.3, 0.8, 1.0, 0.45))


func ghost_plan(bt: Batch, plan: Dictionary) -> void:
	for bid: String in plan.get("targets", []):
		var b: Dictionary = s.rec(bid)
		if not b.is_empty() and str(plan["type"]) == "works_renovate":
			_box(bt, b, 1.5, Color(0.3, 0.8, 1.0, 0.45))
	var lot: Dictionary = plan.get("lot", {})
	if not lot.is_empty():
		var h := 8.0 if str(lot["type"]) in HOUSES else float((SHOP if str(lot["type"]) == "shop" else WAREHOUSE)["h"])
		bt.box(Vector3(float(lot["x"]), s.ground(float(lot["x"]), float(lot["z"])), float(lot["z"])), Vector3(float(lot["w"]), h, float(lot["d"])), float(lot["yaw"]), Color(0.3, 0.8, 1.0, 0.4))


func _box(bt: Batch, b: Dictionary, grow: float, col: Color) -> void:
	bt.box(Vector3(float(b["x"]), s.ground(float(b["x"]), float(b["z"])) - 0.3, float(b["z"])),
		Vector3(float(b["w"]) + grow, float(b["h"]) + 5.0, float(b["d"]) + grow), float(b["yaw"]), col)


## The jobs under way: a fence and a machine where something's coming down, scaffolding where it's renovated.
func _draw_sites() -> void:
	for c in _site.get_children():
		c.queue_free()
	var bt := Batch.new()
	for j in s.state["wrecking"]:
		var days: Array = j["days"]
		var stage := str(days[mini(int(j["stage"]), days.size() - 1)][0])
		for bid: String in j["targets"]:
			var b: Dictionary = s.rec(bid)
			var c: Vector2
			var w := 0.0
			var d := 0.0
			var yaw := 0.0
			if not b.is_empty():
				c = Vector2(float(b["x"]), float(b["z"]))
				w = float(b["w"])
				d = float(b["d"])
				yaw = float(b["yaw"])
			elif j.has("lot") and not (j["lot"] as Dictionary).is_empty():
				c = Vector2(float(j["lot"]["x"]), float(j["lot"]["z"]))
				w = float(j["lot"]["w"])
				d = float(j["lot"]["d"])
				yaw = float(j["lot"]["yaw"])
			else:
				continue
			if not bool(j["crew"]):
				continue
			_fence(bt, c, w + 6.0, d + 6.0, yaw)
			if stage == "being taken down":
				var bs := Basis(Vector3.UP, yaw)
				var m := Vector3(c.x, s.ground(c.x, c.y), c.y) + bs * Vector3(w / 2.0 + 2.5, 0, 0)
				bt.box(m, Vector3(2.4, 1.6, 4.0), yaw, Color(0.95, 0.75, 0.1))  # the machine
				bt.box(m + Vector3(0, 1.6, 0), Vector3(1.6, 1.2, 1.8), yaw, Color(0.25, 0.25, 0.27))
				bt.box_b(m + bs * Vector3(-2.0, 3.2, 0), Vector3(0.4, 0.4, 5.0), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.6), Color(0.95, 0.75, 0.1))
			elif stage == "being cleared":
				bt.box(Vector3(c.x, s.ground(c.x, c.y), c.y), Vector3(w * 0.6, 1.2, d * 0.6), yaw, Color(0.55, 0.5, 0.45))  # the rubble
	for j in s.state["renovations"]:
		if not bool(j["crew"]):
			continue
		for bid: String in j["targets"]:
			var b: Dictionary = s.rec(bid)
			if b.is_empty():
				continue
			var st := int(j["stage"])
			var up := clampf(float(j["prog"]), 0.0, 1.0) if st == 0 else (1.0 - float(j["prog"]) if st == 2 else 1.0)
			_scaffold(bt, b, up, st == 1)
	var mi := bt.commit(s._mat, "Sites")
	_site.add_child(mi)


func _fence(bt: Batch, c: Vector2, w: float, d: float, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var corners := [Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, 0, -d / 2), Vector3(w / 2, 0, d / 2), Vector3(-w / 2, 0, d / 2)]
	for k in 4:
		var a: Vector3 = Vector3(c.x, 0, c.y) + bs * (corners[k] as Vector3)
		var e: Vector3 = Vector3(c.x, 0, c.y) + bs * (corners[(k + 1) % 4] as Vector3)
		var n := int(a.distance_to(e) / 2.5)
		for q in n + 1:
			var p := a.lerp(e, float(q) / maxf(n, 1))
			p.y = s.ground(p.x, p.z)
			bt.box(p, Vector3(0.12, 1.2, 0.12), yaw, Color(0.4, 0.3, 0.2))
		var mid := (a + e) / 2.0
		mid.y = s.ground(mid.x, mid.z) + 0.9
		bt.box_b(mid, Vector3(a.distance_to(e), 0.12, 0.05), Basis(Vector3.UP, atan2(-(e - a).z, (e - a).x)), FENCE)


func _scaffold(bt: Batch, b: Dictionary, up: float, netting := false) -> void:
	var c := Vector3(float(b["x"]), s.ground(float(b["x"]), float(b["z"])), float(b["z"]))
	var w := float(b["w"]) + 2.0
	var d := float(b["d"]) + 2.0
	var yaw := float(b["yaw"])
	var top := (float(b["h"]) + 3.0) * up
	if top < 0.5:
		return
	var bs := Basis(Vector3.UP, yaw)
	for k in 4:
		var a := Vector3(-w / 2 if k in [0, 3] else w / 2, 0, -d / 2 if k < 2 else d / 2)
		bt.box(c + bs * a, Vector3(0.25, top, 0.25), yaw, Color(0.6, 0.6, 0.62))
	var step := 2.5
	for side in 4:
		var along := side % 2 == 0
		var span := w if along else d
		var n := int(span / step)
		for q in range(1, n):
			var off := (-span / 2.0 + q * span / n)
			var at := Vector3(off, 0, (-d / 2 if side == 0 else d / 2)) if along else Vector3((-w / 2 if side == 1 else w / 2), 0, off)
			bt.box(c + bs * at, Vector3(0.18, top, 0.18), yaw, Color(0.6, 0.6, 0.62))
	if netting:
		# Green netting over the scaffolding while the work goes on.
		for side in 4:
			var along := side % 2 == 0
			var at := Vector3(0, 0.3, (-d / 2 - 0.2 if side == 0 else d / 2 + 0.2)) if along else Vector3((-w / 2 - 0.2 if side == 1 else w / 2 + 0.2), 0.3, 0)
			bt.box(c + bs * at, Vector3(w if along else 0.06, top * 0.85, 0.06 if along else d), yaw, Color(0.22, 0.45, 0.3))
	var y := 2.0
	while y < top:
		for side in 4:
			var along := side % 2 == 0
			var off := Vector3(0, y, (-d / 2 if side == 0 else d / 2)) if along else Vector3((-w / 2 if side == 1 else w / 2), y, 0)
			bt.box(c + bs * off, Vector3(w if along else 0.15, 0.12, 0.15 if along else d), yaw, Color(0.55, 0.42, 0.28))
		y += 2.0
