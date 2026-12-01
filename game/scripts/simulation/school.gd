## The schoolhouse (owner, 30 Nov): "Mrs. Ashby commissions the school house. The families work together on it and
## each contribute labor. Even in scenarios where the Hales are disliked by some or all neighbors, this is something
## they agree to participate in and even in worst-case scenarios it increases good will between the Hales and the
## others. If they're already well-liked their assistance is a given. If they're despised, the others become less wary
## and see another side of Abel Hale." Sarah Ashby teaches; school keeps in the winter months.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const HALES := "hales"


static func R(sim) -> Dictionary:
	return sim.Township.T(sim).get("school", {})


static func building(sim) -> bool:
	return str(sim.school.get("status", "")) == "building"


static func built(sim) -> bool:
	return str(sim.school.get("status", "")) == "complete"


## Who commissions it: Sarah Ashby if the Ashbys are here, otherwise Martha Hale.
static func teacher(sim) -> Dictionary:
	for n in sim.neighbors:
		if n.has("left"):
			continue
		for m in Settlers.living(n):
			if str(m.get("name", "")) == "Sarah Ashby":
				return m
	for m in sim.household.living():
		if str(m.get("name", "")) == "Martha Hale":
			return m
	return {}


static func day_start(sim) -> void:
	if sim.household == null:
		return
	if sim.school.is_empty():
		var ask: Dictionary = R(sim).get("ask", {"year": 1827, "month": 5, "day": 1})
		if Settlers.today_no(sim) < Settlers._day_no(int(ask.get("year", 1827)), int(ask.get("month", 5)), int(ask.get("day", 1))):
			return
		if sim.requests.any(func(r): return str(r.get("kind", "")) == "school_raising"):
			return
		_ask(sim)
		return
	if building(sim):
		_queue_hales(sim)
		_share_check(sim)


static func _families(sim) -> Array:
	return sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) != "trader" and not Settlers.living(n).is_empty())


static func share(sim) -> float:
	return float(R(sim).get("labor_hours", 160)) / float(_families(sim).size() + 1)


static func _ask(sim) -> void:
	var t := teacher(sim)
	var who := str(t.get("name", "Sarah Ashby"))
	var mrs := "Mrs. Ashby" if who == "Sarah Ashby" else "Martha"
	var hours := share(sim)
	var text := "%s has taught school before, in the town she came from, and she means to keep one here: there are children in every cabin in the valley now, and more coming. She goes from door to door asking each family to give its share of the labor to raise a schoolhouse on the site the township kept for it, a single room of logs with a stove and benches. She comes to the Hales' door last. Each family's share is about %d hours." % [who if mrs == "Mrs. Ashby" else "Martha Hale", int(hours)]
	if mrs != "Mrs. Ashby":
		text = "With the Ashbys gone, it's Martha Hale who means to keep a school: there are children in every cabin in the valley now, and more coming. She asks each family to give its share of the labor to raise a schoolhouse on the site the township kept, a single room of logs with a stove and benches. Each family's share is about %d hours." % int(hours)
	var options: Array = [
		{"id": "share", "label": "Give our share (about %d hours)" % int(hours), "detail": "Abel and Thomas work alongside the others."},
		{"id": "lead", "label": "Lead the raising (twice our share)", "detail": "Abel takes charge of the heavy work."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "school_raising", "from": "valley", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "%s's schoolhouse" % ("Mrs. Ashby" if mrs == "Mrs. Ashby" else "Martha Hale"), "text": text, "options": options, "status": "pending",
		"teacher": str(t.get("id", ""))}
	sim.Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var site: Dictionary = sim.Township.school_site(sim)
	if site.is_empty():
		var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
		site = {"x": home.x + 30.0, "z": home.z + 30.0}
	var hales := share(sim) * (2.0 if option_id == "lead" else 1.0)
	sim.school = {"status": "building", "started": sim.clock.date_text(), "started_no": Settlers.today_no(sim), "hours_needed": float(R(sim).get("labor_hours", 160)),
		"hours_done": 0.0, "by": {}, "hales_share": hales, "site": {"x": float(site["x"]), "z": float(site["z"])}, "teacher": str(req.get("teacher", "")),
		"history": [{"date": sim.clock.date_text(), "event": "Commissioned by %s; every family to give its share of the labor" % str(teacher(sim).get("name", "Sarah Ashby"))}]}
	# Good will toward the Hales, whatever they thought before: most where it was worst.
	var gw: Dictionary = R(sim).get("goodwill", {})
	for n in _families(sim):
		var r: float = sim.Exchange.regard(n)
		var d := float(gw.get("liked", 4))
		var why := "The Hales are working on the schoolhouse with us"
		if r < float(gw.get("despised_below", -5)):
			d = float(gw.get("despised", 14))
			why = "Abel Hale is working on the schoolhouse with everyone else: maybe we had him wrong"
			n["discontent"] = float(n.get("discontent", 0.0)) * 0.5
		elif r < float(gw.get("cool_below", 15)):
			d = float(gw.get("cool", 9))
		if option_id == "lead":
			d += 2.0
		sim.Exchange._regard(sim, n, d, why)
	sim.Exchange.witness_label(sim, "the families raising the schoolhouse", "shared", "worked on the schoolhouse with every family in the valley")
	var t: Dictionary = sim.structure_types.get("schoolhouse", {})
	var b := {"id": "schoolhouse", "owner": "valley", "zone": sim.active_zone, "type": "schoolhouse", "name": "The schoolhouse", "status": "under_construction",
		"position": {"x": float(site["x"]), "y": 0.0, "z": float(site["z"])}, "rotation_y_degrees": 0.0, "footprint": (t.get("footprint", {}) as Dictionary).duplicate(),
		"construction": {"labor_needed": float(sim.school["hours_needed"]), "labor_done": 0.0, "timber_needed": 0.0, "timber_delivered": 0.0, "stone_needed": 0.0, "stone_delivered": 0.0,
			"builders": [], "started": sim.clock.date_text()},
		"history": [{"date": sim.clock.date_text(), "event": "Staked out on the school site; every family to give labor"}]}
	sim.settle_record(b)
	sim.school["building"] = b
	_queue_hales(sim)
	sim.log_event("Every family is giving labor to the schoolhouse; the Hales%s." % (" are leading the raising" if option_id == "lead" else " give their share"))
	sim.changed.emit()


## The Hales' hours, as tasks for the adults (and Thomas, who's old enough to carry).
static func _queue_hales(sim) -> void:
	var owe := float(sim.school.get("hales_share", 0.0)) - float((sim.school["by"] as Dictionary).get(HALES, 0.0))
	var queued := 0.0
	for t in sim.tasks:
		if str(t.get("action", "")) == "school_work":
			queued += float(t["hours"]) - float(t.get("done", 0.0))
	var site: Dictionary = sim.school["site"]
	# A day's share at a time (two people's mornings), not the whole of it at once.
	var room := 8.0 - queued
	while owe - queued > 0.01 and room > 0.01:
		var h := minf(4.0, owe - queued)
		room -= h
		sim._queue("school_work", false, {"hours": h, "site": {"x": float(site["x"]) + 3.0, "z": float(site["z"])}})
		queued += h
	sim._assign_tasks()


## After a fortnight, anyone finishes what's left; the Hales' tasks keep their share coming.
static func _share_check(sim) -> void:
	if float(sim.school.get("hours_done", 0.0)) >= float(sim.school.get("hours_needed", 160)):
		_finish(sim)


## A neighbour family's day: their share, then (after the fortnight) anything left.
static func plan_neighbor(sim, n: Dictionary, add: Callable) -> void:
	if not building(sim) or str(n.get("kind", "")) == "trader":
		return
	var by: Dictionary = sim.school["by"]
	var mine := float(by.get(str(n["id"]), 0.0))
	var late := Settlers.today_no(sim) - int(sim.school.get("started_no", 0)) > int(R(sim).get("share_days", 14))
	if mine >= share(sim) and not late:
		return
	var site: Dictionary = sim.school["site"]
	add.call("school", float(R(sim).get("neighbor_hours_per_day", 4)), 14, {"x": float(site["x"]) - 3.0, "z": float(site["z"])}, "Raising the schoolhouse")


static func add_hours(sim, hours: float, party: String, who: String) -> void:
	if not building(sim):
		return
	var by: Dictionary = sim.school["by"]
	by[party] = float(by.get(party, 0.0)) + hours
	sim.school["hours_done"] = float(sim.school.get("hours_done", 0.0)) + hours
	if sim.school.has("building"):
		sim.school["building"]["construction"]["labor_done"] = float(sim.school["hours_done"])
	var names: Array = sim.school.get("builders", [])
	if not names.has(who):
		names.append(who)
	sim.school["builders"] = names
	if float(sim.school["hours_done"]) >= float(sim.school["hours_needed"]):
		_finish(sim)


static func _finish(sim) -> void:
	if built(sim):
		return
	sim.school["status"] = "complete"
	sim.school["completed"] = sim.clock.date_text()
	var b: Dictionary = sim.school.get("building", {})
	if b.is_empty():
		var site: Dictionary = sim.school["site"]
		b = {"id": "schoolhouse", "owner": "valley", "zone": sim.active_zone, "type": "schoolhouse", "name": "The schoolhouse",
			"position": {"x": float(site["x"]), "y": 0.0, "z": float(site["z"])}, "rotation_y_degrees": 0.0,
			"footprint": ((sim.structure_types.get("schoolhouse", {}) as Dictionary).get("footprint", {}) as Dictionary).duplicate(), "history": []}
		sim.settle_record(b)
		sim.school["building"] = b
	b["status"] = "complete"
	b["completed"] = sim.clock.date_text()
	b["construction_year"] = sim.clock.year
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Raised by every family in the valley: %s" % ", ".join(PackedStringArray((sim.school.get("builders", []) as Array).slice(0, 12)))})
	for tasks_left in sim.tasks.filter(func(x): return str(x.get("action", "")) == "school_work" and str(x.get("person", "")) == ""):
		sim.tasks.erase(tasks_left)
	var gw: Dictionary = R(sim).get("goodwill", {})
	for n in _families(sim):
		sim.Exchange._regard(sim, n, float(gw.get("finished", 3)), "We raised the schoolhouse together")
	var tch := teacher(sim)
	if not tch.is_empty():
		Household.add_history(tch, sim.clock.date_text(), "The schoolhouse she asked for is raised; she will keep school in the winter months")
	sim.announce("The schoolhouse", "The schoolhouse is raised, by every family in the valley together. %s will keep school from November, in the winter months, for the children from six to fourteen." % str(tch.get("name", "Sarah Ashby")))
	sim.log_event("The schoolhouse is finished.")
	sim.world_changed.emit()
	sim.changed.emit()


# --- Keeping school ----------------------------------------------------------------------------

static func in_term(sim) -> bool:
	return built(sim) and Settlers.month_in(sim, R(sim).get("term_months", [11, 12, 1, 2, 3])) and not teacher(sim).is_empty()


static func school_age(sim, m: Dictionary) -> bool:
	var ages: Array = R(sim).get("ages", [6, 14])
	var a := Household.age_of(m, sim.clock)
	return a >= int(ages[0]) and a <= int(ages[1])


## Is this child at school this hour?
static func at_school(sim, m: Dictionary) -> bool:
	if not in_term(sim) or not school_age(sim, m) or not Household.is_alive(m):
		return false
	var hrs: Array = R(sim).get("school_hours", [9, 13])
	return sim.clock.hour >= int(hrs[0]) and sim.clock.hour < int(hrs[1])


## Hours of a school day a child spends at school (for neighbours' plans).
static func school_hours(sim, m: Dictionary) -> float:
	if not in_term(sim) or not school_age(sim, m):
		return 0.0
	var hrs: Array = R(sim).get("school_hours", [9, 13])
	return float(int(hrs[1]) - int(hrs[0]))


## Each school day: the children's days in school, and the first day in their histories.
static func day_end(sim) -> void:
	if not in_term(sim):
		return
	var everyone: Array = sim.household.living().duplicate()
	for n in sim.neighbors:
		if not n.has("left"):
			everyone.append_array(Settlers.living(n))
	var tch := teacher(sim)
	for m in everyone:
		if not school_age(sim, m) or str(m.get("id", "")) == str(tch.get("id", "")):
			continue
		m["school_days"] = int(m.get("school_days", 0)) + 1
		if int(m["school_days"]) == 1:
			Household.add_history(m, sim.clock.date_text(), "First day at the schoolhouse, with %s" % ("Mrs. Ashby" if str(tch.get("name", "")) == "Sarah Ashby" else str(tch.get("name", "the teacher"))))


static func land_lines(sim) -> Array:
	if sim.school.is_empty():
		return []
	if building(sim):
		var by: Dictionary = sim.school["by"]
		return ["The schoolhouse: %d of %d hours (the Hales %d of their %d)" % [roundi(float(sim.school["hours_done"])), roundi(float(sim.school["hours_needed"])),
			roundi(float(by.get(HALES, 0.0))), roundi(float(sim.school.get("hales_share", 0.0)))]]
	return ["The schoolhouse, raised %s; school keeps November to March%s" % [str(sim.school.get("completed", "")), " (in session)" if in_term(sim) else ""]]
