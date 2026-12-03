## When the whole household dies (step 51). The owner, 3 Dec: "No, not the end of the game. Select to take over
## another family. Or role. At some point the game will begin to detach from a feature family and focus more on
## building. Possibly utilizing one of the characters as the follow-point and having both game history and real
## historical progress influencing their decisions..."
##
## When the last of the household dies, the valley asks who carries on: one of the living families (the player
## follows them as they followed the Hales: their people, their cabin and land, their stores and animals, their
## dealings), or nobody (the valley goes on and the player watches). The dead household's place stays in the valley
## as it was left: its buildings and its claim, its people's graves, its history.
extends RefCounted

const Clock = preload("res://scripts/simulation/clock.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const HALES := "hales"  # the player's party in the exchange, whoever they are


## The question, once, the day the last of them dies.
static func offer(sim) -> void:
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "carry_on" and str(r.get("status", "")) == "pending"):
		return
	var who: String = sim.household.plural()
	var dead: Array = sim.household.members.map(func(m): return Household.first_name(m))
	var options: Array = []
	for n in candidates(sim):
		options.append({"id": "family:%s" % str(n["id"]), "label": "Carry on as the %s" % Settlers.plural(n), "detail": _sketch(sim, n)})
	options.append({"id": "watch", "label": "No family: watch the valley go on", "detail": "Nobody to follow; the valley's families go on as they would."})
	var text := "The %s homestead has fallen silent: %s are gone. The valley goes on. Who do you follow now?" % [sim.household.family_name, _and(dead)]
	sim.features.erase("carry_on_waiting")
	if options.size() == 1:
		var camped: Array = sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) not in ["trader", "gone"] and not Settlers.living(n).is_empty())
		if camped.is_empty():
			text = "The %s homestead has fallen silent: %s are gone, and there's no family left in the valley to follow." % [sim.household.family_name, _and(dead)]
		else:
			# Nobody in a house of their own yet: asked again when a family moves into its cabin.
			text = "The %s homestead has fallen silent: %s are gone. The families in the valley are still camped while their cabins go up; when one moves in, you can follow them." % [sim.household.family_name, _and(dead)]
			sim.features["carry_on_waiting"] = true
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "carry_on", "from": "valley", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "The %s are gone" % who, "text": text, "options": options, "status": "pending"}
	sim.requests.append(req)
	sim.log_event(str(req["title"]))
	sim.request_made.emit(req)


## Once a day while nobody is followed and the valley waits for a family to move into its cabin: ask again.
static func day_start(sim) -> void:
	if not bool(sim.features.get("carry_on_waiting", false)) or not sim.household.living().is_empty():
		return
	if candidates(sim).is_empty() or sim.requests.any(func(r): return str(r.get("kind", "")) == "carry_on" and str(r.get("status", "")) == "pending"):
		return
	offer(sim)


## Families who could be followed: living, in a house of their own, not the trader's household.
static func candidates(sim) -> Array:
	return sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) != "trader" and not Settlers.living(n).is_empty() \
		and str(n.get("home", "")) != "" and (n.get("buildings", []) as Array).any(func(b): return str(b["id"]) == str(n["home"])))


## A line about a family for the choice: who they are, where they live, what they have.
static func _sketch(sim, n: Dictionary) -> String:
	var live: Array = Settlers.living(n)
	var adults: Array = live.filter(func(m): return Household.age_of(m, sim.clock) >= 16)
	var kids := live.size() - adults.size()
	var names: Array = adults.map(func(m): return Household.first_name(m))
	var who := _and(names) + ((", and %d child%s" % [kids, "" if kids == 1 else "ren"]) if kids > 0 else "")
	var cab: Dictionary = Settlers.cabin(n)
	var their := "their" if live.size() != 1 else ("his" if str(live[0].get("sex", "")) == "male" else "her")
	var home := ("in %s cabin" % their) if not cab.is_empty() and str(cab.get("status", "")) == "complete" else (("building %s cabin" % their) if not cab.is_empty() else ("camped on %s claim" % their))
	var cows: int = sim.Cattle.herd(n).size()
	var st: Dictionary = n.get("stock", {})
	var food_days: float = sim.Exchange.days_of(sim, str(n["id"]), "food")
	return "%s; %s; %d days of food%s%s." % [who, home, roundi(food_days), (", %d cow%s" % [cows, "" if cows == 1 else "s"]) if cows > 0 else "",
		(", %s of hay" % sim.tok("kg", float(st.get("hay", 0.0)))) if float(st.get("hay", 0.0)) >= 50.0 else ""]


## When the household came: the game's first day.
static func _start_text(sim) -> String:
	var c := Clock.new()
	c.from_dict(sim.rules.get("start_date", {}))
	return c.date_text()


static func _start_no(sim) -> int:
	var sd: Dictionary = sim.rules.get("start_date", {})
	return Settlers._day_no(int(sd.get("year", 1824)), int(sd.get("month", 3)), int(sd.get("day", 2)))


static func _and(xs: Array) -> String:
	if xs.is_empty():
		return ""
	if xs.size() == 1:
		return str(xs[0])
	return ", ".join(PackedStringArray(xs.slice(0, -1).map(func(x): return str(x)))) + " and " + str(xs[-1])


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	if option_id.begins_with("family:"):
		var n: Dictionary = Settlers.find(sim, option_id.substr(7))
		if not n.is_empty() and not Settlers.living(n).is_empty():
			carry_on_as(sim, n)
			return
	sim.log_event("Nobody carries on for the %s. The valley goes on." % sim.household.plural())


## The family becomes the household the player follows. The old household stays in the valley as it was left.
static func carry_on_as(sim, n: Dictionary) -> void:
	var old_name: String = sim.household.family_name
	var old_plural: String = sim.household.plural()
	var old_id: String = sim.household.id
	var nid := str(n["id"])
	var today: String = sim.clock.date_text()
	# 1. What the old household leaves: its place, as a family that's gone (drawn, its claim kept).
	var estate := {"id": old_id, "family_name": old_name, "kind": "gone", "members": sim.household.members.duplicate(true),
		"buildings": sim.buildings, "animals": [], "stock": {"water": 0.0, "food": 0.0, "firewood": 0.0, "hay": 0.0,
		"coin": int(sim.Money.purse(sim).get("cents", 0))},
		"capacity": {}, "home_capacity": {}, "home": str(sim.household.home), "claim": "", "plan": [], "garden": {"state": "none", "hours": 0.0},
		"arrived": _start_text(sim), "arrived_no": _start_no(sim),
		"left": today, "left_why": "The household died", "history": [{"date": today, "event": "The last of the %s died; the %s carry on in the valley" % [old_plural, Settlers.plural(n)]}],
		"camp": sim.home_door.duplicate() if not sim.home_door.is_empty() else {"x": 0.0, "z": 0.0}}
	for c in sim.claims:
		if str(c.get("holder", "")) == old_id:
			c["status"] = "abandoned"
			(c["history"] as Array).append({"date": today, "event": "The last of the %s died" % old_plural})
			if str(estate["claim"]) == "":
				estate["claim"] = str(c["id"])
	if sim.household.plural_name != "":
		estate["plural"] = sim.household.plural_name
	for m in estate["members"]:
		if not Household.is_alive(m):
			m["place"] = "grave"
			m["activity"] = "Buried by the house"
	# Their animals still living go to the family carrying on: they'd hardly leave a cow to starve. And with them what
	# would spoil or go to waste: the hay, the food, the firewood (hauled over; what's more than the family's stores hold
	# stands outside, the hay in the open where it keeps less well). Their coin stays theirs.
	var kept: Array = sim.household.animals.filter(func(a): return bool(a.get("alive", true)))
	var old_stock: Dictionary = sim.stock.duplicate()
	var old_lots: Dictionary = sim.food_lots.duplicate()
	# 2. The family becomes the household.
	var h = sim.household
	h.id = nid
	h.family_name = str(n["family_name"])
	h.plural_name = str(n["plural"]) if n.has("plural") else ""
	h.zone = str(n.get("zone", sim.active_zone))
	h.members = (n["members"] as Array).duplicate(true)
	for m in h.members:
		Household.ensure_defaults(m)
		m["task"] = 0
		m["place"] = "home"
		m["labor_used_today"] = 0.0
		Household.add_history(m, today, "The family the valley follows now, after the %s" % old_plural)
	h.animals = []
	for a in (n.get("animals", []) as Array) + kept:
		var rec: Dictionary = (a as Dictionary).duplicate(true)
		sim.ensure_animal_defaults(rec)
		rec["task"] = 0
		h.animals.append(rec)
	h.wellbeing = 100.0
	var cab: Dictionary = Settlers.cabin(n)
	h.home = str(n.get("home", "")) if str(n.get("home", "")) != "" else (str(cab.get("id", "")) if not cab.is_empty() else "")
	sim.buildings = (n["buildings"] as Array).duplicate(true)
	for b in sim.buildings:
		b["owner"] = nid
		if not b.has("status"):
			b["status"] = "complete"
	for b in sim.buildings:
		if str(b.get("status", "")) == "under_construction":
			var c: Dictionary = b.get("construction", {})
			for k in ["labor_needed", "labor_done", "timber_needed", "timber_delivered", "stone_needed", "stone_delivered"]:
				c[k] = float(c.get(k, 0.0))
			if not c.has("builders"):
				c["builders"] = []
			b["construction"] = c
	# Stores: theirs, with what came from the old place (their food was one lot; the old household's keeps its kinds).
	var st: Dictionary = n.get("stock", {})
	for r in ["water", "stone", "salt"]:
		sim.stock[r] = float(st.get(r, 0.0))
	for r in ["hay", "firewood"]:
		sim.stock[r] = float(st.get(r, 0.0)) + float(old_stock.get(r, 0.0))
	sim.food_lots = old_lots
	sim.food_lots["provisions"] = float(sim.food_lots.get("provisions", 0.0)) + float(st.get("food", 0.0))
	sim._recount_food()
	sim.Money.purse(sim)["cents"] = int(st.get("coin", 0))
	sim.tasks = []
	sim.project_order = []
	sim.habit_sites = {}
	sim.home_door = {}
	sim.shortages = {}
	sim.pigs_out = false
	sim.knowledge = {}
	sim.scraps_kg = 0.0
	sim._silence_logged = false
	sim._suffering_logged = false
	# 3. Their dealings: what the old household owed or was owed ends with it; what the family owed or was owed is now
	# the household's.
	for d in sim.debts:
		var dd: Dictionary = d
		if str(dd.get("status", "")) != "open":
			continue  # settled: kept as it was, for the record
		if str(dd.get("debtor", "")) == HALES or str(dd.get("creditor", "")) == HALES:
			dd["status"] = "lapsed"
			dd["lapsed"] = "%s: the %s died" % [today, old_plural]
			continue
		if str(dd.get("debtor", "")) == nid:
			dd["debtor"] = HALES
		if str(dd.get("creditor", "")) == nid:
			dd["creditor"] = HALES
	for r in sim.requests:
		if str(r.get("status", "")) == "pending" and str(r.get("kind", "")) != "carry_on" and (str(r.get("from", "")) == nid or str(r.get("from", "")) == "valley"):
			r["status"] = "lapsed"
	# What was agreed with the old household ends with it: Reed's tenth for his spot across from them, the rent on
	# what they leased out (whoever lives there stays, rent-free, to the end of the lease).
	for o in sim.neighbors:
		if int(o.get("share_percent", 0)) > 0:
			o["share_percent"] = 0
			(o["history"] as Array).append({"date": today, "event": "The %s' tenth of his takings ended with them" % old_plural})
	for l in sim.leases:
		if str(l.get("status", "")) == "active" and str(l.get("owner", "")) == old_id:
			(l["history"] as Array).append({"date": today, "event": "The %s died: no rent asked from here on" % old_plural})
	# 4. The others: how they think of the family they now deal with as "the household" starts from how close they were.
	sim.neighbors.erase(n)
	sim.neighbors.append(estate)
	for o in sim.neighbors:
		if o.has("left"):
			continue
		var tie: float = sim.Learning.tie_of(sim, o, n)
		o["regard"] = {"value": clampf(tie * 0.5, 0.0, 50.0), "history": [{"date": today, "change": 0.0, "why": "The %s are the household now, after the %s" % [Settlers.plural(n), old_plural]}]}
	sim.log_event("The %s carry on in the valley, after the %s." % [h.plural(), old_plural])
	sim.announce("The %s carry on" % h.plural(), "The valley follows the %s now: %s. Their cabin, their land and stores, their dealings. %s" % [
		h.plural(), _and(h.living().map(func(m): return Household.first_name(m))),
		("They take in the %s' animals, and their hay, food and firewood, so nothing starves or spoils; the %s' place stands as it was left." % [old_plural, old_plural])
		if not kept.is_empty() else ("They take in the %s' food and firewood, so nothing spoils; the %s' place stands as it was left." % [old_plural, old_plural])])
	sim.grass_cache = {}
	sim.way_cache = {}
	sim.world_changed.emit()
	sim.world_loaded.emit()
	sim.changed.emit()
