extends Node
## The monorail option (the owner's "Disney Option", 5 Dec 2026): a futuristic extra that stays out
## of the 1955 town unless it's switched on in the build bar.
##
## A line runs down the middle of open boulevards and freeways: a beam on pylons, built piece by
## piece by the road crews (footings, pylons, beam). One line can leave a boulevard and climb onto
## a freeway (or cross from any of these to another): click along the first, then on the next, and
## the line swings across between them on pylons of its own, clearing what stands in its way.
## Stations are placed on a line afterwards, where it runs along a road:
##   on a boulevard:  a street stop, or a main station (a hall on one side);
##                    both have a way up at EACH side of the street and a footbridge over the traffic;
##   on a freeway:    a frontage-road station (a short road each side, a tower and footbridge from
##                    each), or a park-and-ride (a parking lot on one side, a footbridge over the road).
## Nothing appears at once: stations go foundations, structure, fitting out. A train runs when the
## whole line is open, and stops at the stations that are.
##
## People ride it. How many is worked out in game time from who lives and works within a walk of
## each station (see `rate`): to work in the morning and home in the evening on weekdays, fewer and
## later at weekends. The same demand is played out on the platforms in the scene's own time:
## people come up from the street, wait, board when the train calls, and those getting off walk
## away over the footbridges. A park-and-ride's lot fills in the morning and empties in the evening.

const Batch = preload("res://expansions/larkin-hollow-1955/larkin_batch.gd")
const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")

const TOOLS := ["monorail", "st_stop", "st_main", "st_frontage", "st_parkride"]
const KINDS := {
	"st_stop": {"name": "a street stop", "label": "Station: street stop", "host": "road", "days": [3.0, 8.0, 5.0], "len": 30.0, "draw": 3.0, "title": "Stop", "extra": 0.0},
	"st_main": {"name": "a main station", "label": "Station: main station", "host": "road", "days": [5.0, 14.0, 10.0], "len": 48.0, "draw": 6.0, "title": "Station", "extra": 12.0},
	"st_frontage": {"name": "a frontage-road station", "label": "Station: frontage roads", "host": "fwy", "days": [4.0, 12.0, 8.0], "len": 40.0, "draw": 4.0, "title": "Frontage Station", "extra": 8.0},
	"st_parkride": {"name": "a park-and-ride station", "label": "Station: park-and-ride", "host": "fwy", "days": [5.0, 12.0, 8.0], "len": 40.0, "draw": 6.0, "title": "Park-and-Ride", "extra": 45.0},
}
const BEAM_DAYS := [3.0, 5.0, 4.0]  # a piece along a road, up to 120 m
const LINK_DAYS := [1.5, 2.5, 2.0]  # a piece of the stretch between two roads, up to 40 m
const BEAM_STAGES := ["planned", "footings going in", "pylons going up", "the beam being set"]
const STATION_STAGES := ["planned", "foundations going in", "going up", "being fitted out"]
const DECK := 7.0
const FWY_W := 30.0
const BEAM_TOP := 7.4  # above the road (or the freeway's deck) it runs over
const BEAM_DEEP := 1.3
const PLATFORM := 7.75
const LINK_MIN := 40.0
const LINK_MAX := 400.0
const LINK_CLIMB := 140.0  # the least a line needs to get from street level to a freeway's
const CATCH := 450.0  # people walk this far to a station
const RATE := 0.3  # round trips a day from each home within a walk, on a weekday
const SERVICE := [5.5, 23.5]  # the hours the trains run
const SEATS := 90.0
const SLOTS := 12  # places to stand on each platform
const TEAL := Color(0.16, 0.5, 0.52)
const CREAM := Color(0.93, 0.9, 0.8)
const PYLON := Color(0.8, 0.8, 0.78)
const CONCRETE := Color(0.74, 0.73, 0.7)
const ASPHALT := Color(0.3, 0.3, 0.32)
const GOOD := Color(0.3, 0.8, 1.0, 0.45)
const BAD := Color(1.0, 0.2, 0.15, 0.55)
const CLOTHES := [Color(0.25, 0.3, 0.45), Color(0.5, 0.2, 0.2), Color(0.3, 0.42, 0.3), Color(0.55, 0.5, 0.4),
	Color(0.2, 0.2, 0.22), Color(0.62, 0.45, 0.25), Color(0.4, 0.3, 0.5), Color(0.75, 0.72, 0.65)]

var s  # the scene (larkin.gd)
var _clicks: Array = []  # the line tool: where each click landed (which road, how far along it)
var _buttons: Array = []
var _option_btn: Button
var _trains := {}  # line id -> the train on it
var _trains_stale := true
var _plats := {}  # station id -> what's seen there: people, the name board, cars in the lot
var _dem := {}  # station id -> {out, back, mid}: rides a day that start there, by when in the day
var _tick := 0.0
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	if not s.state.has("mono_lines"):
		s.state["mono_lines"] = []
	if not s.state.has("monorail"):
		s.state["monorail"] = false
	_rng.seed = 1955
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
		s._say("The monorail option is on: a line goes down the middle of open boulevards and freeways, and can cross from one to the next. Stations are placed on it afterwards.")
	else:
		if handles(str(s.build.tool)):
			s.build.drop_tool()
		s._say("The monorail option is off. What's built stays, and goes on running.")


func _show_option() -> void:
	_option_btn.text = "Monorail option: %s" % ("on" if bool(s.state["monorail"]) else "off")
	for b: Button in _buttons:
		b.visible = bool(s.state["monorail"])


func handles(tool: String) -> bool:
	return tool in TOOLS


func picked(tool: String) -> void:
	if tool == "monorail":
		s._say("Monorail line: click on an open boulevard or freeway where the line should start, then further along it. Click on another boulevard or freeway to take the line across to it. Enter or a double-click to finish; Backspace takes the last click back.")
	else:
		var on := "a boulevard" if str(KINDS[tool]["host"]) == "road" else "a freeway"
		s._say("%s: click on a monorail line where it runs along %s. For a main station or a park-and-ride, click to the side you want the hall or the parking lot on." % [str(KINDS[tool]["label"]), on])


func dropped() -> void:
	_clicks.clear()


# ---------------------------------------------------------------- what a line is made of

## The stretches a line is made of, in order: along a boulevard ("road"), along a freeway ("fwy"),
## or across from one to the next ("link"). d0 to d1 is how far along the line each runs; a0 to a1
## how far along its road; h0 to h1 its height, as a share of a freeway deck's.
func segs_of(l: Dictionary) -> Array:
	if l.has("segs"):
		return l["segs"]
	# A line from before lines could change roads: all of it on the one.
	var deck := float(l.get("deck", 0.0))
	return [{"host": str(l["host"]), "host_id": str(l["host_id"]), "d0": 0.0, "d1": Path.length(s.path(l)),
		"a0": float(l["d0"]), "a1": float(l["d1"]), "h0": deck, "h1": deck}]


func seg_at(l: Dictionary, d: float) -> Dictionary:
	var segs := segs_of(l)
	for sg in segs:
		if d <= float(sg["d1"]) + 0.01:
			return sg
	return segs[segs.size() - 1]


## How high a line is, `d` along it, as a share of the deck's height.
func h_at(l: Dictionary, d: float) -> float:
	var sg := seg_at(l, d)
	var h0 := float(sg["h0"])
	var h1 := float(sg["h1"])
	if h0 == h1:
		return h0
	return link_h(h0, h1, (d - float(sg["d0"])) / maxf(float(sg["d1"]) - float(sg["d0"]), 0.01))


## Between two roads at different heights the line does its climbing away from the higher one, so
## that it is up at the deck's level before it comes over a freeway's carriageway.
func link_h(h0: float, h1: float, f: float) -> float:
	if h1 > h0:
		return lerpf(h0, h1, smoothstep(0.0, 0.7, f))
	return lerpf(h0, h1, smoothstep(0.3, 1.0, f))


func _seg_w(sg: Dictionary) -> float:
	if sg.has("w"):
		return float(sg["w"])
	if str(sg["host"]) == "fwy":
		return FWY_W
	return float((s.rec(str(sg["host_id"])) as Dictionary).get("w", 26.0))


func _stations(lid := "", open_only := false) -> Array:
	var out: Array = []
	for it in s.state["works"]:
		if str(it["role"]) == "station" and (lid == "" or str(it["line"]) == lid) and (not open_only or int(it["stage"]) >= 4):
			out.append(it)
	return out


## Where a station is: the middle of its platforms, on the line.
func station_at(it: Dictionary) -> Vector2:
	var l: Dictionary = s.rec(str(it["line"]))
	return Path.at(s.path(l), float(it["d"]))


## A station's name: its district and what kind of station it is. Given once, and kept.
func station_name(it: Dictionary) -> String:
	if not it.has("name"):
		var c := station_at(it)
		var base := "%s %s" % [str(s.district_name(c.x, c.y)), str(KINDS[str(it["kind"])]["title"])]
		var taken := {}
		for other in _stations():
			if other.has("name"):
				taken[str(other["name"])] = true
		var given := base
		var n := 2
		while taken.has(given):
			given = "%s %d" % [base, n]
			n += 1
		it["name"] = given
	return str(it["name"])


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
			best = {"host": "road", "id": str(r["id"]), "d": near.x, "line": line, "deck": 0.0, "name": str(r["name"]), "w": float(r["w"])}
	var f: Dictionary = s.build.freeway_near(p, gap)
	if not f.is_empty():
		best = {"host": "fwy", "id": str(f["fid"]), "d": float(f["d"]), "line": s.build.route(str(f["fid"]))["path"], "deck": 1.0, "name": "the freeway", "w": FWY_W}
	return best


func click(tool: String, p: Vector2, twice := false) -> void:
	if tool == "monorail":
		_click_line(p, twice)
	else:
		_click_station(tool, p)


## Backspace in the build bar takes a point back; the clicks are kept in step with the points.
func _trim() -> void:
	var kept: int = (s.build.points as Array).size()
	if _clicks.size() > kept:
		_clicks.resize(kept)


func _click_line(p: Vector2, twice: bool) -> void:
	_trim()
	if twice and _clicks.size() >= 2:
		finish()
		return
	var h := _host_at(p)
	if h.is_empty():
		s._say("Click on an open boulevard or freeway: the line runs down its middle.")
		return
	if not _clicks.is_empty():
		var last: Dictionary = _clicks[_clicks.size() - 1]
		if str(last["id"]) == str(h["id"]) and absf(float(last["d"]) - float(h["d"])) < 20.0:
			return  # the same place again
	_clicks.append(h)
	s.build.points.append(Path.at(h["line"], float(h["d"])))
	s.build._ghost_stale = true
	if _clicks.size() == 1:
		s._say("Now click further along %s; or on another boulevard or freeway, and the line will cross to it. Enter or a double-click to finish." % str(h["name"]))


## Enter, a double-click or the Finish button: the clicks so far become a plan.
func finish() -> void:
	_trim()
	if _clicks.size() < 2:
		s._say("Click at least two places first: where the line starts and where it ends.")
		return
	var made := _route(_clicks)
	if made.has("error"):
		s._say(str(made["error"]))
		return
	var segs: Array = made["segs"]
	var pieces := 0
	var crew_days := 0.0
	var told: Array = []
	var bands: Array = []
	for sg in segs:
		var long := float(sg["d1"]) - float(sg["d0"])
		if str(sg["host"]) == "link":
			var n := maxi(1, ceili(long / 40.0))
			pieces += n
			for x in LINK_DAYS:
				crew_days += float(x) * n
			var rise := (float(sg["h1"]) - float(sg["h0"])) * DECK
			told.append("%d m across on pylons of its own%s" % [int(long), "" if rise == 0.0 else (", climbing %d m" % int(rise) if rise > 0.0 else ", coming down %d m" % int(-rise))])
			bands.append([Path.slice(made["path"], float(sg["d0"]), float(sg["d1"])), 5.0])
		else:
			var n := maxi(1, ceili(long / 120.0))
			pieces += n
			for x in BEAM_DAYS:
				crew_days += float(x) * n
			var on := "the freeway" if str(sg["host"]) == "fwy" else str((s.rec(str(sg["host_id"])) as Dictionary).get("name", "the boulevard"))
			told.append("%d m down the middle of %s" % [int(long), on])
	var dm: Dictionary = s.build.doomed(bands) if not bands.is_empty() else {"hit": [], "blocked_by": ""}
	s.build.plan = {"type": "mono", "path": made["path"], "segs": segs, "bands": bands, "hit": dm["hit"]}
	s.build.show_plan("Monorail line, %d m: %s. A beam on pylons %.1f m over the road, in %d piece%s.\n%s Stations are placed on it afterwards, where it runs along a road, each with its own ways up.\nAbout %d working days for one crew: footings, pylons, then the beam." % [
		int(float(made["len"])), ", then ".join(told), BEAM_TOP, pieces, "" if pieces == 1 else "s",
		"Nothing has to come down for it." if bands.is_empty() else str(s.build.describe_hits(dm["hit"])), ceili(crew_days)], str(dm["blocked_by"]))


## Turns clicks into a line: {path, segs, len}, or {error} if it can't be built that way.
func _route(clicks: Array) -> Dictionary:
	# Clicks on the same road, one after another, make a stretch along it.
	var runs: Array = []
	for h in clicks:
		if not runs.is_empty() and str(runs[runs.size() - 1]["id"]) == str(h["id"]):
			runs[runs.size() - 1]["a1"] = float(h["d"])
			continue
		for r in runs:
			if str(r["id"]) == str(h["id"]):
				return {"error": "The line has already left %s: it can't come back onto it." % str(h["name"])}
		runs.append({"host": str(h["host"]), "id": str(h["id"]), "line": h["line"], "deck": float(h["deck"]), "name": str(h["name"]),
			"w": float(h["w"]), "a0": float(h["d"]), "a1": float(h["d"])})
	var path := PackedVector2Array()
	var segs: Array = []
	var d := 0.0
	var prev := {}
	for r in runs:
		var a0 := float(r["a0"])
		var a1 := float(r["a1"])
		var lo := minf(a0, a1)
		var hi := maxf(a0, a1)
		var host_line: PackedVector2Array = r["line"]
		if str(r["host"]) == "fwy":
			for sp in s.build.route(str(r["id"]))["spans"]:
				if float(sp[1]) >= lo and float(sp[0]) <= hi and int(sp[2]["stage"]) < 6:
					return {"error": "That stretch of the freeway isn't all open yet: the line can go in once it is."}
		for l in s.state["mono_lines"]:
			for sg in segs_of(l):
				if str(sg["host"]) != "link" and str(sg["host_id"]) == str(r["id"]) \
						and lo < maxf(float(sg["a0"]), float(sg["a1"])) and hi > minf(float(sg["a0"]), float(sg["a1"])):
					return {"error": "There's a line along %s there already." % str(r["name"])}
		var leg := PackedVector2Array([Path.at(host_line, a0)])
		if hi - lo > 1.0:
			leg = Path.slice(host_line, a0, a1)
			if str(r["host"]) == "road":
				for q in (Path.stations(leg, 10.0)["p"] as PackedVector2Array):
					if _by_freeway(q, FWY_W / 2.0 + 2.0):
						return {"error": "The line can't pass under the freeway's deck. End it short of the freeway, or take it across onto the freeway itself."}
		var start := leg[0]
		var t_in := Vector2.ZERO  # the way the line is heading as it comes onto this road
		if leg.size() > 1:
			t_in = (leg[1] - leg[0]).normalized()
		elif not prev.is_empty():
			t_in = (start - (prev["p"] as Vector2)).normalized()
		if not prev.is_empty():
			var t_out: Vector2 = prev["t"]
			if t_out == Vector2.ZERO:
				t_out = (start - (prev["p"] as Vector2)).normalized()
			var curve := _curve(prev["p"], t_out, start, t_in)
			var long := Path.length(curve)
			var problem := _link_problem(curve, long, float(prev["h"]), float(r["deck"]), str(prev["name"]), str(r["name"]))
			if problem != "":
				return {"error": problem}
			segs.append({"host": "link", "host_id": "", "d0": d, "d1": d + long, "a0": 0.0, "a1": long, "h0": float(prev["h"]), "h1": float(r["deck"])})
			for k in range(1, curve.size()):
				path.append(curve[k])
			d += long
		if leg.size() > 1:
			var long := Path.length(leg)
			segs.append({"host": str(r["host"]), "host_id": str(r["id"]), "d0": d, "d1": d + long, "a0": a0, "a1": a1,
				"h0": float(r["deck"]), "h1": float(r["deck"]), "w": float(r["w"])})
			for k in range(0 if path.is_empty() else 1, leg.size()):
				path.append(leg[k])
			d += long
		elif path.is_empty():
			path.append(start)
		prev = {"p": leg[leg.size() - 1], "t": (leg[leg.size() - 1] - leg[leg.size() - 2]).normalized() if leg.size() > 1 else t_in,
			"h": float(r["deck"]), "name": str(r["name"])}
	if d < 150.0:
		return {"error": "Too short for a line: at least 150 m (that was %d m)." % int(d)}
	return {"path": path, "segs": segs, "len": d}


## The line's way across from one road to the next: it leaves heading the way it was going, and
## arrives heading the way it will go on.
func _curve(p0: Vector2, t0: Vector2, p1: Vector2, t1: Vector2) -> PackedVector2Array:
	var reach := p0.distance_to(p1)
	var c0 := p0 + t0 * reach * 0.4
	var c1 := p1 - t1 * reach * 0.4
	var n := maxi(8, ceili(reach / 8.0))
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(p0.bezier_interpolate(c0, c1, p1, float(i) / n))
	return out


## Why a crossing between two roads can't be built as drawn ("" if it can).
func _link_problem(curve: PackedVector2Array, long: float, h0: float, h1: float, from: String, to: String) -> String:
	if long < LINK_MIN:
		return "The line needs at least %d m to cross from %s to %s (that was %d m). Click further apart." % [int(LINK_MIN), from, to, int(long)]
	if long > LINK_MAX:
		return "That's too far to cross from %s to %s in one go (%d m; %d at most). Bring the clicks closer." % [from, to, int(long), int(LINK_MAX)]
	if h0 != h1 and long < LINK_CLIMB:
		return "The line needs at least %d m to %s between street level and the freeway's deck (that was %d m). Click further apart." % [
			int(LINK_CLIMB), "climb" if h1 > h0 else "come down", int(long)]
	if float(s.build.tightest_turn(curve)) < 30.0:
		return "The line would have to turn too sharply between %s and %s. Click further along, so it can swing round." % [from, to]
	var run := 0.0
	for i in curve.size():
		if i > 0:
			run += curve[i - 1].distance_to(curve[i])
		if link_h(h0, h1, run / long) < 0.75 and _by_freeway(curve[i], FWY_W / 2.0 + 8.5):
			return "The line would be too low where it comes near the freeway or one of its ramps: it has to be up at the deck's level before it's over them. Start the crossing further from the freeway."
	return ""


## Is a place within `reach` of a freeway's middle, or on one of its ramps or end pieces?
func _by_freeway(p: Vector2, reach: float) -> bool:
	for f in s.state["freeways"]:
		var line: PackedVector2Array = s.build.route(str(f["id"]))["path"]
		if line.size() >= 2 and Path.nearest(line, p).y < reach:
			return true
	for it in s.state["works"]:
		if str(it["role"]) in ["ramp", "end"] and (s.build.box_of(it) as Rect2).grow(4.0).has_point(p) \
				and Path.nearest(s.path(it), p).y < float(it["w"]) / 2.0 + 3.0:
			return true
	return false


## Can a pylon stand at a place? 0 on the ground, 1 on a freeway's deck (in the middle of it),
## -1 if it can't: on a carriageway, a ramp, a road, or ground a station or a merge lane takes.
func _stand(p: Vector2) -> float:
	for f in s.state["freeways"]:
		var rt: Dictionary = s.build.route(str(f["id"]))
		var line: PackedVector2Array = rt["path"]
		if line.size() < 2:
			continue
		var near := Path.nearest(line, p)
		if near.y < 1.6:
			return 1.0
		if near.y < FWY_W / 2.0 + 0.8 and near.x > 0.5 and near.x < float(rt["len"]) - 0.5:
			return -1.0
	for it in s.state["works"]:
		var role := str(it["role"])
		if role in ["ramp", "end", "temporary"] and (s.build.box_of(it) as Rect2).has_point(p) and Path.nearest(s.path(it), p).y < float(it["w"]) / 2.0 + 1.0:
			return -1.0
		if role in ["ramp", "station"]:
			for band in it.get("bands", []):
				if Path.nearest(Path.of({"pts": band[0]}), p).y < float(band[1]):
					return -1.0
	for r in s.state["roads"]:
		if not (s.build.box_of(r) as Rect2).has_point(p):
			continue
		var off := Path.nearest(s.path(r), p).y
		if off < float(r["w"]) / 2.0 + 0.8 and not (str(r["kind"]) == "boulevard" and off < 2.0):
			return -1.0
	return 0.0


## Where the supports of a piece between two roads stand. A pylon is [x, z, 1 if on a freeway's
## deck, share of the way along]. Where the beam is over a carriageway and no pylon can stand
## under it, a frame goes across instead, one leg in the freeway's middle and one beyond its edge:
## [x, z, 1, share, x of the outer leg, z of the outer leg].
func _pylons(piece: PackedVector2Array) -> Array:
	var out: Array = []
	var total := Path.length(piece)
	var n := maxi(1, roundi(total / 22.0))
	for i in n:
		var want := total * (i + 0.5) / n
		var stood := false
		for shift: float in [0.0, 5.0, -5.0, 9.0, -9.0]:
			var d := want + shift
			if d < 1.0 or d > total - 1.0:
				continue
			var q := Path.at(piece, d)
			var level := _stand(q)
			if level >= 0.0:
				out.append([q.x, q.y, level, d / total])
				stood = true
				break
		if not stood:
			var bent := _frame_over(Path.at(piece, want))
			if not bent.is_empty():
				bent[3] = want / total
				out.append(bent)
	return out


## A frame across a carriageway or a street to carry the beam over a place, where no pylon can
## stand under it: [x, z, 1 if that leg is on a freeway's deck, 0, x and z of the other leg], or
## [] if there's no room for its legs. Over a freeway or a boulevard one leg stands in the middle.
func _frame_over(q: Vector2) -> Array:
	for f in s.state["freeways"]:
		var line: PackedVector2Array = s.build.route(str(f["id"]))["path"]
		if line.size() < 2:
			continue
		var near := Path.nearest(line, q)
		if near.y > FWY_W / 2.0 + 0.8:
			continue
		var loc := Path.locate(line, near.x)
		var normal := Vector2(-loc[1].y, loc[1].x) * near.z
		for reach: float in [FWY_W / 2.0 + 2.2, FWY_W / 2.0 + 10.5]:  # just beyond the deck; or beyond a ramp or a merge lane beside it
			var outer: Vector2 = loc[0] + normal * reach
			if _stand(outer) == 0.0 and _nothing_built(outer):
				return [loc[0].x, loc[0].y, 1.0, 0.0, outer.x, outer.y]
		return []
	for r in s.state["roads"]:
		if not (s.build.box_of(r) as Rect2).has_point(q):
			continue
		var line: PackedVector2Array = s.path(r)
		var near := Path.nearest(line, q)
		var half := float(r["w"]) / 2.0
		if near.y > half + 0.8:
			continue
		var loc := Path.locate(line, near.x)
		var normal := Vector2(-loc[1].y, loc[1].x) * near.z
		var outer: Vector2 = loc[0] + normal * (half + 3.4)  # beyond the sidewalk
		var inner: Vector2 = loc[0] if str(r["kind"]) == "boulevard" else loc[0] - normal * (half + 3.4)
		if _stand(outer) == 0.0 and _stand(inner) == 0.0 and _nothing_built(outer) and _nothing_built(inner):
			return [inner.x, inner.y, 0.0, 0.0, outer.x, outer.y]
		return []
	return []


## Is a spot free of buildings (other than ones already coming down)?
func _nothing_built(p: Vector2) -> bool:
	var there: Dictionary = s.build.doomed([[PackedVector2Array([p - Vector2(0.1, 0.0), p + Vector2(0.1, 0.0)]), 1.5]])
	return (there["hit"] as Array).is_empty() and str(there["blocked_by"]) == ""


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
	var sg := seg_at(l, float(best["d"]))
	if str(sg["host"]) == "link":
		s._say("Stations go where the line runs along a boulevard or a freeway, not on the stretch between them.")
		return
	if str(sg["host"]) != str(info["host"]):
		s._say("%s goes where a line runs along %s. Here it runs along %s." % [_cap(str(info["name"])),
			"a boulevard" if str(info["host"]) == "road" else "a freeway", "a freeway" if str(sg["host"]) == "fwy" else "a boulevard"])
		return
	var half := float(info["len"]) / 2.0
	var lo := float(sg["d0"]) + half + 12.0
	var hi := float(sg["d1"]) - half - 12.0
	if hi < lo:
		s._say("That stretch of the line is too short for that station.")
		return
	var d := clampf(float(best["d"]), lo, hi)
	for it in _stations(str(l["id"])):
		if absf(float(it["d"]) - d) < 90.0:
			s._say("Too close to another station: at least 90 m apart.")
			return
	var parts := _station_parts(tool, l, d, float(best["side"]), _seg_w(sg))
	for it in s.state["works"]:
		if str(it["role"]) not in ["ramp", "end"]:
			continue
		var taken: Array = [[s.path(it), float(it["w"]) / 2.0]]
		for band in it.get("bands", []):  # a ramp's merge lane
			taken.append([Path.of({"pts": band[0]}), float(band[1])])
		for band in parts["bands"]:
			var mid := Path.at(band[0], Path.length(band[0]) / 2.0)
			for other in taken:
				if Path.nearest(other[0], mid).y < float(other[1]) + float(band[1]):
					s._say("There's a ramp in the way there. Put the station further along the line.")
					return
	var dm: Dictionary = s.build.doomed(parts["bands"])
	var crew_days := 0.0
	for x in info["days"]:
		crew_days += float(x)
	s.build.plan = {"type": "station", "kind": tool, "line": str(l["id"]), "d": d, "side": float(best["side"]),
		"deck": float(sg["h0"]), "host_w": _seg_w(sg), "bands": parts["bands"], "roads": parts["roads"], "hit": dm["hit"]}
	s.build.show_plan("%s on %s.\n%s\n%s\nAbout %d working days for one crew: foundations, the structure, then fitting out." % [
		_cap(str(info["name"])), str(l["name"]), str(parts["text"]),
		s.build.describe_hits(dm["hit"]), ceili(crew_days)], str(dm["blocked_by"]))


## Where a station's parts stand, for the plan: the ground they take ("bands": [[line, half-width], ...]),
## the frontage roads it brings, and how to describe its ways in.
func _station_parts(tool: String, l: Dictionary, d: float, side: float, w: float) -> Dictionary:
	var line: PackedVector2Array = s.path(l)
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
			text = "A parking lot for about 45 cars on the side you clicked, a tower, and a footbridge over the carriageway to the platform. %s" % (
				"The lot is beside %s." % str(near["name"]) if float(near["dist"]) < 40.0 else "The lot isn't beside a road yet: build one to it.")
	return {"bands": bands, "roads": roads, "text": text}


func ghost(bt: Batch, tool: String, p: Vector2) -> void:
	if tool == "monorail":
		_trim()
		var h := _host_at(p)
		var shown: Array = _clicks.duplicate()
		if not h.is_empty():
			shown.append(h)
		if shown.size() >= 2:
			var made := _route(shown)
			if made.has("path"):
				s.build.ghost_line(bt, made["path"], 3.0, GOOD)
			else:
				var rough := PackedVector2Array()
				for c in shown:
					rough.append(Path.at(c["line"], float(c["d"])))
				s.build.ghost_line(bt, rough, 3.0, BAD)
		if not h.is_empty():
			var at := Path.at(h["line"], float(h["d"]))
			bt.prism(Vector3(at.x, float(s.ground(at.x, at.y)) + DECK * float(h["deck"]), at.y), 1.5, 8.0, 8, Color(1, 1, 1, 0.8))
		return
	for l in s.state["mono_lines"]:
		var line: PackedVector2Array = s.path(l)
		var near := Path.nearest(line, p)
		if near.y < 40.0:
			var at := Path.at(line, near.x)
			bt.prism(Vector3(at.x, float(s.ground(at.x, at.y)) + DECK * h_at(l, near.x), at.y), 2.5, 12.0, 8, Color(1, 1, 1, 0.7))


func ghost_plan(bt: Batch, plan: Dictionary) -> void:
	if str(plan["type"]) == "mono":
		s.build.ghost_line(bt, plan["path"], 3.0, GOOD)
		for band in plan["bands"]:
			s.build.ghost_line(bt, band[0], float(band[1]) * 2.0, Color(GOOD, 0.2))
		return
	for band in plan["bands"]:
		s.build.ghost_line(bt, band[0], float(band[1]) * 2.0, GOOD)


func approve(plan: Dictionary, seq: int) -> void:
	if str(plan["type"]) == "mono":
		_approve_line(plan, seq)
		return
	var l: Dictionary = s.rec(str(plan["line"]))
	var info: Dictionary = KINDS[str(plan["kind"])]
	var d := float(plan["d"])
	var it: Dictionary = s.build.work("", "station", Path.slice(s.path(l), d - float(info["len"]) / 2.0, d + float(info["len"]) / 2.0), 9.0, seq, 0)
	it["line"] = str(l["id"])
	it["kind"] = str(plan["kind"])
	it["d"] = d
	it["side"] = float(plan["side"])
	it["deck"] = float(plan["deck"])
	it["host_w"] = float(plan["host_w"])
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
	s._say("%s is approved. It opens when it's fitted out." % station_name(it))


func _approve_line(plan: Dictionary, seq: int) -> void:
	var line: PackedVector2Array = plan["path"]
	var count := (s.state["mono_lines"] as Array).size()
	var made := {"id": "mono_%d" % seq, "name": "the Hollow Line" if count == 0 else "the Hollow Line, branch %d" % (count + 1),
		"pts": Path.to_list(line), "w": 3.0, "seq": seq, "segs": plan["segs"]}
	s.state["mono_lines"].append(made)
	s.index(made)
	var order := 0
	var across: Array = []
	for sg in plan["segs"]:
		var d0 := float(sg["d0"])
		var long := float(sg["d1"]) - d0
		var link := str(sg["host"]) == "link"
		var n := maxi(1, ceili(long / (40.0 if link else 120.0)))
		for k in n:
			var f0 := float(k) / n
			var f1 := float(k + 1) / n
			var piece := Path.slice(line, d0 + long * f0, d0 + long * f1)
			var beam: Dictionary = s.build.work("", "beam", piece, 3.0, seq, order)
			order += 1
			beam["line"] = str(made["id"])
			if link:
				beam["h0"] = link_h(float(sg["h0"]), float(sg["h1"]), f0)
				beam["h1"] = link_h(float(sg["h0"]), float(sg["h1"]), f1)
				beam["py"] = _pylons(piece)
				across.append(beam)
			else:
				beam["deck"] = float(sg["h0"])
	if not across.is_empty():
		s.build._doom(plan["hit"], across)
	s._say("The line is approved: %d piece%s of beam, starting from the end you clicked first. Place its stations whenever you like." % [order, "" if order == 1 else "s"])


func _cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func days(it: Dictionary, done: int) -> float:
	if str(it["role"]) == "beam":
		return LINK_DAYS[done] if it.has("py") else BEAM_DAYS[done]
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
	_dem.clear()
	if str(it["role"]) == "beam":
		if line_open(str(it["line"])):
			var l: Dictionary = s.rec(str(it["line"]))
			s._say("%s is open: %d m of it. A train starts running." % [_cap(str(l["name"])), int(Path.length(s.path(l)))], true)
		return
	var info: Dictionary = KINDS[str(it["kind"])]
	# A station makes its neighbourhood somewhere people want to live.
	s.state["waiting"] = float(s.state["waiting"]) + float(info["draw"])
	s._say("%s opens on the monorail; %d more families want to live near it." % [station_name(it), int(float(info["draw"]))], true)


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
	var all := _stations()
	var open_ones := _stations("", true)
	var text := "Monorail: %d of %d line%s open (%d m) · %d of %d stations open" % [open, lines.size(), "" if lines.size() == 1 else "s", int(metres), open_ones.size(), all.size()]
	var today := 0.0
	var before := 0.0
	for it in open_ones:
		today += float(it.get("today", 0.0))
		before += float(it.get("yday", 0.0))
	if today >= 1.0 or before >= 1.0:
		text += " · %d ride%s today (yesterday %d)" % [int(today), "" if int(today) == 1 else "s", int(before)]
	return text


# ---------------------------------------------------------------- who rides

## Game time moves on: people ride. Each station counts those who board there.
func advance_step(minutes: float) -> void:
	var now := float(s.state["t_min"])
	var day := int(now / 1440.0)
	if not s.state.has("mono_day"):
		s.state["mono_day"] = day
	if day != int(s.state["mono_day"]):
		s.state["mono_day"] = day
		_dem.clear()  # who lives and works near each station is counted again each day
		for it in _stations():
			it["yday"] = float(it.get("today", 0.0))
			it["today"] = 0.0
	var open_ones := _stations("", true)
	if open_ones.is_empty():
		return
	var hour := fmod(now - minutes / 2.0, 1440.0) / 60.0
	for it in open_ones:
		var r := rate(it, hour)
		if r > 0.0:
			it["today"] = float(it.get("today", 0.0)) + r * minutes


## People boarding at a station, per minute of game time, at an hour of the day.
func rate(it: Dictionary, hour: float) -> float:
	if hour < float(SERVICE[0]) or hour >= float(SERVICE[1]):
		return 0.0
	var dem := demand(it)
	var all_day := (1.0 / 720.0) if hour >= 9.0 and hour < 21.0 else 0.0
	var weekday: int = s.weekday()
	if weekday == 0 or weekday == 6:
		return (float(dem["out"]) + float(dem["back"]) + float(dem["mid"])) * 0.4 * all_day
	return float(dem["out"]) * _bell(hour, 7.75, 0.85) + float(dem["back"]) * _bell(hour, 17.25, 1.0) + float(dem["mid"]) * all_day


## A share of a day's rides per minute, bunched round an hour.
func _bell(hour: float, mean: float, spread: float) -> float:
	var z := (hour - mean) / spread
	return exp(-0.5 * z * z) / (spread * 2.5066 * 60.0)


## The rides a day that start at a station: "out" in the morning (people who live near it, going
## to work), "back" in the evening (people who work near it, going home), "mid" through the day.
func demand(it: Dictionary) -> Dictionary:
	var id := str(it["id"])
	if not _dem.has(id):
		_work_out_demand()
	return _dem.get(id, {"out": 0.0, "back": 0.0, "mid": 0.0})


func _work_out_demand() -> void:
	_dem.clear()
	for it in _stations():
		_dem[str(it["id"])] = {"out": 0.0, "back": 0.0, "mid": 0.0}
	for l in s.state["mono_lines"]:
		var lid := str(l["id"])
		var here := _stations(lid, true)
		if here.size() < 2 or not line_open(lid):
			continue  # nowhere to ride to yet
		var near: Array[Vector2] = []
		for it in here:
			near.append(catchment(it))
		for i in here.size():
			var trips := RATE * near[i].x + float(KINDS[str(here[i]["kind"])]["extra"])
			var pull := 0.0
			for j in here.size():
				if j != i:
					pull += near[j].y + 3.0
			var mine: Dictionary = _dem[str(here[i]["id"])]
			mine["out"] = float(mine["out"]) + 0.7 * trips
			mine["mid"] = float(mine["mid"]) + 0.3 * trips
			# Each ride out is a ride back from wherever it went.
			for j in here.size():
				if j == i:
					continue
				var share := (near[j].y + 3.0) / pull
				var theirs: Dictionary = _dem[str(here[j]["id"])]
				theirs["back"] = float(theirs["back"]) + 0.7 * trips * share
				theirs["mid"] = float(theirs["mid"]) + 0.3 * trips * share


## Who is within a walk of a station: (homes lived in, places of work counted by size).
func catchment(it: Dictionary) -> Vector2:
	var c := station_at(it)
	var homes := 0.0
	var jobs := 0.0
	for b in s.state["buildings"]:
		var dx := float(b["x"]) - c.x
		var dz := float(b["z"]) - c.y
		if dx * dx + dz * dz > CATCH * CATCH or int(b.get("stage", 6)) < 6:
			continue
		var kind := str(b["kind"])
		if kind == "house" or (kind == "lot" and str(b.get("use", "house")) == "house"):
			homes += 1.0
		elif kind == "shop":
			jobs += 1.0
		elif kind == "kit":
			jobs += 4.0
		elif kind == "lot":
			jobs += 2.0
	return Vector2(homes, jobs)


func in_service() -> bool:
	var hour: float = s.hour()
	return hour >= float(SERVICE[0]) and hour < float(SERVICE[1])


## How full a park-and-ride's lot is at an hour: it fills as people leave for work and empties as they come home.
func lot_fill(hour: float) -> float:
	var weekday: int = s.weekday()
	if weekday == 0 or weekday == 6:
		return 0.18
	var come := 1.0 / (1.0 + exp(-1.702 * (hour - 7.75) / 0.85))
	var go := 1.0 / (1.0 + exp(-1.702 * (hour - 17.25) / 1.0))
	return clampf(0.06 + 0.94 * (come - go), 0.0, 1.0)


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
	var h0 := float(it.get("h0", it.get("deck", 0.0)))
	var h1 := float(it.get("h1", it.get("deck", 0.0)))
	var stage := int(it["stage"])
	var f := float(it["prog"])
	var total := Path.length(line)
	# Where its pylons stand: [place, share of the way along, 1 if on a freeway's deck].
	var stands: Array = []
	if it.has("py"):
		for q in it["py"]:
			stands.append([Vector2(float(q[0]), float(q[1])), float(q[3]), float(q[2])])
			if (q as Array).size() >= 6:  # a frame across a carriageway: its other leg
				(stands[stands.size() - 1] as Array).append(Vector2(float(q[4]), float(q[5])))
	else:
		var count := maxi(1, roundi(total / 24.0))
		for i in count:
			stands.append([Path.at(line, total * (i + 0.5) / count), (i + 0.5) / count, h0])
	var n := stands.size()
	var up := float(n) if stage > 2 else (f * n if stage == 2 else 0.0)
	for i in n:
		var p: Vector2 = stands[i][0]
		var share := float(stands[i][1])
		var level := float(stands[i][2])
		var gy := float(s.ground(p.x, p.y))
		var base := gy + DECK * level + (0.12 if level > 0.0 else 0.3)
		var dir: Vector2 = Path.locate(line, total * share)[1]
		var yaw := atan2(dir.x, dir.y)
		if stage == 0:
			bt.box(_at(p, base), Vector3(0.15, 1.2, 0.15), yaw, Color(0.95, 0.45, 0.1))
			continue
		if stage > 1 or float(i) < f * n:
			bt.box(_at(p, base), Vector3(2.0, 0.5, 2.0), yaw, CONCRETE)
		var on_line := Path.at(line, total * share)
		var under := float(s.ground(on_line.x, on_line.y)) + DECK * lerpf(h0, h1, share) + BEAM_TOP - BEAM_DEEP
		var grown := clampf(up - i, 0.0, 1.0)
		if (stands[i] as Array).size() >= 4:
			# A frame: a leg here in the freeway's middle, one beyond its edge, and a beam across between them.
			var outer: Vector2 = stands[i][3]
			var outer_base := float(s.ground(outer.x, outer.y)) + 0.3
			if stage > 1 or float(i) < f * n:
				bt.box(_at(outer, outer_base), Vector3(2.0, 0.5, 2.0), yaw, CONCRETE)
			if grown > 0.01:
				bt.box(_at(p, base + 0.5), Vector3(0.9, grown * (under - 0.7 - base - 0.5), 0.9), yaw, PYLON)
				bt.box(_at(outer, outer_base + 0.5), Vector3(0.9, grown * (under - 0.7 - outer_base - 0.5), 0.9), yaw, PYLON)
				if grown >= 1.0:
					var across := outer - p
					var mid := (p + outer) / 2.0
					bt.box_b(Vector3(mid.x, under - 0.35, mid.y), Vector3(1.0, 0.7, across.length() + 1.4), Basis(Vector3.UP, atan2(across.x, across.y)), PYLON)
			continue
		var rise := grown * (under - 0.4 - base - 0.5)
		if rise > 0.05:
			bt.box(_at(p, base + 0.5), Vector3(0.9, rise, 0.9), yaw, PYLON)
			if grown >= 1.0:
				bt.box(_at(p, base + 0.5 + rise), Vector3(2.2, 0.4, 1.0), yaw, PYLON)
	if stage == 0 and it.has("py"):
		# Stakes along the way it will cross, so the ground it takes can be seen.
		var d := 0.0
		while d <= total:
			var q := Path.at(line, d)
			bt.box(_at(q, float(s.ground(q.x, q.y))), Vector3(0.12, 0.9, 0.12), 0.0, Color(0.95, 0.45, 0.1))
			d += 10.0
	if stage >= 3:
		s.build.run(bt, st, 0.0, 0.9, PYLON.darkened(0.08), h0, h1, BEAM_TOP, f if stage == 3 else 1.0, BEAM_DEEP, 0.0, true)
	if stage >= 4:
		s.build.run(bt, st, 0.0, 0.3, TEAL, h0, h1, BEAM_TOP + 0.03)


## What stands at each side of a station (+1 the line's right, -1 its left): a "tower", the "hall",
## or "" for nothing; and how far out from the line's middle it stands.
func _ways(it: Dictionary) -> Dictionary:
	var kind := str(it["kind"])
	var side := float(it["side"])
	var w := float(it.get("host_w", 26.0))
	var ways := {1.0: "tower", -1.0: "tower"}
	var reach := w / 2.0 + 4.5
	if kind == "st_main":
		ways[side] = "hall"
	elif kind == "st_frontage":
		reach = w / 2.0 + 3.5
	elif kind == "st_parkride":
		ways[-side] = ""
		reach = w / 2.0 + 6.0
	return {"ways": ways, "reach": reach}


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
	var how := _ways(it)
	var ways: Dictionary = how["ways"]
	var reach := float(how["reach"])
	if kind == "st_parkride":
		if stage == 0:
			for corner: Vector2 in [Vector2(-32, 10), Vector2(32, 10), Vector2(32, 54), Vector2(-32, 54)]:
				var q := c + loc[1] * corner.x + normal * side * (w / 2.0 + corner.y)
				bt.box(_at(q, s.ground(q.x, q.y)), Vector3(0.12, 1.1, 0.12), 0.0, Color(0.95, 0.45, 0.1))
		else:
			# The lot lies on the ground it's on (which needn't be level with the road): 8 m squares, each on its own corners.
			var lot_col := Color(0.62, 0.45, 0.32) if stage == 1 else ASPHALT
			var rows := 8 if stage > 1 else int(f * 8.0)
			for i in rows:
				for j in 6:
					var corners: Array[Vector3] = []
					for at: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
						var q := c + loc[1] * (-32.0 + at.x * 8.0) + normal * side * (w / 2.0 + 10.0 + at.y * 44.0 / 6.0)
						corners.append(_at(q, float(s.ground(q.x, q.y)) + 0.12))
					bt.quad(corners[0], corners[1], corners[2], corners[3], Vector3.UP, lot_col)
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
	# Open: lit. (The people on its platforms and the cars in its lot come and go: see `_people`.)
	glow.box_b(_at(c, plat + 3.2), Vector3(0.2, 0.25, float(KINDS[kind]["len"]) * 0.8), over, Color(1.0, 0.95, 0.75))
	if kind == "st_parkride":
		for end: float in [-24.0, 24.0]:
			var q := c + loc[1] * end + normal * side * (w / 2.0 + 32.0)
			var qy: float = s.ground(q.x, q.y)
			bt.box(_at(q, qy), Vector3(0.2, 7.0, 0.2), 0.0, Color(0.5, 0.52, 0.55))
			glow.box(_at(q, qy + 7.0), Vector3(0.8, 0.3, 0.8), 0.0, Color(1.0, 0.92, 0.7))


# ---------------------------------------------------------------- the trains, and the people

func frame(delta: float, running: bool) -> void:
	if _trains_stale:
		_trains_stale = false
		_sync_trains()
		_sync_plats()
	for lid in _trains:
		var t: Dictionary = _trains[lid]
		if running:
			_move(t, delta)
		_place(t)
	if running:
		var hour: float = s.hour()
		for id in _plats:
			_people(_plats[id], delta, hour)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		for id in _plats:
			_show_board(_plats[id])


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
			_trains[lid] = {"line": l, "cars": cars, "d": 16.0, "dir": 1.0, "wait": 2.0, "v": 0.0, "len": Path.length(s.path(l)), "stops": [], "load": 0.0, "at": ""}
		var stops: Array = []
		for it in _stations(lid, true):
			stops.append([float(it["d"]), str(it["id"])])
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
	var total := float(t["len"])
	if not in_service() and (d <= 16.01 or d >= total - 16.01):
		t["v"] = 0.0
		t["at"] = ""
		return  # the last train is in; the first leaves in the morning
	var last := total - 16.0 if way > 0.0 else 16.0
	var goal := last
	var goal_id := ""
	for stop in t["stops"]:
		var at := float(stop[0])
		if (at - d) * way > 0.05 and (goal - at) * way >= 0.0:
			goal = at
			goal_id = str(stop[1])
	t["at"] = ""
	# It pulls away gently and slows for its stop.
	var to_go := absf(goal - d)
	var v := minf(move_toward(float(t["v"]), 15.0, 1.4 * delta), sqrt(2.0 * 1.1 * to_go) + 0.6)
	if to_go <= v * delta:
		t["d"] = goal
		t["v"] = 0.0
		t["wait"] = 6.0
		if goal_id != "":
			t["at"] = goal_id
			_call_at(t, goal_id, way)
		if goal == last:
			t["dir"] = -way
	else:
		t["d"] = d + way * v * delta
		t["v"] = v


func _place(t: Dictionary) -> void:
	var l: Dictionary = t["line"]
	var line: PackedVector2Array = s.path(l)
	var cars: Array = t["cars"]
	var total := float(t["len"])
	for k in cars.size():
		var d := clampf(float(t["d"]) + (k - 1) * 9.4, 0.0, total)
		var loc := Path.locate(line, d)
		var car: Node3D = cars[k]
		car.position = Vector3(loc[0].x, _beam_y(l, line, d, total) + 0.15, loc[0].y)
		# Nose up on the climb between a street and the freeway.
		var slope := (_beam_y(l, line, d + 4.0, total) - _beam_y(l, line, d - 4.0, total)) / 8.0
		car.rotation = Vector3(atan(slope), atan2(-loc[1].x, -loc[1].y), 0.0)


## The height of the top of a line's beam, `d` along it.
func _beam_y(l: Dictionary, line: PackedVector2Array, d: float, total: float) -> float:
	d = clampf(d, 0.0, total)
	var p := Path.at(line, d)
	return float(s.ground(p.x, p.y)) + DECK * h_at(l, d) + BEAM_TOP


## A station that's open gets what moves there: its people, its name board, the cars in its lot.
func _sync_plats() -> void:
	for it in _stations("", true):
		var id := str(it["id"])
		if _plats.has(id):
			continue
		var l: Dictionary = s.rec(str(it["line"]))
		if l.is_empty():
			continue
		var loc := Path.locate(s.path(l), float(it["d"]))
		var c := loc[0]
		var dir := loc[1]
		var normal := Vector2(-dir.y, dir.x)
		var how := _ways(it)
		var y := float(s.ground(c.x, c.y)) + DECK * float(it["deck"]) + PLATFORM
		var root := Node3D.new()
		root.name = "Platform_" + id
		add_child(root)
		var board := Label3D.new()
		board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		board.font_size = 34
		board.pixel_size = 0.03
		board.outline_size = 8
		board.modulate = Color(0.85, 1.0, 1.0)
		board.visibility_range_end = 380.0
		board.position = Vector3(c.x, y + 6.2, c.y)
		root.add_child(board)
		# The sides people can come up on, and where they stand.
		var sides: Array[float] = []
		var doors := {}
		for sg: float in how["ways"]:
			if str(how["ways"][sg]) != "":
				sides.append(sg)
				var out := float(how["reach"]) + (3.0 if str(how["ways"][sg]) == "hall" else 0.0)
				doors[sg] = c + normal * sg * (out - 2.4)
		var half := float(KINDS[str(it["kind"])]["len"]) / 2.0 - 3.0
		var slots: Array = []  # [place, side, taken]
		for sg in sides:
			for k in SLOTS:
				var along := lerpf(-half, half, (k + 0.5) / SLOTS)
				slots.append([c + dir * along + normal * sg * (3.0 + 0.9 * fposmod(k * 0.618, 1.0)), sg, false])
		var lot: MeshInstance3D = null
		var lot_order: Array = []
		if str(it["kind"]) == "st_parkride":
			for row in 4:
				for slot in 11:
					lot_order.append([row, slot])
			var shuffle := RandomNumberGenerator.new()
			shuffle.seed = hash(id)
			for k in range(lot_order.size() - 1, 0, -1):
				var j := shuffle.randi_range(0, k)
				var swap: Array = lot_order[k]
				lot_order[k] = lot_order[j]
				lot_order[j] = swap
		_plats[id] = {"it": it, "root": root, "board": board, "c": c, "dir": dir, "normal": normal, "y": y, "sides": sides, "doors": doors,
			"slots": slots, "half": half, "figs": [], "due": 0.0, "lot": lot, "lot_order": lot_order, "lot_n": -1}
		_show_board(_plats[id])


## People at a station, in the scene's own time: they come up from the street at the rate the
## hour brings, walk out over the footbridge, and wait.
func _people(pl: Dictionary, delta: float, hour: float) -> void:
	var it: Dictionary = pl["it"]
	var figs: Array = pl["figs"]
	if (pl["sides"] as Array).is_empty():
		return
	# One second here stands for a minute of the day's demand.
	pl["due"] = minf(float(pl["due"]) + rate(it, hour) * delta, 3.0)
	while float(pl["due"]) >= 1.0:
		var free: Array = []
		var slots: Array = pl["slots"]
		for k in slots.size():
			if not bool(slots[k][2]):
				free.append(k)
		if free.is_empty():
			break  # the platform's full
		pl["due"] = float(pl["due"]) - 1.0
		var k: int = free[_rng.randi() % free.size()]
		slots[k][2] = true
		var sg: float = slots[k][1]
		var door: Vector2 = pl["doors"][sg]
		var c: Vector2 = pl["c"]
		var fig := _figure(pl, door)
		figs.append({"node": fig, "mode": "in", "slot": k, "hold": 0.0,
			"pts": [c + (pl["normal"] as Vector2) * sg * 4.2 + (pl["dir"] as Vector2) * _rng.randf_range(-1.0, 1.0), slots[k][0]]})
	var y := float(pl["y"])
	for i in range(figs.size() - 1, -1, -1):
		var fg: Dictionary = figs[i]
		var node: Node3D = fg["node"]
		if float(fg["hold"]) > 0.0:
			fg["hold"] = float(fg["hold"]) - delta
			continue
		var pts: Array = fg["pts"]
		if pts.is_empty():
			match str(fg["mode"]):
				"in":
					fg["mode"] = "wait"
					var c: Vector2 = pl["c"]
					node.rotation.y = atan2(c.x - node.position.x, c.y - node.position.z)  # facing the track
				"board", "out":
					if int(fg["slot"]) >= 0:
						(pl["slots"] as Array)[int(fg["slot"])][2] = false
					node.queue_free()
					figs.remove_at(i)
			continue
		var goal: Vector2 = pts[0]
		var here := Vector2(node.position.x, node.position.z)
		var step := 1.5 * delta
		if here.distance_to(goal) <= step:
			here = goal
			pts.remove_at(0)
		else:
			var heading := (goal - here).normalized()
			here += heading * step
			node.rotation.y = atan2(heading.x, heading.y)
		node.position = Vector3(here.x, y, here.y)
	if not in_service():
		# After the last train nobody is left standing about.
		for fg in figs:
			if str(fg["mode"]) == "wait":
				_leave(pl, fg)


func _figure(pl: Dictionary, at: Vector2) -> Node3D:
	var fig: Node3D = s._person(CLOTHES[_rng.randi() % CLOTHES.size()], Color.from_hsv(0.08, 0.5, _rng.randf_range(0.1, 0.6)), _rng.randf_range(0.92, 1.05))
	fig.position = Vector3(at.x, float(pl["y"]), at.y)
	(pl["root"] as Node3D).add_child(fig)
	return fig


## A figure on the platform walks off: back over the footbridge on its side and down.
func _leave(pl: Dictionary, fg: Dictionary) -> void:
	var node: Node3D = fg["node"]
	var c: Vector2 = pl["c"]
	var normal: Vector2 = pl["normal"]
	var sides: Array = pl["sides"]
	var sg: float = sides[0]
	var off := (Vector2(node.position.x, node.position.z) - c).dot(normal)
	for candidate: float in sides:
		if signf(off) == candidate:
			sg = candidate
	fg["mode"] = "out"
	fg["pts"] = [c + normal * sg * 4.2 + (pl["dir"] as Vector2) * _rng.randf_range(-1.0, 1.0), pl["doors"][sg]]


## A train calls at a station: those waiting get on (as many as there's room for), and some of
## those aboard get off; everyone, if the train goes no further.
func _call_at(t: Dictionary, id: String, way: float) -> void:
	if not _plats.has(id):
		return
	var pl: Dictionary = _plats[id]
	var stop_d := float((pl["it"] as Dictionary)["d"])
	var further := false
	for stop in t["stops"]:
		if (float(stop[0]) - stop_d) * way > 1.0:
			further = true
	var aboard := float(t["load"])
	var off := roundf(aboard * (0.45 if further else 1.0))
	aboard -= off
	var c: Vector2 = pl["c"]
	var dir: Vector2 = pl["dir"]
	var normal: Vector2 = pl["normal"]
	var sides: Array = pl["sides"]
	# Those getting off: up to a dozen are seen walking away.
	for k in mini(int(off), 12):
		var sg: float = sides[_rng.randi() % sides.size()]
		var from := c + dir * _rng.randf_range(-float(pl["half"]), float(pl["half"])) + normal * sg * 1.9
		var fig := _figure(pl, from)
		var fg := {"node": fig, "mode": "out", "slot": -1, "hold": 0.4 + 0.25 * k, "pts": []}
		_leave(pl, fg)
		(pl["figs"] as Array).append(fg)
	# Those waiting step aboard, one after another.
	var turn := 0
	for fg in pl["figs"]:
		if str(fg["mode"]) != "wait" or aboard >= SEATS:
			continue
		var node: Node3D = fg["node"]
		var here := Vector2(node.position.x, node.position.z)
		var side_of := signf((here - c).dot(normal))
		fg["mode"] = "board"
		fg["hold"] = 0.8 + 0.2 * turn
		fg["pts"] = [c + dir * (here - c).dot(dir) + normal * side_of * 1.7]
		turn += 1
		aboard += 1.0
	t["load"] = aboard


## The name board over a station, and the cars in a park-and-ride's lot.
func _show_board(pl: Dictionary) -> void:
	var it: Dictionary = pl["it"]
	(pl["board"] as Label3D).text = "%s\n%d boarded today" % [station_name(it), int(float(it.get("today", 0.0)))]
	if str(it["kind"]) != "st_parkride":
		return
	var want := 2
	if float(demand(it)["out"]) > 0.0:
		want = clampi(roundi(lot_fill(s.hour()) * 38.0) + 2, 0, (pl["lot_order"] as Array).size())
	if want == int(pl["lot_n"]):
		return
	pl["lot_n"] = want
	if pl["lot"] != null:
		(pl["lot"] as Node).queue_free()
	var bt := Batch.new()
	var c: Vector2 = pl["c"]
	var dir: Vector2 = pl["dir"]
	var normal: Vector2 = pl["normal"]
	var side := float(it["side"])
	var w := float(it.get("host_w", FWY_W))
	var yaw := atan2(dir.x, dir.y)
	var colors: Array = s.CAR_COLORS.values()
	for k in want:
		var row: int = pl["lot_order"][k][0]
		var slot: int = pl["lot_order"][k][1]
		var off := w / 2.0 + 14.0 + row * 11.0 + (0.0 if row % 2 == 0 else -4.5)
		var q := c + dir * (-27.5 + slot * 5.5) + normal * side * off
		s._car(bt, _at(q, float(s.ground(q.x, q.y)) + 0.14), yaw + PI / 2.0, colors[(row * 7 + slot * 3 + hash(str(it["id"]))) % colors.size()])
	var mesh: MeshInstance3D = bt.commit(s._mat, "LotCars")
	(pl["root"] as Node3D).add_child(mesh)
	pl["lot"] = mesh
