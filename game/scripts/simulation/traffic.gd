extends RefCounted
## Traffic on the valley trail (step 31). Owner, 29 Nov, answering four questions:
## (1) travellers are seen coming and going along the trail (along the old tracks before
## it's cut); (2) wagons cross the creek at a ford, which can't be used in high water, and
## a more substantial bridge comes once there are more people (target 1830); (3) light
## wear and shared upkeep, which in the longer term becomes a sort of "highway department",
## then the real one; (4) more traffic once it's cut: "the new cut will be part of a longer
## improved trail. It should probably connect two larger cities."
##
## The trail record (sim.roads) carries: condition (0..100), the ford, the day's passers,
## how many have passed each year, and any upkeep the families owe it.
## Rules: data/rules/roads.json "traffic".

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")


static func C(sim) -> Dictionary:
	return sim.Roads.data().get("traffic", {})


static func today(sim) -> int:
	return Settlers.today_no(sim)


static func open_trail(sim) -> Dictionary:
	var r: Dictionary = sim.Roads.trail(sim)
	return r if str(r.get("status", "")) == "complete" else {}


# --- Where the road goes ------------------------------------------------------------------

## The ford: where the road leaves the valley at its upper end, across the creek to the
## pass on the far side (the bed falls with z, so the upper end is the low-z end).
static func ford(sim, r: Dictionary) -> Dictionary:
	if r.has("ford"):
		return r["ford"]
	var pts: Array = r["points"]
	if pts.size() < 4:
		return {}
	# Near the upper end, where the way down to the water crosses nobody's claim (a public
	# way between claims, or open land); failing that, the first place past the upper end.
	var i := clampi(int(float(pts.size()) * float(C(sim).get("ford_from_upper_end", 0.12))), 1, pts.size() - 2)
	var side0 := float(r.get("side", 1.0))
	for k in range(1, pts.size() / 2):
		var zk := float(pts[k][1])
		var a := Vector2(float(pts[k][0]), zk)
		var b := Vector2(float(sim.terrain.creek_x(zk)) - side0 * 4.0, zk)
		var clear := true
		for sstep in 21:
			var q := a.lerp(b, float(sstep) / 20.0)
			for c in sim.claims:
				if sim.in_claim(c, q.x, q.y):
					clear = false
					break
			if not clear:
				break
		if clear:
			i = k
			break
	var z := float(pts[i][1])
	var cx: float = sim.terrain.creek_x(z)
	var side := float(r.get("side", 1.0))
	var o: Vector3 = sim.zone_origin()
	var far_x := cx - side * float(C(sim).get("far_spur_m", 60))
	var f := {"x": snappedf(cx, 0.1), "z": snappedf(z, 0.1), "trail_index": i, "near": [float(pts[i][0]), z],
		"far": [snappedf(far_x, 0.1), snappedf(o.z + 4.0, 0.1)], "bank": [snappedf(cx - side * (sim.terrain.channel_half_width + 3.0), 0.1), z],
		"since": str(r.get("built", sim.clock.date_text()))}
	r["ford"] = f
	return f


## True if wagons can cross at the ford today.
static func ford_open(sim) -> bool:
	if sim.creek.is_empty():
		return true
	if bool(sim.creek.get("frozen", false)):
		return true
	if bool(sim.creek.get("flooding", false)):
		return false
	return float(sim.creek.get("stage", 0.0)) <= float(C(sim).get("ford_max_depth_m", 0.6))


## The whole road through the valley, from the lower end to the pass beyond the ford,
## as [x, z] points.
static func through_route(sim, r: Dictionary) -> Array:
	var pts: Array = r["points"]
	var f := ford(sim, r)
	if f.is_empty():
		return pts.duplicate()
	var out: Array = []
	var i := int(f["trail_index"])
	for k in range(pts.size() - 1, i - 1, -1):
		out.append(pts[k])
	out.append([float(f["x"]) + float(r.get("side", 1.0)) * (sim.terrain.channel_half_width + 3.0), float(f["z"])])
	out.append(f["bank"])
	out.append(f["far"])
	return out


## The way a visitor or a family comes in from the lower end of the valley to a spot:
## along the trail (or the old tracks on its line before it's cut), then to the spot.
static func route_to(sim, x: float, z: float) -> Array:
	var r: Dictionary = sim.Roads.trail(sim)
	var pts: Array = r["points"] if not r.is_empty() else sim.Roads.plan_line(sim).get("points", [])
	if pts.is_empty():
		return [[x, z]]
	var best := 0
	var bd := INF
	for k in pts.size():
		var d := Vector2(float(pts[k][0]), float(pts[k][1])).distance_to(Vector2(x, z))
		if d < bd:
			bd = d
			best = k
	var out: Array = []
	for k in range(pts.size() - 1, best - 1, -1):
		out.append(pts[k])
	out.append([x, z])
	return out


## Where along a route (0..1 of its length) as a point.
static func along(route: Array, t: float) -> Vector2:
	if route.is_empty():
		return Vector2.ZERO
	var total := 0.0
	for k in range(1, route.size()):
		total += Vector2(float(route[k][0]), float(route[k][1])).distance_to(Vector2(float(route[k - 1][0]), float(route[k - 1][1])))
	var want := clampf(t, 0.0, 1.0) * total
	for k in range(1, route.size()):
		var a := Vector2(float(route[k - 1][0]), float(route[k - 1][1]))
		var b := Vector2(float(route[k][0]), float(route[k][1]))
		var seg := a.distance_to(b)
		if want <= seg and seg > 0.0:
			return a.lerp(b, want / seg)
		want -= seg
	return Vector2(float(route[-1][0]), float(route[-1][1]))


# --- Each morning -------------------------------------------------------------------------

static func day_start(sim) -> void:
	var r := open_trail(sim)
	if r.is_empty():
		return
	var c := C(sim)
	ford(sim, r)
	if not r.has("built_year"):
		r["built_year"] = int(str(r.get("built", str(sim.clock.year))).split(" ")[-1])
	if not r.has("condition"):
		r["condition"] = 100.0
	r["passing"] = (r.get("passing", []) as Array).filter(func(p): return int(p["day"]) >= today(sim) - 1 and str(p.get("status", "")) == "waiting")
	var waiting: Array = r["passing"]
	var open := ford_open(sim)
	# Spring mud: wet days in the thaw months churn the ruts.
	if Settlers.month_in(sim, c.get("mud_months", [3, 4, 5])) and float(sim.weather.get("precip_mm", 0.0)) > 0.0:
		_wear(sim, r, float(c.get("mud_wear_per_day", 0.4)))
	# Who comes along today.
	var season: String = sim.clock.season()
	var chance := float(c.get("chance_by_season", {}).get(season, 0.2))
	var years := maxi(sim.clock.year - int(r.get("built_year", sim.clock.year)), 0)
	chance *= 1.0 + float(c.get("growth_per_year", 0.15)) * years
	chance *= float(sim.Scenarios.traffic_factor(sim))  # (a way to play may close the road: step 59)
	if float(r["condition"]) < float(c.get("bad_below", 50)):
		chance *= float(c.get("bad_traffic_factor", 0.7))
	var rng: RandomNumberGenerator = _rng(sim)
	var n := 0
	for k in int(c.get("max_per_day", 3)):
		if rng.randf() < chance:
			n += 1
	var kinds: Array = c.get("kinds", [])
	for k in n:
		var kd: Dictionary = _pick(kinds, rng)
		var p := {"day": today(sim), "kind": str(kd["id"]), "label": str(kd["label"]), "dir": "up" if rng.randf() < 0.5 else "down",
			"start": rng.randi_range(7, 14), "hours": float(kd.get("hours", 3)) * (float(c.get("bad_slowdown", 1.5)) if float(r["condition"]) < float(c.get("bad_below", 50)) else 1.0),
			"status": "passing", "wear": float(kd.get("wear", 0.2)), "wagon": bool(kd.get("wagon", false))}
		if bool(p["wagon"]) and not open:
			p["status"] = "waiting"
			p["start"] = -1
		waiting.append(p)
		# From 1826 those with animals to feed may stop to buy hay (step 35).
		sim.Money.passer(sim, p)
	# Wagons that waited at the ford go on when the water is down.
	var held := 0
	for p in waiting:
		if str(p["status"]) == "waiting":
			if open:
				p["status"] = "passing"
				p["start"] = rng.randi_range(7, 11)
				p["day"] = today(sim)
				p["waited"] = true
			else:
				held += 1
	if held > 0:
		var key := "ford_wait_%d" % today(sim)
		if not bool(r.get(key, false)):
			sim.log_event("%d wagon%s waiting at the ford for the creek to drop." % [held, "" if held == 1 else "s"])
	r["passing"] = waiting
	for p in waiting:
		if str(p["status"]) == "passing" and int(p["day"]) == today(sim):
			_count(sim, r, p)
	_maybe_upkeep(sim, r)


static func _rng(sim) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = hash("traffic-%d-%d" % [today(sim), int(sim.rng.seed) if sim.rng else 0])
	return g


static func _pick(kinds: Array, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for k in kinds:
		total += float(k.get("weight", 1.0))
	var roll := rng.randf() * total
	for k in kinds:
		roll -= float(k.get("weight", 1.0))
		if roll <= 0.0:
			return k
	return kinds[-1] if not kinds.is_empty() else {"id": "wagon", "label": "a wagon", "hours": 3, "wear": 0.5, "wagon": true}


static func _count(sim, r: Dictionary, p: Dictionary) -> void:
	var y := str(sim.clock.year)
	var by: Dictionary = r.get("passed_by_year", {})
	by[y] = int(by.get(y, 0)) + 1
	r["passed_by_year"] = by
	r["passed_total"] = int(r.get("passed_total", 0)) + 1
	_wear(sim, r, float(p.get("wear", 0.2)))
	var last: Array = r.get("passed_recent", [])
	last.append({"date": sim.clock.date_text(), "label": str(p["label"]), "dir": str(p["dir"])})
	r["passed_recent"] = last.slice(maxi(last.size() - 12, 0))


static func _wear(sim, r: Dictionary, amount: float) -> void:
	var before := float(r.get("condition", 100.0))
	r["condition"] = clampf(before - amount, 0.0, 100.0)
	var bad := float(C(sim).get("bad_below", 50))
	if before >= bad and float(r["condition"]) < bad:
		sim.log_event("The valley trail is badly rutted now. Wagons are slower, and fewer come this way.")


# --- Upkeep: the first common chore -------------------------------------------------------

static func upkeep(r: Dictionary) -> Dictionary:
	return r.get("upkeep", {})


static func upkeep_due(r: Dictionary) -> bool:
	var u := upkeep(r)
	return not u.is_empty() and float(u.get("hours_done", 0.0)) < float(u.get("hours_needed", 0.0))


static func _maybe_upkeep(sim, r: Dictionary) -> void:
	var c := C(sim)
	if upkeep_due(r) or float(r.get("condition", 100.0)) >= float(c.get("mend_below", 75)):
		return
	if not Settlers.month_in(sim, c.get("mend_months", [4, 5, 6, 7, 8, 9, 10])):
		return
	var hours := ceilf((100.0 - float(r["condition"])) * float(c.get("hours_per_point", 0.5)))
	var families: Array = [sim.household.plural()]
	var parties: Array = ["hales"]
	for n in sim.Roads.neighbors_here(sim):
		families.append(Settlers.plural(n))
		parties.append(str(n["id"]))
	r["upkeep"] = {"since": sim.clock.date_text(), "since_no": today(sim), "hours_needed": hours, "hours_done": 0.0, "by": {}, "by_party": {},
		"parties": parties, "families": families, "from_condition": snappedf(float(r["condition"]), 0.1)}
	var names: Array = families.map(func(f): return "the " + str(f))
	var who := " and ".join(PackedStringArray(names)) if names.size() <= 2 else ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[names.size() - 1])
	if names.size() > 5:
		who = "%s, %s and %d other families" % [str(names[0]), str(names[1]), names.size() - 2]
	var text := "%s is rutted and washed out in places. %s share the mending, about %d hours of work between them: filling holes, cutting drains, laying brush in the soft places." % [
		str(r["name"]), who.substr(0, 1).to_upper() + who.substr(1), int(hours)]
	(r["history"] as Array).append({"date": sim.clock.date_text(), "event": "Needs mending (condition %d of 100); %s share the work" % [roundi(float(r["condition"])), who]})
	sim.log_event(text)
	if not bool(r.get("upkeep_announced", false)):
		r["upkeep_announced"] = true
		sim.announced.emit("Mending the trail", text + " It's the valley's first common chore.")


## Does this household still owe its share of the mending? Each family's share is the
## hours divided among them; after a week, anyone finishes what's left.
static func owes_mending(sim, r: Dictionary, party: String) -> bool:
	var u := upkeep(r)
	if u.is_empty() or not upkeep_due(r):
		return false
	var parties: Array = u.get("parties", ["hales"])
	if today(sim) - int(u.get("since_no", today(sim))) >= int(C(sim).get("share_days", 7)):
		return true
	if not parties.has(party):
		return false
	var share := float(u["hours_needed"]) / maxf(float(parties.size()), 1.0)
	return float(u.get("by_party", {}).get(party, 0.0)) < share


## Hours of mending done, by whom (and which household).
static func add_upkeep(sim, r: Dictionary, hours: float, who: String, party := "") -> void:
	var u := upkeep(r)
	if u.is_empty():
		return
	u["hours_done"] = float(u.get("hours_done", 0.0)) + hours
	var by: Dictionary = u["by"]
	by[who] = float(by.get(who, 0.0)) + hours
	if party != "":
		var bp: Dictionary = u.get("by_party", {})
		bp[party] = float(bp.get(party, 0.0)) + hours
		u["by_party"] = bp
	r["condition"] = minf(float(r.get("condition", 100.0)) + hours / float(C(sim).get("hours_per_point", 0.5)), 100.0)
	if float(u["hours_done"]) >= float(u["hours_needed"]):
		u["done"] = sim.clock.date_text()
		var names: Array = by.keys()
		(r["history"] as Array).append({"date": sim.clock.date_text(), "event": "Mended by %s (%d hours)" % [sim.Roads._names(names), int(u["hours_done"])]})
		var ulog: Array = r.get("upkeep_log", [])
		ulog.append(u.duplicate(true))
		r["upkeep_log"] = ulog
		r.erase("upkeep")
		sim.log_event("%s is mended, by %s." % [str(r["name"]), sim.Roads._names(names)])


## Where the mending is: the most worn stretch is wherever the wagons go most, so the
## middle of the valley.
static func upkeep_site(sim, r: Dictionary) -> Dictionary:
	var pts: Array = r["points"]
	var p: Array = pts[pts.size() / 2]
	return {"x": float(p[0]), "z": float(p[1])}


# --- What's on the road now (for drawing) ---------------------------------------------------

## Everyone on the road this hour: {id, kind, label, wagon, pos (Vector2), dir}.
static func on_road(sim) -> Array:
	var out: Array = []
	var r := open_trail(sim)
	if not r.is_empty():
		var route := through_route(sim, r)
		var i := 0
		for p in r.get("passing", []):
			i += 1
			if int(p["day"]) != today(sim):
				continue
			if str(p["status"]) == "waiting":
				var f := ford(sim, r)
				var sd := float(r.get("side", 1.0))
				var wpos := Vector2(float(f["x"]) + sd * (float(sim.terrain.channel_half_width) + 8.0 + 5.0 * float(i % 3)), float(f["z"]) + float(i % 3) * 3.0)
				out.append({"id": "pass_%d_%d" % [int(p["day"]), i], "kind": str(p["kind"]), "label": str(p["label"]) + ", waiting at the ford", "wagon": bool(p["wagon"]), "pos": wpos, "dir": 0.0})
				continue
			var t := (float(sim.clock.hour) - float(p["start"])) / maxf(float(p["hours"]), 0.5)
			if t < 0.0 or t > 1.0:
				continue
			var tt := t if str(p["dir"]) == "up" else 1.0 - t
			var pos := along(route, tt)
			var ahead := along(route, clampf(tt + (0.02 if str(p["dir"]) == "up" else -0.02), 0.0, 1.0))
			out.append({"id": "pass_%d_%d" % [int(p["day"]), i], "kind": str(p["kind"]), "label": str(p["label"]), "wagon": bool(p["wagon"]), "pos": pos, "dir": atan2(ahead.x - pos.x, ahead.y - pos.y)})
	# Visitors and families coming in or going out along the way.
	for v in sim.visits:
		if int(v.get("day", -1)) != today(sim) or str(v.get("kind", "")) == "clark":
			continue
		var door := Vector2(float(sim.home_door.get("x", 0.0)), float(sim.home_door.get("z", 0.0)))
		var rt := route_to(sim, door.x, door.y)
		var h := float(sim.clock.hour)
		var t2 := -1.0
		if h >= 7.0 and h < 10.0:
			t2 = (h - 7.0) / 3.0
		elif h >= 16.0 and h < 19.0 and str(v.get("status", "")) != "staying":
			t2 = 1.0 - (h - 16.0) / 3.0
		if t2 < 0.0:
			continue
		var vk := str(v.get("kind", "traveler"))
		out.append({"id": "visit_road_%s" % str(v["id"]), "kind": "rider" if vk in ["merchant", "trapper"] else "walker", "label": str(v.get("name", "a traveler")), "wagon": false,
			"pos": along(rt, t2), "dir": 0.0})
	for n in sim.neighbors:
		var coming: bool = int(n.get("arrived_no", -1)) == today(sim) and int(sim.clock.hour) < 11
		var going: bool = str(n.get("left", "")) == str(sim.clock.date_text()) and int(sim.clock.hour) >= 8 and int(sim.clock.hour) < 13
		if not (coming or going):
			continue
		var camp: Dictionary = n.get("camp", n.get("site", {}))
		var rt2 := route_to(sim, float(camp.get("x", 0.0)), float(camp.get("z", 0.0)))
		var t3 := (float(sim.clock.hour) - 6.0) / 5.0 if coming else 1.0 - (float(sim.clock.hour) - 8.0) / 5.0
		out.append({"id": "family_road_%s" % str(n["id"]), "kind": "wagon", "label": "the %s' wagon" % Settlers.plural(n), "wagon": true, "pos": along(rt2, clampf(t3, 0.0, 1.0)), "dir": 0.0})
	return out


# --- What the panels say -----------------------------------------------------------------

static func land_lines(sim) -> Array:
	var r := open_trail(sim)
	if r.is_empty():
		return []
	var out: Array = []
	var cities: Dictionary = C(sim).get("cities", {})
	var y := str(sim.clock.year)
	out.append("On the road between %s and %s: %d passed this year, %d since it was cut" % [str(cities.get("down", "the lower towns")), str(cities.get("up", "the upper towns")),
		int(r.get("passed_by_year", {}).get(y, 0)), int(r.get("passed_total", 0))])
	var cond := float(r.get("condition", 100.0))
	var state := "good" if cond >= 75.0 else ("worn" if cond >= float(C(sim).get("bad_below", 50)) else "badly rutted")
	out.append("The trail's condition: %s (%d of 100)%s" % [state, roundi(cond), "; ford %s" % ("open" if ford_open(sim) else "closed: the creek is too high for wagons")])
	var u := upkeep(r)
	if not u.is_empty():
		out.append("Mending it: %d of %d hours done, shared by %s" % [int(u["hours_done"]), int(u["hours_needed"]), ", ".join(PackedStringArray((u.get("families", []) as Array).map(func(f): return "the " + str(f))))])
	return out
