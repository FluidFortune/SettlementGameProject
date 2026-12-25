extends RefCounted
## The ways to play (step 58). Owner, 24 Dec 2026: "I'm considering scenarios. These were fun things in the earlier
## SimCity games." A way to play is a place and a year to start from, what happens there, a goal with a date, and a
## measure of how it went. The first of them, the valley from 1824, has no goal and no end: it is the game as it was.
##
## The rule that keeps this honest: nothing happens in a way to play that the simulation has no rules for. A way
## changes numbers the simulation already uses (the day the family comes and what it brings, who comes with it, the
## season's weather, the days of frost), and names a morning on which the household is looked at. It adds no event
## of its own. They are in data/rules/scenarios.json; this file reads them.
##
## What a game keeps (sim.scenario, in the save): which way it is, when it began and with whom, the morning it is to
## be looked at, and, once that morning has come, how it went (the measure). After that the game goes on as any other.

const Clock = preload("res://scripts/simulation/clock.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const PATH := "res://data/rules/scenarios.json"
const PLAIN := "valley_1824"


static func R(sim) -> Dictionary:
	if sim.scenario_rules.is_empty():
		sim.scenario_rules = WorldData.load_json(PATH)
	return sim.scenario_rules


## The ways to play, in the order the title screen lists them.
static func ways(sim) -> Array:
	return R(sim).get("ways", [])


static func way(sim, id: String) -> Dictionary:
	for w in ways(sim):
		if str(w.get("id", "")) == id:
			return w
	return {}


## The way this game is being played. A game from before step 58, or begun with no way named, is the plain valley.
static func now(sim) -> Dictionary:
	var id := str(sim.scenario.get("id", ""))
	return way(sim, id if id != "" else PLAIN)


static func today(sim) -> int:
	return Clock.julian_day_number(sim.clock.year, sim.clock.month, sim.clock.day)


# --- Beginning ---------------------------------------------------------------------------------------------------

## The record a new game keeps of its way to play. Called by new_world once the household is in place and before the
## first day's weather, so that the weather of the first morning is already the way's own.
static func fresh(sim, w: Dictionary) -> Dictionary:
	if w.is_empty():
		return {}
	var rec := {"id": str(w.get("id", "")), "title": str(w.get("title", "")), "began": sim.clock.date_text(), "began_day": today(sim),
		"household": str(sim.household.id), "members": [], "came_with": {}, "state": "open", "frosts": 0, "beds_lost": 0, "harvest_kg": 0.0}
	for m in sim.household.members:
		if Household.is_alive(m):
			(rec["members"] as Array).append(str(m.get("id", "")))
	var goal: Dictionary = w.get("goal", {})
	var gd: Dictionary = goal.get("date", {})
	if not gd.is_empty():
		rec["state"] = "running"
		rec["goal_day"] = Clock.julian_day_number(int(gd["year"]), int(gd["month"]), int(gd["day"]))
		rec["goal_date"] = Clock.format_date(int(gd["year"]), int(gd["month"]), int(gd["day"]))
	return rec


## What stands in the valley the first morning (step 59): the families there and how many of each are living, and
## what had been counted before it, so that the measure tells only what has happened since. Called by new_world
## once the valley is as it will begin (empty, or as a record left it), never before: it reads the world.
static func take_stock(sim) -> void:
	var rec: Dictionary = sim.scenario
	if rec.is_empty():
		return
	rec["neighbors"] = {}
	for n in sim.neighbors:
		if not n.has("left") and not (Settlers.living(n) as Array).is_empty():
			rec["neighbors"][str(n["id"])] = (Settlers.living(n) as Array).size()
	rec["dealings_before"] = {}
	for k in sim.dealings:
		if typeof(sim.dealings[k]) in [TYPE_INT, TYPE_FLOAT]:
			rec["dealings_before"][k] = int(sim.dealings[k])
	rec["floods_before"] = (sim.flood_history as Array).size()


## What the way changes at the start, once new_world has made the plain valley: what the wagon carried, how deep the
## snow lies, and who is on the road behind. (The day itself is set by new_world, which reads start_date().)
static func begin(sim, w: Dictionary) -> void:
	var start: Dictionary = w.get("start", {})
	var lots: Dictionary = start.get("food_lots", {})
	if not lots.is_empty():
		sim.food_lots = {}
		var total := 0.0
		for k in lots:
			sim.food_lots[k] = float(lots[k])
			total += float(lots[k])
		sim.stock["food"] = total
	for r in start.get("stock", {}):
		sim.stock[r] = float(start["stock"][r])
	if start.has("snow_cm"):
		sim.weather["snow_cm"] = float(start["snow_cm"])
	# A family that comes on another day than its own: the day is kept as the arrival code keeps one put off.
	var arrivals: Dictionary = start.get("arrivals", {})
	for id in arrivals:
		var a: Dictionary = arrivals[id]
		sim.settler_pending[id] = Clock.julian_day_number(int(a["year"]), int(a["month"]), int(a["day"]))
	if sim.scenario.has("came_with"):
		for a in sim.household.animals:
			if bool(a.get("alive", true)):
				sim.scenario["came_with"][str(a.get("id", ""))] = str(a.get("species", ""))


## The day and hour a way begins ({} for the rules' own).
static func start_date(sim, w: Dictionary) -> Dictionary:
	return (w.get("start", {}) as Dictionary).get("date", {})


## Said once, the first morning: what this way is, and what it is to come through it.
static func announce_start(sim, w: Dictionary) -> void:
	if w.is_empty() or not w.has("goal"):
		return
	sim.announce(str(w.get("title", "")), "%s\n\n%s" % [str(w.get("text", "")), str(w.get("goal_text", ""))])


# --- What a way changes while it runs: read by the weather and the garden -----------------------------------------

static func _by_month(sim, key: String, fallback: float) -> float:
	if sim.scenario.is_empty():
		return fallback
	var w: Dictionary = now(sim).get("weather", {})
	var arr: Array = w.get(key, [])
	if arr.size() < 12 or not _in_force(sim):
		return fallback
	return float(arr[sim.clock.month - 1])


## A way's weather is its own only until its morning has come: after that the valley's own climate again.
static func _in_force(sim) -> bool:
	return str(sim.scenario.get("state", "")) == "running"


## Degrees added to the month's usual warmth (a cold year: below nothing).
static func temp_shift(sim) -> float:
	return _by_month(sim, "temp_shift_c_by_month", 0.0)


## How much likelier a wet day is, a heavy one among the wet, and a great storm among the heavy.
static func wet_factor(sim) -> float:
	return _by_month(sim, "wet_chance_factor_by_month", 1.0)


## A number a way sets for the valley's living, month by month (twelve numbers), while the way is in force: 1 where
## it says nothing. (Step 59: the hungry winter is made of three of these.)
static func _living_factor(sim, key: String) -> float:
	if sim.scenario.is_empty() or not _in_force(sim):
		return 1.0
	var arr: Array = (now(sim).get("living", {}) as Dictionary).get(key, [])
	return float(arr[sim.clock.month - 1]) if arr.size() >= 12 else 1.0


## How much likelier (or less likely) a day's hunting is to bring a deer home, for every household.
static func hunt_factor(sim) -> float:
	return _living_factor(sim, "hunt_chance_factor_by_month")


## And how much the woods and the creek give a day's foraging and fishing, for every household.
static func forage_factor(sim) -> float:
	return _living_factor(sim, "forage_factor_by_month")


## And how many travellers the road brings (a winter that closes it brings none: nobody to trade with).
static func traffic_factor(sim) -> float:
	return _living_factor(sim, "road_traffic_factor_by_month")


static func heavy_factor(sim) -> float:
	return _by_month(sim, "heavy_chance_factor_by_month", 1.0)


static func extreme_factor(sim) -> float:
	return _by_month(sim, "extreme_chance_factor_by_month", 1.0)


## Is this one of the way's own days of frost, out of season? The garden asks each morning.
static func frost_today(sim) -> bool:
	if sim.scenario.is_empty() or not _in_force(sim):
		return false
	for d in (now(sim).get("weather", {}) as Dictionary).get("frost_days", []):
		if int(d[0]) == sim.clock.month and int(d[1]) == sim.clock.day:
			return true
	return false


## The garden tells what a frost out of season took (for the measure).
static func frost_took(sim, beds: int) -> void:
	if sim.scenario.is_empty():
		return
	sim.scenario["frosts"] = int(sim.scenario.get("frosts", 0)) + 1
	sim.scenario["beds_lost"] = int(sim.scenario.get("beds_lost", 0)) + beds


## And what was brought in from a bed, while the way runs (kilograms kept: what there was room for).
static func harvested(sim, kg: float) -> void:
	if str(sim.scenario.get("state", "")) == "running" and str(sim.household.id) == str(sim.scenario.get("household", "")):
		sim.scenario["harvest_kg"] = float(sim.scenario.get("harvest_kg", 0.0)) + kg


# --- The morning it is looked at ------------------------------------------------------------------------------------

## Each dawn, last. A way with a goal ends on its morning, or the morning after the last of the household dies.
static func day_start(sim) -> void:
	var rec: Dictionary = sim.scenario
	if str(rec.get("state", "")) != "running":
		return
	var alive := _living(sim, rec)
	if alive.is_empty():
		_end(sim, rec)
	elif today(sim) >= int(rec.get("goal_day", 0)):
		_end(sim, rec)


## The members the game began with who are living, as their names. (If another household has been carried on as,
## the one that began is gone.)
static func _living(sim, rec: Dictionary) -> Array:
	var out: Array = []
	if str(sim.household.id) != str(rec.get("household", "")):
		return out
	var began: Array = rec.get("members", [])
	for m in sim.household.members:
		if began.has(str(m.get("id", ""))) and Household.is_alive(m):
			out.append(str(m.get("name", "")))
	return out


static func _dead(sim, rec: Dictionary) -> Array:
	var out: Array = []
	if str(sim.household.id) != str(rec.get("household", "")):
		return out
	var began: Array = rec.get("members", [])
	for m in sim.household.members:
		if began.has(str(m.get("id", ""))) and not Household.is_alive(m):
			var d: Dictionary = m.get("died", {})
			out.append({"name": str(m.get("name", "")), "date": Clock.format_date(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1))) if not d.is_empty() else ""})
	return out


## The neighbour families a way looks at (step 59): those in the valley its first morning, and those who have come
## since. For each: its name, how many it was (that morning, or when it came), how many are living, who has died
## since the way began, and whether it has left the valley.
static func _families(sim, rec: Dictionary) -> Array:
	var out: Array = []
	var began := int(rec.get("began_day", 0))
	var then: Dictionary = rec.get("neighbors", {})
	for n in sim.neighbors:
		var id := str(n.get("id", ""))
		if not then.has(id) and int(n.get("arrived_no", 0)) < began:
			continue  # gone, or all dead, before this began
		var lost: Array = []
		for p in n.get("members", []):
			var d: Dictionary = p.get("died", {})
			if not Household.is_alive(p) and not d.is_empty() and Clock.julian_day_number(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1))) >= began:
				lost.append(str(Household.first_name(p)))
		var gone: bool = n.has("left") and not n.has("died_out")  # (a family the last of whom died has not left)
		var living := (Settlers.living(n) as Array).size()
		var were := maxi(int(then.get(id, living + lost.size())), living)
		out.append({"name": str(Settlers.plural(n)), "living": were - lost.size() if gone else living, "of": were, "died": lost, "left": gone})
	return out


static func _need_met(sim, rec: Dictionary, need: String) -> bool:
	match need:
		"all_alive":
			return _living(sim, rec).size() == (rec.get("members", []) as Array).size()
		"home_never_flooded":
			for b in sim.buildings:
				if str(b.get("id", "")) == str(sim.household.home):
					return int(b.get("flooded_in_event", 0)) == 0
			return false
		"harvest":
			return float(rec.get("harvest_kg", 0.0)) >= float((way(sim, str(rec.get("id", ""))).get("goal", {}) as Dictionary).get("harvest_kg", 0.0))
		"valley_whole":
			# Every family in the valley, there that first morning or come since, is still in it, with nobody dead.
			for f in _families(sim, rec):
				if bool(f["left"]) or not (f["died"] as Array).is_empty():
					return false
			return true
	return true


static func _end(sim, rec: Dictionary) -> void:
	var w := way(sim, str(rec.get("id", "")))
	var m := measure(sim)
	var state := "came_through"
	if int(m["living"]) == 0:
		state = "lost"
	else:
		for need in m["needs"]:
			if not bool(need["met"]):
				state = "in_part"
	rec["state"] = state
	rec["ended"] = sim.clock.date_text()
	rec["ended_day"] = today(sim)
	rec["result"] = m
	var head := result_word(state)
	var title := "%s: %s" % [str(w.get("title", rec.get("title", ""))), head.to_lower()]
	sim.log_event("%s. %s" % [title, str(result_lines(sim)[0])])
	sim.Director.chronicle(sim, "way", "%s: %s." % [str(w.get("title", rec.get("title", ""))), head.to_lower()])
	sim.announce(title, "\n".join(PackedStringArray(result_lines(sim))) + "\n\nThe game goes on.")


static func result_word(state: String) -> String:
	match state:
		"came_through":
			return "Came through"
		"in_part":
			return "Came through in part"
		"lost":
			return "Did not come through"
	return ""


## How it went, in figures: taken once, on the morning the way ends, and kept in the save.
static func measure(sim) -> Dictionary:
	var rec: Dictionary = sim.scenario
	var w := way(sim, str(rec.get("id", "")))
	var living := _living(sim, rec)
	var out := {"date": sim.clock.date_text(), "living": living.size(), "of": (rec.get("members", []) as Array).size(), "died": _dead(sim, rec),
		"needs": [], "days": {}, "animals": {}, "came_with": {}, "neighbors": [], "dealings": {}, "floods": 0, "home_flooded": 0,
		"frosts": int(rec.get("frosts", 0)), "beds_lost": int(rec.get("beds_lost", 0)), "harvest_kg": snappedf(float(rec.get("harvest_kg", 0.0)), 0.1),
		"valley": str(sim.Traits.summary(sim))}
	for need in (w.get("goal", {}) as Dictionary).get("needs", []):
		(out["needs"] as Array).append({"id": str(need), "met": _need_met(sim, rec, str(need))})
	if str(sim.household.id) == str(rec.get("household", "")):
		for r in ["water", "food", "firewood"]:
			out["days"][r] = int(floor(float(sim.gauge_days(r))))
		# Of the animals that came with them: how many of each kind, and how many of those are living.
		var came: Dictionary = rec.get("came_with", {})
		for a in sim.household.animals:
			var sp := str(came.get(str(a.get("id", "")), ""))
			if sp == "":
				continue
			out["came_with"][sp] = int(out["came_with"].get(sp, 0)) + 1
			if bool(a.get("alive", true)):
				out["animals"][sp] = int(out["animals"].get(sp, 0)) + 1
	var began := int(rec.get("began_day", 0))
	out["floods"] = (sim.flood_history as Array).size() - int(rec.get("floods_before", 0))
	for b in sim.buildings:
		if str(b.get("id", "")) == str(sim.household.home):
			out["home_flooded"] = 1 if int(b.get("flooded_in_event", 0)) > 0 else 0
	out["neighbors"] = _families(sim, rec)
	var before: Dictionary = rec.get("dealings_before", {})
	for k in ["shared", "traded", "kept", "refused", "exploited", "earned"]:
		var since := int(sim.dealings.get(k, 0)) - int(before.get(k, 0))
		if since > 0:
			out["dealings"][k] = since
	return out


const COUNT := ["nobody", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]


static func _n(n: int) -> String:
	return str(COUNT[n]) if n >= 0 and n < COUNT.size() else str(n)


## The measure, as it is told: the lines of the notice on the morning a way ends, and of the Game section after.
static func result_lines(sim) -> Array:
	var rec: Dictionary = sim.scenario
	var m: Dictionary = rec.get("result", {})
	var lines: Array = []
	if m.is_empty():
		return lines
	var us: String = "The household that began"
	if str(sim.household.id) == str(rec.get("household", "")):
		us = "The %s" % sim.household.plural()
	var living := int(m.get("living", 0))
	var of := int(m.get("of", 0))
	var died: Array = m.get("died", [])
	var deaths := ""
	for d in died:
		deaths += " %s died on %s." % [str(d.get("name", "")), str(d.get("date", ""))]
	match str(rec.get("state", "")):
		"lost":
			lines.append("%s did not come through: none of the %s who began is living.%s" % [us, _n(of), deaths])
		"came_through":
			lines.append("%s came through whole: %s of %s living." % [us, _n(living), _n(of)])
		_:
			if living < of:
				lines.append("%s came through, but not all of them: %s of %s living.%s" % [us, _n(living), _n(of), deaths])
			else:
				lines.append("%s came through, all %s of them, but not as was set." % [us, _n(of)])
	var needs_rules: Dictionary = R(sim).get("needs", {})
	for need in m.get("needs", []):
		if str(need.get("id", "")) == "all_alive":
			continue
		var words: Dictionary = needs_rules.get(str(need.get("id", "")), {})
		lines.append("%s: %s." % ["Met" if bool(need.get("met", false)) else "Not met", str(words.get("met" if bool(need.get("met", false)) else "not", need.get("id", "")))])
	if living > 0:
		var days: Dictionary = m.get("days", {})
		lines.append("In hand: food for %d days, firewood for %d, water for %d." % [int(days.get("food", 0)), int(days.get("firewood", 0)), int(days.get("water", 0))])
		var had: Dictionary = m.get("came_with", {})
		var have: Dictionary = m.get("animals", {})
		var parts: Array = []
		for sp in had:
			if str(sp) == "chickens":
				parts.append("the hens" if int(have.get(sp, 0)) > 0 else "the hens lost")
			elif int(had[sp]) == 1:
				parts.append("the %s" % str(sp) if int(have.get(sp, 0)) > 0 else "the %s lost" % str(sp))
			else:
				parts.append("%s of the %s %s" % [_n(int(have.get(sp, 0))) if int(have.get(sp, 0)) > 0 else "none", _n(int(had[sp])), _plural_animal(str(sp), int(had[sp]))])
		if not parts.is_empty():
			lines.append("Of the animals they came with, living: %s." % ", ".join(PackedStringArray(parts)))
	if float(m.get("harvest_kg", 0.0)) > 0.0 or (way(sim, str(rec.get("id", ""))).get("goal", {}) as Dictionary).has("harvest_kg"):
		lines.append("Brought in from the garden: %s." % sim.tok("kg", float(m.get("harvest_kg", 0.0))))
	if int(m.get("frosts", 0)) > 0:
		var took := int(m.get("beds_lost", 0))
		lines.append("Frosts out of season: %d, which took %s." % [int(m.get("frosts", 0)),
			"nothing from the garden" if took == 0 else ("%d bed%s of the garden" % [took, "" if took == 1 else "s"])])
	if int(m.get("floods", 0)) > 0:
		lines.append("The creek burst its banks %s." % _times(int(m.get("floods", 0))))
	for n in m.get("neighbors", []):
		var lost: Array = n.get("died", [])
		var names := ", ".join(PackedStringArray(lost))
		var t := "The %s: %s of %s living" % [str(n.get("name", "")), _n(int(n.get("living", 0))), _n(int(n.get("of", 0)))]
		if bool(n.get("left", false)):
			t = "The %s left the valley" % str(n.get("name", ""))
			if not lost.is_empty():
				t += " (%s died first)" % names
		elif int(n.get("living", 0)) == 0:
			t = "The %s: none living (%s died)" % [str(n.get("name", "")), names]
		elif not lost.is_empty():
			t += " (%s died)" % names
		lines.append(t + ".")
	var deal: Dictionary = m.get("dealings", {})
	if not deal.is_empty():
		var said: Array = []
		for k in ["shared", "traded", "kept", "refused", "exploited", "earned"]:
			if deal.has(k):
				said.append("%s %s" % [str(k), _times(int(deal[k]))])
		lines.append("In its dealings the household %s." % ", ".join(PackedStringArray(said)))
	if str(m.get("valley", "")) != "":
		lines.append("The valley so far: %s." % str(m.get("valley", "")))
	return lines


static func _times(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%d times" % n)


static func _plural_animal(species: String, n: int) -> String:
	if n == 1:
		return species
	return {"cow": "cows", "pig": "pigs", "chicken": "hens", "hen": "hens", "ox": "oxen", "sheep": "sheep", "horse": "horses"}.get(species, species + "s")


## For the panels: what this game is and where it stands, in a few lines ([] for the plain valley).
static func lines(sim) -> Array:
	var rec: Dictionary = sim.scenario
	var w := now(sim)
	var out: Array = []
	if not w.has("goal") or rec.is_empty():
		return out
	match str(rec.get("state", "")):
		"running":
			var left := int(rec.get("goal_day", 0)) - today(sim)
			out.append("%s. %s" % [str(w.get("title", "")), str(w.get("goal_text", ""))])
			out.append("%d day%s from this morning." % [left, "" if left == 1 else "s"])
		"came_through", "in_part", "lost":
			out.append("%s: %s on %s." % [str(w.get("title", "")), result_word(str(rec.get("state", ""))).to_lower(), str(rec.get("ended", ""))])
			out.append_array(result_lines(sim))
	return out


## In a word or two, for the line a saved game is known by: "The late start" while it runs, "" for the plain valley.
static func label(sim) -> String:
	var w := now(sim)
	return str(w.get("title", "")) if w.has("goal") and not sim.scenario.is_empty() else ""


## A save's whole numbers come back as fractions: made whole again where they are counted with.
static func loaded(sim) -> void:
	var rec: Dictionary = sim.scenario
	for k in ["began_day", "goal_day", "ended_day", "frosts", "beds_lost", "floods_before"]:
		if rec.has(k):
			rec[k] = int(rec[k])
	var then: Dictionary = rec.get("neighbors", {})
	for k in then:
		then[k] = int(then[k])
	var before: Dictionary = rec.get("dealings_before", {})
	for k in before:
		before[k] = int(before[k])
