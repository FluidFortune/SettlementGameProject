extends Node
## The monorail option (the owner's "Disney Option", 5 Dec 2026): a futuristic extra that stays out
## of the 1955 town unless it's switched on in the build bar.
##
## A line runs down the middle of an open boulevard or freeway: a beam on pylons, built piece by
## piece by the road crews (footings, pylons, beam). Stations are placed on a line afterwards:
##   on a boulevard:  a street stop, or a main station (a hall on one side);
##                    both have a way up at EACH side of the street and a footbridge over the traffic;
##   on a freeway:    a frontage-road station (a short road each side, a tower and footbridge from
##                    each), or a park-and-ride (a parking lot on one side, a footbridge over the road).
## Nothing appears at once: stations go foundations, structure, fitting out. A train runs when the
## whole line is open, and stops at the stations that are.

const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")
const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")

const TOOLS := ["monorail", "st_stop", "st_main", "st_frontage", "st_parkride"]
const KINDS := {
	"st_stop": {"name": "a street stop", "label": "Station: street stop", "host": "road", "days": [3.0, 8.0, 5.0], "len": 30.0, "draw": 3.0},
	"st_main": {"name": "a main station", "label": "Station: main station", "host": "road", "days": [5.0, 14.0, 10.0], "len": 48.0, "draw": 6.0},
	"st_frontage": {"name": "a frontage-road station", "label": "Station: frontage roads", "host": "fwy", "days": [4.0, 12.0, 8.0], "len": 40.0, "draw": 4.0},
	"st_parkride": {"name": "a park-and-ride station", "label": "Station: park-and-ride", "host": "fwy", "days": [5.0, 12.0, 8.0], "len": 40.0, "draw": 6.0},
}
const BEAM_DAYS := [3.0, 5.0, 4.0]
const BEAM_STAGES := ["planned", "footings going in", "pylons going up", "the beam being set"]
const STATION_STAGES := ["planned", "foundations going in", "going up", "being fitted out"]
const DECK := 7.0
const FWY_W := 30.0
const BEAM_TOP := 7.4  # above the road (or the freeway's deck) it runs over
const PLATFORM := 7.75
const TEAL := Color(0.16, 0.5, 0.52)
const CREAM := Color(0.93, 0.9, 0.8)
const PYLON := Color(0.8, 0.8, 0.78)
const CONCRETE := Color(0.74, 0.73, 0.7)
const ASPHALT := Color(0.3, 0.3, 0.32)
const GOOD := Color(0.3, 0.8, 1.0, 0.45)

var s  # the scene (larkin.gd)
var _from := {}  # the line tool: where the first click landed
var _buttons: Array = []
var _option_btn: Button
var _trains := {}  # line id -> the train on it
var _trains_stale := true


func setup() -> void:
	if not s.state.has("mono_lines"):
		s.state["mono_lines"] = []
	if not s.state.has("monorail"):
		s.state["monorail"] = false
	var bar: Container = s.build._bar
	_option_btn = s._button(bar, "", toggle)
	_buttons.append(s._button(bar, "Monorail line", s.build.pick_tool.bind("monorail")))
	for key in KINDS:
		_buttons.append(s._button(bar, str(KINDS[key]["label"]), s.build.pick_tool.bind(key)))
	_show_option()


func toggle() -> void:
	s.state["monorail"] = not bool(s.state["monorail"])
	_show_option()
	if bool(s.state["monorail"]):
		s._say("The monorail option is on: a line goes down the middle of an open boulevard or freeway, and stations are placed on it afterwards.")
	else:
		if handles(str(s.build.tool)):
			s.build.drop_tool()
		s._say("The monorail option is off. What's built stays.")


func _show_option() -> void:
	_option_btn.text = "Monorail option: %s" % ("on" if bool(s.state["monorail"]) else "off")
	for b: Button in _buttons:
		b.visible = bool(s.state["monorail"])


func handles(tool: String) -> bool:
	return tool in TOOLS


func picked(tool: String) -> void:
	if tool == "monorail":
		s._say("Monorail line: click on an open boulevard or freeway where the line should start, then further along it where it should end.")
	else:
		var on := "a boulevard" if str(KINDS[tool]["host"]) == "road" else "a freeway"
		s._say("%s: click on a monorail line that runs along %s. For a main station or a park-and-ride, click to the side you want the hall or the parking lot on." % [str(KINDS[tool]["label"]), on])


func dropped() -> void:
	_from = {}


# ---------------------------------------------------------------- planning

## The open boulevard or freeway whose middle a point is on (or near): empty if there's none.
func _host_at(p: Vector2) -> Dictionary:
	var best := {}
	var gap := 20.0
	for r in s.state["roads"]:
		if str(r["kind"]) != "boulevard" or not s.is_open(r):
			continue
		var line: PackedVector2Array = s.path(r)
		var near := Path.nearest(line, p)
		if near.y < gap:
			gap = near.y
			best = {"host": "road", "id": str(r["id"]), "d": near.x, "line": line, "deck": 0.0, "name": str(r["name"])}
	var f: Dictionary = s.build.freeway_near(p, gap)
	if not f.is_empty():
		best = {"host": "fwy", "id": str(f["fid"]), "d": float(f["d"]), "line": s.build.route(str(f["fid"]))["path"], "deck": 1.0, "name": "the freeway"}
	return best


func _host_width(line: Dictionary) -> float:
	if str(line["host"]) == "fwy":
		return FWY_W
	return float((s.rec(str(line["host_id"])) as Dictionary).get("w", 26.0))


func click(tool: String, p: Vector2) -> void:
	if tool == "monorail":
		_click_line(p)
	else:
		_click_station(tool, p)


func _click_line(p: Vector2) -> void:
	var h := _host_at(p)
	if h.is_empty():
		s._say("Click on an open boulevard or freeway: the line runs down its middle.")
		return
	if _from.is_empty():
		_from = h
		s.build.points.append(Path.at(h["line"], float(h["d"])))
		s._say("Now click further along %s, where the line should end." % str(h["name"]))
		return
	if str(h["id"]) != str(_from["id"]):
		s._say("A line stays on the one road. Click further along %s." % str(_from["name"]))
		return
	var d0 := float(_from["d"])
	var d1 := float(h["d"])
	var lo := minf(d0, d1)
	var hi := maxf(d0, d1)
	if hi - lo < 150.0:
		s._say("Too short for a line: at least 150 m (that was %d m)." % int(hi - lo))
		return
	if str(h["host"]) == "fwy":
		for sp in s.build.route(str(h["id"]))["spans"]:
			if float(sp[1]) > lo and float(sp[0]) < hi and int(sp[2]["stage"]) < 6:
				s._say("That stretch of the freeway isn't all open yet: the line can go in once it is.")
				return
	for l in s.state["mono_lines"]:
		if str(l["host_id"]) == str(h["id"]) and lo < float(l["d1"]) and hi > float(l["d0"]):
			s._say("There's a line along there already.")
			return
	var line := Path.slice(h["line"], d0, d1)
	var pieces := maxi(1, ceili(Path.length(line) / 120.0))
	var crew_days := 0.0
	for d in BEAM_DAYS:
		crew_days += float(d) * pieces
	s.build.plan = {"type": "mono", "host": h["host"], "host_id": h["id"], "d0": lo, "d1": hi, "path": line, "deck": h["deck"]}
	s.build.show_plan("Monorail line, %d m down the middle of %s: a beam on pylons %.1f m over %s, in %d piece%s.\nNothing has to come down for it. Stations are placed on it afterwards, each with its own ways up.\nAbout %d working days for one crew: footings, pylons, then the beam." % [
		int(Path.length(line)), str(h["name"]), BEAM_TOP, "the deck" if str(h["host"]) == "fwy" else "the planted middle",
		pieces, "" if pieces == 1 else "s", ceili(crew_days)], "")


func _click_station(tool: String, p: Vector2) -> void:
	var info: Dictionary = KINDS[tool]
	var best := {}
	var gap := 40.0
	for l in s.state["mono_lines"]:
		var near := Path.nearest(s.path(l), p)
		if near.y < gap:
			gap = near.y
			best = {"line": l, "d": near.x, "side": near.z}
	if best.is_empty():
		s._say("Click on a monorail line (planned, being built or open): that's where the station goes.")
		return
	var l: Dictionary = best["line"]
	if str(l["host"]) != str(info["host"]):
		s._say("%s goes on a line along %s. This line runs along %s." % [_cap(str(info["name"])),
			"a boulevard" if str(info["host"]) == "road" else "a freeway", "a freeway" if str(l["host"]) == "fwy" else "a boulevard"])
		return
	var total := Path.length(s.path(l))
	var half := float(info["len"]) / 2.0
	if total < float(info["len"]) + 24.0:
		s._say("The line is too short for that station.")
		return
	var d := clampf(float(best["d"]), half + 12.0, total - half - 12.0)
	for it in s.state["works"]:
		if str(it["role"]) == "station" and str(it["line"]) == str(l["id"]) and absf(float(it["d"]) - d) < 90.0:
			s._say("Too close to another station: at least 90 m apart.")
			return
	var parts := _station_parts(tool, l, d, float(best["side"]))
	for it in s.state["works"]:
		if str(it["role"]) in ["ramp", "end"]:
			for band in parts["bands"]:
				var mid := Path.at(band[0], Path.length(band[0]) / 2.0)
				if Path.nearest(s.path(it), mid).y < float(it["w"]) / 2.0 + float(band[1]):
					s._say("There's a ramp in the way there. Put the station further along the line.")
					return
	var dm: Dictionary = s.build.doomed(parts["bands"])
	var crew_days := 0.0
	for x in info["days"]:
		crew_days += float(x)
	s.build.plan = {"type": "station", "kind": tool, "line": str(l["id"]), "d": d, "side": float(best["side"]),
		"bands": parts["bands"], "roads": parts["roads"], "hit": dm["hit"]}
	s.build.show_plan("%s on %s.\n%s\n%s\nAbout %d working days for one crew: foundations, the structure, then fitting out." % [
		_cap(str(info["name"])), str(l["name"]), str(parts["text"]),
		s.build.describe_hits(dm["hit"]), ceili(crew_days)], str(dm["blocked_by"]))


## Where a station's parts stand, for the plan: the ground they take ("bands": [[line, half-width], ...]),
## the frontage roads it brings, and how to describe its ways in.
func _station_parts(tool: String, l: Dictionary, d: float, side: float) -> Dictionary:
	var line: PackedVector2Array = s.path(l)
	var w := _host_width(l)
	var bands: Array = []
	var roads: Array = []
	var text := ""
	match tool:
		"st_stop":
			for sg: float in [1.0, -1.0]:
				bands.append([Path.offset(Path.slice(line, d - 3.0, d + 3.0), sg * (w / 2.0 + 4.5)), 3.0])
			text = "A way up at each side of the street, and a footbridge from each over the traffic to the platform in the middle."
		"st_main":
			bands.append([Path.offset(Path.slice(line, d - 8.0, d + 8.0), side * (w / 2.0 + 7.5)), 6.0])
			bands.append([Path.offset(Path.slice(line, d - 3.0, d + 3.0), -side * (w / 2.0 + 4.5)), 3.0])
			text = "A station hall on the side you clicked and a way up on the other; a footbridge from each over the traffic to the platform in the middle."
		"st_frontage":
			for sg: float in [1.0, -1.0]:
				roads.append(Path.offset(Path.slice(line, d - 75.0, d + 75.0), sg * (w / 2.0 + 9.0)))
				bands.append([roads[roads.size() - 1], 5.5])
			text = "A frontage road 150 m long each side of the freeway, a tower on each, and a footbridge from each over the carriageway to the platform. Join the frontage roads to the town's roads so people can reach them."
		"st_parkride":
			var lot := Path.offset(Path.slice(line, d - 32.0, d + 32.0), side * (w / 2.0 + 32.0))
			bands.append([lot, 23.0])
			var near: Dictionary = s.build.nearest_road(Path.at(lot, 32.0), true)
			text = "A parking lot for about 60 cars on the side you clicked, a tower, and a footbridge over the carriageway to the platform. %s" % (
				"The lot is beside %s." % str(near["name"]) if float(near["dist"]) < 40.0 else "The lot isn't beside a road yet: build one to it.")
	return {"bands": bands, "roads": roads, "text": text}


func ghost(bt: Batch, tool: String, p: Vector2) -> void:
	if tool == "monorail":
		var h := _host_at(p)
		if not h.is_empty() and not _from.is_empty() and str(h["id"]) == str(_from["id"]):
			s.build.ghost_line(bt, Path.slice(h["line"], float(_from["d"]), float(h["d"])), 3.0, GOOD)
		elif not h.is_empty():
			var at := Path.at(h["line"], float(h["d"]))
			bt.prism(Vector3(at.x, float(s.ground(at.x, at.y)) + DECK * float(h["deck"]), at.y), 1.5, 8.0, 8, Color(1, 1, 1, 0.8))
		return
	for l in s.state["mono_lines"]:
		var line: PackedVector2Array = s.path(l)
		var near := Path.nearest(line, p)
		if near.y < 40.0:
			var at := Path.at(line, near.x)
			bt.prism(Vector3(at.x, float(s.ground(at.x, at.y)) + DECK * float(l["deck"]), at.y), 2.5, 12.0, 8, Color(1, 1, 1, 0.7))


func ghost_plan(bt: Batch, plan: Dictionary) -> void:
	if str(plan["type"]) == "mono":
		s.build.ghost_line(bt, plan["path"], 3.0, GOOD)
		return
	for band in plan["bands"]:
		s.build.ghost_line(bt, band[0], float(band[1]) * 2.0, GOOD)


func approve(plan: Dictionary, seq: int) -> void:
	if str(plan["type"]) == "mono":
		var line: PackedVector2Array = plan["path"]
		var count := (s.state["mono_lines"] as Array).size()
		var made := {"id": "mono_%d" % seq, "name": "the Hollow Line" if count == 0 else "the Hollow Line, branch %d" % (count + 1),
			"host": str(plan["host"]), "host_id": str(plan["host_id"]), "d0": float(plan["d0"]), "d1": float(plan["d1"]),
			"pts": Path.to_list(line), "deck": float(plan["deck"]), "w": 3.0, "seq": seq}
		s.state["mono_lines"].append(made)
		s.index(made)
		var total := Path.length(line)
		var n := maxi(1, ceili(total / 120.0))
		for k in n:
			var beam: Dictionary = s.build.work("", "beam", Path.slice(line, total * k / n, total * (k + 1) / n), 3.0, seq, k)
			beam["line"] = str(made["id"])
			beam["deck"] = float(plan["deck"])
		s._say("The line is approved: %d piece%s of beam. Place its stations whenever you like." % [n, "" if n == 1 else "s"])
		return
	var l: Dictionary = s.rec(str(plan["line"]))
	var info: Dictionary = KINDS[str(plan["kind"])]
	var d := float(plan["d"])
	var it: Dictionary = s.build.work("", "station", Path.slice(s.path(l), d - float(info["len"]) / 2.0, d + float(info["len"]) / 2.0), 9.0, seq, 0)
	it["line"] = str(l["id"])
	it["kind"] = str(plan["kind"])
	it["d"] = d
	it["side"] = float(plan["side"])
	it["deck"] = float(l["deck"])
	it["host_w"] = _host_width(l)
	var bands: Array = []
	for band in plan["bands"]:
		bands.append([Path.to_list(band[0]), float(band[1])])
		s.mark_line(s.road_cells, band[0], float(band[1]))
	it["bands"] = bands
	var made_all: Array = [it]
	for line in plan["roads"]:
		var r: Dictionary = s.add_road("Frontage Road", "frontage", line, 7.0)
		s.build._start_road(r, seq, [1.0, 2.0, 2.0])
		made_all.append(r)
	s.build._doom(plan["hit"], made_all)
	s._say("The station is approved. It opens when it's fitted out.")


func _cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func days(it: Dictionary, done: int) -> float:
	if str(it["role"]) == "beam":
		return BEAM_DAYS[done]
	return float((KINDS[str(it["kind"])]["days"] as Array)[done])


func stage_name(it: Dictionary) -> String:
	var names: Array = BEAM_STAGES if str(it["role"]) == "beam" else STATION_STAGES
	return names[clampi(int(it["stage"]), 0, names.size() - 1)]


func _beams(lid: String) -> Array:
	return (s.state["works"] as Array).filter(func(w): return str(w["role"]) == "beam" and str(w["line"]) == lid)


func line_open(lid: String) -> bool:
	var beams := _beams(lid)
	return not beams.is_empty() and beams.all(func(w): return int(w["stage"]) >= 4)


func opened(it: Dictionary) -> void:
	_trains_stale = true
	if str(it["role"]) == "beam":
		if line_open(str(it["line"])):
			var l: Dictionary = s.rec(str(it["line"]))
			s._say("%s is open: %d m of it. A train starts running." % [_cap(str(l["name"])), int(Path.length(s.path(l)))], true)
		return
	var info: Dictionary = KINDS[str(it["kind"])]
	# A station makes its neighbourhood somewhere people want to live.
	s.state["waiting"] = float(s.state["waiting"]) + float(info["draw"])
	s._say("%s opens on the monorail; %d more families want to live near it." % [_cap(str(info["name"])), int(float(info["draw"]))], true)


func status_line() -> String:
	var lines: Array = s.state["mono_lines"]
	if lines.is_empty():
		return ""
	var open := 0
	var metres := 0.0
	for l in lines:
		if line_open(str(l["id"])):
			open += 1
			metres += Path.length(s.path(l))
	var stations := 0
	var stations_open := 0
	for it in s.state["works"]:
		if str(it["role"]) == "station":
			stations += 1
			if int(it["stage"]) >= 4:
				stations_open += 1
	return "Monorail: %d of %d line%s open (%d m) · %d of %d stations open" % [open, lines.size(), "" if lines.size() == 1 else "s", int(metres), stations_open, stations]


# ---------------------------------------------------------------- drawing

func draw(bt: Batch, glow: Batch, it: Dictionary) -> void:
	if str(it["role"]) == "beam":
		_draw_beam(bt, it)
	else:
		_draw_station(bt, glow, it)


func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _draw_beam(bt: Batch, it: Dictionary) -> void:
	var line: PackedVector2Array = s.path(it)
	var st: Dictionary = s.build.stations_of(it)
	var deck := float(it["deck"])
	var stage := int(it["stage"])
	var f := float(it["prog"])
	var total := Path.length(line)
	var n := maxi(1, roundi(total / 24.0))
	var up := float(n) if stage > 2 else (f * n if stage == 2 else 0.0)
	for i in n:
		var loc := Path.locate(line, total * (i + 0.5) / n)
		var base := float(s.ground(loc[0].x, loc[0].y)) + DECK * deck + (0.12 if deck > 0.0 else 0.3)
		var yaw := atan2(loc[1].x, loc[1].y)
		if stage == 0:
			bt.box(_at(loc[0], base), Vector3(0.15, 1.2, 0.15), yaw, Color(0.95, 0.45, 0.1))
			continue
		if stage > 1 or float(i) < f * n:
			bt.box(_at(loc[0], base), Vector3(2.0, 0.5, 2.0), yaw, CONCRETE)
		var rise := clampf(up - i, 0.0, 1.0) * (BEAM_TOP - 2.2)
		if rise > 0.05:
			bt.box(_at(loc[0], base + 0.5), Vector3(0.9, rise, 0.9), yaw, PYLON)
			if up - i >= 1.0:
				bt.box(_at(loc[0], base + 0.5 + rise), Vector3(2.2, 0.4, 1.0), yaw, PYLON)
	if stage >= 3:
		s.build.run(bt, st, 0.0, 0.9, PYLON.darkened(0.08), deck, deck, BEAM_TOP, f if stage == 3 else 1.0, 1.3, 0.0, true)
	if stage >= 4:
		s.build.run(bt, st, 0.0, 0.3, TEAL, deck, deck, BEAM_TOP + 0.03)


func _draw_station(bt: Batch, glow: Batch, it: Dictionary) -> void:
	var l: Dictionary = s.rec(str(it["line"]))
	if l.is_empty():
		return
	var kind := str(it["kind"])
	var stage := int(it["stage"])
	var f := float(it["prog"])
	var deck := float(it["deck"])
	var side := float(it["side"])
	var w := float(it.get("host_w", 26.0))
	var loc := Path.locate(s.path(l), float(it["d"]))
	var c := loc[0]
	var normal := Vector2(-loc[1].y, loc[1].x)
	var yaw := atan2(loc[1].x, loc[1].y)
	var over := Basis(Vector3.UP, yaw)  # local x runs across the road, local z along it
	var st: Dictionary = s.build.stations_of(it)
	var gy: float = s.ground(c.x, c.y)
	var plat := gy + DECK * deck + PLATFORM
	# What stands at each side of the road: a tower, the hall, or nothing.
	var ways := {1.0: "tower", -1.0: "tower"}
	var reach := w / 2.0 + 4.5  # how far out a tower stands
	if kind == "st_main":
		ways[side] = "hall"
	elif kind == "st_frontage":
		reach = w / 2.0 + 3.5
	elif kind == "st_parkride":
		ways[-side] = ""
		reach = w / 2.0 + 6.0
	var lot_st := {}
	if kind == "st_parkride":
		lot_st = Path.stations(Path.slice(s.path(l), float(it["d"]) - 32.0, float(it["d"]) + 32.0), 8.0)
		if stage == 0:
			for corner: Vector2 in [Vector2(-32, 10), Vector2(32, 10), Vector2(32, 54), Vector2(-32, 54)]:
				var q := c + loc[1] * corner.x + normal * side * (w / 2.0 + corner.y)
				bt.box(_at(q, s.ground(q.x, q.y)), Vector3(0.12, 1.1, 0.12), 0.0, Color(0.95, 0.45, 0.1))
		else:
			s.build.run(bt, lot_st, side * (w / 2.0 + 32.0), 44.0, Color(0.62, 0.45, 0.32) if stage == 1 else ASPHALT, 0.0, 0.0, 0.12, f if stage == 1 else 1.0)
	var grown := 1.0 if stage > 2 else (f if stage == 2 else 0.0)  # how much of the structure is up
	for sg: float in ways:
		var what := str(ways[sg])
		if what == "":
			continue
		var out := reach + (3.0 if what == "hall" else 0.0)
		var q := c + normal * sg * out
		var qy: float = s.ground(q.x, q.y)
		var size := Vector3(10.0, 0.0, 16.0) if what == "hall" else Vector3(4.2, 0.0, 4.2)
		if stage == 0:
			bt.box(_at(q, qy), Vector3(0.12, 1.1, 0.12), 0.0, Color(0.95, 0.45, 0.1))
			continue
		bt.box(_at(q, qy), Vector3(size.x + 1.0, 0.4, size.z + 1.0), yaw, CONCRETE)
		if grown <= 0.0:
			continue
		var top := (plat - qy + 2.8) * grown
		bt.box(_at(q, qy + 0.4), Vector3(size.x, top, size.z), yaw, CREAM)
		if grown < 1.0:
			continue
		bt.box(_at(q, qy + 0.4 + top), Vector3(size.x + 0.6, 0.3, size.z + 0.6), yaw, TEAL)
		var face := q + normal * sg * (size.x / 2.0 + 0.06)
		bt.box_b(_at(face, qy + 1.6), Vector3(0.1, 2.4, minf(size.z * 0.6, 8.0)), over, Color(0.15, 0.2, 0.24))
		if stage >= 4:
			glow.box_b(_at(face, qy + 3.5), Vector3(0.12, 0.6, minf(size.z * 0.5, 6.0)), over, Color(0.6, 0.95, 0.95))
		# The footbridge from here over the traffic to the platform.
		var inner := 4.7
		var mid := c + normal * sg * (inner + out) / 2.0
		bt.box_b(_at(mid, plat - 0.2), Vector3(out - inner, 0.4, 3.0), over, CONCRETE)
		for edge: float in [-1.5, 1.5]:
			bt.box_b(_at(mid + loc[1] * edge, plat + 0.55), Vector3(out - inner, 1.1, 0.1), over, TEAL)
	if grown >= 0.5:
		for sg: float in [1.0, -1.0]:
			s.build.run(bt, st, sg * 3.1, 3.2, CONCRETE, deck, deck, PLATFORM, 1.0, 0.4, 0.0, true)
	if stage >= 3:
		var roofed := f if stage == 3 else 1.0
		s.build.run(bt, st, 0.0, 10.6, TEAL, deck, deck, PLATFORM + 3.7, roofed, 0.25, 0.0, true)
		var along: PackedFloat32Array = st["s"]
		var total := along[along.size() - 1]
		var k := 0
		while k * 8.0 + 2.0 < total * roofed:
			var post := Path.locate(s.path(it), k * 8.0 + 2.0)
			for sg: float in [1.0, -1.0]:
				var q := post[0] + Vector2(-post[1].y, post[1].x) * sg * 4.5
				bt.box(_at(q, float(s.ground(post[0].x, post[0].y)) + DECK * deck + PLATFORM), Vector3(0.18, 3.5, 0.18), yaw, CREAM)
			k += 1
	if stage < 4:
		return
	# Open: lit, with people waiting; a park-and-ride has cars in its lot.
	var seed_at := hash(str(it["id"]))
	for k in 8:
		var along_d := float((seed_at >> (k * 3)) % 100) / 100.0 * (float(KINDS[kind]["len"]) - 6.0) + 3.0
		var post := Path.locate(s.path(it), along_d)
		var q := post[0] + Vector2(-post[1].y, post[1].x) * (3.4 if k % 2 == 0 else -3.4)
		var py := float(s.ground(post[0].x, post[0].y)) + DECK * deck + PLATFORM
		bt.prism(_at(q, py), 0.24, 1.25, 6, Color.from_hsv(float(k) / 8.0, 0.45, 0.6))
		bt.prism(_at(q, py + 1.25), 0.16, 0.32, 6, Color(0.86, 0.7, 0.58))
	glow.box_b(_at(c, plat + 3.2), Vector3(0.2, 0.25, float(KINDS[kind]["len"]) * 0.8), over, Color(1.0, 0.95, 0.75))
	if kind == "st_parkride":
		for row in 4:
			var off := w / 2.0 + 14.0 + row * 11.0 + (0.0 if row % 2 == 0 else -4.5)
			for slot in 11:
				if (seed_at >> ((row * 11 + slot) % 28)) % 3 == 0:
					continue
				var q := c + loc[1] * (-27.5 + slot * 5.5) + normal * side * off
				s._car(bt, _at(q, float(s.ground(q.x, q.y)) + 0.14), yaw + PI / 2.0, s.CAR_COLORS.values()[(seed_at + row * 7 + slot * 3) % 12])
		for end: float in [-24.0, 24.0]:
			var q := c + loc[1] * end + normal * side * (w / 2.0 + 32.0)
			var qy: float = s.ground(q.x, q.y)
			bt.box(_at(q, qy), Vector3(0.2, 7.0, 0.2), 0.0, Color(0.5, 0.52, 0.55))
			glow.box(_at(q, qy + 7.0), Vector3(0.8, 0.3, 0.8), 0.0, Color(1.0, 0.92, 0.7))


# ---------------------------------------------------------------- the trains

func frame(delta: float, running: bool) -> void:
	if _trains_stale:
		_trains_stale = false
		_sync_trains()
	for lid in _trains:
		var t: Dictionary = _trains[lid]
		if running:
			_move(t, delta)
		_place(t)


## A train for each line that's open all the way; its stops are the stations that are open.
func _sync_trains() -> void:
	for l in s.state["mono_lines"]:
		var lid := str(l["id"])
		if not line_open(lid):
			continue
		if not _trains.has(lid):
			var cars: Array = []
			for k in 3:
				var car := _car_node()
				add_child(car)
				cars.append(car)
			_trains[lid] = {"line": l, "cars": cars, "d": 16.0, "dir": 1.0, "wait": 2.0, "len": Path.length(s.path(l)), "stops": []}
		var stops: Array[float] = []
		for it in s.state["works"]:
			if str(it["role"]) == "station" and str(it["line"]) == lid and int(it["stage"]) >= 4:
				stops.append(float(it["d"]))
		_trains[lid]["stops"] = stops


func _car_node() -> Node3D:
	var car := Node3D.new()
	var parts := [[Vector3(2.9, 1.1, 9.0), -0.25, TEAL], [Vector3(2.7, 1.9, 9.0), 1.25, CREAM],
		[Vector3(2.74, 0.7, 8.2), 1.55, Color(0.1, 0.13, 0.16)], [Vector3(2.5, 0.2, 8.8), 2.3, TEAL]]
	for part in parts:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position.y = part[1]
		var m := StandardMaterial3D.new()
		m.albedo_color = part[2]
		m.roughness = 0.5
		mi.material_override = m
		car.add_child(mi)
	return car


func _move(t: Dictionary, delta: float) -> void:
	if float(t["wait"]) > 0.0:
		t["wait"] = float(t["wait"]) - delta
		return
	var d := float(t["d"])
	var way := float(t["dir"])
	var last := float(t["len"]) - 16.0 if way > 0.0 else 16.0
	var goal := last
	for stop: float in t["stops"]:
		if (stop - d) * way > 1.0 and (goal - stop) * way > 0.0:
			goal = stop
	var step := 15.0 * delta
	if absf(goal - d) <= step:
		t["d"] = goal
		t["wait"] = 6.0
		if goal == last:
			t["dir"] = -way
	else:
		t["d"] = d + way * step


func _place(t: Dictionary) -> void:
	var l: Dictionary = t["line"]
	var line: PackedVector2Array = s.path(l)
	var cars: Array = t["cars"]
	for k in cars.size():
		var loc := Path.locate(line, clampf(float(t["d"]) + (k - 1) * 9.4, 0.0, float(t["len"])))
		var car: Node3D = cars[k]
		car.position = Vector3(loc[0].x, float(s.ground(loc[0].x, loc[0].y)) + DECK * float(l["deck"]) + BEAM_TOP + 0.15, loc[0].y)
		car.rotation.y = atan2(-loc[1].x, -loc[1].y)
