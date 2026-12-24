## When the whole household dies (step 51). The owner, 3 Dec: "No, not the end of the game. Select to take over
## another family. Or role. At some point the game will begin to detach from a feature family and focus more on
## building. Possibly utilizing one of the characters as the follow-point and having both game history and real
## historical progress influencing their decisions..."
##
## When the last of the household dies, the valley asks who carries on: one of the living families (the player
## follows them as they followed the Hales: their people, their cabin and land, their stores and animals, their
## dealings), or a role, Jonas Reed at his store (step 52), or nobody (the valley goes on and the player watches).
## The dead household's place stays in the valley as it was left: its buildings and its claim, its people's graves,
## its history.
extends RefCounted

const Clock = preload("res://scripts/simulation/clock.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const HALES := "hales"  # the player's party in the exchange, whoever they are


## The question, once, the day the last of them dies.
static func offer(sim) -> void:
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "carry_on" and str(r.get("status", "")) == "pending"):
		return
	sim.Trader.close_for_death(sim)  # the player was Jonas Reed: his store closes with him (step 52)
	var who: String = sim.household.plural()
	var dead: Array = sim.household.members.map(func(m): return Household.first_name(m))
	var options: Array = []
	var fams: Array = candidates(sim)
	for n in fams:
		options.append({"id": "family:%s" % str(n["id"]), "label": "Carry on as the %s" % Settlers.plural(n), "detail": _sketch(sim, n)})
	if sim.Trader.followable(sim):
		options.append({"id": "reed", "label": "Carry on as Jonas Reed, at his %s" % ("store" if sim.Trader.has_store(sim) else "trading post"), "detail": sim.Trader.sketch(sim)})
	options.append({"id": "watch", "label": "Nobody: watch the valley go on", "detail": "Nobody to follow; the valley's families go on as they would."})
	var text := "The %s homestead has fallen silent: %s are gone. The valley goes on. Who do you follow now?" % [sim.household.family_name, _and(dead)]
	sim.features.erase("carry_on_waiting")
	if fams.is_empty():
		var camped: Array = sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) not in ["trader", "gone"] and not Settlers.living(n).is_empty())
		if camped.is_empty() and options.size() == 1:
			text = "The %s homestead has fallen silent: %s are gone, and there's no family left in the valley to follow." % [sim.household.family_name, _and(dead)]
		elif not camped.is_empty():
			# Nobody in a house of their own yet: asked again when a family moves into its cabin.
			text = "The %s homestead has fallen silent: %s are gone. The families in the valley are still camped while their cabins go up; when one moves in, you can follow them.%s" % [
				sim.household.family_name, _and(dead), " Or carry on as Jonas Reed, at his store." if options.size() > 1 else ""]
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
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "carry_on" and str(r.get("status", "")) == "pending"):
		return
	# A family has moved in; or Jonas Reed can be followed and wasn't offered last time (his post was going up).
	var last: Array = sim.requests.filter(func(r): return str(r.get("kind", "")) == "carry_on")
	var reed_before: bool = not last.is_empty() and (last[-1].get("options", []) as Array).any(func(o): return str(o["id"]) == "reed")
	if candidates(sim).is_empty() and not (sim.Trader.followable(sim) and not reed_before):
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
	if option_id == "reed" and sim.Trader.followable(sim):
		carry_on_as_reed(sim)
		return
	sim.log_event("Nobody carries on for the %s. The valley goes on." % sim.household.plural())


## The family becomes the household the player follows. The old household stays in the valley as it was left.
static func carry_on_as(sim, n: Dictionary) -> void:
	var nid := str(n["id"])
	var old := _leave(sim, "the %s carry on in the valley" % Settlers.plural(n))
	var today := str(old["today"])
	var old_plural := str(old["plural"])
	# The family becomes the household.
	var h = sim.household
	_take_up(sim, n, old)
	h.members = (n["members"] as Array).duplicate(true)
	_settle_members(sim, old)
	h.animals = []
	for a in (n.get("animals", []) as Array) + (old["kept"] as Array):
		var rec: Dictionary = (a as Dictionary).duplicate(true)
		sim.ensure_animal_defaults(rec)
		rec["task"] = 0
		h.animals.append(rec)
	var cab: Dictionary = Settlers.cabin(n)
	h.home = str(n.get("home", "")) if str(n.get("home", "")) != "" else (str(cab.get("id", "")) if not cab.is_empty() else "")
	sim.buildings = (n["buildings"] as Array).duplicate(true)
	_own_buildings(sim, nid)
	# Stores: theirs, with what came from the old place (their food was one lot; the old household's keeps its kinds).
	var st: Dictionary = n.get("stock", {})
	for r in ["water", "stone", "salt"]:
		sim.stock[r] = float(st.get(r, 0.0))
	for r in ["hay", "firewood"]:
		sim.stock[r] = float(st.get(r, 0.0)) + float((old["stock"] as Dictionary).get(r, 0.0))
	sim.food_lots = old["lots"]
	sim.food_lots["provisions"] = float(sim.food_lots.get("provisions", 0.0)) + float(st.get("food", 0.0))
	sim._recount_food()
	sim.Money.purse(sim)["cents"] = int(st.get("coin", 0))
	# Their dealings, and how the others think of them.
	_dealings(sim, nid, old)
	sim.neighbors.erase(n)
	_regard_from(sim, n, "The %s are the household now, after the %s" % [Settlers.plural(n), old_plural])
	sim.log_event("The %s carry on in the valley, after the %s." % [h.plural(), old_plural])
	sim.announce("The %s carry on" % h.plural(), "The valley follows the %s now: %s. Their cabin, their land and stores, their dealings. %s" % [
		h.plural(), _and(h.living().map(func(m): return Household.first_name(m))),
		("They take in the %s' animals, and their hay, food and firewood, so nothing starves or spoils; the %s' place stands as it was left." % [old_plural, old_plural])
		if not (old["kept"] as Array).is_empty() else ("They take in the %s' food and firewood, so nothing spoils; the %s' place stands as it was left." % [old_plural, old_plural])])
	_refresh(sim)


## Or a role (step 52; the owner, 3 Dec: "taking over and playing from Reed's perspective is an option"): Jonas Reed
## and his store. He is the household; the store's goods, its book and its trade go on as before, and its till is
## the purse. The store's record stays in the valley (kind "trader"), without its people and buildings, which are the
## household's now; the families trade there as they did.
static func carry_on_as_reed(sim) -> void:
	var n: Dictionary = sim.Trader.trader(sim)
	var nid := str(n["id"])
	var old := _leave(sim, "Jonas Reed carries on at his store")
	var old_plural := str(old["plural"])
	var h = sim.household
	_take_up(sim, n, old)
	h.members = (n["members"] as Array).duplicate(true)
	n["members"] = []
	_settle_members(sim, old)
	h.animals = []
	for a in (old["kept"] as Array):
		var rec: Dictionary = (a as Dictionary).duplicate(true)
		sim.ensure_animal_defaults(rec)
		rec["task"] = 0
		h.animals.append(rec)
	h.home = str(n.get("home", ""))
	sim.buildings = (n["buildings"] as Array).duplicate(true)
	n["buildings"] = []
	_own_buildings(sim, nid)
	# His own hearth from the store's: his water and firewood. His table is kept from the store (its food, what the
	# families sold him, then its flour; and his salt), a month at a time; the store's goods stay goods. The old
	# household's hay, food and firewood come to him too.
	var st: Dictionary = n["stock"]
	sim.stock["water"] = float(st.get("water", 0.0))
	sim.stock["stone"] = 0.0
	sim.stock["salt"] = 0.0
	sim.stock["hay"] = float((old["stock"] as Dictionary).get("hay", 0.0))
	sim.stock["firewood"] = float(st.get("firewood", 0.0)) + float((old["stock"] as Dictionary).get("firewood", 0.0))
	sim.food_lots = old["lots"]
	sim._recount_food()
	for r in ["water", "firewood"]:
		st[r] = 0.0
	# The till is the purse.
	sim.Money.purse(sim)["cents"] = int(st.get("coin", 0))
	st["coin"] = 0
	sim.Trader._keep_table(sim, n, true)
	_dealings(sim, nid, old)
	_regard_from(sim, n, "Jonas Reed is the household now, after the %s" % old_plural)
	(n["history"] as Array).append({"date": str(old["today"]), "event": "The valley follows Jonas Reed now, after the %s" % old_plural})
	var on_book: Array = sim.neighbors.filter(func(o): return int(sim.Trader.book(sim, o).get("owed", 0)) > 0)
	sim.log_event("Jonas Reed carries on at his store, after the %s." % old_plural)
	sim.announce("Jonas Reed carries on", "The valley follows Jonas Reed now, at his %s on the road: his goods and his book (%s), his trade with the families and the road, and his own living. %s Set his prices, his credit and his orders from Haldane behind the counter, in the Stores section." % [
		"store" if sim.Trader.has_store(sim) else "trading post",
		("%d %s owe him %s, due at harvest" % [on_book.size(), "family" if on_book.size() == 1 else "families", sim.Money.dollars(_owed(sim, on_book))]) if not on_book.is_empty() else "nobody owes him anything yet",
		("He takes in the %s' animals, and their hay, food and firewood; the %s' place stands as it was left." % [old_plural, old_plural]) if not (old["kept"] as Array).is_empty()
		else ("He takes in the %s' food and firewood; the %s' place stands as it was left." % [old_plural, old_plural])])
	_refresh(sim)


static func _owed(sim, fams: Array) -> int:
	var t := 0
	for o in fams:
		t += int(sim.Trader.book(sim, o).get("owed", 0))
	return t


## What the old household leaves: its place, as a household that's gone (drawn, its claim kept), and what goes on with
## the household that follows: its living animals, its hay, food and firewood. Returns what the successor needs.
static func _leave(sim, successor: String) -> Dictionary:
	var old_name: String = sim.household.family_name
	var old_plural: String = sim.household.plural()
	var old_id: String = sim.household.id
	var today: String = sim.clock.date_text()
	var reed: Dictionary = sim.Trader.trader(sim) if sim.Trader.followed(sim) else {}
	var estate: Dictionary
	if not reed.is_empty():
		# Jonas Reed, followed, has died: his store is closed (since the day he died), and its record keeps him, his
		# buildings and his coin.
		sim.Trader.close_for_death(sim)
		estate = reed
		estate["members"] = sim.household.members.duplicate(true)
		estate["buildings"] = sim.buildings
		estate["stock"]["coin"] = int(estate["stock"].get("coin", 0)) + int(sim.Money.purse(sim).get("cents", 0))
		(estate["history"] as Array).append({"date": today, "event": "After Jonas Reed, " + successor})
	else:
		estate = {"id": old_id, "family_name": old_name, "kind": "gone", "members": sim.household.members.duplicate(true),
			"buildings": sim.buildings, "animals": [], "stock": {"water": 0.0, "food": 0.0, "firewood": 0.0, "hay": 0.0,
			"coin": int(sim.Money.purse(sim).get("cents", 0))},
			"capacity": {}, "home_capacity": {}, "home": str(sim.household.home), "claim": "", "plan": [], "garden": {"state": "none", "hours": 0.0},
			"arrived": _start_text(sim), "arrived_no": _start_no(sim),
			"left": today, "left_why": "The household died", "history": [{"date": today, "event": "The last of the %s died; %s" % [old_plural, successor]}],
			"camp": sim.home_door.duplicate() if not sim.home_door.is_empty() else {"x": 0.0, "z": 0.0}}
		if sim.household.plural_name != "":
			estate["plural"] = sim.household.plural_name
	# How the old household dealt with those who asked something of it stays with its record; whoever carries on
	# starts a count of their own (step 54).
	if not sim.dealings.is_empty():
		estate["dealings"] = sim.dealings.duplicate(true)
	sim.dealings = {}
	sim.Director.household_ended(sim, estate)  # its marks and arrangements were its own (step 55)
	for c in sim.claims:
		if str(c.get("holder", "")) == old_id:
			c["status"] = "abandoned"
			(c["history"] as Array).append({"date": today, "event": "The last of the %s died" % old_plural})
			if str(estate.get("claim", "")) == "":
				estate["claim"] = str(c["id"])
	for m in estate["members"]:
		if not Household.is_alive(m):
			m["place"] = "grave"
			m["activity"] = "Buried by the house"
	if reed.is_empty():
		sim.neighbors.append(estate)
	# Their animals still living go to whoever carries on: they'd hardly leave a cow to starve. And with them what
	# would spoil or go to waste: the hay, the food, the firewood (hauled over; what's more than the stores hold stands
	# outside, the hay in the open where it keeps less well). Their coin stays theirs.
	return {"estate": estate, "id": old_id, "name": old_name, "plural": old_plural, "today": today,
		"kept": sim.household.animals.filter(func(a): return bool(a.get("alive", true))),
		"stock": sim.stock.duplicate(), "lots": sim.food_lots.duplicate()}


## The household takes the name and place of the one it follows; what the old household had in hand is cleared.
static func _take_up(sim, n: Dictionary, _old: Dictionary) -> void:
	var h = sim.household
	h.id = str(n["id"])
	h.family_name = str(n["family_name"])
	h.plural_name = str(n["plural"]) if n.has("plural") else ""
	h.zone = str(n.get("zone", sim.active_zone))
	h.wellbeing = 100.0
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


static func _settle_members(sim, old: Dictionary) -> void:
	for m in sim.household.members:
		Household.ensure_defaults(m)
		m["task"] = 0
		m["place"] = "home"
		m["labor_used_today"] = 0.0
		m["household"] = sim.household.id
		Household.add_history(m, str(old["today"]), "The valley follows them now, after the %s" % str(old["plural"]))


static func _own_buildings(sim, nid: String) -> void:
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


## Their dealings: what the old household owed or was owed ends with it; what the new household owed or was owed is
## now the household's. What was agreed with the old household ends with it: Reed's tenth for his spot across from
## them, the rent on what they leased out (whoever lives there stays, rent-free, to the end of the lease).
static func _dealings(sim, nid: String, old: Dictionary) -> void:
	var today := str(old["today"])
	var old_plural := str(old["plural"])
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
	for o in sim.neighbors:
		if int(o.get("share_percent", 0)) > 0:
			o["share_percent"] = 0
			(o["history"] as Array).append({"date": today, "event": "The %s' tenth of his takings ended with them" % old_plural})
	for l in sim.leases:
		if str(l.get("status", "")) == "active" and str(l.get("owner", "")) == str(old["id"]):
			(l["history"] as Array).append({"date": today, "event": "The %s died: no rent asked from here on" % old_plural})


## How the others think of the household they now deal with: from how close they were to the one it follows.
static func _regard_from(sim, n: Dictionary, why: String) -> void:
	for o in sim.neighbors:
		if o.has("left") or o == n:
			continue
		var tie: float = sim.Learning.tie_of(sim, o, n)
		o["regard"] = {"value": clampf(tie * 0.5, 0.0, 50.0), "history": [{"date": sim.clock.date_text(), "change": 0.0, "why": why}]}


static func _refresh(sim) -> void:
	sim.grass_cache = {}
	sim.way_cache = {}
	sim.world_changed.emit()
	sim.world_loaded.emit()
	sim.changed.emit()
