extends RefCounted
## Ways the player plots (step 47; owner, 2 Dec: "We see paths being worn as they're walked. We should be able to
## create paths too. Driveways of sorts up to the houses. Stone-lined walkways and trails. Walking paths into the
## wilderness. We should also be able to cut additional wagon trails and plot them.")
##
## Woods trails, footpaths, stone walks, lanes and wagon trails, plotted point by point and cut by the household
## around the day's needs. Each is a record from the day it's staked: its line, what it joins, who cut it and when,
## the trees felled for it and its history (the Thinking Forward study: a road keeps its purpose, alignment and
## history, so a later generation can tell why it runs where it does).
##
## A way record: {id, zone, kind, name, from, to, points [[x, z], ...], length_m, hours_needed, hours_done,
## stone_kg, stone_laid, trees [[i, s], ...] (s: metres along it), felled, firewood_kg,
## status ("staked" | "cutting" | "complete"), staked, built, builders {name: hours}, history}.
## Rules: data/rules/roads.json "ways".

const WorldData = preload("res://scripts/persistence/world_data.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Roads = preload("res://scripts/simulation/roads.gd")


static func W() -> Dictionary:
	return Roads.data().get("ways", {})


static func kinds() -> Dictionary:
	return W().get("kinds", {})


static func kind(k: String) -> Dictionary:
	return kinds().get(k, {})


static func order() -> Array:
	return W().get("order", kinds().keys())


static func find(sim, way_id: String) -> Dictionary:
	for w in sim.ways:
		if str(w.get("id", "")) == way_id:
			return w
	return {}


# --- Lines ------------------------------------------------------------------------

static func _v(p) -> Vector2:
	if p is Vector2:
		return p
	if p is Vector3:
		return Vector2(p.x, p.z)
	return Vector2(float(p[0]), float(p[1]))


static func length_of(points: Array) -> float:
	var t := 0.0
	for i in range(1, points.size()):
		t += _v(points[i]).distance_to(_v(points[i - 1]))
	return t


## The point s metres along the line.
static func point_at(points: Array, s: float) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var left := maxf(s, 0.0)
	for i in range(1, points.size()):
		var a := _v(points[i - 1])
		var b := _v(points[i])
		var l := a.distance_to(b)
		if left <= l:
			return a.lerp(b, left / maxf(l, 0.001))
		left -= l
	return _v(points[-1])


## The point on the line nearest p: [s (metres along it), the point, its distance from p].
static func project(points: Array, p: Vector2) -> Array:
	var best_d := INF
	var best_s := 0.0
	var best_q := _v(points[0]) if not points.is_empty() else Vector2.ZERO
	var run := 0.0
	for i in range(1, points.size()):
		var a := _v(points[i - 1])
		var b := _v(points[i])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < best_d:
			best_d = d
			best_q = q
			best_s = run + a.distance_to(q)
		run += a.distance_to(b)
	return [best_s, best_q, best_d]


## The line between s0 and s1 metres along it, as points from s0 to s1 (backwards if s1 < s0).
static func stretch(points: Array, s0: float, s1: float) -> Array:
	var lo := minf(s0, s1)
	var hi := maxf(s0, s1)
	var out: Array = [point_at(points, lo)]
	var run := 0.0
	for i in range(1, points.size()):
		run += _v(points[i]).distance_to(_v(points[i - 1]))
		if run > lo + 0.01 and run < hi - 0.01:
			out.append(_v(points[i]))
	out.append(point_at(points, hi))
	if s1 < s0:
		out.reverse()
	return out


## Metres of it cut so far.
static func cut_m(w: Dictionary) -> float:
	if str(w.get("status", "")) == "complete":
		return float(w["length_m"])
	return float(w["length_m"]) * clampf(float(w.get("hours_done", 0.0)) / maxf(float(w.get("hours_needed", 1.0)), 0.01), 0.0, 1.0)


static func hours_left(w: Dictionary) -> float:
	return maxf(float(w.get("hours_needed", 0.0)) - float(w.get("hours_done", 0.0)), 0.0)


# --- Plotting -------------------------------------------------------------------------

## What a way along these points would take, or why it can't go there:
## {ok, why, kind, length_m, hours, stone_kg, trees [[i, s]...], from, to, name, steepest}.
static func plan(sim, kind_id: String, points: Array) -> Dictionary:
	var k := kind(kind_id)
	var w := W()
	var length := length_of(points)
	var out := {"ok": false, "why": "", "kind": kind_id, "length_m": snappedf(length, 0.1), "hours": 0.0, "stone_kg": 0.0,
		"trees": [], "from": "", "to": "", "name": "", "steepest": 0.0}
	if k.is_empty():
		out["why"] = "Not a kind of path."
		return out
	if points.size() < 2 or length < float(w.get("min_length_m", 4)):
		out["why"] = "Click where it goes next."
		return out
	if points.size() > int(w.get("max_points", 40)):
		out["why"] = "That's as many turns as one plotting takes: finish it here and plot on from its end."
	elif length > float(w.get("max_length_m", 1500)):
		out["why"] = "Longer than one plotting takes: finish it here and plot on from its end."
	var o: Vector3 = sim.zone_origin()
	var size: float = sim.zone_size()
	var fells := bool(k.get("fells_trees", false))
	var step := 1.0
	var n := maxi(ceili(length / step), 1)
	var heights: Array = []
	var blds: Array = sim.all_buildings()
	for i in n + 1:
		var s := length * float(i) / float(n)
		var p := point_at(points, s)
		if str(out["why"]) == "" and (p.x < o.x + 2.0 or p.y < o.z + 2.0 or p.x > o.x + size - 2.0 or p.y > o.z + size - 2.0):
			out["why"] = "It runs off the edge of the valley."
		if sim.terrain:
			if str(out["why"]) == "" and sim.terrain.distance_to_creek(p.x, p.y) < sim.terrain.channel_half_width + 0.4:
				out["why"] = "A path can't cross the creek: end it at the water or at a footbridge, and plot on from the far side."
			heights.append(float(sim.terrain.height(p.x, p.y)))
		if str(out["why"]) == "" and s > 2.5 and s < length - 2.5:
			for b in blds:
				if _in_footprint(b, p, 0.3):
					out["why"] = "It runs through %s." % _bname(sim, b)
					break
		if str(out["why"]) == "" and fells and sim.on_others_land(p.x, p.y):
			out["why"] = "A %s fells the trees in its line: it can't be cut across another family's land. Keep it to your claim or open ground." % str(k.get("word", "lane"))
	# Terrain isn't cosmetic: a wagon road manages about 1 in 8 for any distance (taken over 12 m), a farm lane 1 in 6,
	# and a short pitch (over 4 m) a little steeper; people climb much steeper.
	var ds := length / float(n)
	var ruling := 0.0
	var pitch := 0.0
	var span := mini(12, heights.size() - 1)
	for i in range(span, heights.size()):
		ruling = maxf(ruling, absf(float(heights[i]) - float(heights[i - span])) / (span * ds))
	for i in range(mini(4, heights.size() - 1), heights.size()):
		pitch = maxf(pitch, absf(float(heights[i]) - float(heights[i - mini(4, heights.size() - 1)])) / (mini(4, heights.size() - 1) * ds))
	var pf := float(w.get("pitch_factor", 1.8))
	out["steepest"] = snappedf(maxf(ruling, pitch / pf), 0.001)
	var max_grade := float(k.get("max_grade", 1.0))
	if str(out["why"]) == "" and (ruling > max_grade or pitch > max_grade * pf):
		var worst := ruling if ruling > max_grade else pitch
		out["why"] = "Too steep for a %s: a rise of 1 in %d here; it manages about 1 in %d (1 in %d for a short pitch). Go round, or slant across the slope." % [
			str(k.get("word", "path")), maxi(roundi(1.0 / maxf(worst, 0.001)), 1), roundi(1.0 / max_grade), roundi(1.0 / (max_grade * pf))]
	if fells:
		var clear := float(k.get("clear_m", 2.0))
		for tr in sim.trees:
			var i := int(tr["i"])
			if sim.is_felled(i):
				continue
			var tp := Vector2(float(tr["x"]), float(tr["z"]))
			# A quick test first: most trees are nowhere near the line.
			var pr := project(points, tp)
			if float(pr[2]) < clear:
				(out["trees"] as Array).append([i, snappedf(float(pr[0]), 0.1)])
	out["hours"] = ceilf(length * float(k.get("hours_per_m", 0.1)) + (out["trees"] as Array).size() * float(k.get("hours_per_tree", 0.0)))
	out["stone_kg"] = snappedf(length * float(k.get("stone_kg_per_m", 0.0)), 10.0)
	out["from"] = place_name(sim, _v(points[0]))
	out["to"] = place_name(sim, _v(points[-1]))
	out["name"] = make_name(kind_id, str(out["from"]), str(out["to"]))
	out["ok"] = str(out["why"]) == ""
	return out


static func _in_footprint(b: Dictionary, p: Vector2, margin: float) -> bool:
	var fp: Dictionary = b.get("footprint", {})
	if fp.is_empty():
		return false
	var c := WorldData.vec3(b.get("position", {}))
	var th := deg_to_rad(float(b.get("rotation_y_degrees", 0.0)))
	var d := p - Vector2(c.x, c.z)
	# Into the building's own frame (rotation about y).
	var lx := d.x * cos(th) - d.y * sin(th)
	var lz := d.x * sin(th) + d.y * cos(th)
	return absf(lx) <= float(fp.get("width", 4)) / 2.0 + margin and absf(lz) <= float(fp.get("depth", 4)) / 2.0 + margin


static func _bname(sim, b: Dictionary) -> String:
	if str(b.get("id", "")) == str(sim.household.home):
		return "the house"
	var nm := str(b.get("name", "a building"))
	if nm.begins_with("The "):
		return "the " + nm.substr(4)
	if str(b.get("type", "")) == "garden_plot" and str(b.get("owner", "")) == "":
		return "the garden"
	if nm.get_slice(" ", 0).contains("'"):
		return nm  # "Reed's store"
	return "the " + nm.substr(0, 1).to_lower() + nm.substr(1)


## What's at a place, for a way's name: "the house", "the creek", "the woodshed", "the Pratts' cabin",
## "the valley trail", "the woods", or "" for open ground.
static func place_name(sim, p: Vector2) -> String:
	# At the water's edge, it's the creek, whatever's near.
	if sim.terrain and sim.terrain.distance_to_creek(p.x, p.y) < sim.terrain.channel_half_width + 3.0:
		return "the creek"
	var home: Dictionary = sim.find_building(sim.household.home) if sim.household else {}
	if not home.is_empty():
		if _in_footprint(home, p, 4.0):
			return "the house"
	var best := ""
	var best_d := 7.0
	for b in sim.all_buildings():
		var t := str(b.get("type", ""))
		if t in ["camp"]:
			continue
		var c := WorldData.vec3(b.get("position", {}))
		var fp: Dictionary = b.get("footprint", {})
		var d := Vector2(c.x, c.z).distance_to(p) - maxf(float(fp.get("width", 3)), float(fp.get("depth", 3))) / 2.0
		if d < best_d:
			best_d = d
			best = _bname(sim, b)
	if best != "":
		return best
	if sim.terrain and sim.terrain.distance_to_creek(p.x, p.y) < sim.terrain.channel_half_width + 5.0:
		return "the creek"
	var tr: Dictionary = Roads.trail(sim)
	if not tr.is_empty() and str(tr.get("status", "")) == "complete" and float(project(tr["points"], p)[2]) < 4.0:
		return str(tr.get("name", "the valley trail")).replace("The ", "the ")
	for w in sim.ways:
		if str(w.get("status", "")) == "complete" and float(project(w["points"], p)[2]) < 2.0:
			return str(w.get("name", "")).replace("The ", "the ")
	var near := 0
	for t in sim.trees:
		if not sim.is_felled(int(t["i"])) and Vector2(float(t["x"]), float(t["z"])).distance_squared_to(p) < 144.0:
			near += 1
			if near >= 3:
				return "the woods"
	return ""


## "The footpath from the house to the creek", "The lane up to the house", "The trail into the woods".
static func make_name(kind_id: String, from: String, to: String) -> String:
	var word := str(kind(kind_id).get("word", "path"))
	if to == "the house" and from != "the house":
		return ("The %s from %s up to the house" % [word, from]) if from != "" else "The %s up to the house" % word
	if to == "the woods":
		return ("The %s from %s into the woods" % [word, from]) if from != "" and from != "the woods" else "The %s into the woods" % word
	if from != "" and to != "" and from != to:
		return "The %s from %s to %s" % [word, from, to]
	if to != "":
		return "The %s to %s" % [word, to]
	if from != "":
		return "The %s from %s" % [word, from]
	return "A %s" % word


## Stakes out a way the player has plotted. Returns its id, or "" if it can't go there.
static func stake(sim, kind_id: String, points: Array) -> String:
	var pl := plan(sim, kind_id, points)
	if not bool(pl["ok"]):
		return ""
	var k := kind(kind_id)
	var num := 1
	for w in sim.ways:
		num = maxi(num, int(str(w.get("id", "way_000")).trim_prefix("way_")) + 1)
	var pts: Array = []
	for p in points:
		var v := _v(p)
		pts.append([snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
	var w := {"id": "way_%03d" % num, "zone": sim.active_zone, "kind": kind_id, "name": pl["name"], "from": pl["from"], "to": pl["to"],
		"points": pts, "length_m": snappedf(length_of(pts), 0.1), "hours_needed": float(pl["hours"]), "hours_done": 0.0,
		"stone_kg": float(pl["stone_kg"]), "stone_laid": 0.0, "trees": pl["trees"], "felled": 0, "firewood_kg": 0.0,
		"status": "staked", "staked": sim.clock.date_text(), "builders": {},
		"history": [{"date": sim.clock.date_text(), "event": "Staked out: %s, %s" % [str(k.get("label", "")).to_lower(), sim.tok("m", float(pl["length_m"]))]}]}
	sim.ways.append(w)
	var extra := ""
	if float(pl["stone_kg"]) > 0.0:
		extra = " and %s of stone" % sim.tok("kg", float(pl["stone_kg"]))
	if not (pl["trees"] as Array).is_empty():
		extra += "; %d tree%s in its line to fell" % [(pl["trees"] as Array).size(), "" if (pl["trees"] as Array).size() == 1 else "s"]
	sim.log_event("%s staked out: %s, about %d hours of work%s. It's cut when hands are free." % [str(w["name"]), sim.tok("m", float(w["length_m"])), int(w["hours_needed"]), extra])
	sim.ways_changed()
	return str(w["id"])


## Stops work on a way: one not yet begun is taken up; one partly cut stays as far as it's cut.
static func call_off(sim, way_id: String) -> void:
	var w := find(sim, way_id)
	if w.is_empty() or str(w.get("status", "")) == "complete":
		return
	for t in sim.tasks.duplicate():
		if str(t.get("way", "")) == way_id and str(t.get("person", "")) == "":
			sim.tasks.erase(t)
	var cut := cut_m(w)
	if cut < float(W().get("min_length_m", 4)):
		sim.ways.erase(w)
		sim.log_event("%s is called off; the stakes are pulled up." % str(w["name"]))
	else:
		var pts: Array = stretch(w["points"], 0.0, cut).map(func(v): return [snappedf((v as Vector2).x, 0.1), snappedf((v as Vector2).y, 0.1)])
		w["points"] = pts
		w["length_m"] = snappedf(length_of(pts), 0.1)
		w["trees"] = (w["trees"] as Array).filter(func(t): return float(t[1]) <= cut)
		w["hours_needed"] = float(w["hours_done"])
		w["stone_kg"] = float(w.get("stone_laid", 0.0))
		w["to"] = place_name(sim, _v(pts[-1]))
		(w["history"] as Array).append({"date": sim.clock.date_text(), "event": "Stopped at %s; the rest of the stakes pulled up" % sim.tok("m", float(w["length_m"]))})
		_finish(sim, w)
	sim.ways_changed()


# --- The work -------------------------------------------------------------------------

## The way the household works on next: the one staked first that isn't finished.
static func next_to_cut(sim) -> Dictionary:
	for w in sim.ways:
		if str(w.get("status", "")) in ["staked", "cutting"]:
			return w
	return {}


## Where the next stretch is cut: ahead of what's done (and of the stints already promised).
static func work_site(w: Dictionary, ahead_hours := 0.0) -> Dictionary:
	var frac := clampf((float(w.get("hours_done", 0.0)) + ahead_hours) / maxf(float(w["hours_needed"]), 0.01), 0.0, 1.0)
	var p := point_at(w["points"], minf(frac * float(w["length_m"]) + 1.0, float(w["length_m"])))
	return {"x": snappedf(p.x, 0.1), "z": snappedf(p.y, 0.1)}


## Stone a stretch of this many hours' work needs from the heap.
static func stone_for_hours(w: Dictionary, hours: float) -> float:
	var k := kind(str(w["kind"]))
	var per_m := float(k.get("stone_kg_per_m", 0.0))
	if per_m <= 0.0:
		return 0.0
	var m := hours / maxf(float(w["hours_needed"]), 0.01) * float(w["length_m"])
	return minf(m * per_m, maxf(float(w.get("stone_kg", 0.0)) - float(w.get("stone_laid", 0.0)), 0.0))


## Hours of work done on a way: the stretch is cut, the trees in it come down (the wood to the woodpile), the stone
## laid from the heap; then it's finished. Returns what was done, for the journal.
static func add_hours(sim, w: Dictionary, hours: float, m: Dictionary) -> String:
	if str(w.get("status", "")) == "complete":
		return ""
	var k := kind(str(w["kind"]))
	var h := hours
	# Stone from the heap: a stone walk goes only as far as there's stone for.
	var stone_need := stone_for_hours(w, h)
	if stone_need > 0.0:
		var have := float(sim.stock.get("stone", 0.0))
		if have < stone_need:
			h *= have / stone_need
			stone_need = have
		sim.stock["stone"] = have - stone_need
		w["stone_laid"] = float(w.get("stone_laid", 0.0)) + stone_need
	var before := cut_m(w)
	w["hours_done"] = minf(float(w.get("hours_done", 0.0)) + h, float(w["hours_needed"]))
	if str(w.get("status", "")) == "staked":
		w["status"] = "cutting"
		(w["history"] as Array).append({"date": sim.clock.date_text(), "event": "Work begun"})
	var who := Household.first_name(m)
	var b: Dictionary = w["builders"]
	b[who] = float(b.get(who, 0.0)) + h
	var after := cut_m(w)
	var down := 0
	for t in w.get("trees", []):
		var i := int(t[0])
		if float(t[1]) > before - 0.01 and float(t[1]) <= after + 0.01 and not sim.is_felled(i):
			sim.felled_trees.append(i)
			sim.tree_felled.emit(i)
			down += 1
	var wood := 0.0
	if down > 0:
		w["felled"] = int(w.get("felled", 0)) + down
		var per := float(W().get("firewood_per_tree_kg", 120))
		wood = minf(down * per, maxf(sim.capacity("firewood") - float(sim.stock.get("firewood", 0.0)), 0.0))
		sim.stock["firewood"] = float(sim.stock.get("firewood", 0.0)) + wood
		w["firewood_kg"] = float(w.get("firewood_kg", 0.0)) + wood
	var what := "%s of %s cut" % [sim.tok("m", after - before), str(w["name"]).replace("The ", "the ")]
	if stone_need > 0.0:
		what = "%s of %s laid, %s of stone" % [sim.tok("m", after - before), str(w["name"]).replace("The ", "the "), sim.tok("kg", stone_need)]
	if down > 0:
		what += "; %d tree%s felled%s" % [down, "" if down == 1 else "s", (", %s of firewood" % sim.tok("kg", wood)) if wood > 0.0 else ""]
	if float(w["hours_done"]) >= float(w["hours_needed"]) - 0.01:
		_finish(sim, w)
	sim.ways_changed()
	return what


static func _finish(sim, w: Dictionary) -> void:
	w["status"] = "complete"
	w["built"] = sim.clock.date_text()
	w["built_year"] = sim.clock.year
	w["hours_done"] = float(w["hours_needed"])
	var k := kind(str(w["kind"]))
	var names: Array = (w["builders"] as Dictionary).keys()
	var by := Roads._names(names) if not names.is_empty() else "the household"
	var verb := "Laid" if float(k.get("stone_kg_per_m", 0.0)) > 0.0 else "Cut"
	var ev := "%s by %s" % [verb, by]
	if int(w.get("felled", 0)) > 0:
		ev += " (%d tree%s felled)" % [int(w["felled"]), "" if int(w["felled"]) == 1 else "s"]
	(w["history"] as Array).append({"date": sim.clock.date_text(), "event": ev})
	if str(w.get("from", "")) == "the house" or str(w.get("to", "")) == "the house":
		var home: Dictionary = sim.find_building(sim.household.home)
		if not home.is_empty():
			(home["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s is %s" % [str(w["name"]), "laid" if verb == "Laid" else "cut"]})
	sim.log_event("%s is %s: %s, by %s." % [str(w["name"]), "laid" if verb == "Laid" else "cut", sim.tok("m", float(w["length_m"])), by])


# --- Walking on them --------------------------------------------------------------------

## Per ground cell, the pace a way gives and whether it's dry underfoot: {cell key: [km/h, dry]}; and the cut
## lines, for routing. Worked out again only when a way changes.
static func cache(sim) -> Dictionary:
	if not sim.way_cache.is_empty():
		return sim.way_cache
	var cells := {}
	var lines: Array = []
	for w in sim.ways:
		var cut := cut_m(w)
		if cut < 2.0:
			continue
		var k := kind(str(w["kind"]))
		var speed := float(k.get("speed_kmh", 4.0))
		var dry := bool(k.get("dry", false))
		var line := stretch(w["points"], 0.0, cut)
		lines.append({"id": str(w["id"]), "line": line, "speed": speed, "dry": dry})
		var wide := float(k.get("clear_m", 0.0)) >= 1.5
		var steps := maxi(ceili(cut / 0.5), 1)
		for i in steps + 1:
			var s := cut * float(i) / float(steps)
			var p := point_at(line, s)
			var offs: Array = [Vector2.ZERO]
			if wide:
				var ahead := point_at(line, minf(s + 0.5, cut)) - point_at(line, maxf(s - 0.5, 0.0))
				var side := Vector2(-ahead.y, ahead.x).normalized()
				offs = [Vector2.ZERO, side, -side]
			for o in offs:
				var q: Vector2 = p + o
				var key: String = sim._cell_key(q.x, q.y)
				var have: Array = cells.get(key, [0.0, false])
				cells[key] = [maxf(float(have[0]), speed), bool(have[1]) or dry]
	sim.way_cache = {"cells": cells, "lines": lines}
	return sim.way_cache


## The way from a to b by a made path, when that's quicker than straight across: the points to walk through
## (onto the path, along it, off it), or [] to go straight.
static func route(sim, a: Vector2, b: Vector2) -> Array:
	if sim.ways.is_empty():
		return []
	var lines: Array = cache(sim).get("lines", [])
	if lines.is_empty():
		return []
	var grass := float(sim.path_level(0.0).get("speed_kmh", 3.0))
	var direct := a.distance_to(b) / grass
	var best: Array = []
	var best_t := direct * float(W().get("route_gain", 0.97))
	for l in lines:
		var line: Array = l["line"]
		var pa := project(line, a)
		var pb := project(line, b)
		var along := absf(float(pb[0]) - float(pa[0]))
		if along < 3.0:
			continue
		var t := float(pa[2]) / grass + along / float(l["speed"]) + float(pb[2]) / grass
		if t < best_t:
			best_t = t
			best = stretch(line, float(pa[0]), float(pb[0]))
	return best


## Walking pace on a cell from the ways: 0 if no way runs there; [km/h, dry].
static func speed_at(sim, key: String) -> Array:
	return (cache(sim).get("cells", {}) as Dictionary).get(key, [0.0, false])


# --- Drawing ----------------------------------------------------------------------------

## Ground cells of the cut stretches: [x, z, level] every metre; and along what's staked and not yet cut, a
## chalked line between the stakes (level 7).
static func cells(sim) -> Array:
	var out: Array = []
	for w in sim.ways:
		var cut := cut_m(w)
		var length := float(w["length_m"])
		if cut >= 0.5:
			var lvl := int(kind(str(w["kind"])).get("level", 2))
			var steps := maxi(ceili(cut), 1)
			for i in steps + 1:
				var p := point_at(w["points"], cut * float(i) / float(steps))
				out.append([p.x, p.y, lvl])
		if length - cut > 0.5:
			var n := maxi(ceili((length - cut) / 0.7), 1)
			for i in n + 1:
				var q := point_at(w["points"], cut + (length - cut) * float(i) / float(n))
				out.append([q.x, q.y, 7])
	return out


## Edging stones along the stone walks laid so far: [x, z, turn, size].
static func stones(sim) -> Array:
	var out: Array = []
	for w in sim.ways:
		if float(kind(str(w["kind"])).get("stone_kg_per_m", 0.0)) <= 0.0:
			continue
		var cut := cut_m(w)
		var steps := floori(cut / 0.55)
		for i in steps:
			var s := 0.3 + i * 0.55
			var p := point_at(w["points"], s)
			var ahead := point_at(w["points"], minf(s + 0.3, cut)) - point_at(w["points"], maxf(s - 0.3, 0.0))
			var side := Vector2(-ahead.y, ahead.x).normalized()
			for sgn in [-1.0, 1.0]:
				var q: Vector2 = p + side * 0.72 * sgn
				var hsh := absi(hash(Vector2i(roundi(q.x * 10.0), roundi(q.y * 10.0))))
				out.append([q.x, q.y, float(hsh % 360), 0.8 + float(hsh % 7) * 0.06])
	return out


## Stakes along what's plotted and not yet cut: [x, z], every 5 m.
static func stakes(sim) -> Array:
	var out: Array = []
	for w in sim.ways:
		if str(w.get("status", "")) == "complete":
			continue
		var cut := cut_m(w)
		var length := float(w["length_m"])
		var s := cut + 0.5
		while s <= length:
			var p := point_at(w["points"], s)
			out.append([p.x, p.y])
			s += 5.0
		var e := point_at(w["points"], length)
		out.append([e.x, e.y])
	return out


## The way nearest p, within reach (for clicking one).
static func nearest(sim, p: Vector2, within := 2.0) -> Dictionary:
	var best := {}
	var best_d := within
	for w in sim.ways:
		var d := float(project(w["points"], p)[2])
		if d < best_d:
			best_d = d
			best = w
	return best


# --- For the panel ----------------------------------------------------------------------

static func card_lines(sim, w: Dictionary) -> Array:
	var k := kind(str(w["kind"]))
	var out: Array = []
	out.append("%s · %s" % [str(k.get("label", "")), sim.tok("m", float(w["length_m"]))])
	var ends: Array = []
	if str(w.get("from", "")) != "":
		ends.append(str(w["from"]))
	if str(w.get("to", "")) != "" and str(w.get("to", "")) != str(w.get("from", "")):
		ends.append(str(w["to"]))
	if ends.size() == 2:
		out.append("Joins %s and %s" % ends)
	match str(w.get("status", "")):
		"staked":
			out.append("Staked out %s: about %d hours of work, when hands are free" % [str(w.get("staked", "")), int(w["hours_needed"])])
		"cutting":
			out.append("Being cut: %d of %d hours (%d%%)" % [roundi(float(w["hours_done"])), roundi(float(w["hours_needed"])), roundi(100.0 * float(w["hours_done"]) / maxf(float(w["hours_needed"]), 1.0))])
		"complete":
			out.append("%s %s by %s" % ["Laid" if float(k.get("stone_kg_per_m", 0.0)) > 0.0 else "Cut", str(w.get("built", "")), Roads._names((w["builders"] as Dictionary).keys())])
	if float(w.get("stone_kg", 0.0)) > 0.0:
		out.append("Stone: %s of %s laid" % [sim.tok("kg", float(w.get("stone_laid", 0.0))), sim.tok("kg", float(w["stone_kg"]))])
	var trees := (w.get("trees", []) as Array).size()
	if trees > 0:
		out.append("Trees in its line: %d · felled %d · %s of firewood to the woodpile" % [trees, int(w.get("felled", 0)), sim.tok("kg", float(w.get("firewood_kg", 0.0)))])
	out.append("Walking pace on it: %s (on grass, %s)%s" % [sim.tok("kmh", float(k.get("speed_kmh", 4.0))), sim.tok("kmh", float(sim.path_level(0.0).get("speed_kmh", 3.0))),
		"; dry underfoot in the wet" if bool(k.get("dry", false)) else ""])
	if bool(k.get("wagons", false)):
		out.append("Wide enough for a wagon or a cart")
	return out


## For the Land panel: what's been made.
static func land_lines(sim) -> Array:
	var made: Array = sim.ways.filter(func(w): return str(w.get("status", "")) == "complete")
	var going: Array = sim.ways.filter(func(w): return str(w.get("status", "")) != "complete")
	if made.is_empty() and going.is_empty():
		return []
	var total := 0.0
	for w in made:
		total += float(w["length_m"])
	var out: Array = []
	if not made.is_empty():
		out.append("Paths and lanes made: %d, %s in all" % [made.size(), sim.tok("m", total)])
	if not going.is_empty():
		out.append("Being cut: %s" % ", ".join(PackedStringArray(going.map(func(w): return str(w["name"]).replace("The ", "the ")))))
	return out
