extends RefCounted
## Roads (0.0.4): traffic up the valley, and the wagon trail cut in the summer of 1826
## along the back of the Hales' built ground, between the creek-side lots and the higher
## ground (owner, 29 Nov). The trail is a record from the day it's cut (who, when, its
## line), so later roads can follow it or not.
##
## A road record: {id, name, kind, side, offset_m, points [[x, z], ...], length_m,
## hours_needed, hours_done, share ("together" | "ourselves" | "neighbors"),
## status ("cutting" | "complete"), proposed, built, builders {name: hours}, history}.

const Exchange = preload("res://scripts/simulation/exchange.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Traffic = preload("res://scripts/simulation/traffic.gd")

const HALES := "hales"
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = WorldData.load_json("res://data/rules/roads.json")
	return _data


static func T() -> Dictionary:
	return data().get("trail", {})


static func today(sim) -> int:
	return Settlers.today_no(sim)


# --- Traffic up the valley ----------------------------------------------------------

## Everyone who has come up the valley road: each visitor, and each family's wagon
## arriving or leaving. Counted from the records, so older saves count too.
static func traffic(sim) -> Array:
	var out: Array = []
	for v in sim.visits:
		out.append({"date": str(v.get("date", "")), "kind": str(v.get("kind", ""))})
	for n in sim.neighbors:
		if n.has("arrived"):
			out.append({"date": str(n["arrived"]), "kind": "family"})
		if n.has("left"):
			out.append({"date": str(n["left"]), "kind": "family"})
	return out


static func traffic_count(sim) -> int:
	return traffic(sim).size() + int(trail(sim).get("passed_total", 0))


# --- The trail's line ---------------------------------------------------------------

## The trail follows the valley at the back of the Hales' built ground: the same
## distance from the creek as the far corner of their lot on the side their house is
## on, plus a few metres, from one end of the zone to the other.
static func plan_line(sim) -> Dictionary:
	var home := WorldData.vec3(sim.founders_home().get("position", {}))  # (the Hales' place, whoever the household is: step 52)
	var first := WorldData.vec3(sim.find_any_building("building_000001").get("position", {}))
	var side := signf(first.x - sim.terrain.creek_x(first.z))
	if side == 0.0:
		side = 1.0
	var claim: Dictionary = sim.founders_claim()
	var off := 0.0
	if not claim.is_empty():
		for p in sim.claim_corners(claim):
			off = maxf(off, side * ((p as Vector3).x - sim.terrain.creek_x((p as Vector3).z)))
	# Behind the house too, whatever the lot.
	off = maxf(off, side * (home.x - sim.terrain.creek_x(home.z)) + 20.0)
	off += float(T().get("beyond_claim_m", 4))
	var o: Vector3 = sim.zone_origin()
	var size: float = sim.zone_size()
	var step := float(T().get("sample_m", 6))
	var pts: Array = []
	var z := o.z + 4.0
	while z <= o.z + size - 4.0:
		var x: float = sim.terrain.creek_x(z) + side * off
		# The creek wanders; the trail keeps behind the lot where the lot reaches out to it.
		if not claim.is_empty() and sim.in_claim(claim, x, z):
			var guard := 0
			while sim.in_claim(claim, x, z) and guard < 400:
				x += side
				guard += 1
			x += side * float(T().get("beyond_claim_m", 4))
		if x > o.x + 4.0 and x < o.x + size - 4.0:
			pts.append([snappedf(x, 0.1), snappedf(z, 0.1)])
		z += step
	var length := 0.0
	for i in range(1, pts.size()):
		length += Vector2(float(pts[i][0]), float(pts[i][1])).distance_to(Vector2(float(pts[i - 1][0]), float(pts[i - 1][1])))
	return {"side": side, "offset_m": snappedf(off, 0.1), "points": pts, "length_m": snappedf(length, 1.0)}


static func trail(sim) -> Dictionary:
	for r in sim.roads:
		if str(r.get("kind", "")) == str(T().get("kind", "wagon trail")):
			return r
	return {}


## The point along the trail where the cutting has got to: it starts behind the Hales'
## house and works outward both ways.
static func _start_index(sim, r: Dictionary) -> int:
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var best := 0
	var best_d := INF
	var pts: Array = r["points"]
	for i in pts.size():
		var d := Vector2(float(pts[i][0]), float(pts[i][1])).distance_squared_to(Vector2(home.x, home.z))
		if d < best_d:
			best_d = d
			best = i
	return best


## Points in the order they're cut: nearest the house first, alternating outward.
static func cut_order(sim, r: Dictionary) -> Array:
	var n: int = (r["points"] as Array).size()
	var i0 := clampi(int(r.get("start", _start_index(sim, r))), 0, maxi(n - 1, 0))
	var out: Array = [i0]
	var k := 1
	while out.size() < n:
		if i0 + k < n:
			out.append(i0 + k)
		if i0 - k >= 0:
			out.append(i0 - k)
		k += 1
	return out


static func cut_points(sim, r: Dictionary) -> Array:
	var frac := 1.0 if str(r.get("status", "")) == "complete" else clampf(float(r.get("hours_done", 0.0)) / maxf(float(r.get("hours_needed", 1.0)), 1.0), 0.0, 1.0)
	var order := cut_order(sim, r)
	var cut := order.slice(0, roundi(frac * order.size()))
	cut.sort()
	return cut


## Where the next stretch of work is: the first uncut point in the cutting order.
static func work_site(sim, r: Dictionary) -> Dictionary:
	if str(r.get("status", "")) == "complete":
		return Traffic.upkeep_site(sim, r)
	var order := cut_order(sim, r)
	var done := roundi(clampf(float(r.get("hours_done", 0.0)) / maxf(float(r.get("hours_needed", 1.0)), 1.0), 0.0, 1.0) * order.size())
	var i: int = order[mini(done, order.size() - 1)]
	var p: Array = r["points"][i]
	return {"x": float(p[0]), "z": float(p[1])}


## Ground cells of the cut stretches, for drawing: [x, z] every metre along each cut segment.
static func cells(sim) -> Array:
	var out: Array = []
	for r in sim.roads:
		var pts: Array = r["points"]
		var cut := cut_points(sim, r)
		var have := {}
		for i in cut:
			have[int(i)] = true
		for i in range(pts.size() - 1):
			if not (have.has(i) and have.has(i + 1)):
				continue
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var steps := maxi(ceili(a.distance_to(b)), 1)
			for s in steps:
				var p := a.lerp(b, float(s) / steps)
				out.append([p.x, p.y])
		# The way down to the ford and up the far side to the pass (step 31).
		if str(r.get("status", "")) == "complete" and r.has("ford"):
			var tail: Array = Traffic.through_route(sim, r)
			tail = tail.slice(maxi(tail.size() - 4, 0))
			for i in range(tail.size() - 1):
				var a2 := Vector2(float(tail[i][0]), float(tail[i][1]))
				var b2 := Vector2(float(tail[i + 1][0]), float(tail[i + 1][1]))
				var steps2 := maxi(ceili(a2.distance_to(b2)), 1)
				for s2 in steps2:
					var p2 := a2.lerp(b2, float(s2) / steps2)
					out.append([p2.x, p2.y])
	return out


# --- Each morning ------------------------------------------------------------------

static func day_start(sim) -> void:
	var r := trail(sim)
	if r.is_empty():
		_maybe_propose(sim)
	elif str(r.get("status", "")) == "deferred":
		if sim.clock.year > int(r.get("deferred_year", 0)):
			sim.roads.erase(r)
			_maybe_propose(sim)
	else:
		Traffic.day_start(sim)


static func _neighbor_here(sim) -> Dictionary:
	var ns := neighbors_here(sim)
	return ns[0] if not ns.is_empty() else {}


## Every neighbour family living in the valley now (the Pratts, the Whitcombs...).
static func neighbors_here(sim) -> Array:
	return sim.neighbors.filter(func(n): return not n.has("left") and not Settlers.living(n).is_empty())


static func _families_text(ns: Array) -> String:
	var names: Array = ns.map(func(n): return "the " + Settlers.plural(n))
	if names.size() <= 1:
		return "".join(PackedStringArray(names))
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), str(names[-1])]


static func _maybe_propose(sim) -> void:
	var t := T()
	if sim.clock.year < int(t.get("from_year", 1826)) or not Settlers.month_in(sim, t.get("months", [6, 7, 8])):
		return
	if traffic_count(sim) < int(t.get("min_traffic", 8)):
		return
	if sim.requests.any(func(q): return str(q["kind"]) == "road_trail" and str(q["status"]) == "pending"):
		return
	var line := plan_line(sim)
	var hours := ceilf(float(line["length_m"]) * float(t.get("hours_per_m", 0.15)))
	var n := _neighbor_here(sim)
	var count := traffic_count(sim)
	var text := "Since the %s came, %d parties have come up the valley: merchants with pack mules, trappers, travelers on foot, a herder with a bull, families with their wagons. Their wheels and hooves are cutting ruts across the lower ground by the creek, between the houses and the gardens." % [sim.household.plural(), count]
	var options: Array = []
	if not n.is_empty():
		var who := str(Exchange._head(n).get("name", "Their head of household"))
		text += " %s proposes cutting a proper wagon trail along the back of the %s' built ground, at the foot of the higher ground: about %s from one end of the valley to the other, keeping the wagons off the gardens and leaving the higher ground open for the families to come. It's about %d hours of clearing and felling." % [
			who, sim.household.plural(), sim.tok("m", float(line["length_m"])), int(hours)]
		var ns := neighbors_here(sim)
		var fams := _families_text(ns)
		if ns.size() > 1:
			text += " The newer families would put their hands to it too: %s." % fams
		options = [
			{"id": "together", "label": "Cut it together", "detail": "About %d hours from the %s, the rest from %s." % [int(hours / float(ns.size() + 1)), sim.household.plural(), fams]},
			{"id": "ourselves", "label": "The %s cut it" % sim.household.plural(), "detail": "All %d hours from the %s; it runs along their land." % [int(hours), sim.household.plural()]},
			{"id": "neighbors", "label": "Leave it to %s" % fams, "detail": "They cut it on their own; it takes them longer."}]
	else:
		text += " A wagon trail along the back of the %s' built ground, at the foot of the higher ground, would keep them off the gardens and leave the higher ground open for the families to come: about %s, about %d hours of clearing and felling." % [
			sim.household.plural(), sim.tok("m", float(line["length_m"])), int(hours)]
		options = [
			{"id": "ourselves", "label": "Cut the trail", "detail": "%d hours from the %s, when hands are free." % [int(hours), sim.household.plural()]},
			{"id": "later", "label": "Not this year", "detail": "The ruts go on; it comes up again next summer."}]
	var r := {"id": "road_%03d" % (sim.roads.size() + 1), "name": str(t.get("name", "The valley trail")), "kind": str(t.get("kind", "wagon trail")),
		"side": line["side"], "offset_m": line["offset_m"], "points": line["points"], "length_m": line["length_m"],
		"hours_needed": hours, "hours_done": 0.0, "status": "proposed", "proposed": sim.clock.date_text(),
		"by": str(n.get("id", "")) if not n.is_empty() else "", "builders": {}, "history": []}
	r["start"] = _start_index(sim, r)
	sim.roads.append(r)
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "road_trail", "from": str(n.get("id", HALES)) if not n.is_empty() else HALES,
		"road": r["id"], "date": sim.clock.date_text(), "day": today(sim), "title": "A wagon trail up the valley", "text": text, "options": options, "status": "pending"}
	Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var r := {}
	for x in sim.roads:
		if str(x["id"]) == str(req.get("road", "")):
			r = x
	if r.is_empty():
		return
	var n := Settlers.find(sim, str(r.get("by", ""))) if str(r.get("by", "")) != "" else {}
	var t := T()
	var label := "the %s" % (Settlers.plural(n) if not n.is_empty() else "trail")
	if option_id == "later":
		r["status"] = "deferred"
		r["deferred_year"] = sim.clock.year
		sim.log_event("The wagon trail will wait. The ruts across the lower ground go on.")
	else:
		r["status"] = "cutting"
		r["share"] = option_id
		(r["history"] as Array).append({"date": sim.clock.date_text(), "event": {"together": "Agreed: the %s and the %s cut it together", "ourselves": "The %s undertook to cut it", "neighbors": "Left to the %s to cut"}.get(option_id, "Agreed") % ([sim.household.plural(), Settlers.plural(n)] if option_id == "together" else [Settlers.plural(n) if option_id == "neighbors" else sim.household.plural()])})
		for nb in neighbors_here(sim):
			var key := str((t.get("regard", {}) as Dictionary).get(option_id, ""))
			if key != "":
				Exchange._regard(sim, nb, key, {"together": "The %s are cutting the wagon trail with us", "ourselves": "The %s cut the wagon trail themselves", "neighbors": "The %s left the wagon trail to us"}.get(option_id, "") % sim.household.plural())
		sim.log_event({"together": "The %s and the %s will cut a wagon trail along the back of the %s' lot.", "ourselves": "The %s will cut a wagon trail along the back of their lot.", "neighbors": "The %s will cut the wagon trail along the back of the %s' lot."}.get(option_id, "") % (
			[sim.household.plural(), Settlers.plural(n), sim.household.plural()] if option_id == "together" else ([sim.household.plural()] if option_id == "ourselves" else [Settlers.plural(n), sim.household.plural()])))
	Exchange.witness_label(sim, label, str((t.get("witness", {}) as Dictionary).get(option_id, "kept")), _option_label(req, option_id))
	sim.changed.emit()
	sim.world_changed.emit()


static func _option_label(req: Dictionary, option_id: String) -> String:
	for o in req.get("options", []):
		if str(o["id"]) == option_id:
			return str(o["label"])
	return option_id


## Who works on it: the Hales unless it was left to the neighbours; the neighbours unless
## the Hales took it on themselves (or they've gone).
static func hales_cut(r: Dictionary) -> bool:
	return str(r.get("status", "")) == "cutting" and str(r.get("share", "")) in ["together", "ourselves"]


static func neighbors_cut(sim, r: Dictionary, n: Dictionary) -> bool:
	if n.has("left"):
		return false
	# Mending is shared by every family in the valley (step 31): each plans its own share.
	if str(r.get("status", "")) == "complete":
		return Traffic.owes_mending(sim, r, str(n["id"]))
	return str(r.get("status", "")) == "cutting" and str(r.get("share", "")) in ["together", "neighbors"]


## Hours of clearing done on the trail, by whom.
static func add_hours(sim, r: Dictionary, hours: float, who: String, party := "") -> void:
	if str(r.get("status", "")) == "complete":
		Traffic.add_upkeep(sim, r, hours, who, party)
		return
	if str(r.get("status", "")) != "cutting":
		return
	r["hours_done"] = float(r.get("hours_done", 0.0)) + hours
	var b: Dictionary = r["builders"]
	b[who] = float(b.get(who, 0.0)) + hours
	sim.paths_changed.emit()
	if float(r["hours_done"]) >= float(r["hours_needed"]):
		_finish(sim, r)
	# A family that has gone can't finish their share: the Hales see it through.
	elif str(r.get("share", "")) == "neighbors" and _neighbor_here(sim).is_empty():
		r["share"] = "ourselves"


static func _finish(sim, r: Dictionary) -> void:
	r["status"] = "complete"
	r["built"] = sim.clock.date_text()
	r["built_year"] = sim.clock.year
	r["condition"] = 100.0
	r["hours_done"] = float(r["hours_needed"])
	# Trees in the way are felled: stumps along the line.
	var within := float(T().get("clear_trees_within_m", 2.5))
	var pts: Array = r["points"]
	var felled := 0
	for tr in sim.trees:
		var i := int(tr["i"])
		if sim.is_felled(i):
			continue
		for k in range(pts.size() - 1):
			if Geometry2D.get_closest_point_to_segment(Vector2(float(tr["x"]), float(tr["z"])), Vector2(float(pts[k][0]), float(pts[k][1])), Vector2(float(pts[k + 1][0]), float(pts[k + 1][1]))).distance_to(Vector2(float(tr["x"]), float(tr["z"]))) < within:
				sim.felled_trees.append(i)
				sim.tree_felled.emit(i)
				felled += 1
				break
	r["trees_felled"] = felled
	var names: Array = (r["builders"] as Dictionary).keys()
	(r["history"] as Array).append({"date": sim.clock.date_text(), "event": "Cut by %s (%d trees felled)" % [_names(names), felled]})
	var home: Dictionary = sim.find_building(sim.household.home)
	if not home.is_empty():
		(home["history"] as Array).append({"date": sim.clock.date_text(), "event": "The valley trail is cut along the back of the lot"})
	var claim: Dictionary = sim.my_claim()
	if not claim.is_empty():
		(claim.get("history", []) as Array).append({"date": sim.clock.date_text(), "event": "The valley trail runs along the back of the lot"})
	var text := "%s is cut: %s along the foot of the higher ground, behind the %s' lot, from one end of the valley to the other. It's rough, a pair of ruts and stumps, but wagons can keep to it now. Cut by %s." % [
		str(r["name"]), sim.tok("m", float(r["length_m"])), sim.household.plural(), _names(names)]
	sim.log_event(text)
	sim.announced.emit("%s is cut" % str(r["name"]), text)
	sim.paths_changed.emit()
	sim.world_changed.emit()


## "Martha, Abel, Ezra and Hannah".
static func _names(names: Array) -> String:
	if names.size() <= 1:
		return "".join(PackedStringArray(names))
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), str(names[-1])]


## For the Land panel.
static func land_lines(sim) -> Array:
	var out: Array = ["Traffic up the valley: %d since the %s came" % [traffic_count(sim), sim.household.plural()]]
	var r := trail(sim)
	if r.is_empty() or str(r.get("status", "")) == "proposed":
		return out
	match str(r.get("status", "")):
		"cutting":
			out.append("%s: being cut, %d of %d hours (%s)" % [str(r["name"]), int(r["hours_done"]), int(r["hours_needed"]), {"together": "with the neighbors", "ourselves": "by the %s" % sim.household.plural(), "neighbors": "by the neighbors"}.get(str(r.get("share", "")), "")])
		"complete":
			out.append("%s: cut %s, %s long" % [str(r["name"]), str(r.get("built", "")), Units_m(sim, float(r["length_m"]))])
			out.append_array(Traffic.land_lines(sim))
		"deferred":
			out.append("%s: put off until next summer" % str(r["name"]))
	return out


static func Units_m(sim, m: float) -> String:
	return sim.tok("m", m)
