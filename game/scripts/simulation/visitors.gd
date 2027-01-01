## Visitors before (and after) the Pratts: a traveling merchant with salt, a
## trapper in the autumn, travelers at the door now and then, and Clark "The
## Phantom" Beddows in the first winter. From the Early-Game Expansion document
## (owner with Peter, 29 Nov 2026), §5, §11–13. Each visit comes to the player as
## a request, which pauses the game until it's answered (owner).
##
## Static functions on the simulation, like exchange.gd; the visit records live
## in sim.visits and are saved with the game.

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Exchange = preload("res://scripts/simulation/exchange.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const DATA_PATH := "res://data/world/visitors.json"
const HALES := "hales"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = WorldData.load_json(DATA_PATH)
	return _data


static func D(key: String) -> Dictionary:
	return data().get(key, {})


static func today(sim) -> int:
	return Exchange.today(sim)


static func _day_no(d: Dictionary) -> int:
	return Settlers._day_no(int(d["year"]), int(d["month"]), int(d["day"]))


## A number from 0 to 1 fixed by the day and a name: the same game always gets
## the same visitors, without drawing on the simulation's random numbers.
static func _roll(key: String) -> float:
	# (hash() alone is too even across neighbouring days: 0.2704, 0.2705 ...)
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	return r.randf()


# --- Each morning -----------------------------------------------------------------

static func day_start(sim) -> void:
	if sim.household == null or sim.household.living().is_empty():
		return
	_staying_day(sim)
	_calving_day(sim)
	if _pending(sim):
		return  # one visitor at a time
	_maybe_clark(sim)
	if _pending(sim):
		return
	if sim.Trader.trader(sim).is_empty():
		_maybe_windowed(sim, "merchant")  # once Jonas Reed keeps his post, he no longer comes round with packs (step 36)
	if _pending(sim):
		return
	_maybe_windowed(sim, "trapper")
	if _pending(sim):
		return
	if not sim.knowledge.has("improved_stove") and sim.clock.year >= int(D("carpenter").get("from_year", 1825)):
		_maybe_windowed(sim, "carpenter")
		if _pending(sim):
			return
	_maybe_traveler(sim)


static func _pending(sim) -> bool:
	return sim.requests.any(func(r): return str(r["kind"]).begins_with("visit_") and str(r["status"]) == "pending")


static func _new_visit(sim, kind: String, who: String) -> Dictionary:
	var v := {"id": "visit_%03d" % (sim.visits.size() + 1), "kind": kind, "name": who, "date": sim.clock.date_text(), "day": today(sim), "status": "at the door"}
	sim.visits.append(v)
	return v


static func _ask(sim, v: Dictionary, title: String, text: String, options: Array) -> void:
	for o in options:  # (said of whoever the household is now: step 51)
		for k in ["label", "detail"]:
			if o.has(k):
				o[k] = sim.our(str(o[k]))
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "visit_" + str(v["kind"]), "from": HALES, "visit": str(v["id"]),
		"date": sim.clock.date_text(), "day": today(sim), "title": sim.our(title), "text": sim.our(text), "options": options, "status": "pending"}
	Exchange._ask(sim, req)


static func find_visit(sim, visit_id: String) -> Dictionary:
	for v in sim.visits:
		if str(v["id"]) == visit_id:
			return v
	return {}


## What a visitor's card says (clicking his figure in the world).
static func card_lines(sim, v: Dictionary) -> Array:
	var kind := str(v.get("kind", ""))
	var staying := str(v.get("status", "")) == "staying"
	var lines: Array = []
	lines.append({"merchant": "A traveling merchant, with a mule and two packs", "trapper": "A trapper down from the hills",
		"traveler": "A traveler on foot", "carpenter": "A traveling carpenter",
		"clark": "A cattle herder" + (", wintering here" if staying else "")}.get(kind, "A visitor"))
	lines.append("Came %s" % str(v.get("date", "")))
	if kind == "clark" and staying:
		var c := D("clark")
		var dep: Dictionary = c.get("depart", {})
		var oc: Dictionary = sim.find_building(str(v.get("lodging", "")))
		lines.append("Lodging in the %s until %s" % [str(oc.get("name", "old cabin")).to_lower(), sim.clock.format_date(int(dep.get("year", 1825)), int(dep.get("month", 3)), int(dep.get("day", 10)))])
		var lately := str(v.get("lately", ""))
		lines.append("Has worked %d hours for the %s%s" % [int(v.get("hours", 0)), sim.household.plural(), (" (lately %s)" % lately) if lately != "" else ""])
		if not (v.get("animals", []) as Array).is_empty():
			if bool(v.get("browsing", false)):
				lines.append("Cuts browse for his bull himself since %s, so the hay is left to %s; he works %d hours a day for the %s, not %d" % [
					str(v.get("browsing_from", "")), sim.our("the Hales' stock"), int(c.get("work_hours_per_day", 6)) - int(c.get("browse_hours_per_day", 3)), sim.household.plural(), int(c.get("work_hours_per_day", 6))])
			else:
				lines.append("His bull eats %s of the %s' hay a day" % [sim.tok("kg", float(c.get("bull_hay_kg_per_day", 12))), sim.household.plural()])
		if sim.knowledge.has("improved_stove") and str(sim.knowledge["improved_stove"].get("from", "")) == str(v.get("name", "")):
			lines.append("Showed %s how to build an improved stove" % str(sim.knowledge["improved_stove"].get("shown", "Abel")))
	elif staying:
		lines.append("Staying the night")
	else:
		lines.append({"at the door": "At the door, waiting for an answer", "went on": "Went on his way", "traded": "Traded, and went on"}.get(str(v.get("status", "")), str(v.get("status", "")).capitalize()))
	return lines


static func display_name(v: Dictionary) -> String:
	var n := str(v.get("name", "A visitor"))
	if str(v.get("nickname", "")) != "" and n.contains(" "):
		return "%s \u201c%s\u201d %s" % [n.get_slice(" ", 0), v["nickname"], n.substr(n.find(" ") + 1)]
	return n


static func visitors_so_far(sim) -> int:
	return sim.visits.filter(func(v): return str(v["kind"]) != "clark").size()


## The family's first house, now standing empty (none if they still live in it).
static func old_cabin(sim) -> Dictionary:
	for b in sim.buildings:
		if str(b.get("type", "")) == "residential" and str(b["id"]) != str(sim.household.home) and str(b.get("status", "complete")) == "complete":
			return b
	return {}


static func old_cabin_free(sim) -> bool:
	var oc := old_cabin(sim)
	return not oc.is_empty() and str(oc.get("occupant", "")) == ""


# --- The merchant and the trapper: once in each window of the year ------------------

static func _maybe_windowed(sim, kind: String) -> void:
	var d := D(kind)
	var t := today(sim)
	var w_i := 0
	for w in d.get("windows", []):
		var a := Settlers._day_no(sim.clock.year, int(w[0]), int(w[1]))
		var b := Settlers._day_no(sim.clock.year, int(w[2]), int(w[3]))
		var due := a + int(_roll("%s-%d-%d" % [kind, sim.clock.year, w_i]) * float(b - a))
		var key := "%s-%d-%d" % [kind, sim.clock.year, w_i]
		w_i += 1
		# On his day, or the first free day after it in the window (someone else may be at the door).
		if t < due or t > b or sim.visits.any(func(v): return str(v.get("key", "")) == key):
			continue
		var v := _new_visit(sim, kind, str(d.get("name", "")))
		v["key"] = key
		if kind == "merchant":
			_merchant(sim, v, d)
		elif kind == "carpenter":
			_carpenter(sim, v, d)
		else:
			_trapper(sim, v, d)
		return


static func _merchant(sim, v: Dictionary, d: Dictionary) -> void:
	var salt_value := float(data().get("salt_value", 3.0))
	var kg := float(d.get("salt_kg", 12))
	var spare: float = Exchange.spare(sim, HALES, "food")
	var have: float = Exchange.has(sim, HALES, "food")
	var keep_days := int((Exchange.R(sim, "hales_reserve_days", {}) as Dictionary).get("food", 21))
	var keep: float = keep_days * Exchange.use_per_day(sim, HALES, "food")  # what they keep in hand
	var full_cost := ceilf(kg * salt_value)
	var text := str(d["text"]).format({"name": v["name"]})
	text += " The %s have %s of salt and %s of food." % [sim.household.plural(), sim.tok("kg", float(sim.stock.get("salt", 0.0))), sim.tok("kg", have)]
	var keep_text := "%d days' food" % keep_days if keep_days % 7 != 0 else ("%s weeks' food" % ["one", "two", "three", "four", "five", "six"][clampi(keep_days / 7 - 1, 0, 5)] if keep_days > 7 else "a week's food")
	if spare >= full_cost:
		text += " After the %s they keep in hand (%s), %s can go in trade." % [keep_text, sim.tok("kg", keep), sim.tok("kg", spare)]
	else:
		var half_cost := ceilf(kg * 0.5 * salt_value)
		text += " They keep %s in hand (%s), so %s. A full trade (%s of food for %s of salt) needs %s on hand; half of it needs %s." % [
			keep_text, sim.tok("kg", keep), ("only %s can go in trade" % sim.tok("kg", spare)) if spare > 0.5 else "none can go in trade yet",
			sim.tok("kg", full_cost), sim.tok("kg", kg), sim.tok("kg", keep + full_cost), sim.tok("kg", keep + half_cost)]
	# He comes through again later in the year, if there's a later window.
	var wins: Array = d.get("windows", [])
	var idx := int(str(v.get("key", "")).get_slice("-", 2)) if str(v.get("key", "")).count("-") >= 2 else wins.size()
	if idx + 1 < wins.size():
		text += " He says he'll be back through in %s." % sim.clock.MONTH_NAMES[int(wins[idx + 1][0]) - 1]
	if sim.neighbors.is_empty():
		text += " There's talk down the valley, he says, of families coming up in the spring."
	var opts: Array = []
	for share in [1.0, 0.5]:
		var s_kg: float = kg * float(share)
		var cost := ceilf(s_kg * salt_value)
		if spare >= cost:
			opts.append({"id": "salt_%d" % roundi(s_kg), "label": "Trade %s of food for %s of salt" % [sim.tok("kg", cost), sim.tok("kg", s_kg)],
				"detail": "He takes what keeps best on the road.", "salt": s_kg, "cost": cost})
	# Coin, once there is some (step 35): for the household, or flour for a family that's short.
	var cents := int(sim.Money.purse(sim).get("cents", 0))
	if cents > 0:
		text += " The %s have %s in coin from the hay." % [sim.household.plural(), sim.Money.dollars(cents)]
		var sc := roundi(kg * float(d.get("salt_cents_per_kg", 9)))
		if cents >= sc:
			opts.append({"id": "coin_salt", "label": "Pay %s for %s of salt" % [sim.Money.dollars(sc), sim.tok("kg", kg)], "detail": "Coin, not food.", "salt": kg, "cents": sc})
		var fc := int(d.get("flour_barrel_cents", 500))
		var fk := float(d.get("flour_barrel_kg", 88))
		if cents >= fc:
			opts.append({"id": "coin_flour", "label": "Buy a barrel of flour (%s) for the household: %s" % [sim.tok("kg", fk), sim.Money.dollars(fc)], "detail": "For yourselves.", "kg": fk, "cents": fc})
			for n in sim.neighbors:
				if n.has("left") or Settlers.living(n).is_empty():
					continue
				if Exchange.days_of(sim, str(n["id"]), "food") < 20.0:
					opts.append({"id": "coin_flour_for:%s" % n["id"], "label": "Buy a barrel of flour for the %s: %s" % [Settlers.plural(n), sim.Money.dollars(fc)],
						"detail": "They have about %d days of food." % floori(Exchange.days_of(sim, str(n["id"]), "food")), "kg": fk, "cents": fc})
	opts.append({"id": "decline", "label": "Nothing today", "detail": "He goes on up the valley."})
	_ask(sim, v, "%s: %s" % [d.get("title", "A merchant"), v["name"]], text, opts)


static func _trapper(sim, v: Dictionary, d: Dictionary) -> void:
	var meat := float(d.get("meat_kg", 20))
	var opts: Array = []
	if float(sim.stock.get("salt", 0.0)) >= float(d.get("salt_kg", 2)):
		opts.append({"id": "salt", "label": "Venison (%s) for %s of salt" % [sim.tok("kg", meat), sim.tok("kg", float(d["salt_kg"]))], "detail": "Fresh meat; it keeps only in the cold, or salted."})
	if Exchange.spare(sim, HALES, "food") >= float(d.get("food_kg", 8)):
		opts.append({"id": "food", "label": "Venison (%s) for %s of food that keeps" % [sim.tok("kg", meat), sim.tok("kg", float(d["food_kg"]))], "detail": "He takes corn, beans or salt pork."})
	opts.append({"id": "meal", "label": "Give him a meal and send him on", "detail": "A meal by the fire. Nothing asked."})
	opts.append({"id": "decline", "label": "Nothing today", "detail": "He goes on down the valley."})
	_ask(sim, v, "%s: %s" % [d.get("title", "A trapper"), v["name"]], str(d["text"]).format({"name": v["name"]}), opts)


static func _carpenter(sim, v: Dictionary, d: Dictionary) -> void:
	var food := float(d.get("food_kg", 15))
	var opts: Array = []
	if float(sim.stock.get("food", 0.0)) >= food:
		opts.append({"id": "learn", "label": "Learn it, for %s of food and two nights' lodging" % sim.tok("kg", food), "detail": sim.our("The Hales can build an improved stove.")})
	opts.append({"id": "decline", "label": "Not now", "detail": "He goes on down the valley."})
	_ask(sim, v, "%s: %s" % [d.get("title", "A carpenter"), v["name"]], str(d["text"]).format({"name": v["name"]}), opts)


# --- Travelers at the door -----------------------------------------------------------

static func _maybe_traveler(sim) -> void:
	var d := D("traveler")
	var months: Array = d.get("months", [4, 10])
	if sim.clock.month < int(months[0]) or sim.clock.month > int(months[1]):
		return
	var t := today(sim)
	var start: Dictionary = sim.rules.get("start_date", {"year": 1824, "month": 3, "day": 1})
	if t - Settlers._day_no(int(start["year"]), int(start["month"]), int(start["day"])) < int(d.get("first_after_days", 60)):
		return
	for v in sim.visits:
		if str(v["kind"]) == "traveler" and t - int(v["day"]) < int(d.get("min_gap_days", 45)):
			return
	if _roll("traveler-%d" % t) >= float(d.get("chance_per_day", 0.025)):
		return
	var names: Array = d.get("names", ["A traveler"])
	var used: int = sim.visits.filter(func(v): return str(v["kind"]) == "traveler").size()
	var v := _new_visit(sim, "traveler", str(names[used % names.size()]))
	var text := str(d["text"]).format({"name": v["name"]})
	var bed := "the old cabin by the creek, which stands empty" if old_cabin_free(sim) else "a place by the hearth"
	text += " There's %s." % bed
	var meal := float(d.get("meal_kg", 2.5))
	var opts: Array = []
	if float(sim.stock.get("food", 0.0)) >= meal:
		opts.append({"id": "free", "label": "A meal and a bed, freely", "detail": "%s of food. Nothing asked in return." % sim.tok("kg", meal)})
		opts.append({"id": "work", "label": "A meal and a bed for a day's work", "detail": "He cuts firewood for you in the morning (%d hours)." % int(d.get("work_hours", 8))})
	opts.append({"id": "decline", "label": "Send him on", "detail": "Keep your food."})
	_ask(sim, v, "%s: %s" % [d.get("title", "A traveler"), v["name"]], text, opts)


# --- Clark "The Phantom" Beddows (§12) -------------------------------------------------

static func clark_conditions(sim) -> Dictionary:
	var c := D("clark")
	var cabin: Dictionary = sim.find_building(sim.household.home)
	var why: Array = []
	if str(cabin.get("type", "")) != "log_cabin" or str(cabin.get("status", "")) != "complete":
		why.append("the log cabin isn't built and lived in")
	if not old_cabin_free(sim):
		why.append("the old cabin isn't standing empty")
	if bool(sim.features.get("visitors", false)) and visitors_so_far(sim) == 0:
		why.append("no one has visited before him")
	return {"ok": why.is_empty(), "why": why}


static func _maybe_clark(sim) -> void:
	var c := D("clark")
	if c.is_empty() or sim.visits.any(func(v): return str(v["kind"]) == "clark") or bool(sim.features.get("clark_checked", false)):
		return
	var t := today(sim)
	if t < _day_no(c["arrive"]) or t >= _day_no(c["latest"]):
		if t >= _day_no(c["latest"]):
			sim.features["clark_checked"] = true
		return
	# Checked once, the first morning on or after the arrival date (a save already
	# past it, like the Pratts' late arrival, gets him then: he's behind schedule).
	sim.features["clark_checked"] = true
	var cond := clark_conditions(sim)
	if not bool(cond["ok"]):
		sim.features["clark_missed"] = ", ".join(PackedStringArray(cond["why"]))
		return
	var v := _new_visit(sim, "clark", "%s" % c.get("name", "Clark Beddows"))
	v["nickname"] = str(c.get("nickname", "The Phantom"))
	# What his bull would cost: the hay, to the spring grass.
	var hay := float(sim.stock.get("hay", 0.0))
	var now_need: float = sim.animal_hay_need(true)
	var bull := float(c.get("bull_hay_kg_per_day", 12))
	var to_grass := days_to_grass(sim)
	var text := str(c["text"])
	if now_need > 0.0:
		text += " The %s have %s of hay: %d days at the rate the stock eat it now, %d with his bull. The grass comes back in about %d days." % [
			sim.household.plural(), sim.tok("kg", hay), int(hay / now_need), int(hay / (now_need + bull)), to_grass]
		if hay / (now_need + bull) < to_grass:
			text += " " + str(c.get("browse_text", ""))
	_ask(sim, v, str(c.get("title", "Clark Beddows asks to winter in the old cabin")), text, [
		{"id": "accept", "label": "Take him in for the winter", "detail": "The old cabin until March; his labor, his bull for Bessie, and the improved stove."},
		{"id": "decline", "label": "Turn him away", "detail": "He rides on. Bessie will have to wait for a neighbour's bull."}])


static func _accept_clark(sim, v: Dictionary) -> void:
	var c := D("clark")
	var oc: Dictionary = old_cabin(sim)
	v["status"] = "staying"
	v["lodging"] = str(oc.get("id", ""))
	v["until"] = _day_no(c["depart"])
	v["hours"] = 0.0
	v["work"] = {}
	v["skills"] = (c.get("skills", {}) as Dictionary).duplicate()
	v["animals"] = [{"id": "%s_bull" % v["id"], "species": "cow", "sex": "male", "name": "Clark's bull", "role": "bull",
		"born": {"year": 1819, "month": 5, "day": 1}, "alive": true, "health": 100.0, "history": [], "owner": "clark"}]
	if not oc.is_empty():
		(oc["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s, \"%s\", came to winter here" % [v["name"], v.get("nickname", "")]})
		sim.Property.start_lease(sim, str(oc["id"]), "visitor", str(v["id"]), str(v["name"]), int(v["until"]), sim.Property.clark_terms(sim), true)
	sim.knowledge["improved_stove"] = {"from": str(v["name"]), "date": sim.clock.date_text()}
	# Bessie is put to his bull within the next three weeks (her next heat).
	var bessie := _milk_cow(sim)
	if not bessie.is_empty():
		var bred := today(sim) + int(_roll("bessie-%d" % today(sim)) * 20.0)
		bessie["in_calf"] = {"bred_no": bred, "due_no": bred + int(sim.species_rules("cow").get("lactation", {}).get("gestation_days", 283)), "by": "Clark Beddows's bull", "noted": false}
	sim.log_event("%s, \"%s\", will winter in the old cabin until March. The %s can build an improved stove now (Build)." % [v["name"], v.get("nickname", ""), sim.household.plural()])
	Exchange.witness_label(sim, "a stranger, %s" % v["name"], "traded", "a winter in the old cabin for his work, his bull and the stove")


static func _milk_cow(sim) -> Dictionary:
	for a in sim.living_animals("cow"):
		if str(a.get("sex", "female")) == "female" and str(a.get("role", "")) != "calf":
			return a
	return {}


## Clark's daily work, and the day he leaves.
static func _staying_day(sim) -> void:
	for v in sim.visits:
		if str(v.get("status", "")) != "staying":
			continue
		if today(sim) >= int(v.get("until", 0)):
			_depart(sim, v)
			continue
		var c := D("clark")
		var hours := float(c.get("work_hours_per_day", 6))
		# When the hay left would only just carry the Hales' own stock to the grass, Clark
		# stops feeding his bull from it and cuts browse for it himself (fewer hours for the Hales).
		if not bool(v.get("browsing", false)) and not v.get("animals", []).is_empty():
			var own_need: float = sim.animal_hay_need(true) - hay_need(sim, true)
			if own_need > 0.0 and float(sim.stock.get("hay", 0.0)) <= own_need * float(days_to_grass(sim)) * float(c.get("browse_margin", 1.2)):
				v["browsing"] = true
				v["browsing_from"] = sim.clock.date_text()
				sim.log_event(sim.our(str(c.get("browse_log", "The hay is getting low. Clark has started cutting browse for his bull."))))
		if bool(v.get("browsing", false)):
			hours = maxf(hours - float(c.get("browse_hours_per_day", 3)), 0.0)
		var kind: String = Exchange.hales_work_kind(sim)
		var what: String = Exchange._apply_work_to_hales(sim, hours, {"skills": v.get("skills", {})}, kind)
		v["hours"] = float(v.get("hours", 0.0)) + hours
		v["lately"] = what
		var w: Dictionary = v["work"]
		w[kind] = float(w.get(kind, 0.0)) + hours
		if int(v["hours"]) % 84 < int(hours):  # about every two weeks
			sim.log_event("%s has worked %d hours for the %s (lately %s)." % [str(v["name"]).get_slice(" ", 0), int(v["hours"]), sim.household.plural(), what])


static func _depart(sim, v: Dictionary) -> void:
	v["status"] = "gone"
	v["left"] = sim.clock.date_text()
	var oc: Dictionary = sim.find_building(str(v.get("lodging", "")))
	for l in sim.leases:
		if str(l.get("tenant", "")) == str(v["id"]):
			l["paid"]["hours"] = float(v.get("hours", 0.0))
			sim.Property.end_lease(sim, l, "he rode on")
	if not oc.is_empty():
		oc.erase("occupant")
		(oc["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s left, as quietly as he came" % v["name"]})
	v["animals"] = []
	var w: Dictionary = v.get("work", {})
	var parts: Array = []
	for k in w:
		parts.append("%d hours %s" % [int(w[k]), {"build": "building", "make_hay": "haying", "chop_firewood": "cutting firewood"}.get(k, k)])
	var text := "%s has ridden on, as quietly as he came, his bull with him. Over the winter he worked %d hours for the %s (%s). What he knew about stoves stays." % [
		v["name"], int(v.get("hours", 0)), sim.household.plural(), ", ".join(PackedStringArray(parts))]
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) >= 6 and Household.age_of(m, sim.clock) <= 15:
			Household.add_history(m, sim.clock.date_text(), "Saw %s ride on" % v["name"])
	sim.announced.emit("%s has gone" % v["name"], text)
	sim.log_event(text)
	sim.world_changed.emit()


## Bessie, bred to Clark's bull, calves about nine months later: milk again, and a calf.
static func _calving_day(sim) -> void:
	for cow in sim.living_animals("cow"):
		var ic: Dictionary = cow.get("in_calf", {})
		if ic.is_empty():
			continue
		if not bool(ic.get("noted", false)) and today(sim) >= int(ic["bred_no"]):
			ic["noted"] = true
			(cow["history"] as Array).append({"date": sim.clock.date_text(), "event": "Put to %s" % ic.get("by", "a bull")})
			sim.log_event("%s has been put to %s. A calf is due in %s." % [cow.get("name", "The cow"), ic.get("by", "a bull"), _month_name(Exchange.ymd_of(int(ic["due_no"])))])
		if today(sim) >= int(ic["due_no"]):
			cow.erase("in_calf")
			cow["calved"] = {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day}
			cow.erase("dry_logged")
			cow["milk_factor"] = 1.0
			var heifer := _roll("calf-%d" % today(sim)) < 0.5
			var names: Array = (data().get("names_for_calves", {}) as Dictionary).get("female" if heifer else "male", ["Calf"])
			var used_names: Array = sim.household.animals.map(func(a): return str(a.get("name", "")))
			var nm := "Calf"
			for cand in names:
				if not used_names.has(cand):
					nm = str(cand)
					break
			var next_id: int = sim.household.animals.size() + 1
			var calf := {"id": "animal_%06d" % (next_id + 100), "species": "cow", "name": nm, "sex": "female" if heifer else "male",
				"born": {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day}, "role": "calf"}
			sim.ensure_animal_defaults(calf)
			(calf["history"] as Array).append({"date": sim.clock.date_text(), "event": "Born to %s (sired by %s)" % [cow.get("name", "the cow"), ic.get("by", "a bull")]})
			sim.household.animals.append(calf)
			(cow["history"] as Array).append({"date": sim.clock.date_text(), "event": "Calved: %s, a %s calf" % [nm, "heifer" if heifer else "bull"]})
			sim.log_event("%s has calved: %s, a %s calf. She's in milk again." % [cow.get("name", "The cow"), nm, "heifer" if heifer else "bull"])
			sim.world_changed.emit()


static func _month_name(ymd: Array) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(ymd[1]) - 1] + " " + str(ymd[0])


## Hay for a visitor's animals wintering here (Clark's bull).
## Days from today until the cows can graze again.
static func days_to_grass(sim) -> int:
	var gw: Array = sim.species_rules("cow").get("grazing_window", [[4, 20], [11, 5]])
	# This year's grass if it hasn't come yet, otherwise next year's (by month and day:
	# 1 April is still before the 20 April grass; owner, 29 Nov).
	var grass_no := Settlers._day_no(sim.clock.year, int(gw[0][0]), int(gw[0][1]))
	if grass_no < today(sim):
		grass_no = Settlers._day_no(sim.clock.year + 1, int(gw[0][0]), int(gw[0][1]))
	return maxi(grass_no - today(sim), 0)


static func hay_need(sim, winter := false) -> float:
	var total := 0.0
	for v in sim.visits:
		if str(v.get("status", "")) != "staying":
			continue
		if bool(v.get("browsing", false)):
			continue
		for a in v.get("animals", []):
			if winter or sim.is_housed("cow"):
				total += float(D("clark").get("bull_hay_kg_per_day", 12))
	return total


# --- Answers ----------------------------------------------------------------------------

static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var v := find_visit(sim, str(req.get("visit", "")))
	if v.is_empty():
		return
	var opt: Dictionary = {}
	for o in req.get("options", []):
		if str(o["id"]) == option_id:
			opt = o
	var who := str(v["name"])
	match str(v["kind"]):
		"merchant":
			if option_id.begins_with("salt_"):
				var cost := float(opt.get("cost", 0.0))
				var got := minf(float(opt.get("salt", 0.0)), maxf(sim.capacity("salt") - float(sim.stock.get("salt", 0.0)), 0.0))
				Exchange._take(sim, HALES, "food", cost)
				sim.stock["salt"] = float(sim.stock.get("salt", 0.0)) + got
				v["status"] = "traded"
				v["deal"] = {"gave_food": cost, "got_salt": got}
				sim.log_event("%s traded %s of salt for %s of food, and went on up the valley." % [who, sim.tok("kg", got), sim.tok("kg", cost)])
				Exchange.witness_label(sim, "a merchant, %s" % who, "traded", "food for salt")
			elif option_id.begins_with("coin_"):
				var c := int(opt.get("cents", 0))
				var for_n: Dictionary = Settlers.find(sim, option_id.get_slice(":", 1)) if option_id.begins_with("coin_flour_for:") else {}
				var what := "salt" if option_id == "coin_salt" else ("flour for the %s" % Settlers.plural(for_n) if not for_n.is_empty() else "flour for the household")
				if sim.Money.spend(sim, c, not for_n.is_empty(), what, "a merchant, %s" % who):
					if option_id == "coin_salt":
						sim.stock["salt"] = minf(float(sim.stock.get("salt", 0.0)) + float(opt.get("salt", 0.0)), sim.capacity("salt"))
					elif for_n.is_empty():
						sim.add_food("provisions", float(opt.get("kg", 0.0)))
					else:
						var st: Dictionary = for_n["stock"]
						st["food"] = float(st.get("food", 0.0)) + float(opt.get("kg", 0.0))
						Exchange._regard(sim, for_n, minf(float(Exchange.R(sim, "regard", {}).get("gift_max", 12)), 12.0), "The %s bought us flour with their money when we were short" % sim.household.plural())
						(for_n["history"] as Array).append({"date": sim.clock.date_text(), "event": "The %s bought them a barrel of flour from the merchant" % sim.household.plural()})
					v["status"] = "traded"
					sim.log_event("The %s paid %s in coin for %s." % [sim.household.plural(), sim.Money.dollars(c), what])
			else:
				v["status"] = "went on"
				sim.log_event("%s went on up the valley." % who)
		"trapper":
			var d := D("trapper")
			match option_id:
				"salt":
					sim.stock["salt"] = float(sim.stock.get("salt", 0.0)) - float(d.get("salt_kg", 2))
					sim.add_food("fresh_meat", float(d.get("meat_kg", 20)))
					v["status"] = "traded"
					sim.log_event("%s traded a haunch of venison for salt." % who)
					Exchange.witness_label(sim, "a trapper, %s" % who, "traded", "salt for venison")
				"food":
					Exchange._take(sim, HALES, "food", float(d.get("food_kg", 8)))
					sim.add_food("fresh_meat", float(d.get("meat_kg", 20)))
					v["status"] = "traded"
					sim.log_event("%s traded a haunch of venison for food that keeps." % who)
					Exchange.witness_label(sim, "a trapper, %s" % who, "traded", "food for venison")
				"meal":
					Exchange._take(sim, HALES, "food", 1.5)
					v["status"] = "fed"
					sim.log_event("%s ate by the fire and went on down the valley." % who)
					Exchange.witness_label(sim, "a trapper, %s" % who, "shared", "a meal, nothing asked")
				_:
					v["status"] = "went on"
					sim.log_event("%s went on down the valley." % who)
		"traveler":
			var d2 := D("traveler")
			match option_id:
				"free", "work":
					Exchange._take(sim, HALES, "food", float(d2.get("meal_kg", 2.5)))
					v["status"] = "stayed the night"
					v["lodging"] = str(old_cabin(sim).get("id", "hearth")) if old_cabin_free(sim) else "hearth"
					if v["lodging"] != "hearth":
						(sim.find_building(str(v["lodging"]))["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s, a traveler, slept here a night" % who})
					if option_id == "work":
						var did: String = Exchange._apply_work_to_hales(sim, float(d2.get("work_hours", 8)), {"skills": {"chop_firewood": 0.6}}, "chop_firewood")
						sim.log_event("%s had a meal and a bed, and in the morning worked for it: %s." % [who, did])
						Exchange.witness_label(sim, "a traveler, %s" % who, "traded", "a meal and a bed for a day's work")
					else:
						sim.log_event("%s had a meal and a bed, and went on in the morning." % who)
						Exchange.witness_label(sim, "a traveler, %s" % who, "shared", "a meal and a bed, nothing asked")
				_:
					v["status"] = "sent on"
					sim.log_event("%s was sent on his way." % who)
					Exchange.witness_label(sim, "a traveler, %s" % who, "refused", "no room for him")
		"carpenter":
			if option_id == "learn":
				Exchange._take(sim, HALES, "food", float(D("carpenter").get("food_kg", 15)))
				sim.knowledge["improved_stove"] = {"from": who, "date": sim.clock.date_text(), "shown": sim.head_name()}
				v["status"] = "taught"
				sim.log_event("%s showed %s how to build an improved stove (Build), and went on down the valley." % [who, sim.head_name()])
				Exchange.witness_label(sim, "a carpenter, %s" % who, "traded", "food and lodging for what he knew")
			else:
				v["status"] = "went on"
				sim.log_event("%s went on down the valley." % who)
		"clark":
			if option_id == "accept":
				_accept_clark(sim, v)
			else:
				v["status"] = "turned away"
				sim.features["clark_missed"] = "turned away"
				sim.log_event("%s rode on into the sleet. Bessie will have to wait for a neighbour's bull." % who)
				Exchange.witness_label(sim, "a stranger, %s" % who, "refused", "no winter in the old cabin")
	# Whoever came in among the family may leave behind what he carries up the road (step 60).
	var among: float = float({"stayed the night": 10.0, "taught": 8.0, "staying": 10.0, "fed": 1.0, "traded": 0.5}.get(str(v.get("status", "")), 0.0))
	if among > 0.0:
		sim.Sickness.stranger(sim, "rider" if str(v["kind"]) in ["merchant", "trapper"] else "walker", sim.household.living(), among,
			"lodged" if among >= 8.0 else "door", str(v["id"]),
			sim.our("It came with %s, who %s the Hales'.") % [display_name(v), "was taken in at" if among >= 8.0 else "stopped at"])
		# And he may speak of the country he came through: a trapper of the hills, the rest of the road below (step 62).
		sim.Finding.told(sim, "at_the_door", "%s, %s" % [display_name(v), "by the fire" if among >= 8.0 else "at the door"], "hills" if str(v["kind"]) == "trapper" else "up", "door-%s" % str(v["id"]))
	sim.changed.emit()
	sim.world_changed.emit()
