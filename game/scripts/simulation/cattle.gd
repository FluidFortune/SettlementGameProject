extends RefCounted
## Neighbours' cattle and their hay (step 28). Owner, 29 Nov: "We probably should set the
## Whitcombs' cattle up to graze and need hay at some point although strategically the
## Whitcombs need to plan accordingly."
##
## A neighbour's cattle graze in the same window as Bessie and eat hay when they're in.
## Through the haying window the family reckons what the winter will take (with a margin)
## and puts people on haying at the rate that gets it in before the window closes. If the
## hay runs out they cut browse (it feeds about half; the cattle lose condition) and, once
## the window has closed, ask the Hales for the shortfall (exchange.gd hay_short).
## Rules: data/rules/animals.json neighbor_cattle.

const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")
const Grass = preload("res://scripts/simulation/grass.gd")


static func C(sim) -> Dictionary:
	return sim.animal_rules.get("neighbor_cattle", {})


static func herd(n: Dictionary) -> Array:
	return (n.get("animals", []) as Array).filter(func(a): return str(a.get("species", "")) == "cow" and bool(a.get("alive", true)))


static func head_hay(sim, a: Dictionary) -> float:
	var c := C(sim)
	return float(c.get("hay_kg_per_day_housed", 12)) * (float(c.get("calf_hay_share", 0.4)) if str(a.get("role", "")) == "calf" else 1.0)


## Hay a day for the herd: now (0 while they graze), or in winter.
static func hay_per_day(sim, n: Dictionary, winter := false) -> float:
	if not winter and not sim.is_housed("cow"):
		return 0.0
	var t := 0.0
	for a in herd(n):
		t += head_hay(sim, a)
	return t


## What the winter ahead takes, counting what an open stack loses to the weather before
## it's eaten (step 28: the first render's Whitcombs made more than they reckoned and still
## came up short in February, because their reckoning left out the spoiling).
static func winter_take(sim, n: Dictionary) -> float:
	return hay_per_day(sim, n, true) * sim.hay_days_ahead() * (1.0 + spoil_allowance(sim))


## The share of the stack lost before it's eaten: the days until the cattle come in, plus
## half the feeding days (the stack goes down as they eat).
static func spoil_allowance(sim) -> float:
	var rate := float(sim.animal_rules.get("hay", {}).get("spoil_per_day_outside", 0.0008))
	var gw: Array = sim.species_rules("cow").get("grazing_window", [[4, 20], [11, 5]])
	var days := float(sim.hay_days_ahead()) / 2.0
	if sim._in_window(gw):
		var t := Settlers.today_no(sim)
		var housed := Settlers._day_no(sim.clock.year, int(gw[1][0]), int(gw[1][1]))
		days += float(maxi(housed - t, 0))
	return rate * days


## What the family wants in the stack for the winter ahead (planning margin).
static func hay_wanted(sim, n: Dictionary) -> float:
	return winter_take(sim, n) * float(C(sim).get("plan_margin", 1.1)) * sim.Learning.hay_margin(n)


## What they could part with beyond the winter ahead.
static func hay_spare(sim, n: Dictionary) -> float:
	var need: float = winter_take(sim, n) * float(C(sim).get("spare_margin", 1.05))
	return maxf(float(n.get("stock", {}).get("hay", 0.0)) - need, 0.0)


## Gives a family with cattle somewhere to keep hay (an open stack by the house).
static func ensure(sim, n: Dictionary) -> void:
	if herd(n).is_empty():
		return
	var cap := float(C(sim).get("stack_capacity_kg", 9000))
	for k in ["capacity", "home_capacity"]:
		if not n.has(k):
			n[k] = {}
		n[k]["hay"] = maxf(float(n[k].get("hay", 0.0)), cap)
	if not n["stock"].has("hay"):
		n["stock"]["hay"] = 0.0


## Their meadow (step 48), once it's laid down, or {}.
static func meadow(n: Dictionary) -> Dictionary:
	for b in n.get("buildings", []):
		if str(b.get("type", "")) == "hay_meadow" and str(b.get("status", "")) == "complete":
			return b
	return {}


## Where they cut hay: their meadow while it has hay this summer, else the creek flat on their claim, between the
## house and the water.
## Where a family mows next: its meadow while it has hay to cut, then the nearest standing grass on its own
## ground or nobody's (step 49); {} if there's none in reach.
static func hay_site(sim, n: Dictionary) -> Dictionary:
	var mb := meadow(n)
	if not mb.is_empty() and sim.meadow_room(mb) > 1.0:
		var sp: Dictionary = sim.meadow_spot(mb)
		return {"x": float(sp["x"]), "z": float(sp["z"]), "meadow": str(mb["id"])}
	var d: Dictionary = Settlers.door_of(n)
	var home := Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0)))
	var near := Grass.site(sim, str(n["id"]), home)
	# The meadows below (step 63), where the family may mow there: when nothing stands in its reach, or a stint down
	# there, less the walk, would bring more than one on the nearest grass by its house.
	var below: Dictionary = sim.Meadows.site_for(sim, str(n["id"]), home)
	if not below.is_empty() and (near.is_empty() or sim.Meadows.better(sim, str(n["id"]), home, sim.stint_here(near, str(n["id"])), float(C(sim).get("hay_job_hours", 6)))):
		return below
	return near


static func meadow_spot(n: Dictionary) -> Dictionary:
	var w: Dictionary = n.get("water_spot", n.get("camp", {}))
	var s: Dictionary = n.get("site", n.get("camp", w))
	return {"x": lerpf(float(w.get("x", 0.0)), float(s.get("x", 0.0)), 0.45), "z": lerpf(float(w.get("z", 0.0)), float(s.get("z", 0.0)), 0.45) + 8.0}


## Haying jobs to get the winter's hay in before the window closes.
static func hay_jobs_today(sim, n: Dictionary) -> int:
	if herd(n).is_empty() or not sim.action_available("make_hay"):
		return 0
	var c := C(sim)
	var short := hay_wanted(sim, n) - float(n["stock"].get("hay", 0.0))
	if short <= 0.0:
		return 0
	var at := hay_site(sim, n)
	if at.is_empty():
		return 0  # the grass in their reach is cut (step 49)
	# What a day's stint will bring where they mow next: 150 kg on a meadow or thick grass, less on the hillside (step 53:
	# reckoned at 150 kg a stint where the hillside gave 70, they started too slowly and stopped at the window's end
	# with grass still standing in reach).
	var per_job := float(c.get("hay_job_kg", 150))
	if at.has("meadows"):
		per_job = clampf(sim.Meadows.stint_kg(sim, str(n["id"]), per_job), float(c.get("min_job_kg", 30)), per_job)  # (step 63)
	elif at.has("grass"):
		var g: Dictionary = sim.animal_rules.get("grass", {})
		var cell := float(g.get("cell_m", 8.0))
		per_job = clampf(Grass.standing(sim, int(at["grass"])) / (cell * cell) * float(g.get("stint_m2", 600.0)), float(c.get("min_job_kg", 30)), per_job)
	var jobs_needed := ceili(short / per_job)
	var w: Array = sim.actions().get("make_hay", {}).get("window", [[6, 15], [9, 15]])
	var end_no := Settlers._day_no(sim.clock.year, int(w[1][0]), int(w[1][1]))
	var days_left := maxi(end_no - Settlers.today_no(sim) + 1, 1)
	var per_day := ceili(float(jobs_needed) / maxf(float(days_left) * float(c.get("dry_day_share", 0.7)), 1.0))
	return clampi(per_day, 1, int(c.get("max_hay_jobs_per_day", 3)))


## Plans the day's cattle work (called from Settlers._plan_day, before their building).
static func plan(sim, n: Dictionary, add: Callable) -> void:
	if herd(n).is_empty():
		return
	ensure(sim, n)
	var c := C(sim)
	var need := hay_per_day(sim, n)
	if need > 0.0 and float(n["stock"].get("hay", 0.0)) < need:
		add.call("browse", float(c.get("browse_hours", 3)), 14, meadow_spot(n), "Cutting browse for the cattle", {"skill": "chop_firewood"})
	for i in hay_jobs_today(sim, n):
		var site := hay_site(sim, n)
		if site.is_empty():
			break
		if site.has("meadows"):
			# A day in the meadows below (step 63): the stint, and the walk there and back.
			var d: Dictionary = Settlers.door_of(n)
			var mow_h := float(c.get("hay_job_hours", 6))
			var walk: float = sim.Meadows.walk_hours(sim, Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0))))
			if not add.call("hay", mow_h + snappedf(walk, 0.5), 14, site, "Mowing in the meadows below", {"skill": "make_hay", "prefer_skill": "make_hay", "mow_hours": mow_h}):
				break
			continue
		if not add.call("hay", float(c.get("hay_job_hours", 6)), 14, site, "Cutting and stacking hay", {"skill": "make_hay", "prefer_skill": "make_hay"}):
			break


static func deliver(sim, n: Dictionary, j: Dictionary, m: Dictionary) -> void:
	var c := C(sim)
	match str(j["kind"]):
		"hay":
			var kg := float(c.get("hay_job_kg", 150)) * float(j.get("mow_hours", j["hours"])) / float(c.get("hay_job_hours", 6))
			kg *= sim.weather_work_rate() * (0.75 + 0.5 * Household.skill(m, "make_hay"))
			var at: Dictionary = j.get("site", {})
			if at.has("meadows"):
				kg = sim.Meadows.mow(sim, str(n["id"]), kg)  # in the meadows below: what stands there for them (step 63)
			elif at.has("grass"):
				kg = Grass.mow(sim, str(n["id"]), at, kg)  # what the ground there has standing (step 49)
			else:
				kg = sim.meadow_yield(meadow(n), kg)  # half as much again on their meadow, while it lasts (step 48)
			var st: Dictionary = n["stock"]
			st["hay"] = minf(float(st.get("hay", 0.0)) + kg, float(n["capacity"].get("hay", c.get("stack_capacity_kg", 9000))))
			n["hay_made"] = float(n.get("hay_made", 0.0)) + kg
		"browse":
			n["browsed_on"] = sim.clock.date_text()


## Feeding at the end of the day: hay first, then browse; hungry cattle lose condition.
static func day_end(sim, n: Dictionary) -> void:
	var cows := herd(n)
	if cows.is_empty():
		return
	ensure(sim, n)
	var c := C(sim)
	var st: Dictionary = n["stock"]
	st["hay"] = float(st.get("hay", 0.0)) * (1.0 - float(sim.animal_rules.get("hay", {}).get("spoil_per_day_outside", 0.0015)))
	var need := hay_per_day(sim, n)
	if need <= 0.0 and not sim.Pasture.up_for(sim, n):
		# At grass: they eat down the grass nearest the house first, then range the woods (step 49). (Up with the valley's
		# herd on the summer pasture, they graze there: step 53.)
		var d: Dictionary = Settlers.door_of(n)
		Grass.graze(sim, str(n["id"]), Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0))), hay_per_day(sim, n, true))
	var fed_share := 1.0
	if need > 0.0:
		var eat := minf(need, float(st["hay"]))
		st["hay"] = float(st["hay"]) - eat
		fed_share = eat / need
		if fed_share < 0.999 and str(n.get("browsed_on", "")) == sim.clock.date_text():
			fed_share = minf(fed_share + float(c.get("browse_share", 0.5)), 1.0)
		if fed_share < 0.999 and not bool(n.get("hay_out_logged", false)):
			n["hay_out_logged"] = true
			sim.log_event("The %s' hay has run out. They're cutting browse for the cattle." % Settlers.plural(n))
		elif fed_share >= 0.999:
			n["hay_out_logged"] = false
	for a in cows:
		var h := float(a.get("health", 100.0))
		if fed_share < 0.999:
			h -= float(c.get("hungry_health_loss", 3.0)) * (1.0 - fed_share)
		else:
			h = minf(h + float(c.get("recover_per_day", 2.0)), 100.0)
		a["health"] = clampf(h, 0.0, 100.0)
		if h <= 0.0:
			a["alive"] = false
			a["died"] = {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day, "cause": "hunger"}
			(a["history"] as Array).append({"date": sim.clock.date_text(), "event": "Died of hunger: the hay ran out"})
			sim.log_event("The %s' %s %s has died: their hay ran out." % [Settlers.plural(n), "bull" if str(a.get("role", "")) == "bull" else "cow", str(a["name"])])


## Lines for the neighbour's card.
static func card_lines(sim, n: Dictionary) -> Array:
	var cows := herd(n)
	if cows.is_empty():
		return []
	var names: Array = cows.map(func(a): return "%s (%s)" % [str(a["name"]), "bull" if str(a.get("role", "")) == "bull" else ("calf" if str(a.get("role", "")) == "calf" else "cow")])
	var where := "in for the winter" if sim.is_housed("cow") else "out at grass"
	if sim.Pasture.up_for(sim, n):
		where = sim.Pasture.where_now(sim) + " with the valley's herd"
	var lines: Array = ["Cattle: %s, %s." % [", ".join(PackedStringArray(names)), where]]
	var have := float(n["stock"].get("hay", 0.0))
	var want: float = winter_take(sim, n)
	lines.append("Hay: %s in the stack; the winter ahead takes about %s, with what the stack loses to the weather." % [sim.tok("kg", have), sim.tok("kg", want)])
	return lines
