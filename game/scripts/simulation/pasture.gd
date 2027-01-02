## The summer pasture on the high ground (step 53). The owner, 3 Dec: "On the hay issue...I think we'll set up a
## pasture in the highlands that gets grazed by the animals for 1827 as families arrive. Perhaps too this could be
## where the second plot of land comes into play. Wild grass pasture that eventually becomes agricultural land." Asked
## where and how: "We should start it in the uplands" and "Summer pasture." (From about 1828, when it's plain the
## uplands won't carry the valley's hay needs, the adjacent land: later.)
##
## In the spring of 1827 the families with cattle propose it: the high ground beyond the road's line, on the side of
## the creek with the most open grass, clear of every claim and lot (by the public-way gap), as common pasture. The
## household says whether its cattle go up. Each year the herd goes up on 15 May and comes down on 15 October. While
## it's up the cattle eat the pasture's grass, the ground nearest the gate first, coming back to what's grown again
## through June; once it's eaten down they range the woods beyond it, as they did by the houses (step 49). The grass
## by the houses is left to the mowers, and the pasture's grass is the herd's: nobody mows it. The cows in milk come
## down each evening to be milked.
##
## Who minds the herd is the owner's to decide. Until then the households with cattle up mind it by turns: each day
## one sends a hand (eight or older) for a few hours, the turns falling by what each household's cattle eat. A turn
## the household misses, the families with cattle up remember.
##
## Saved: sim.pasture = {"status": "agreed" | "none", "zone", "cells": [cell index, nearest the gate first], "acres",
## "side", "where", "gate": {x, z}, "full_kg" (what it grew in a full summer when it was laid out), "since",
## "m2", "hales": "up" / "home" / "" (not yet answered), "herd_at": {x, z}, "season": {"year", "up", "went_up",
## "came_down", "head", "households", "grazed", "wanted", "short_from"}, "turns": {"owed": {party: days}, "today":
## party, "day": day no, "done", "served": {party: n}, "missed": {party: n}}, "today": {"want", "found"},
## "years": [{"year", "head", "households", "grazed", "wanted", "short_from"}], "history": [...]}.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Grass = preload("res://scripts/simulation/grass.gd")
const Cattle = preload("res://scripts/simulation/cattle.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const HALES := "hales"


static func R(sim) -> Dictionary:
	return sim.animal_rules.get("summer_pasture", {})


static func agreed(sim) -> bool:
	return str(sim.pasture.get("status", "")) == "agreed" and str(sim.pasture.get("zone", "")) == str(sim.active_zone)


static func _date(sim, md: Array) -> int:
	return Settlers._day_no(sim.clock.year, int(md[0]), int(md[1]))


## From the day the herd goes up to the day it comes down (rules: up, down).
static func in_season(sim) -> bool:
	var t := Settlers.today_no(sim)
	return t >= _date(sim, R(sim).get("up", [5, 15])) and t < _date(sim, R(sim).get("down", [10, 15]))


## The valley's herd is up on the high ground now.
static func up(sim) -> bool:
	return agreed(sim) and bool((sim.pasture.get("season", {}) as Dictionary).get("up", false))


## The household's cattle are up with the herd.
static func ours_up(sim) -> bool:
	return up(sim) and str(sim.pasture.get("hales", "")) == "up" and not sim.household.living().is_empty() and not sim.living_animals("cow").is_empty()


## A family's cattle are up with the herd: every family with cattle puts them up.
static func up_for(sim, n: Dictionary) -> bool:
	return up(sim) and _in_herd(n)


static func _in_herd(n: Dictionary) -> bool:
	return not n.has("left") and str(n.get("kind", "")) != "gone" and not Settlers.living(n).is_empty() and not Cattle.herd(n).is_empty()


## What the herd found today, of what it wanted (1 if it isn't grazing).
static func share_today(sim) -> float:
	var td: Dictionary = sim.pasture.get("today", {})
	if float(td.get("want", 0.0)) <= 0.0:
		return 1.0
	return clampf(float(td.get("found", 0.0)) / float(td["want"]), 0.0, 1.0)


static func herd_at(sim) -> Dictionary:
	return sim.pasture.get("herd_at", sim.pasture.get("gate", {}))


## Is (x, z) on the summer pasture? (Lots laid out later keep off it.)
static func covers(sim, x: float, z: float) -> bool:
	if not agreed(sim):
		return false
	return cell_set(sim).has(Grass.cell_at(sim, x, z))


## The pasture's cells the mowers keep off (rules: mowers_keep_off), or none.
static func mowers_off(sim) -> Dictionary:
	if not bool(R(sim).get("mowers_keep_off", true)):
		return {}
	return cell_set(sim)


## The pasture's cells as a set, worked out once (not saved).
static func cell_set(sim) -> Dictionary:
	var gc: Dictionary = sim.grass_cache
	var n := (sim.pasture.get("cells", []) as Array).size()
	if int(gc.get("pasture_n", -1)) != n or not gc.has("pasture_set"):
		var s := {}
		if agreed(sim):
			for idx in sim.pasture["cells"]:
				s[int(idx)] = true
		gc["pasture_set"] = s
		gc["pasture_n"] = n
	return gc["pasture_set"]


# --- The day ----------------------------------------------------------------------------------

## At dawn, before the families plan their day: the proposal (once), the herd going up and coming down, and whose
## turn it is to mind it.
static func day_start(sim) -> void:
	if sim.household == null:
		return
	if sim.pasture.is_empty():
		_maybe_propose(sim)
		return
	if not agreed(sim):
		return
	var season: Dictionary = sim.pasture.get("season", {})
	if in_season(sim) and not bool(season.get("up", false)):
		_go_up(sim)
	elif not in_season(sim) and bool(season.get("up", false)):
		_come_down(sim)
	if up(sim):
		_pick_turn(sim)


## At the end of the day: the herd's grazing, and the day's turn.
static func day_end(sim) -> void:
	if not up(sim):
		sim.pasture.erase("today")
		return
	if sim.is_housed("cow"):
		# Snow deep enough that the cattle are fed hay where they are: no grazing today.
		sim.pasture["today"] = {"want": 0.0, "found": 0.0}
		_close_turn(sim)
		return
	var want := 0.0
	var head := 0
	if ours_up(sim):
		want += sim.animal_hay_need(true)
		head += sim.living_animals("cow").size()
	for n in sim.neighbors:
		if _in_herd(n):
			want += Cattle.hay_per_day(sim, n, true)
			head += Cattle.herd(n).size()
	var season: Dictionary = sim.pasture["season"]
	season["head"] = maxi(int(season.get("head", 0)), head)
	if want <= 0.0:
		sim.pasture["today"] = {"want": 0.0, "found": 0.0}
		_close_turn(sim)
		return
	var got: Dictionary = Grass.graze_cells(sim, sim.pasture["cells"], want)
	var found := float(got.get("kg", 0.0))
	sim.pasture["today"] = {"want": snappedf(want, 0.1), "found": found}
	season["grazed"] = snappedf(float(season.get("grazed", 0.0)) + found, 0.1)
	season["wanted"] = snappedf(float(season.get("wanted", 0.0)) + want, 0.1)
	season["days"] = int(season.get("days", 0)) + 1
	if got.has("x"):
		sim.pasture["herd_at"] = {"x": float(got["x"]), "z": float(got["z"])}
	if found < want * 0.95 and sim.Meadows.aftermath_open(sim):
		# The high ground no longer carries the herd, the hay is off the meadows below and they are held in common: the
		# herd is brought down to what is left there (step 63). What it eats there is the meadows' account, not the
		# high ground's; the day counts as short only if the two together did not feed it.
		var below: float = sim.Meadows.graze(sim, want - found)
		if below > 0.0:
			season["below"] = snappedf(float(season.get("below", 0.0)) + below, 0.1)
			found += below
			sim.pasture["today"] = {"want": snappedf(want, 0.1), "found": snappedf(found, 0.1)}
	if sim.Meadows.herd_down(sim):
		sim.pasture["herd_at"] = sim.Meadows.herd_spot(sim)  # once down, the herd stays down there to the fall
	if found < want * 0.95:
		season["short_days"] = int(season.get("short_days", 0)) + 1
		if str(season.get("short_from", "")) == "":
			season["short_from"] = sim.clock.date_text()
			sim.log_event("The summer pasture is eaten down: the herd is ranging the woods beyond it for the rest of what it needs.")
	_close_turn(sim)


# --- The proposal -------------------------------------------------------------------------------

static func _families_with_cattle(sim) -> Array:
	return sim.neighbors.filter(func(n): return _in_herd(n))


static func _maybe_propose(sim) -> void:
	var ask: Dictionary = R(sim).get("ask", {"year": 1827, "month": 4, "day": 25})
	var t := Settlers.today_no(sim)
	if t < Settlers._day_no(int(ask.get("year", 1827)), int(ask.get("month", 4)), int(ask.get("day", 25))):
		return
	# Each year from the day it's asked to the end of the summer: a game loaded in the winter hears of it in the spring.
	var until: Array = R(sim).get("ask_until", [8, 31])
	if t < _date(sim, [int(ask.get("month", 4)), int(ask.get("day", 25))]) or t > _date(sim, until):
		return
	var fams := _families_with_cattle(sim)
	if fams.is_empty() or sim.household.living().is_empty():
		return
	var lay := _lay_out(sim)
	if (lay.get("cells", []) as Array).is_empty():
		sim.pasture = {"status": "none", "zone": sim.active_zone, "checked": sim.clock.date_text()}
		return
	var head_fam: Dictionary = fams[0]
	for n in fams:
		if Cattle.herd(n).size() > Cattle.herd(head_fam).size():
			head_fam = n
	var by := str(sim.Exchange._head(head_fam).get("name", "One of the families"))
	var area: String = sim.tok("land", float(lay["m2"]))
	sim.pasture = {"status": "agreed", "zone": sim.active_zone, "cells": lay["cells"], "acres": lay["acres"], "m2": lay["m2"], "side": lay["side"],
		"where": lay["where"], "gate": lay["gate"], "full_kg": lay["full_kg"], "since": sim.clock.date_text(), "proposed_by": by,
		"hales": "", "herd_at": lay["gate"], "season": {}, "turns": {}, "years": [],
		"history": [{"date": sim.clock.date_text(), "event": "Proposed by %s and the families with cattle: %s of %s, common summer pasture" % [by, area, str(lay["where"])]}]}
	sim.grass_cache["lists"] = {}  # the mowers keep off it from now
	sim.world_changed.emit()  # its edge is drawn
	sim.paths_changed.emit()
	var fam_head := 0
	for n in fams:
		fam_head += Cattle.herd(n).size()
	var up_md: Array = R(sim).get("up", [5, 15])
	var down_md: Array = R(sim).get("down", [10, 15])
	var up_txt := "%d %s" % [int(up_md[1]), _month(int(up_md[0]))]
	var down_txt := "%d %s" % [int(down_md[1]), _month(int(down_md[0]))]
	var ours: int = sim.living_animals("cow").size()
	var text := ("%s and the other families with cattle want to put them up on %s for the summer, as common pasture: %s of "
		+ "wild grass that nobody holds, beyond the lots. The herd would go up on %s and come down on %s, so the grass by the houses is "
		+ "left to grow for hay; the cows in milk come down each evening to be milked. Until someone takes the herd on, the households "
		+ "with cattle up mind it by turns, a few hours a day, the turns falling by what their cattle eat. The families have %d head to "
		+ "put up.") % [by, str(lay["where"]), area, up_txt, down_txt, fam_head]
	if ours == 0:
		sim.pasture["hales"] = "home"
		sim.log_event(sim.our("The families with cattle are putting them up on %s this summer, as common pasture (%s): the Hales have no cattle to put up.") % [str(lay["where"]), area])
		return
	var share := float(ours) / maxf(float(ours + fam_head), 1.0)
	var every := maxi(roundi(1.0 / maxf(share, 0.01)), 1)
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "summer_pasture", "from": str(head_fam["id"]), "date": sim.clock.date_text(),
		"day": t, "title": "A summer pasture on the high ground", "text": text, "status": "pending",
		"options": [
			{"id": "up", "label": sim.our("Put the Hales' cattle up with theirs"), "detail": "Our %d head graze the high ground from %s to %s, and the grass near the house is left for hay. A turn minding the herd about one day in %d." % [ours, up_txt, down_txt, every]},
			{"id": "home", "label": "Keep ours by the house", "detail": "They graze near the house as now, and eat the grass the mowers will want. The families' cattle go up without ours."}]}
	sim.Exchange._ask(sim, req)


static func _month(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][clampi(m - 1, 0, 11)]


## The player's answer: the household's cattle go up with the herd, or stay by the house.
static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	set_ours(sim, option_id == "up", true)


## The household's cattle go up with the herd (from tomorrow while it's up), or come home. From the request, or later
## from the Animals section.
static func set_ours(sim, on: bool, answering := false) -> void:
	if not agreed(sim):
		return
	var was := str(sim.pasture.get("hales", ""))
	sim.pasture["hales"] = "up" if on else "home"
	(sim.pasture["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("The Hales' cattle %s") % ("go up with the herd" if on else "stay by the house")})
	if on:
		sim.log_event(sim.our("The Hales' cattle %s on %s with the valley's herd.") % ["go up" if up(sim) else "will go up", str(sim.pasture["where"])])
	elif answering or was == "up":
		sim.log_event(sim.our("The Hales' cattle stay by the house%s.") % (": the families' herd goes up without them" if answering else ""))
	sim.changed.emit()


# --- Where -------------------------------------------------------------------------------------

## The high ground beyond the road's line, on the side of the creek with the most open grass: the cells clear of every
## claim and lot (by the public-way gap), of buildings and of the road, joined together; the gate is the cell nearest
## the founders' house, and the cells are kept nearest the gate first.
static func _lay_out(sim) -> Dictionary:
	var gc: Dictionary = Grass.maps(sim)
	var n: int = Grass.cells_across(sim)
	var c: float = Grass.cell_m(sim)
	var t = sim.terrain
	var trail: Dictionary = sim.Roads.trail(sim)
	var plan: Dictionary = sim.Roads.plan_line(sim)
	var off := float(trail.get("offset_m", plan.get("offset_m", 100.0)))
	var beyond := off + float(R(sim).get("beyond_trail_m", 12.0))
	var gap := float(R(sim).get("gap_m", 10.0))
	var blocked: Dictionary = gc["blocked"]
	# Claims and lots, each grown by the gap: cells inside are out.
	var out := {}
	var rects: Array = sim.claims.duplicate()
	for l in sim.township.get("lots", []):
		rects.append(l)
	var o: Vector3 = sim.zone_origin()
	for r in rects:
		var g := {"x": float(r["x"]), "z": float(r["z"]), "width": float(r["width"]) + 2.0 * gap, "depth": float(r["depth"]) + 2.0 * gap,
			"rotation_y_degrees": float(r.get("rotation_y_degrees", 0.0))}
		var rad := 0.5 * Vector2(float(g["width"]), float(g["depth"])).length()
		for iz in range(maxi(floori((float(g["z"]) - rad - o.z) / c), 0), mini(floori((float(g["z"]) + rad - o.z) / c), n - 1) + 1):
			for ix in range(maxi(floori((float(g["x"]) - rad - o.x) / c), 0), mini(floori((float(g["x"]) + rad - o.x) / c), n - 1) + 1):
				var idx := ix + iz * n
				var p: Vector2 = Grass.centre(sim, idx)
				if sim.in_claim(g, p.x, p.y):
					out[idx] = true
	var pts: Array = sim.Township._trail_points(sim)
	var clear := float(R(sim).get("road_clear_m", 12.0))
	var cx: Dictionary = Grass._ctx(sim)
	# Each cell on the high ground, by side (looked at once: the first version took 0.6 s).
	var by_side := {-1: {}, 1: {}}
	for idx in n * n:
		if out.has(idx) or blocked.has(idx):
			continue
		var p: Vector2 = Grass.centre(sim, idx)
		var dx: float = p.x - t.creek_x(p.y)
		if absf(dx) < beyond:
			continue
		if absf(dx) < beyond + 3.0 * c and not pts.is_empty() and sim.Township._dist_to_trail(pts, p.x, p.y) < clear:
			continue
		(by_side[1 if dx > 0.0 else -1] as Dictionary)[idx] = true
	var best := {}
	for side in [-1, 1]:
		var ok: Dictionary = by_side[side]
		# The biggest piece of it that hangs together.
		var seen := {}
		for start in ok:
			if seen.has(start):
				continue
			var piece: Array = []
			var stack: Array = [start]
			seen[start] = true
			while not stack.is_empty():
				var i: int = stack.pop_back()
				piece.append(i)
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var ix: int = i % n + dv.x
					var iz: int = i / n + dv.y
					if ix < 0 or iz < 0 or ix >= n or iz >= n:
						continue
					var j := ix + iz * n
					if ok.has(j) and not seen.has(j):
						seen[j] = true
						stack.append(j)
			var kg := 0.0
			for i in piece:
				kg += Grass._full(cx, int(i))
			if best.is_empty() or kg > float(best["full_kg"]):
				best = {"cells": piece, "full_kg": kg, "side": side}
	if best.is_empty():
		return {}
	var acres := float((best["cells"] as Array).size()) * c * c / float(sim.land_rules.get("acre_m2", 4046.86))
	if acres < float(R(sim).get("min_acres", 3.0)):
		return {}
	# The gate: the cell nearest the founders' house; the cells nearest it first.
	var home := WorldData.vec3(sim.founders_home().get("position", {}))
	var hv := Vector2(home.x, home.z)
	var piece_cells: Array = best["cells"]
	var gate := Vector2.ZERO
	var gate_i := -1
	var gd := INF
	for i in piece_cells:
		var p: Vector2 = Grass.centre(sim, int(i))
		var d := p.distance_squared_to(hv)
		if d < gd or (d == gd and int(i) < gate_i):
			gd = d
			gate = p
			gate_i = int(i)
	var keyed: Array = []
	for i in piece_cells:
		keyed.append([snappedf(Grass.centre(sim, int(i)).distance_squared_to(gate), 0.01), int(i)])
	keyed.sort()
	var cells: Array = keyed.map(func(k): return int(k[1]))
	var side := int(best["side"])
	var road_side := int(signf(float(plan.get("side", 1.0))))
	var where := ("the high ground %s of the road" % ("east" if side > 0 else "west")) if side == road_side \
		else ("the high ground %s of the creek" % ("east" if side > 0 else "west"))
	return {"cells": cells, "full_kg": snappedf(float(best["full_kg"]), 1.0), "side": side, "acres": snappedf(acres, 0.1), "where": where,
		"m2": snappedf(float(cells.size()) * c * c, 1.0),
		"gate": {"x": snappedf(gate.x, 0.1), "z": snappedf(gate.y, 0.1)}}


# --- Up and down --------------------------------------------------------------------------------

static func _go_up(sim) -> void:
	var season := {"year": sim.clock.year, "up": true, "went_up": sim.clock.date_text(), "head": 0, "households": [], "grazed": 0.0, "wanted": 0.0, "short_from": ""}
	sim.pasture["season"] = season
	sim.pasture["herd_at"] = sim.pasture.get("gate", {})
	sim.pasture["turns"] = {"owed": {}, "served": {}, "missed": {}}
	var names: Array = []
	var head := 0
	if ours_up(sim):
		names.append(sim.household.plural())
		head += sim.living_animals("cow").size()
	for n in sim.neighbors:
		if _in_herd(n):
			names.append(Settlers.plural(n))
			head += Cattle.herd(n).size()
	season["head"] = head
	season["households"] = names
	(sim.pasture["history"] as Array).append({"date": sim.clock.date_text(), "event": "The herd went up: %d head from %d households" % [head, names.size()]})
	sim.log_event("The valley's cattle went up to the summer pasture on %s: %d head, from the %s." % [str(sim.pasture["where"]), head, _list_names(names)])
	sim.changed.emit()


static func _come_down(sim) -> void:
	var season: Dictionary = sim.pasture["season"]
	season["up"] = false
	season["came_down"] = sim.clock.date_text()
	var grazed := float(season.get("grazed", 0.0))
	var wanted := float(season.get("wanted", 0.0))
	var short := str(season.get("short_from", ""))
	var summary := {"year": int(season.get("year", sim.clock.year)), "head": int(season.get("head", 0)), "households": (season.get("households", []) as Array).size(),
		"grazed": snappedf(grazed, 1.0), "wanted": snappedf(wanted, 1.0), "short_from": short, "days": int(season.get("days", 0)), "short_days": int(season.get("short_days", 0)),
		"served": (sim.pasture.get("turns", {}) as Dictionary).get("served", {}).duplicate(), "missed": (sim.pasture.get("turns", {}) as Dictionary).get("missed", {}).duplicate()}
	(sim.pasture["years"] as Array).append(summary)
	(sim.pasture["history"] as Array).append({"date": sim.clock.date_text(), "event": "The herd came down: it ate %d%% of what it needed from the pasture%s" % [roundi(100.0 * grazed / maxf(wanted, 1.0)), (", eaten down from %s" % short) if short != "" else ""]})
	var text := "The herd came down from the summer pasture: %d head. The high ground gave them %s of grass, %d%% of what they ate" % [
		int(summary["head"]), sim.tok("kg", snappedf(grazed, 1.0)), roundi(100.0 * grazed / maxf(wanted, 1.0))]
	var below := float(season.get("below", 0.0))
	if below > 0.0:
		summary["below"] = snappedf(below, 1.0)
		text += ", and the aftermath of the meadows below %s more" % sim.tok("kg", snappedf(below, 1.0))
	if short != "":
		text += "; it ran short on %d of %d days, from %s, and they ranged the woods for the rest." % [int(summary["short_days"]), int(summary["days"]), short]
	elif below > 0.0:
		text += "; between them they carried the herd to the fall."
	else:
		text += "; it carried them all summer."
	sim.log_event(text)
	_drop_turn_task(sim)
	sim.pasture.erase("today")
	sim.changed.emit()


static func _list_names(names: Array) -> String:
	if names.size() <= 1:
		return "".join(PackedStringArray(names))
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[-1])


# --- Turns minding the herd ---------------------------------------------------------------------

## The households with cattle up, and what their cattle eat a day (the turns fall by it).
static func _parties(sim) -> Array:
	var out: Array = []
	if ours_up(sim):
		out.append({"id": HALES, "want": sim.animal_hay_need(true)})
	for n in sim.neighbors:
		if _in_herd(n):
			out.append({"id": str(n["id"]), "want": Cattle.hay_per_day(sim, n, true)})
	return out


static func _pick_turn(sim) -> void:
	var tr: Dictionary = sim.pasture["turns"]
	var today := Settlers.today_no(sim)
	if int(tr.get("day", -1)) == today:
		return
	var parties := _parties(sim)
	tr["day"] = today
	tr["done"] = false
	tr["today"] = ""
	var total := 0.0
	for p in parties:
		total += float(p["want"])
	if total <= 0.0:
		return
	# Kept in thousandths of a turn, whole numbers: a fraction saved as text and read back could tip a tie the other way.
	var owed: Dictionary = tr.get("owed", {})
	var pick := ""
	for p in parties:
		var pid := str(p["id"])
		owed[pid] = int(owed.get(pid, 0)) + roundi(1000.0 * float(p["want"]) / total)
		if pick == "" or int(owed[pid]) > int(owed[pick]):
			pick = pid
	owed[pick] = int(owed[pick]) - 1000
	tr["owed"] = owed
	tr["today"] = pick
	if pick == HALES:
		_queue_hales(sim)


static func _site(sim) -> Dictionary:
	var h := herd_at(sim)
	return {"x": float(h.get("x", 0.0)) + 3.0, "z": float(h.get("z", 0.0)) + 2.0}


static func _queue_hales(sim) -> void:
	if sim.tasks.any(func(t): return str(t.get("action", "")) == "mind_herd"):
		return
	sim._queue("mind_herd", false, {"hours": float(R(sim).get("turn_hours", 3.0)), "site": _site(sim)})
	sim._assign_tasks()


## A family's day, on its turn: a hand minds the herd.
static func plan_neighbor(sim, n: Dictionary, add: Callable) -> void:
	if not up(sim):
		return
	var tr: Dictionary = sim.pasture.get("turns", {})
	if str(tr.get("today", "")) != str(n["id"]) or bool(tr.get("done", false)):
		return
	add.call("herd", float(R(sim).get("turn_hours", 3.0)), int(R(sim).get("turn_min_age", 8)), _site(sim), "Minding the valley's herd on the high ground", {"prefer_young": true})


## A turn's hours done: by a family's hand (Settlers._deliver) or the household's (Simulation._complete).
static func turn_done(sim, party: String, m: Dictionary) -> void:
	if not agreed(sim):
		return
	var tr: Dictionary = sim.pasture.get("turns", {})
	if str(tr.get("today", "")) == party:
		tr["done"] = true
	var served: Dictionary = tr.get("served", {})
	served[party] = int(served.get(party, 0)) + 1
	tr["served"] = served
	if party == HALES and not (m.get("history", []) as Array).any(func(h): return str(h.get("event", "")).begins_with("Minded the valley's herd")):
		Household.add_history(m, sim.clock.date_text(), "Minded the valley's herd on the high ground, on the household's turn")
	# Up with the herd, a hand may come on what lies beyond the high ground (step 62: its own chances, nothing else touched).
	sim.Finding.by_the_way(sim, "herd", str(m.get("name", "")) if party != HALES else Household.first_name(m), party, Vector2.ZERO, m)


## The end of the day: a turn nobody took is missed. The household's is remembered by the families with cattle up.
static func _close_turn(sim) -> void:
	var tr: Dictionary = sim.pasture.get("turns", {})
	var who := str(tr.get("today", ""))
	if who == "" or bool(tr.get("done", false)):
		_drop_turn_task(sim)
		return
	if who == HALES:
		# Half a turn counts: someone went up, and the day ended before the hours were done.
		for t in sim.tasks:
			if str(t.get("action", "")) == "mind_herd" and float(t.get("done", 0.0)) >= 1.0:
				tr["done"] = true
		if bool(tr["done"]):
			_drop_turn_task(sim)
			return
	tr["done"] = true  # (closed: not counted twice)
	var missed: Dictionary = tr.get("missed", {})
	missed[who] = int(missed.get(who, 0)) + 1
	tr["missed"] = missed
	if who == HALES:
		var d := float(R(sim).get("missed_turn_regard", -1.0))
		for n in sim.neighbors:
			if _in_herd(n):
				sim.Exchange._regard(sim, n, d, sim.our("Nobody from the Hales minded the herd on their turn"))
		sim.log_event(sim.our("Nobody from the Hales minded the valley's herd on their turn. The families with cattle up noticed."))
	_drop_turn_task(sim)


static func _drop_turn_task(sim) -> void:
	for t in sim.tasks.duplicate():
		if str(t.get("action", "")) == "mind_herd":
			for m in sim.household.members:
				if int(m.get("task", 0)) == int(t["id"]):
					m["task"] = 0
			sim.tasks.erase(t)


# --- What the player sees -----------------------------------------------------------------------

static func _standing(sim) -> float:
	var s := 0.0
	for idx in sim.pasture.get("cells", []):
		s += Grass.standing(sim, int(idx))
	return s


## For the Land section.
static func land_lines(sim) -> Array:
	if not agreed(sim):
		return []
	var lines: Array = ["The summer pasture: %s of %s, common to the households with cattle, since %s" % [sim.tok("land", float(sim.pasture.get("m2", 0.0))), str(sim.pasture["where"]), str(sim.pasture["since"])]]
	for y in sim.pasture.get("years", []):
		lines.append("  %d: %d head; the pasture gave %d%% of what they ate%s" % [int(y["year"]), int(y["head"]), roundi(100.0 * float(y["grazed"]) / maxf(float(y["wanted"]), 1.0)),
			(", short on %d of %d days from %s" % [int(y.get("short_days", 0)), int(y.get("days", 0)), str(y["short_from"])]) if str(y.get("short_from", "")) != "" else ""])
	return lines


## For the Animals section: where the herd is, and the household's part in it.
static func animal_lines(sim) -> Array:
	if not agreed(sim):
		return []
	var up_md: Array = R(sim).get("up", [5, 15])
	var down_md: Array = R(sim).get("down", [10, 15])
	var dates := "%d %s to %d %s" % [int(up_md[1]), _month(int(up_md[0])), int(down_md[1]), _month(int(down_md[0]))]
	var ours := str(sim.pasture.get("hales", ""))
	var lines: Array = []
	if up(sim):
		var season: Dictionary = sim.pasture["season"]
		var standing := _standing(sim)
		var t := "Summer pasture: the valley's herd is up on %s (%s), %d head%s. Its grass: %s standing" % [str(sim.pasture["where"]), dates,
			int(season.get("head", 0)), (sim.our(", the Hales' among them") if ours_up(sim) else ""), sim.tok("kg", snappedf(standing, 10.0))]
		if sim.Meadows.herd_down(sim):
			# The high ground eaten down and the hay off: the herd is on the aftermath of the meadows below (step 63).
			t = "The valley's herd is down on the aftermath of the meadows below until %d %s, %d head%s: the high ground is eaten down (%s standing). Left for it in the meadows: %s" % [
				int(down_md[1]), _month(int(down_md[0])), int(season.get("head", 0)), (sim.our(", the Hales' among them") if ours_up(sim) else ""),
				sim.tok("kg", snappedf(standing, 10.0)), sim.tok("kg", snappedf(sim.Meadows.aftermath_kg(sim), 10.0))]
		elif str(season.get("short_from", "")) != "":
			t += "; eaten down since %s, so the herd ranges the woods for the rest" % str(season["short_from"])
		lines.append(t + ".")
		var tr: Dictionary = sim.pasture.get("turns", {})
		var who := str(tr.get("today", ""))
		if who != "":
			var name: String = sim.household.plural() if who == HALES else Settlers.plural(Settlers.find(sim, who))
			lines.append("Minding the herd today: the %s%s." % [name, " (done)" if bool(tr.get("done", false)) else ""])
		var served: Dictionary = tr.get("served", {})
		var missed: Dictionary = tr.get("missed", {})
		if ours_up(sim) and (int(served.get(HALES, 0)) > 0 or int(missed.get(HALES, 0)) > 0):
			lines.append(sim.our("The Hales' turns this summer: %d minded%s.") % [int(served.get(HALES, 0)), (", %d missed" % int(missed[HALES])) if int(missed.get(HALES, 0)) > 0 else ""])
	else:
		lines.append("Summer pasture: %s of %s; the herd goes up %s." % [sim.tok("land", float(sim.pasture.get("m2", 0.0))), str(sim.pasture["where"]), dates])
	if not sim.living_animals("cow").is_empty():
		if ours == "up":
			lines.append(sim.our("The Hales' cattle go up with the herd."))
		elif ours == "home":
			lines.append(sim.our("The Hales' cattle stay by the house."))
		else:
			lines.append(sim.our("The Hales haven't said yet whether their cattle go up."))
	return lines


## The household can change its mind: put its cattle up, or bring them home.
static func toggle_label(sim) -> String:
	if not agreed(sim) or sim.living_animals("cow").is_empty() or sim.household.living().is_empty():
		return ""
	return "Bring ours home from the pasture" if str(sim.pasture.get("hales", "")) == "up" else "Put ours up with the herd"


## Where the herd is, in a few words: up on the high ground, or (step 63) down on the aftermath of the meadows below.
static func where_now(sim) -> String:
	return "down on the aftermath of the meadows below" if sim.Meadows.herd_down(sim) else "up on the summer pasture"


## A family's card: their cattle up with the herd.
static func family_line(sim, n: Dictionary) -> String:
	return (where_now(sim) + " with the valley's herd") if up_for(sim, n) else ""


## The pasture's edge, cell side by cell side: [x1, z1, x2, z2] each (for the world view's dashed line).
static func edges(sim) -> Array:
	if not agreed(sim):
		return []
	var gc: Dictionary = sim.grass_cache
	if gc.has("pasture_edges") and int(gc.get("pasture_edges_n", -1)) == (sim.pasture["cells"] as Array).size():
		return gc["pasture_edges"]
	var cs := cell_set(sim)
	var n: int = Grass.cells_across(sim)
	var c: float = Grass.cell_m(sim)
	var o: Vector3 = sim.zone_origin()
	var out: Array = []
	for idx in cs:
		var i := int(idx)
		var ix := i % n
		var iz := i / n
		var x0 := o.x + float(ix) * c
		var z0 := o.z + float(iz) * c
		if ix == 0 or not cs.has(i - 1):
			out.append([x0, z0, x0, z0 + c])
		if ix == n - 1 or not cs.has(i + 1):
			out.append([x0 + c, z0, x0 + c, z0 + c])
		if iz == 0 or not cs.has(i - n):
			out.append([x0, z0, x0 + c, z0])
		if iz == n - 1 or not cs.has(i + n):
			out.append([x0, z0 + c, x0 + c, z0 + c])
	out.sort()
	gc["pasture_edges"] = out
	gc["pasture_edges_n"] = (sim.pasture["cells"] as Array).size()
	return out


## Stakes along the pasture's edge, every few cells (for the world view).
static func stakes(sim) -> Array:
	if not agreed(sim):
		return []
	var gc: Dictionary = sim.grass_cache
	if gc.has("pasture_stakes") and int(gc.get("pasture_stakes_n", -1)) == (sim.pasture["cells"] as Array).size():
		return gc["pasture_stakes"]
	var cs := cell_set(sim)
	var n: int = Grass.cells_across(sim)
	var c: float = Grass.cell_m(sim)
	var every := maxi(int(R(sim).get("stake_every_cells", 3)), 1)
	var out: Array = []
	for idx in cs:
		var i := int(idx)
		var ix := i % n
		var iz := i / n
		var edge := false
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var jx: int = ix + int(dv.x)
			var jz: int = iz + int(dv.y)
			if jx < 0 or jz < 0 or jx >= n or jz >= n or not cs.has(jx + jz * n):
				edge = true
				break
		if edge and (ix + iz) % every == 0:
			var p: Vector2 = Grass.centre(sim, i)
			out.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
	out.sort()
	gc["pasture_stakes"] = out
	gc["pasture_stakes_n"] = (sim.pasture["cells"] as Array).size()
	return out
