extends RefCounted
## Exchange between households (version 0.0.3): goods and work moving between
## the Hales and their neighbours.
##
## Rules (data/rules/exchange.json):
## - Nothing is created or lost in a transfer. A transfer moves only what the
##   giver has and the receiver has room for, and the ledger records exactly that.
## - Work owed is a debt in hours. Goods lent are a debt in kind. Debts are paid
##   when due if the debtor can; otherwise they run late and then default. They
##   never make a store go below zero.
## - A neighbour judges a deal from its own needs: it values what it's short of
##   more, keeps a reserve, and accepts a little less if it thinks well of the
##   Hales. What it thinks of the Hales (regard) comes only from what they do.
##
## Parties are "hales" (the player's household) or a neighbour household id.
## Static functions taking the simulation, like settlers.gd.

const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")
const Clock = preload("res://scripts/simulation/clock.gd")

const RULES_PATH := "res://data/rules/exchange.json"
const HALES := "hales"


static func rules(sim) -> Dictionary:
	if sim.exchange_rules.is_empty():
		sim.exchange_rules = WorldData.load_json(RULES_PATH)
	return sim.exchange_rules


static func R(sim, key: String, default = null):
	return rules(sim).get(key, default)


static func name_of(sim, party: String) -> String:
	if party == HALES:
		return "the %s" % sim.household.plural()
	var n: Dictionary = Settlers.find(sim, party)
	return "the %s" % Settlers.plural(n) if not n.is_empty() else party


## "the Reed household" → "The Reed household" (String.capitalize() would capitalize every word).
static func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


static func today(sim) -> int:
	return Settlers.today_no(sim)


# --- Stores ---------------------------------------------------------------------

## How much a party has of a good ("food", "firewood").
static func has(sim, party: String, good: String) -> float:
	if party == HALES:
		return float(sim.stock.get(good, 0.0))
	var n: Dictionary = Settlers.find(sim, party)
	return float(n.get("stock", {}).get(good, 0.0)) if not n.is_empty() else 0.0


static func room(sim, party: String, good: String) -> float:
	if party == HALES:
		return maxf(sim.capacity(good) - float(sim.stock.get(good, 0.0)), 0.0)
	var n: Dictionary = Settlers.find(sim, party)
	if n.is_empty():
		return 0.0
	var cap: Dictionary = n.get("capacity", {})
	return maxf(float(cap.get(good, 0.0)) - float(n["stock"].get(good, 0.0)), 0.0)


static func use_per_day(sim, party: String, good: String) -> float:
	if good == "hay":
		# Hay is reckoned by the winter: a day of winter feeding.
		if party == HALES:
			return maxf(sim.animal_hay_need(true), 0.1)
		var nh: Dictionary = Settlers.find(sim, party)
		return maxf(sim.Cattle.hay_per_day(sim, nh, true), 0.1) if not nh.is_empty() else 0.1
	if party == HALES:
		return maxf(sim.daily_use(good), 0.1)
	var n: Dictionary = Settlers.find(sim, party)
	return maxf(Settlers.use_per_day(sim, n, good), 0.1) if not n.is_empty() else 0.1


static func days_of(sim, party: String, good: String) -> float:
	return has(sim, party, good) / use_per_day(sim, party, good)


## What a party can give without going below its reserve.
static func spare(sim, party: String, good: String) -> float:
	if good == "hay":
		# Beyond the winter ahead, with a margin (step 28).
		if party == HALES:
			return sim.hay_spare()
		var nh: Dictionary = Settlers.find(sim, party)
		return sim.Cattle.hay_spare(sim, nh) if not nh.is_empty() else 0.0
	var res: Dictionary = R(sim, "hales_reserve_days" if party == HALES else "reserve_days", {})
	return maxf(has(sim, party, good) - float(res.get(good, 7)) * use_per_day(sim, party, good), 0.0)


## Takes up to kg of a good from a party. Returns {total, kinds} actually taken.
static func _take(sim, party: String, good: String, kg: float) -> Dictionary:
	kg = minf(kg, has(sim, party, good))
	if kg <= 0.0:
		return {"total": 0.0, "kinds": {}}
	if party == HALES and good == "food":
		var kinds := {}
		var left := kg
		var order: Array = R(sim, "give_food_order", [])
		for k in sim.food_lots.keys():
			if not order.has(k) and k != "milk":
				order.append(k)
		order.append("milk")
		for k in order:
			if left <= 0.0001:
				break
			var have := float(sim.food_lots.get(k, 0.0))
			var t := minf(have, left)
			if t <= 0.0:
				continue
			sim.food_lots[k] = have - t
			kinds[k] = snappedf(t, 0.01)
			left -= t
		sim._recount_food()
		return {"total": kg - left, "kinds": kinds}
	if party == HALES:
		sim.stock[good] = float(sim.stock[good]) - kg
	else:
		var n: Dictionary = Settlers.find(sim, party)
		n["stock"][good] = float(n["stock"][good]) - kg
	return {"total": kg, "kinds": {}}


static func _put(sim, party: String, good: String, kg: float) -> void:
	if party == HALES and good == "food":
		sim.add_food("provisions", kg)
	elif party == HALES:
		sim.stock[good] = float(sim.stock.get(good, 0.0)) + kg
	else:
		var n: Dictionary = Settlers.find(sim, party)
		n["stock"][good] = float(n["stock"].get(good, 0.0)) + kg


## Moves a good from one party to another: no more than the giver has, nor more
## than the receiver can store. Records it. Returns what moved.
static func transfer(sim, from: String, to: String, good: String, kg: float, why: String) -> float:
	var amount := minf(minf(kg, has(sim, from, good)), room(sim, to, good))
	if amount <= 0.0:
		return 0.0
	var took := _take(sim, from, good, amount)
	var moved := float(took["total"])
	_put(sim, to, good, moved)
	_record(sim, from, to, {good: snappedf(moved, 0.1)}, why, took["kinds"])
	return moved


static func value_of(sim, good: String, amount: float, kinds: Dictionary = {}) -> float:
	if good == "food" and not kinds.is_empty():
		var kv: Dictionary = R(sim, "food_kind_values", {})
		var v := 0.0
		for k in kinds:
			v += float(kinds[k]) * float(kv.get(k, 1.0))
		return v
	return amount * float(R(sim, "values", {}).get(good, 1.0))


# --- Ledger, debts and regard ----------------------------------------------------

static func _record(sim, from: String, to: String, goods: Dictionary, why: String, kinds: Dictionary = {}) -> void:
	var e := {"date": sim.clock.date_text(), "day": today(sim), "from": from, "to": to, "goods": goods, "why": why}
	if not kinds.is_empty():
		e["kinds"] = kinds
	sim.ledger.append(e)


static func add_debt(sim, debtor: String, creditor: String, good: String, amount: float, due_in_days: int, why: String) -> Dictionary:
	var d := {"id": "debt_%03d" % (sim.debts.size() + 1), "debtor": debtor, "creditor": creditor, "good": good,
		"amount": snappedf(amount, 0.1), "paid": 0.0, "since": sim.clock.date_text(), "due_no": today(sim) + due_in_days,
		"due": _date_in(sim, due_in_days), "status": "open", "why": why}
	sim.debts.append(d)
	return d


static func _date_in(sim, days: int) -> String:
	var ymd := ymd_of(today(sim) + days)
	return Clock.format_date(ymd[0], ymd[1], ymd[2])


## Calendar date of a Julian day number (inverse of Clock.julian_day_number).
static func ymd_of(jd: int) -> Array:
	var a := jd + 32044
	var b := (4 * a + 3) / 146097
	var c := a - 146097 * b / 4
	var d := (4 * c + 3) / 1461
	var e := c - 1461 * d / 4
	var m := (5 * e + 2) / 153
	var day := e - (153 * m + 2) / 5 + 1
	var month := m + 3 - 12 * (m / 10)
	var year := 100 * b + d - 4800 + m / 10
	return [year, month, day]


static func owed(d: Dictionary) -> float:
	return maxf(float(d["amount"]) - float(d.get("paid", 0.0)), 0.0)


static func open_debts(sim, party: String = "") -> Array:
	return sim.debts.filter(func(d): return str(d["status"]) == "open" and (party == "" or str(d["debtor"]) == party or str(d["creditor"]) == party))


static func regard(n: Dictionary) -> float:
	return float(n.get("regard", {}).get("value", 0.0))


static func regard_label(sim, n: Dictionary) -> String:
	var v := regard(n)
	for pair in R(sim, "regard_labels", []):
		if v >= float(pair[0]):
			return str(pair[1]).replace("the Hales", "the %s" % sim.household.plural())
	return "neutral"


static func _regard(sim, n: Dictionary, key_or_delta, why: String) -> void:
	var delta: float = float(R(sim, "regard", {}).get(key_or_delta, 0.0)) if key_or_delta is String else float(key_or_delta)
	if is_zero_approx(delta):
		return
	if not n.has("regard"):
		n["regard"] = {"value": 0.0, "history": []}
	var r: Dictionary = n["regard"]
	r["value"] = clampf(float(r["value"]) + delta, -100.0, 100.0)
	(r["history"] as Array).append({"date": sim.clock.date_text(), "change": snappedf(delta, 0.1), "why": why})


## How a neighbour has kept its word: debts paid, paid late, defaulted.
static func record_of(sim, party: String) -> Dictionary:
	var out := {"paid": 0, "late": 0, "defaulted": 0, "open": 0}
	for d in sim.debts:
		if str(d["debtor"]) != party:
			continue
		match str(d["status"]):
			"paid":
				out["paid"] += 1
				if bool(d.get("late", false)):
					out["late"] += 1
			"defaulted":
				out["defaulted"] += 1
			"open":
				out["open"] += 1
	return out


# --- Work between households ---------------------------------------------------

## Hours of work a party still owes another.
static func hours_owed(sim, debtor: String, creditor: String = "") -> float:
	var t := 0.0
	for d in open_debts(sim, debtor):
		if str(d["debtor"]) == debtor and str(d["good"]) == "hours" and (creditor == "" or str(d["creditor"]) == creditor):
			t += owed(d)
	return t


## Queues the Hales' help for a neighbour (tasks of a few hours each).
static func queue_hales_help(sim, n: Dictionary, hours: float, purpose: String) -> void:
	var per := float(R(sim, "help_task_hours", 4))
	var site := {"x": float(n["site"]["x"]) + 3.0, "z": float(n["site"]["z"]) + 3.0}
	var left := hours
	while left > 0.01:
		var h := minf(per, left)
		sim._queue("help_neighbor", false, {"hours": h, "for": str(n["id"]), "purpose": purpose, "site": site})
		left -= h
	sim._assign_tasks()


## A Hale finished some hours helping a neighbour: the work goes where they
## need it most, and any hours the Hales owed come off the debt.
static func hales_help_done(sim, task: Dictionary, m: Dictionary) -> void:
	var n: Dictionary = Settlers.find(sim, str(task.get("for", "")))
	var hours := float(task["hours"])
	if n.is_empty():
		return
	sim.Sickness.worked_at(sim, m, str(n["id"]), hours)  # among their people for those hours (step 60)
	if str(task.get("purpose", "")) == "volunteer":
		_volunteer_done(sim, n, task, m)
		return
	var what := _apply_work_to_neighbor(sim, n, hours)
	_pay_hours(sim, HALES, str(n["id"]), hours)
	_record(sim, HALES, str(n["id"]), {"hours": hours}, "%s worked %d hours for them: %s" % [Household.first_name(m), roundi(hours), what])
	Household.add_history(m, sim.clock.date_text(), "Helped the %s: %s" % [Settlers.plural(n), what])


# --- Lending a hand (step 46) --------------------------------------------------------

## Why the Hales can't lend a hand with this building just now, or "" if they can: a neighbour's, staked and not finished.
static func why_not_help(sim, b: Dictionary) -> String:
	var n: Dictionary = Settlers.find(sim, str(b.get("owner", "")))
	if n.is_empty():
		return "Not a neighbour's building."
	if str(b.get("status", "complete")) == "complete" or not b.has("construction"):
		return "Already built."
	if sim.household.living().is_empty():
		return sim.our("There's nobody at the Hales' to go.")
	if Settlers.living(n).is_empty() or n.has("left"):
		return "Nobody there to build it."
	if help_on_the_way(sim, str(b["id"])) >= float(R(sim, "volunteer_max_waiting_hours", 32)):
		return sim.our("Enough of the Hales' help is already on the way.")
	return ""


## Hours of the Hales' help promised to a building and not yet given.
static func help_on_the_way(sim, building_id: String) -> float:
	var t := 0.0
	for task in sim.tasks:
		if str(task.get("action", "")) == "help_neighbor" and str(task.get("help_building", "")) == building_id:
			t += float(task["hours"]) - float(task.get("done", 0.0))
	return t


## The player lends a hand with a neighbour's building (owner, 2 Dec: "when neighbors are doing projects we can
## volunteer to help them with their work by clicking on what they are building"): stints of a few hours, done by
## whoever's free and best at it once the household's own water, food and animals are seen to. Change work, as on
## any frontier: the neighbour works the hours back for the Hales later; or, ticked as a gift, nothing owed and
## warmer thanks. Hours the Hales already owe that family are paid off first.
static func volunteer(sim, building_id: String, hours: float, gift := false) -> bool:
	var b: Dictionary = sim.find_any_building(building_id)
	if why_not_help(sim, b) != "":
		return false
	var n: Dictionary = Settlers.find(sim, str(b["owner"]))
	var per := float(R(sim, "help_task_hours", 4))
	var left := hours
	while left > 0.01:
		var h := minf(per, left)
		sim._queue("help_neighbor", false, {"hours": h, "for": str(n["id"]), "purpose": "volunteer", "help_building": building_id,
			"gift": gift, "site": {}})
		left -= h
	_volunteer_sites(sim, n, b)
	sim._assign_tasks()
	sim.log_event("The %s will give the %s %s on their %s%s." % [sim.household.plural(), Settlers.plural(n), _stint_text(hours),
		_kind_word(b), ", as a gift" if gift else ""])
	sim.changed.emit()
	return true


static func _stint_text(hours: float) -> String:
	if hours <= 4.0:
		return "a morning's work"
	if hours <= 8.0:
		return "a day's work"
	var days := roundi(hours / 8.0)
	return "%s days' work" % str({2: "two", 3: "three", 4: "four"}.get(days, str(days)))


## "cabin", "root cellar": what the building is, without whose.
static func _kind_word(b: Dictionary) -> String:
	var t := str(b.get("type", "building"))
	return {"log_cabin": "cabin", "trading_post": "trading post"}.get(t, t.replace("_", " "))


static func _their_building(b: Dictionary) -> String:
	var label := str(b.get("name", "their building"))
	return label.replace("The ", "the ") if label.begins_with("The ") else label


## Stints not yet started go where the work is now: the tree coming down next, a rock, or the stakes.
static func _volunteer_sites(sim, n: Dictionary, b: Dictionary) -> void:
	var spot: Dictionary = Settlers.volunteer_spot(sim, n, b)
	for t in sim.tasks:
		if str(t.get("help_building", "")) == str(b["id"]) and str(t.get("person", "")) == "":
			t["site"] = {"x": float(spot["x"]), "z": float(spot["z"])}
			if spot.has("tree"):
				t["tree"] = int(spot["tree"])
			else:
				t.erase("tree")


## A stint of lent work done: into the building, then the reckoning (step 46).
static func _volunteer_done(sim, n: Dictionary, task: Dictionary, m: Dictionary) -> void:
	var hours := float(task["hours"])
	var b: Dictionary = sim.find_any_building(str(task.get("help_building", "")))
	var what := ""
	if b.is_empty() or str(b.get("status", "complete")) == "complete" or not b.has("construction"):
		what = _apply_work_to_neighbor(sim, n, hours)  # finished before they got there: their next need instead
	else:
		what = Settlers.volunteer_work(sim, n, b, hours, m, int(task.get("tree", -1)))
		if str(b.get("status", "")) != "complete":
			_volunteer_sites(sim, n, b)
	var left := _pay_hours(sim, HALES, str(n["id"]), hours)
	var nid := str(n["id"])
	var gift := bool(task.get("gift", false))
	_record(sim, HALES, nid, {"hours": hours}, "%s lent a hand, %d hours: %s%s" % [Household.first_name(m), roundi(hours), what, " (a gift)" if gift else ""])
	Household.add_history(m, sim.clock.date_text(), "Lent the %s a hand: %s" % [Settlers.plural(n), what])
	var rg: Dictionary = R(sim, "regard", {})
	_regard(sim, n, float(rg.get("volunteered_gift" if gift else "volunteered", 2.5 if gift else 1.0)) * hours / 4.0,
		"The %s gave us a hand%s" % [sim.household.plural(), " and would take nothing for it" if gift else ""])
	if not gift and left > 0.01:
		# Change work: the hours come back to the Hales (one running account for each family).
		var cap := float(R(sim, "max_hours_owed", 48))
		var owe_now := hours_owed(sim, nid, HALES)
		var add := minf(left, maxf(cap - owe_now, 0.0))
		if add > 0.01:
			var acc: Dictionary = {}
			for d in open_debts(sim, nid):
				if str(d["debtor"]) == nid and str(d["creditor"]) == HALES and str(d["good"]) == "hours" and str(d.get("why", "")).begins_with("Change work"):
					acc = d
			if acc.is_empty():
				add_debt(sim, nid, HALES, "hours", add, int(R(sim, "change_work_due_days", 120)), "Change work: the %s lent them a hand" % sim.household.plural())
			else:
				acc["amount"] = snappedf(float(acc["amount"]) + add, 0.1)
	sim.log_event("%s lent the %s a hand: %s." % [Household.first_name(m), Settlers.plural(n), what])


static func _apply_work_to_neighbor(sim, n: Dictionary, hours: float) -> String:
	var cab: Dictionary = Settlers.cabin(n)
	if not cab.is_empty() and str(cab.get("status", "")) != "complete":
		var c: Dictionary = cab["construction"]
		c["labor_done"] = float(c["labor_done"]) + hours
		var builders: Array = c.get("helpers", [])
		c["helpers"] = builders
		if float(c["labor_done"]) >= float(c["labor_needed"]):
			Settlers._finish_cabin(sim, n, cab)
		return "on their cabin" if str(cab.get("type", "")) != "trading_post" else "on the trading post"
	if str(n.get("kind", "")) == "trader":
		sim.Trader.help_hours(sim, hours, sim.household.plural())
		return "on Reed's store"
	var g: Dictionary = n.get("garden", {})
	if str(g.get("state", "")) == "none" and sim.clock.month >= 4 and sim.clock.month <= 6:
		g["hours"] = float(g.get("hours", 0.0)) + hours
		return "digging their garden"
	var wood := 15.0 * hours
	var moved := minf(wood, room(sim, str(n["id"]), "firewood"))
	n["stock"]["firewood"] = float(n["stock"]["firewood"]) + moved
	return "cutting firewood (%s)" % sim.tok("kg", moved)


## A neighbour worked hours for the Hales: on whatever the Hales most need doing.
static func neighbor_help_done(sim, n: Dictionary, j: Dictionary, m: Dictionary) -> void:
	var hours := float(j["hours"])
	sim.Sickness.worked_at(sim, m, HALES, hours)  # among the household for the day (step 60)
	var what := _apply_work_to_hales(sim, hours, m, str(j.get("skill", "")))
	_pay_hours(sim, str(n["id"]), HALES, hours)
	_record(sim, str(n["id"]), HALES, {"hours": hours}, "%s worked for the %s: %s" % [Household.first_name(m), sim.household.plural(), what])
	Household.add_history(m, sim.clock.date_text(), "Worked for the %s: %s" % [sim.household.plural(), what])
	sim.log_event("%s helped the %s: %s." % [str(m.get("name", Household.first_name(m))), sim.household.plural(), what])


## What the Hales most need doing, for someone who comes to work: a building
## with its materials in, else haying in season, else firewood.
static func hales_work_kind(sim) -> String:
	for b in sim.projects(true):
		var c: Dictionary = b["construction"]
		if float(c.get("timber_delivered", 0)) >= float(c.get("timber_needed", 0)) and float(c.get("stone_delivered", 0)) >= float(c.get("stone_needed", 0)):
			return "build"
	if sim.action_available("make_hay") and sim.living_animals().size() > 0:
		return "make_hay"
	return "chop_firewood"


static func _apply_work_to_hales(sim, hours: float, m: Dictionary = {}, kind := "") -> String:
	# Skill counts, as it does for the Hales: 0.75 + 0.5 × skill.
	if kind == "":
		kind = hales_work_kind(sim)
	var factor: float = 1.0
	if not m.is_empty():
		factor = 0.75 + 0.5 * Household.skill(m, kind)
	hours *= factor
	if kind == "smoke_meat" and not sim.smokehouse().is_empty() and float(sim.food_lots.get("fresh_meat", 0.0)) > 0.5:
		var r: Dictionary = sim.animal_rules.get("smoking", {})
		var per_h := float(r.get("kg_per_task", 40)) / float(r.get("hours_per_task", 4))
		var kg: float = sim.smoke_meat(per_h * hours)
		return "smoking meat (%s)" % sim.tok("kg", kg)
	for b in sim.projects(true):
		var c: Dictionary = b["construction"]
		if float(c.get("timber_delivered", 0)) < float(c.get("timber_needed", 0)) or float(c.get("stone_delivered", 0)) < float(c.get("stone_needed", 0)):
			continue
		c["labor_done"] = float(c["labor_done"]) + hours
		if float(c["labor_done"]) >= float(c["labor_needed"]):
			sim._finish_structure(b)
		sim.world_changed.emit()
		return "on %s" % str(b["name"]).to_lower()
	if sim.action_available("make_hay") and sim.living_animals().size() > 0:
		var hay: float = sim.expected_amount("make_hay") / float(sim.actions()["make_hay"]["hours"]) * hours
		hay = minf(hay, maxf(sim.capacity("hay") - float(sim.stock.get("hay", 0.0)), 0.0))
		sim.stock["hay"] = float(sim.stock.get("hay", 0.0)) + hay
		return "making hay (%s)" % sim.tok("kg", hay)
	var per_h: float = sim.expected_amount("chop_firewood") / float(sim.actions()["chop_firewood"]["hours"])
	var wood := minf(per_h * hours, maxf(sim.capacity("firewood") - float(sim.stock["firewood"]), 0.0))
	sim.stock["firewood"] = float(sim.stock["firewood"]) + wood
	# A full woodpile: the rest of the day goes to breaking stone, while there's room for it.
	var left: float = hours - (wood / per_h if per_h > 0.0 else hours)
	if left > 0.5 and sim.actions().has("quarry_stone"):
		var q: Dictionary = sim.actions()["quarry_stone"]
		var stone := minf(float(q.get("amount", 150)) / float(q.get("hours", 4)) * left, maxf(sim.capacity("stone") - float(sim.stock.get("stone", 0.0)), 0.0))
		if stone > 0.5:
			sim.stock["stone"] = float(sim.stock.get("stone", 0.0)) + stone
			if wood < 0.5:
				return "breaking stone (%s)" % sim.tok("kg", stone)
			return "cutting firewood (%s) and breaking stone (%s)" % [sim.tok("kg", wood), sim.tok("kg", stone)]
	return "cutting firewood (%s)" % sim.tok("kg", wood)


static func _pay_hours(sim, debtor: String, creditor: String, hours: float) -> float:
	var left := hours
	for d in open_debts(sim, debtor):
		if left <= 0.0:
			break
		if str(d["debtor"]) != debtor or str(d["creditor"]) != creditor or str(d["good"]) != "hours":
			continue
		var pay := minf(owed(d), left)
		d["paid"] = float(d["paid"]) + pay
		left -= pay
		if owed(d) <= 0.01:
			_settle(sim, d)
	return maxf(left, 0.0)


static func _settle(sim, d: Dictionary) -> void:
	d["status"] = "paid"
	d["paid_on"] = sim.clock.date_text()
	if today(sim) > int(d["due_no"]):
		d["late"] = true
	var debtor := str(d["debtor"])
	if debtor == HALES:
		var n: Dictionary = Settlers.find(sim, str(d["creditor"]))
		if not n.is_empty():
			_regard(sim, n, "hales_paid", "The %s paid what they owed" % sim.household.plural())
	elif not bool(d.get("quiet", false)):  # a hired hand's week of hours (step 55) is no debt paid off
		sim.log_event("%s have paid what they owed (%s)." % [_cap(name_of(sim, debtor)), _amount_text(sim, str(d["good"]), float(d["amount"]))])


static func _amount_text(sim, good: String, amount: float) -> String:
	match good:
		"hours":
			return "%d hours of work" % roundi(amount)
		"food":
			return "%s of food" % sim.tok("kg", amount)
		"pigs":
			return "%d pig%s" % [roundi(amount), "" if roundi(amount) == 1 else "s"]
		"boar":
			return "a young boar"
		"firewood":
			return "%s of firewood" % sim.tok("kg", amount)
		"hay":
			return "%s of hay" % sim.tok("kg", amount)
	return "%s %s" % [str(amount), good]


## Of the hours a family owes the household, those a hand of theirs was taken on to work.
static func _hand_hours(sim, debtor: String) -> float:
	var t := 0.0
	for d in open_debts(sim, debtor):
		if str(d["debtor"]) == debtor and str(d["creditor"]) == HALES and str(d["good"]) == "hours" and str(d.get("hand", "")) != "":
			t += owed(d)
	return t


## Plans a neighbour's work for the Hales on days when they owe hours
## (after water, firewood and food; before their own building).
static func plan_neighbor_help(sim, n: Dictionary, add: Callable) -> void:
	var owe := hours_owed(sim, str(n["id"]), HALES)
	if owe <= 0.0 or sim.Sickness.shut(sim):
		return  # (nothing owed; or the household is keeping to itself, and work taken in waits: step 60)
	# They work off what they owe once their own cabin is up, or when it's nearly due.
	var cab: Dictionary = Settlers.cabin(n)
	var busy := not cab.is_empty() and str(cab.get("status", "")) != "complete"
	var soonest := 1 << 30
	for d in open_debts(sim, str(n["id"])):
		if str(d["debtor"]) == str(n["id"]) and str(d["good"]) == "hours":
			soonest = mini(soonest, int(d["due_no"]))
	if busy and soonest - today(sim) > 7:
		return
	var home: Dictionary = sim.find_building(sim.household.home)
	var p := WorldData.vec3(home.get("position", {}))
	var site := {"x": p.x + 4.0, "z": p.z + 4.0}
	var per := float(R(sim, "help_task_hours", 4))
	var kind := hales_work_kind(sim)
	var extra := {"skill": kind}
	var sd := _smoke_debt(sim, str(n["id"]))
	var smokehouse: Dictionary = sim.smokehouse()
	if not sd.is_empty() and not smokehouse.is_empty() and float(sim.food_lots.get("fresh_meat", 0.0)) > 5.0:
		kind = "smoke_meat"
		var sp := WorldData.vec3(smokehouse.get("position", {}))
		site = {"x": sp.x + 2.2, "z": sp.z}
		extra = {"skill": kind, "prefer_skill": kind}
	var what: String = str({"build": "building", "make_hay": "haying", "chop_firewood": "cutting firewood", "smoke_meat": "smoking meat"}.get(kind, ""))
	# Hours a hand was taken on to work (step 55: openings.gd) are that hand's own to work, nobody else's of the family.
	if owe - _hand_hours(sim, str(n["id"])) < 0.05:
		for d in open_debts(sim, str(n["id"])):
			if str(d["creditor"]) == HALES and str(d["good"]) == "hours" and str(d.get("hand", "")) != "":
				extra["only"] = str(d["hand"])
	var planned := 0.0
	for i in 2:
		if planned >= owe:
			break
		var h := minf(per, owe - planned)
		if not add.call("help_hales", h, 14, site, "Working for the %s: %s" % [sim.household.plural(), what], extra):
			break
		planned += h


# --- Each morning: debts that fall due, and requests ---------------------------------

static func day_start(sim) -> void:
	if sim.household.living().is_empty():
		# Nobody left at the Hales' to ask, or to answer for what they owed (step 45: the Pratts came asking for food
		# three weeks after the Hales had died).
		_debts_day(sim, true)
		return
	_debts_day(sim)
	_pay_pig_debts(sim)
	_maybe_young_boars(sim)
	look_in(sim)
	for n in sim.neighbors:
		if Settlers.living(n).is_empty():
			continue
		if str(n.get("kind", "")) == "trader":
			_maybe_raising_request(sim, n)  # Jonas restocks from Haldane; he only asks for hands at his raising
			continue
		_maybe_curing_offer(sim, n)
		_maybe_curing_work(sim, n)
		_maybe_food_request(sim, n)
		_maybe_firewood_request(sim, n)
		hay_market(sim, n)
		_maybe_hay_request(sim, n)
		_mingle(sim, n)
		_maybe_bull_service(sim, n)
		_maybe_cow_trade(sim, n)
		_maybe_raising_request(sim, n)


static func _debts_day(sim, hales_gone := false) -> void:
	var t := today(sim)
	var grace := int(R(sim, "debt_grace_days", 30))
	for d in open_debts(sim):
		var good := str(d["good"])
		var debtor := str(d["debtor"])
		if hales_gone and (debtor == HALES or str(d["creditor"]) == HALES):
			continue
		if t < int(d["due_no"]):
			continue
		if good != "hours":
			# Goods: pay what can be spared; the rest stays owed.
			var can := owed(d) if debtor == HALES else minf(owed(d), spare(sim, debtor, good))
			if debtor == HALES:
				can = minf(owed(d), has(sim, HALES, good))
			if can > 0.0:
				var moved := transfer(sim, debtor, str(d["creditor"]), good, can, "Repaying: %s" % str(d["why"]))
				d["paid"] = float(d["paid"]) + moved
				if owed(d) <= 0.01:
					_settle(sim, d)
					continue
		if t > int(d["due_no"]) + grace:
			d["status"] = "defaulted"
			d["defaulted_on"] = sim.clock.date_text()
			if debtor == HALES:
				var n: Dictionary = Settlers.find(sim, str(d["creditor"]))
				if not n.is_empty():
					_regard(sim, n, "hales_default", "The %s didn't pay what they owed" % sim.household.plural())
				sim.log_event("The %s couldn't pay the %s what they owed (%s)." % [sim.household.plural(), Settlers.plural(n) if not n.is_empty() else "?", _amount_text(sim, good, owed(d))])
			else:
				sim.log_event("%s haven't paid what they owe (%s). It's long overdue." % [_cap(name_of(sim, debtor)), _amount_text(sim, good, owed(d))])


static func _harvest_soon(sim, n: Dictionary, within: int) -> bool:
	# The next bed of theirs to ripen.
	var harvest: int = Settlers.next_harvest_day(sim, n)
	var t := today(sim)
	return harvest >= 0 and harvest - t <= within


static func _pending(sim, n: Dictionary, kind: String) -> bool:
	return sim.requests.any(func(r): return str(r["from"]) == str(n["id"]) and str(r["kind"]) == kind and str(r["status"]) == "pending")


static func _last_request_day(sim, n: Dictionary, kind: String) -> int:
	var last := -100000
	for r in sim.requests:
		if str(r["from"]) == str(n["id"]) and str(r["kind"]) == kind:
			last = maxi(last, int(r["day"]))
	return last


static func _maybe_food_request(sim, n: Dictionary) -> void:
	var q: Dictionary = R(sim, "requests", {}).get("food_short", {})
	var nid := str(n["id"])
	if days_of(sim, nid, "food") >= float(q.get("when_food_days_below", 10)):
		return
	if _pending(sim, n, "food_short") or today(sim) - _last_request_day(sim, n, "food_short") < int(q.get("cooldown_days", 30)):
		return
	if _harvest_soon(sim, n, int(q.get("no_ask_within_days_of_harvest", 7))):
		return
	var ask := minf(use_per_day(sim, nid, "food") * float(q.get("ask_days", 30)), float(q.get("max_kg", 200)))
	ask = minf(ask, room(sim, nid, "food"))
	ask = snappedf(ask, 5.0)
	var can := snappedf(minf(ask, spare(sim, HALES, "food")), 5.0)
	if can < float(q.get("min_spare_kg", 10)):
		return  # they can see the Hales have none to spare (step 45)
	var head: Dictionary = _head(n)
	var who := str(head.get("name", "Their head of household"))
	var t: String = sim.clock.date_text()
	var next_h: int = Settlers.next_harvest_day(sim, n)
	if next_h < 0:
		next_h = Settlers._day_no(sim.clock.year if sim.clock.month <= 9 else sim.clock.year + 1, 9, 30)
	var due_days := maxi(next_h - today(sim), 0) + int(q.get("repay_after_harvest_days", 14))
	var hours := ceilf(value_of(sim, "food", can) / float(R(sim, "values", {}).get("hours", 2.0)))
	var text := "%s comes up to the house. The %s are down to %s of food, about %d days, and their garden won't come in for weeks yet. He asks if the %s can spare %s." % [
		who, Settlers.plural(n), sim.tok("kg", has(sim, nid, "food")), floori(days_of(sim, nid, "food")), sim.household.plural(), sim.tok("kg", ask)]
	var options: Array = []
	if can >= float(q.get("min_spare_kg", 10)):
		if can < ask:
			text += " Keeping enough for yourselves, you could spare %s." % sim.tok("kg", can)
		options.append({"id": "lend", "label": "Lend %s" % sim.tok("kg", can), "detail": "They pay it back from their harvest, by %s." % _date_in(sim, due_days)})
		options.append({"id": "work", "label": "Trade %s for %d hours of their work" % [sim.tok("kg", can), int(hours)], "detail": "They come and work for you over the next weeks."})
		options.append({"id": "give", "label": "Give it", "detail": "%s, freely given." % sim.tok("kg", can)})
	else:
		text += " You haven't enough to spare without going short yourselves."
	options.append({"id": "decline", "label": "Decline", "detail": "They'll have to forage and hunt."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "food_short", "from": nid, "date": t, "day": today(sim),
		"title": "%s asks for food" % who, "text": text, "options": options, "status": "pending",
		"amount": can, "asked": ask, "hours": hours, "due_days": due_days}
	_ask(sim, req)


## Short of firewood in the cold months, after their own planning: they come and ask.
static func _maybe_firewood_request(sim, n: Dictionary) -> void:
	var q: Dictionary = R(sim, "requests", {}).get("firewood_short", {})
	var nid := str(n["id"])
	if not Settlers.month_in(sim, q.get("months", [11, 12, 1, 2, 3])):
		return
	if days_of(sim, nid, "firewood") >= float(q.get("when_days_below", 4)):
		return
	if _pending(sim, n, "firewood_short") or today(sim) - _last_request_day(sim, n, "firewood_short") < int(q.get("cooldown_days", 14)):
		return
	var ask := minf(use_per_day(sim, nid, "firewood") * float(q.get("ask_days", 14)), float(q.get("max_kg", 400)))
	ask = snappedf(minf(ask, room(sim, nid, "firewood")), 10.0)
	var can := snappedf(minf(ask, spare(sim, HALES, "firewood")), 10.0)
	if can < float(q.get("min_spare_kg", 20)):
		return  # they can see the Hales have none to spare (step 45)
	var who := str(_head(n).get("name", "Their head of household"))
	var hours := ceilf(value_of(sim, "firewood", can) / float(R(sim, "values", {}).get("hours", 2.0)))
	var due_days := int(q.get("repay_days", 40))
	var text := "%s comes up to the house. The %s are down to %s of firewood, about %d days, and it's cold. They cut what they could in the autumn, but it hasn't been enough. He asks if the %s can spare %s." % [
		who, Settlers.plural(n), sim.tok("kg", has(sim, nid, "firewood")), floori(days_of(sim, nid, "firewood")), sim.household.plural(), sim.tok("kg", ask)]
	var options: Array = []
	if can >= float(q.get("min_spare_kg", 20)):
		if can < ask:
			text += " Keeping enough for yourselves, you could spare %s." % sim.tok("kg", can)
		options.append({"id": "lend", "label": "Lend %s" % sim.tok("kg", can), "detail": "They cut it back for you by %s." % _date_in(sim, due_days)})
		options.append({"id": "work", "label": "Trade %s for %d hours of their work" % [sim.tok("kg", can), int(hours)], "detail": "They come and work for you over the next weeks."})
		options.append({"id": "give", "label": "Give it", "detail": "%s, freely given." % sim.tok("kg", can)})
	else:
		text += " You haven't enough to spare without going cold yourselves."
	options.append({"id": "decline", "label": "Decline", "detail": "They'll have to cut green wood in the snow."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "firewood_short", "from": nid, "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s asks for firewood" % who, "text": text, "options": options, "status": "pending",
		"amount": can, "asked": ask, "hours": hours, "due_days": due_days}
	_ask(sim, req)


## Once the haying window has closed, a family whose stack won't see its cattle to the grass
## asks the Hales for the shortfall (step 28; owner, 29 Nov).
## A family short of hay for the winter looks for it in the valley before it comes to the Hales (step 48; the owner,
## 3 Dec: "All options. Why these folks wouldn't be working with hay in the 1820's with animals just seems weird.
## They aren't stupid."): first a family with hay to spare, the nearest first, who sells it for coin or lends it
## against next summer's cutting; then Reed's stack, for coin or on his book. Once a week. Returns the kg found.
static func hay_market(sim, n: Dictionary) -> float:
	if sim.Cattle.herd(n).is_empty() or str(n.get("kind", "")) == "trader":
		return 0.0
	var q: Dictionary = R(sim, "requests", {}).get("hay_short", {})
	var cm: Dictionary = sim.Cattle.C(sim).get("market", {})
	var m: int = sim.clock.month
	var d: int = sim.clock.day
	var after := m > int(q.get("from_month", 9)) or (m == int(q.get("from_month", 9)) and d >= int(q.get("from_day", 16)))
	if not (after or m <= int(q.get("to_month", 3))):
		return 0.0
	var nid := str(n["id"])
	var need: float = sim.Cattle.winter_take(sim, n)
	var short := need - has(sim, nid, "hay")
	if need <= 0.0 or short < need * float(q.get("short_share", 0.08)):
		return 0.0
	var t := today(sim)
	if t - int(n.get("hay_sought_no", -9999)) < int(cm.get("look_every_days", 7)):
		return 0.0
	n["hay_sought_no"] = t
	var want := snappedf(short * 1.05, 50.0)
	var min_lot := float(cm.get("min_lot_kg", 100))
	var got := 0.0
	# 1. A family with hay to spare, the nearest first.
	var here := WorldData.vec3(sim.find_any_building(str(n.get("home", n.get("lodging", "")))).get("position", n.get("site", {})))
	var others: Array = []
	for o in sim.neighbors:
		if str(o["id"]) == nid or o.has("left") or str(o.get("kind", "")) == "trader" or Settlers.living(o).is_empty() or sim.Cattle.herd(o).is_empty():
			continue
		var op := WorldData.vec3(sim.find_any_building(str(o.get("home", o.get("lodging", "")))).get("position", o.get("site", {})))
		others.append([Vector2(op.x - here.x, op.z - here.z).length(), str(o["id"]), o])
	others.sort()
	for e in others:
		if want - got < min_lot:
			break
		var o: Dictionary = e[2]
		var oid := str(o["id"])
		var can := floorf(minf(minf(want - got, spare(sim, oid, "hay")), room(sim, nid, "hay")) / 50.0) * 50.0
		if can < min_lot:
			continue
		var moved := transfer(sim, oid, nid, "hay", can, "Hay from the %s" % Settlers.plural(o))
		if moved <= 0.0:
			continue
		sim.Learning.add_tie(sim, n, o, float(sim.Learning.LA(sim).get("tie_per_deal", 3.0)))  # dealing together (step 50)
		var cents: int = sim.Trader.hay_buy_cents(sim, moved)
		if int(n["stock"].get("coin", 0)) >= cents:
			n["stock"]["coin"] = int(n["stock"]["coin"]) - cents
			o["stock"]["coin"] = int(o["stock"].get("coin", 0)) + cents
			sim.log_event("The %s bought %s of hay from the %s for %s." % [Settlers.plural(n), sim.tok("kg", moved), Settlers.plural(o), sim.Money.dollars(cents)])
			(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought %s of hay from the %s" % [sim.tok("kg", moved), Settlers.plural(o)]})
			(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Sold the %s %s of hay" % [Settlers.plural(n), sim.tok("kg", moved)]})
		else:
			var due: Array = cm.get("lend_due", [9, 20])
			add_debt(sim, nid, oid, "hay", moved, _days_to(sim, int(due[0]), int(due[1])), "Hay lent by the %s" % Settlers.plural(o))
			sim.log_event("The %s lent the %s %s of hay, to be paid back from next summer's cutting." % [Settlers.plural(o), Settlers.plural(n), sim.tok("kg", moved)])
			(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "The %s lent them %s of hay" % [Settlers.plural(o), sim.tok("kg", moved)]})
			(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Lent the %s %s of hay" % [Settlers.plural(n), sim.tok("kg", moved)]})
		got += moved
	# 2. Reed's stack.
	if want - got >= min_lot:
		got += sim.Trader.sell_hay_to(sim, n, want - got)
	return got


static func _maybe_hay_request(sim, n: Dictionary) -> void:
	var q: Dictionary = R(sim, "requests", {}).get("hay_short", {})
	var nid := str(n["id"])
	if sim.Cattle.herd(n).is_empty():
		return
	var m: int = sim.clock.month
	var d: int = sim.clock.day
	var after := m > int(q.get("from_month", 9)) or (m == int(q.get("from_month", 9)) and d >= int(q.get("from_day", 16)))
	if not (after or m <= int(q.get("to_month", 3))):
		return
	var need: float = sim.Cattle.winter_take(sim, n)
	var have := has(sim, nid, "hay")
	var short := need - have
	if need <= 0.0 or short < need * float(q.get("short_share", 0.08)):
		return
	if _pending(sim, n, "hay_short") or today(sim) - _last_request_day(sim, n, "hay_short") < int(q.get("cooldown_days", 30)):
		return
	var ask := snappedf(short * 1.05, 50.0)
	var can := floorf(minf(ask, spare(sim, HALES, "hay")) / 50.0) * 50.0
	if can < float(q.get("min_spare_kg", 100)):
		return  # they can see the Hales have none to spare (step 45)
	var who := str(_head(n).get("name", "Their head of household"))
	var hours := ceilf(value_of(sim, "hay", can) / float(R(sim, "values", {}).get("hours", 2.0)))
	var repay := _days_to(sim, int(q.get("repay_month", 9)), int(q.get("repay_day", 20)))
	var text := "%s comes up to the house. The %s have %s of hay in the stack, and their cattle need about %s to see them to the grass, %d days. They cut what they could, but it isn't enough. He asks if the %s can spare %s." % [
		who, Settlers.plural(n), sim.tok("kg", have), sim.tok("kg", need), sim.hay_days_ahead(), sim.household.plural(), sim.tok("kg", ask)]
	var options: Array = []
	if can >= float(q.get("min_spare_kg", 100)):
		if can < ask:
			text += " Keeping enough for your own animals, you could spare %s." % sim.tok("kg", can)
		options.append({"id": "lend", "label": "Lend %s" % sim.tok("kg", can), "detail": "They pay it back from next summer's cutting, by %s." % _date_in(sim, repay)})
		options.append({"id": "work", "label": "Trade %s for %d hours of their work" % [sim.tok("kg", can), int(hours)], "detail": "They come and work for you over the coming weeks."})
		options.append({"id": "give", "label": "Give it", "detail": "%s, freely given." % sim.tok("kg", can)})
	else:
		text += " You haven't hay to spare without your own animals going short."
	options.append({"id": "decline", "label": "Decline", "detail": "They'll cut browse, and their cattle will lose condition."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "hay_short", "from": nid, "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s asks for hay" % who, "text": text, "options": options, "status": "pending",
		"amount": can, "asked": ask, "hours": hours, "due_days": repay}
	_ask(sim, req)


## Days from today to the next given month and day (at least 30 days off).
static func _days_to(sim, month: int, day: int) -> int:
	var t := today(sim)
	var y: int = sim.clock.year
	var no := Settlers._day_no(y, month, day)
	while no - t < 30:
		y += 1
		no = Settlers._day_no(y, month, day)
	return no - t


# --- The third family's cattle (owner, 29 Nov) -------------------------------------
## A bull for Bessie when she's open (whether or not Clark came), and a cow if the Hales
## have none: offered by a family that has them, while it thinks well enough of the Hales.

static func _cattle(n: Dictionary, role: String) -> Array:
	return (n.get("animals", []) as Array).filter(func(a): return str(a.get("species", "")) == "cow" and bool(a.get("alive", true)) and str(a.get("role", "")) == role)


static func _hales_open_cow(sim, min_days: int) -> Dictionary:
	for a in sim.living_animals("cow"):
		if str(a.get("sex", "female")) != "female" or str(a.get("role", "")) == "calf" or a.has("in_calf"):
			continue
		var cv: Dictionary = a.get("calved", {})
		if not cv.is_empty():
			var since := today(sim) - Settlers._day_no(int(cv.get("year", 1800)), int(cv.get("month", 1)), int(cv.get("day", 1)))
			if since < min_days:
				continue
		return a
	return {}


## A lodging family's cattle run with the Hales' (owner, 30 Nov): an open cow may be bred by their bull, unasked.
static func _mingle(sim, n: Dictionary) -> void:
	if str(n.get("lodging", "")) == "" or str(n.get("home", "")) != "":
		return
	var q: Dictionary = Settlers.data(sim).get("cattle_trade", {}).get("mingle", {})
	var min_days := roundi(float(q.get("bull_min_age_years", 1.25)) * 365.25)
	var bulls := _cattle(n, "bull").filter(func(b): return today(sim) - Settlers._day_no(int(b["born"]["year"]), int(b["born"]["month"]), int(b["born"]["day"])) >= min_days)
	if bulls.is_empty():
		return
	var cow := _hales_open_cow(sim, int(q.get("min_days_after_calving", 60)))
	if cow.is_empty():
		return
	var rng: RandomNumberGenerator = sim.Roads.Traffic._rng(sim)
	if rng.randf() >= float(q.get("chance_per_day", 0.05)):
		return
	var bull: Dictionary = bulls[0]
	var gest := int(sim.species_rules("cow").get("lactation", {}).get("gestation_days", 283))
	var by := "the %s' bull, %s" % [Settlers.plural(n), str(bull.get("name", ""))]
	cow["in_calf"] = {"bred_no": today(sim), "due_no": today(sim) + gest, "by": by, "noted": false}
	(cow["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bred by %s, running with the herd while the %s lodged" % [by, Settlers.plural(n)]})
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s ran with the %s' cattle and bred %s" % [str(bull.get("name", "Their bull")), sim.household.plural(), str(cow.get("name", "their cow"))]})
	sim.log_event("The %s' bull, %s, running with the %s' herd, has bred %s. She should calve next year." % [Settlers.plural(n), str(bull.get("name", "")), sim.household.plural(), str(cow.get("name", "the cow"))])


static func _maybe_bull_service(sim, n: Dictionary) -> void:
	var q: Dictionary = Settlers.data(sim).get("cattle_trade", {}).get("service", {})
	if _cattle(n, "bull").is_empty() or today(sim) - int(n.get("arrived_no", 0)) < 3:
		return
	if regard(n) < float(q.get("min_regard", -15)):
		return
	if _pending(sim, n, "bull_service") or today(sim) - _last_request_day(sim, n, "bull_service") < int(q.get("decline_cooldown_days", 60)):
		return
	var cow := _hales_open_cow(sim, int(q.get("min_days_after_calving", 60)))
	if cow.is_empty():
		return
	var bull: Dictionary = _cattle(n, "bull")[0]
	var who := str(_head(n).get("name", "Their head of household"))
	var hours := float(q.get("hours", 6))
	var kg := float(q.get("food_kg", 12))
	var text := "%s has seen that %s isn't in calf. He offers to put her to their bull, %s, so she calves next year and gives milk again." % [who, str(cow.get("name", "your cow")), str(bull.get("name", "their bull"))]
	var options: Array = [{"id": "work", "label": "For %d hours of work" % int(hours), "detail": "The %s owe them the hours over the next weeks." % sim.household.plural()}]
	if spare(sim, HALES, "food") >= kg:
		options.append({"id": "food", "label": "For %s of food" % sim.tok("kg", kg), "detail": "Paid now."})
	options.append({"id": "decline", "label": "Not now", "detail": "No calf next year. He may ask again."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "bull_service", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s offers their bull" % who, "text": text, "options": options, "status": "pending", "cow": str(cow["id"]), "bull": str(bull["id"]), "hours": hours, "food_kg": kg}
	_ask(sim, req)


static func _maybe_cow_trade(sim, n: Dictionary) -> void:
	var q: Dictionary = Settlers.data(sim).get("cattle_trade", {}).get("cow", {})
	var cows := _cattle(n, "milk")
	if cows.size() < 2 or today(sim) - int(n.get("arrived_no", 0)) < 3:
		return
	if sim.living_animals("cow").any(func(a): return str(a.get("sex", "female")) == "female" and str(a.get("role", "")) != "calf"):
		return
	if regard(n) < float(q.get("min_regard", -15)):
		return
	if _pending(sim, n, "cow_trade") or today(sim) - _last_request_day(sim, n, "cow_trade") < int(q.get("decline_cooldown_days", 90)):
		return
	var cow: Dictionary = cows[cows.size() - 1]
	var who := str(_head(n).get("name", "Their head of household"))
	var hours := float(q.get("hours", 40))
	var kg := float(q.get("food_kg", 120))
	var text := "%s knows the %s have no milk cow. They could part with %s, a young cow in milk." % [who, sim.household.plural(), str(cow.get("name", "a cow"))]
	var options: Array = [{"id": "work", "label": "For %d hours of work" % int(hours), "detail": "Owed over the next two months."}]
	if spare(sim, HALES, "food") >= kg:
		options.append({"id": "food", "label": "For %s of food" % sim.tok("kg", kg), "detail": "Paid now."})
	options.append({"id": "decline", "label": "Not now", "detail": "No milk. He may offer again."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "cow_trade", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s offers a cow" % who, "text": text, "options": options, "status": "pending", "cow": str(cow["id"]), "hours": hours, "food_kg": kg}
	_ask(sim, req)


static func _answer_cattle(sim, n: Dictionary, req: Dictionary, option_id: String) -> void:
	var nid := str(n["id"])
	var who := Settlers.plural(n)
	var q: Dictionary = Settlers.data(sim).get("cattle_trade", {})
	if option_id == "decline":
		sim.log_event("The %s said no to the %s' %s, for now." % [sim.household.plural(), who, "bull" if str(req["kind"]) == "bull_service" else "cow"])
		return
	if option_id == "food":
		transfer(sim, HALES, nid, "food", float(req.get("food_kg", 0.0)), "%s, paid in food" % str(req["title"]))
	else:
		var due := int((q.get("cow", {}) as Dictionary).get("hours_due_days", 60)) if str(req["kind"]) == "cow_trade" else int(R(sim, "hours_due_days", 21))
		add_debt(sim, HALES, nid, "hours", float(req.get("hours", 0.0)), due, "%s" % ("their bull for our cow" if str(req["kind"]) == "bull_service" else "a cow from the %s" % who))
	_regard(sim, n, "trade", "A fair trade with the %s: %s" % [sim.household.plural(), "our bull's service" if str(req["kind"]) == "bull_service" else "one of our cows"])
	if str(req["kind"]) == "bull_service":
		var cow: Dictionary = {}
		for a in sim.living_animals("cow"):
			if str(a["id"]) == str(req.get("cow", "")):
				cow = a
		var bull_name := "the %s' bull" % who
		for b in _cattle(n, "bull"):
			bull_name = "the %s' bull, %s" % [who, str(b.get("name", ""))]
		if not cow.is_empty():
			var gest := int(sim.species_rules("cow").get("lactation", {}).get("gestation_days", 283))
			cow["in_calf"] = {"bred_no": today(sim), "due_no": today(sim) + gest, "by": bull_name, "noted": false}
	else:
		var moved: Dictionary = {}
		for a in n.get("animals", []):
			if str(a["id"]) == str(req.get("cow", "")):
				moved = a
		if not moved.is_empty():
			(n["animals"] as Array).erase(moved)
			moved.erase("owner")
			moved["id"] = "animal_%s" % str(moved["id"]).get_slice("_", 2) + "_" + str(moved["id"]).get_slice("_", 3)
			moved["role"] = "milk"
			moved["milk_factor"] = 1.0
			(moved["history"] as Array).append({"date": sim.clock.date_text(), "event": "Came to the %s from the %s" % [sim.household.plural(), who]})
			sim.ensure_animal_defaults(moved)
			sim.household.animals.append(moved)
			sim.log_event("%s, a cow from the %s, is the %s' now." % [str(moved.get("name", "The cow")), who, sim.household.plural()])
			sim.world_changed.emit()


static func _maybe_raising_request(sim, n: Dictionary) -> void:
	var cab: Dictionary = Settlers.cabin(n)
	if cab.is_empty() or str(cab.get("status", "")) == "complete" or bool(n.get("asked_raising", false)):
		return
	if int(sim.build_phase(cab).get("needs_crew", 1)) <= 1:
		return
	if not Settlers.party_of(sim, n).is_empty():
		return  # families who came together raise each other's cabins first (owner, 1 Dec)
	n["asked_raising"] = true
	var q: Dictionary = R(sim, "requests", {}).get("raising_help", {})
	var hours := float(q.get("hours", 16))
	var back := float(q.get("return_hours", 16))
	var who := str(_head(n).get("name", "Their head of household"))
	var text := "%s has the walls of their cabin up to the height where the heavy logs go on. A raising goes faster and safer with more hands. He asks if someone from the %s can come and help for a couple of days." % [who, sim.household.plural()]
	if str(n.get("kind", "")) == "trader":
		text = "Jonas Reed has the walls of his trading post up to the height where the heavy logs go on, and he's on his own. He asks if someone from the %s can come and help for a couple of days." % sim.household.plural()
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "raising_help", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": ("A raising at Jonas Reed's trading post" if str(n.get("kind", "")) == "trader" else "A cabin raising at the %s'" % Settlers.plural(n)), "text": text, "status": "pending", "hours": hours, "return_hours": back,
		"options": [
			{"id": "trade", "label": "Send help, %d hours; they help you back" % int(hours), "detail": "They owe you %d hours of work, at haying or building." % int(back)},
			{"id": "give", "label": "Send help as good neighbors", "detail": "%d hours of your work, nothing asked in return." % int(hours)},
			{"id": "decline", "label": "Decline", "detail": "They raise it on their own."}]}
	_ask(sim, req)


## Fresh pork the Hales have no room to keep goes to the neighbours, as it did at butchering time: nearest first,
## each taking what they can store. It's remembered kindly (step 45). Returns {"kg", "to"}.
static func share_meat(sim, kg: float, what := "pork") -> Dictionary:
	var given := 0.0
	var names: Array[String] = []
	for n in _neighbors_nearest(sim):
		if kg - given < 0.5:
			break
		var amt := minf(kg - given, room(sim, str(n["id"]), "food"))
		if amt < 0.5:
			continue
		_put(sim, str(n["id"]), "food", amt)
		_record(sim, HALES, str(n["id"]), {"food": snappedf(amt, 0.1)}, "Fresh %s from the %s" % [what, sim.household.plural()], {"fresh_meat": snappedf(amt, 0.01)})
		_regard(sim, n, minf(value_of(sim, "food", amt) / 10.0 * float(R(sim, "regard", {}).get("gift_per_10_value", 1.5)), float(R(sim, "regard", {}).get("gift_max", 12))),
			"The %s shared their %s with us" % [sim.household.plural(), what])
		given += amt
		names.append(Settlers.plural(n))
	var to := ""
	for i in names.size():
		to += ("" if i == 0 else (" and " if i == names.size() - 1 else ", ")) + "the " + names[i]
	return {"kg": given, "to": to}


## Families on their own land, nearest the Hales' house first (not the trader).
static func _neighbors_nearest(sim) -> Array:
	var home: Vector3 = WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var list: Array = []
	for n in sim.neighbors:
		if Settlers.living(n).is_empty() or str(n.get("kind", "")) == "trader":
			continue
		var b: Dictionary = sim.find_any_building(str(n.get("home", n.get("lodging", ""))))
		var p: Vector3 = WorldData.vec3(b.get("position", {})) if not b.is_empty() else home + Vector3(1000, 0, 0)
		list.append([Vector2(p.x - home.x, p.z - home.z).length(), str(n["id"]), n])
	list.sort()
	return list.map(func(e): return e[2])


## Neighbours look in on the Hales when they're in want (step 45). Each morning, if the Hales' water barrel or food
## store is empty, the nearest family on speaking terms that can spare some brings it: two days' water or three
## days' food for the family (exchange.json, look_in). A gift, remembered by the Hales' side of the ledger.
static func look_in(sim) -> void:
	var q: Dictionary = R(sim, "look_in", {})
	for good in ["water", "food"]:
		if not sim.shortages.get(good, false):
			continue
		var want: float = sim.family_use(good) * float(q.get(good + "_days", 2.0 if good == "water" else 3.0))
		for n in _neighbors_nearest(sim):
			if regard(n) < float(q.get("min_regard", -20)):
				continue
			var nid := str(n["id"])
			# Water they can fetch again within the day, so they keep only a day's worth back; food, their usual reserve.
			var can := maxf(has(sim, nid, "water") - use_per_day(sim, nid, "water"), 0.0) if good == "water" else spare(sim, nid, good)
			var amt := minf(minf(want, can), room(sim, HALES, good))
			if amt < want * 0.25:
				continue
			if good == "water":
				sim._mix_water(amt, 0.0)
			var moved := transfer(sim, nid, HALES, good, amt, "Brought over when the %s were out of %s" % [sim.household.plural(), good])
			if moved > 0.0:
				var who := str(_head(n).get("name", "A neighbour"))
				sim.log_event("%s came over with %s of %s: the %s' %s." % [who, sim.tok("L" if good == "water" else "kg", moved), good, sim.household.plural(),
					"barrel was empty" if good == "water" else "food was gone"])
				break


static func _head(n: Dictionary) -> Dictionary:
	for m in Settlers.living(n):
		return m
	return {}


static func _ask(sim, req: Dictionary) -> void:
	if sim.household.living().is_empty():
		return  # nobody left at the Hales' to ask (step 45)
	sim.requests.append(req)
	sim.log_event("%s" % str(req["title"]))
	sim.request_made.emit(req)


## The player's answer to a request.
static func answer(sim, request_id: String, option_id: String) -> bool:
	var req: Dictionary = {}
	for r in sim.requests:
		if str(r["id"]) == request_id:
			req = r
	if req.is_empty() or str(req["status"]) != "pending":
		return false
	var offered: Array = (req.get("options", []) as Array).map(func(o): return str(o.get("id", "")))
	if not offered.is_empty() and not offered.has(option_id):
		return false  # only one of the answers offered (a "decline" where none was offered laid out a township "by decline")
	if str(req["kind"]) == "young_boars":
		_answer_young_boars(sim, req, option_id)
		return true
	if str(req["kind"]) == "carry_on":
		sim.Succession.answer(sim, req, option_id)
		return true
	if str(req["kind"]).begins_with("visit_"):
		sim.Visitors.answer(sim, req, option_id)
		return true
	if str(req["kind"]).begins_with("road_"):
		sim.Roads.answer(sim, req, option_id)
		return true
	if str(req["kind"]).begins_with("land_"):
		sim.Land.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "trader_spot":
		sim.Trader.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "store_raising":
		sim.Trader.answer_store(sim, req, option_id)
		return true
	if str(req["kind"]) in ["township_plan", "irrigation_talk"]:
		sim.Township.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "clark_returns":
		sim.Drover.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "clark_heifer":
		sim.Drover.answer_heifer(sim, req, option_id)
		return true
	if str(req["kind"]) == "school_raising":
		sim.School.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "hay_sale_first":
		sim.Money.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "work_offer":
		sim.Learning.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "lease_lodging":
		sim.Property.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "summer_pasture":
		sim.Pasture.answer(sim, req, option_id)
		return true
	if str(req["kind"]) == "meadows_below":
		sim.Meadows.answer(sim, req, option_id)  # whose the meadows below are to be: the household's voice, or its word (step 63)
		return true
	if str(req["kind"]) == "opening":
		sim.Director.answer(sim, req, option_id)  # a path the director brought forward (step 55)
		return true
	if str(req["kind"]) in sim.Sickness.ASKS:
		sim.Sickness.answer(sim, req, option_id)  # keeping to ourselves, or sending a watcher (step 60)
		return true
	var n: Dictionary = Settlers.find(sim, str(req["from"]))
	if n.is_empty():
		return false
	var nid := str(n["id"])
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var who := Settlers.plural(n)
	match str(req["kind"]):
		"food_short":
			var amt := float(req.get("amount", 0.0))
			match option_id:
				"lend":
					var moved := transfer(sim, HALES, nid, "food", amt, "A loan of food to the %s" % who)
					add_debt(sim, nid, HALES, "food", moved, int(req.get("due_days", 30)), "food lent on %s" % sim.clock.date_text())
					_regard(sim, n, "loan", "The %s lent us food when we were short" % sim.household.plural())
					sim.log_event("The %s lent the %s %s of food, to be repaid after the harvest." % [sim.household.plural(), who, sim.tok("kg", moved)])
				"work":
					var moved2 := transfer(sim, HALES, nid, "food", amt, "Food for work, to the %s" % who)
					var h := ceilf(value_of(sim, "food", moved2) / float(R(sim, "values", {}).get("hours", 2.0)))
					add_debt(sim, nid, HALES, "hours", h, int(R(sim, "hours_due_days", 21)) + 14, "work owed for food")
					_regard(sim, n, "trade", "A fair trade with the %s: food for work" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of food for %d hours of work." % [sim.household.plural(), who, sim.tok("kg", moved2), int(h)])
				"give":
					var moved3 := transfer(sim, HALES, nid, "food", amt, "A gift of food to the %s" % who)
					_regard(sim, n, minf(value_of(sim, "food", moved3) / 10.0 * float(R(sim, "regard", {}).get("gift_per_10_value", 1.5)), float(R(sim, "regard", {}).get("gift_max", 12))), "The %s gave us food when we were short" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of food." % [sim.household.plural(), who, sim.tok("kg", moved3)])
				_:
					_regard(sim, n, "declined_when_short", "The %s wouldn't help when we were short of food" % sim.household.plural())
					sim.log_event("The %s turned down the %s' request for food." % [sim.household.plural(), who])
		"firewood_short":
			var fw := float(req.get("amount", 0.0))
			match option_id:
				"lend":
					var mv := transfer(sim, HALES, nid, "firewood", fw, "A loan of firewood to the %s" % who)
					add_debt(sim, nid, HALES, "firewood", mv, int(req.get("due_days", 40)), "firewood lent on %s" % sim.clock.date_text())
					_regard(sim, n, "loan", "The %s lent us firewood when we were cold" % sim.household.plural())
					sim.log_event("The %s lent the %s %s of firewood." % [sim.household.plural(), who, sim.tok("kg", mv)])
				"work":
					var mv2 := transfer(sim, HALES, nid, "firewood", fw, "Firewood for work, to the %s" % who)
					var h2 := ceilf(value_of(sim, "firewood", mv2) / float(R(sim, "values", {}).get("hours", 2.0)))
					add_debt(sim, nid, HALES, "hours", h2, int(R(sim, "hours_due_days", 21)) + 14, "work owed for firewood")
					_regard(sim, n, "trade", "A fair trade with the %s: firewood for work" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of firewood for %d hours of work." % [sim.household.plural(), who, sim.tok("kg", mv2), int(h2)])
				"give":
					var mv3 := transfer(sim, HALES, nid, "firewood", fw, "A gift of firewood to the %s" % who)
					_regard(sim, n, minf(value_of(sim, "firewood", mv3) / 10.0 * float(R(sim, "regard", {}).get("gift_per_10_value", 1.5)), float(R(sim, "regard", {}).get("gift_max", 12))), "The %s gave us firewood when we were cold" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of firewood." % [sim.household.plural(), who, sim.tok("kg", mv3)])
				_:
					_regard(sim, n, "declined_when_short", "The %s wouldn't help when we were cold" % sim.household.plural())
					sim.log_event("The %s turned down the %s' request for firewood." % [sim.household.plural(), who])
		"hay_short":
			var hy := float(req.get("amount", 0.0))
			var hay_opt := option_id
			if option_id in ["lend", "work", "give"]:
				# No more than is spare now: the offer was reckoned when they asked, and others may have asked the same
				# day (step 53: seven families on 16 September 1827, each offered the whole spare, and lent it all).
				var now_spare := floorf(spare(sim, HALES, "hay") / 50.0) * 50.0
				if now_spare < hy:
					hy = now_spare
				if hy < float(R(sim, "requests", {}).get("hay_short", {}).get("min_spare_kg", 100)):
					sim.log_event("The %s have no hay left to spare: what they could spare has gone to others. They couldn't help the %s." % [sim.household.plural(), who])
					hay_opt = "none_left"
			match hay_opt:
				"lend":
					var hv := transfer(sim, HALES, nid, "hay", hy, "A loan of hay to the %s" % who)
					add_debt(sim, nid, HALES, "hay", hv, int(req.get("due_days", 300)), "hay lent on %s" % sim.clock.date_text())
					_regard(sim, n, "loan", "The %s lent us hay for the cattle" % sim.household.plural())
					sim.log_event("The %s lent the %s %s of hay, to be paid back from next summer's cutting." % [sim.household.plural(), who, sim.tok("kg", hv)])
				"work":
					var hv2 := transfer(sim, HALES, nid, "hay", hy, "Hay for work, to the %s" % who)
					var hh := ceilf(value_of(sim, "hay", hv2) / float(R(sim, "values", {}).get("hours", 2.0)))
					add_debt(sim, nid, HALES, "hours", hh, int(R(sim, "hours_due_days", 21)) + 30, "work owed for hay")
					_regard(sim, n, "trade", "A fair trade with the %s: hay for work" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of hay for %d hours of work." % [sim.household.plural(), who, sim.tok("kg", hv2), int(hh)])
				"give":
					var hv3 := transfer(sim, HALES, nid, "hay", hy, "A gift of hay to the %s" % who)
					_regard(sim, n, minf(value_of(sim, "hay", hv3) / 10.0 * float(R(sim, "regard", {}).get("gift_per_10_value", 1.5)), float(R(sim, "regard", {}).get("gift_max", 12))), "The %s gave us hay for the cattle" % sim.household.plural())
					sim.log_event("The %s gave the %s %s of hay." % [sim.household.plural(), who, sim.tok("kg", hv3)])
				"none_left":
					pass  # (they can see the stack: no hard feelings)
				_:
					if hy >= float(R(sim, "requests", {}).get("hay_short", {}).get("min_spare_kg", 100)):
						_regard(sim, n, "declined_when_short", "The %s wouldn't spare hay for our cattle" % sim.household.plural())
					sim.log_event("The %s couldn't help the %s with hay." % [sim.household.plural(), who])
		"bull_service", "cow_trade":
			_answer_cattle(sim, n, req, option_id)
		"curing_offer":
			_answer_curing(sim, n, req, option_id)
		"curing_work":
			_answer_curing_work(sim, n, req, option_id)
		"raising_help":
			match option_id:
				"trade":
					queue_hales_help(sim, n, float(req["hours"]), "raising")
					add_debt(sim, nid, HALES, "hours", float(req["return_hours"]), int(R(sim, "hours_due_days", 21)) + 21, "help at their cabin raising")
					_regard(sim, n, "help_paid", "The %s came to our raising" % sim.household.plural())
				"give":
					queue_hales_help(sim, n, float(req["hours"]), "raising")
					_regard(sim, n, "help_given", "The %s came to our raising and asked nothing for it" % sim.household.plural())
				_:
					_regard(sim, n, "declined_help", "The %s wouldn't come to our raising" % sim.household.plural())
	(n.get("history", []) as Array).append({"date": sim.clock.date_text(), "event": "%s: %s" % [str(req["title"]), _option_label(req, option_id)]})
	witness(sim, n, _way_of(str(req["kind"]), option_id), _option_label(req, option_id))
	sim.changed.emit()
	sim.world_changed.emit()
	return true


static func _option_label(req: Dictionary, option_id: String) -> String:
	for o in req.get("options", []):
		if str(o["id"]) == option_id:
			return str(o["label"])
	return option_id


# --- Deals the player proposes ----------------------------------------------------

## A neighbour's view of a deal. give/get are from the Hales' side:
## {"food": kg, "firewood": kg, "hours": h}. Returns {ok, reason, value_in, value_out}.
static func judge(sim, nid: String, give: Dictionary, get_: Dictionary) -> Dictionary:
	var n: Dictionary = Settlers.find(sim, nid)
	if n.is_empty():
		return {"ok": false, "reason": "There's no one there."}
	var short_days: Dictionary = R(sim, "short_days", {})
	var mult := float(R(sim, "short_multiplier", 1.6))
	var v_in := 0.0   # what they receive, as they value it
	var v_out := 0.0  # what they give up
	for good in ["food", "firewood", "hay", "hours"]:
		var g := float(give.get(good, 0.0))
		var t := float(get_.get(good, 0.0))
		var m := 1.0
		if good == "hay":
			# Hay is worth more to a family whose stack won't see the cattle through.
			if sim.Cattle.herd(Settlers.find(sim, nid)).is_empty():
				m = 0.0 if g > 0.0 else 1.0
			elif has(sim, nid, good) < use_per_day(sim, nid, good) * sim.hay_days_ahead():
				m = mult
		elif good != "hours" and days_of(sim, nid, good) < float(short_days.get(good, 7)):
			m = mult
		if good == "hours":
			# Work is worth more to them while their cabin is going up.
			var cab: Dictionary = Settlers.cabin(n)
			m = 1.3 if not cab.is_empty() and str(cab.get("status", "")) != "complete" else 0.8
		v_in += value_of(sim, good, g) * m
		v_out += value_of(sim, good, t) * (m if good == "hours" else 1.0)
		if good != "hours" and t > spare(sim, nid, good) + 0.01:
			return {"ok": false, "reason": "They can't spare %s; they'd go short themselves." % _amount_text(sim, good, t), "value_in": v_in, "value_out": v_out}
		if good != "hours" and g > has(sim, HALES, good) + 0.01:
			return {"ok": false, "reason": "You haven't %s to give." % _amount_text(sim, good, g), "value_in": v_in, "value_out": v_out}
		if good != "hours" and g > room(sim, nid, good) + 0.01:
			return {"ok": false, "reason": "They haven't room to store %s." % _amount_text(sim, good, g), "value_in": v_in, "value_out": v_out}
	if float(get_.get("hours", 0.0)) + hours_owed(sim, nid, HALES) > float(R(sim, "max_hours_owed", 48)):
		return {"ok": false, "reason": "They can't promise that much work; they already owe %d hours." % roundi(hours_owed(sim, nid, HALES)), "value_in": v_in, "value_out": v_out}
	if v_out <= 0.0 and v_in <= 0.0:
		return {"ok": false, "reason": "Nothing to trade.", "value_in": 0.0, "value_out": 0.0}
	if v_out <= 0.0:
		return {"ok": true, "reason": "A gift. They're grateful.", "value_in": v_in, "value_out": 0.0}
	var margin := float(R(sim, "accept_margin", 0.95)) - regard(n) * float(R(sim, "regard_margin_per_point", 0.0025))
	if v_in >= v_out * margin:
		return {"ok": true, "reason": "They think it's fair." if v_in < v_out * 1.25 else "They think it's generous.", "value_in": v_in, "value_out": v_out}
	return {"ok": false, "reason": "They don't think it's fair: what they'd give is worth more to them than what they'd get.", "value_in": v_in, "value_out": v_out}


## Proposes a deal; if they accept, goods move now and work becomes hours owed.
static func propose(sim, nid: String, give: Dictionary, get_: Dictionary) -> Dictionary:
	var j := judge(sim, nid, give, get_)
	var n: Dictionary = Settlers.find(sim, nid)
	if n.is_empty():
		return j
	if not bool(j["ok"]):
		if float(j.get("value_out", 0.0)) > 0.0 and float(j.get("value_in", 0.0)) < float(j.get("value_out", 0.0)) * 0.6:
			_regard(sim, n, "refused_unfair", "The %s offered a poor bargain" % sim.household.plural())
		return j
	var who := Settlers.plural(n)
	var parts: Array = []
	for good in ["food", "firewood", "hay"]:
		var g := float(give.get(good, 0.0))
		if g > 0.0:
			parts.append("gave %s" % _amount_text(sim, good, transfer(sim, HALES, nid, good, g, "A deal with the %s" % who)))
		var t := float(get_.get(good, 0.0))
		if t > 0.0:
			parts.append("got %s" % _amount_text(sim, good, transfer(sim, nid, HALES, good, t, "A deal with the %s" % who)))
	var gh := float(give.get("hours", 0.0))
	if gh > 0.0:
		add_debt(sim, HALES, nid, "hours", gh, int(R(sim, "hours_due_days", 21)), "work promised in a deal")
		queue_hales_help(sim, n, gh, "deal")
		parts.append("promised %d hours of work" % roundi(gh))
	var th := float(get_.get("hours", 0.0))
	if th > 0.0:
		add_debt(sim, nid, HALES, "hours", th, int(R(sim, "hours_due_days", 21)), "work promised in a deal")
		parts.append("are owed %d hours of their work" % roundi(th))
	if float(j["value_out"]) <= 0.0:
		_regard(sim, n, minf(float(j["value_in"]) / 10.0 * float(R(sim, "regard", {}).get("gift_per_10_value", 1.5)), float(R(sim, "regard", {}).get("gift_max", 12))), "A gift from the %s" % sim.household.plural())
	else:
		_regard(sim, n, "trade", "A fair deal with the %s" % sim.household.plural())
	var text := "A deal with the %s: the %s %s." % [who, sim.household.plural(), ", ".join(PackedStringArray(parts))]
	sim.log_event(text)
	(n.get("history", []) as Array).append({"date": sim.clock.date_text(), "event": text})
	witness(sim, n, "shared" if float(j["value_out"]) <= 0.0 else "traded", "a deal: " + ", ".join(PackedStringArray(parts)))
	sim.changed.emit()
	j["text"] = text
	return j


## Forgive what a neighbour owes the Hales.
static func forgive(sim, debt_id: String) -> bool:
	for d in sim.debts:
		if str(d["id"]) == debt_id and str(d["status"]) in ["open", "defaulted"] and str(d["creditor"]) == HALES:
			d["status"] = "forgiven"
			d["forgiven_on"] = sim.clock.date_text()
			var n: Dictionary = Settlers.find(sim, str(d["debtor"]))
			if not n.is_empty():
				_regard(sim, n, "forgave", "The %s let us off what we owed" % sim.household.plural())
				sim.log_event("The %s forgave the %s %s." % [sim.household.plural(), Settlers.plural(n), _amount_text(sim, str(d["good"]), owed(d))])
				witness(sim, n, "shared", "let them off %s" % _amount_text(sim, str(d["good"]), owed(d)))
			sim.changed.emit()
			return true
	return false


## Short lines for the panel.
static func summary_lines(sim, n: Dictionary) -> Array:
	var nid := str(n["id"])
	var out: Array = []
	out.append("They think the %s are: %s (%+d)" % [sim.household.plural(), regard_label(sim, n), roundi(regard(n))])
	for d in open_debts(sim, nid):
		var late := " — overdue" if today(sim) > int(d["due_no"]) else ""
		if str(d["debtor"]) == nid:
			out.append("They owe you %s (by %s)%s" % [_amount_text(sim, str(d["good"]), owed(d)), str(d["due"]), late])
		else:
			out.append("You owe them %s (by %s)%s" % [_amount_text(sim, str(d["good"]), owed(d)), str(d["due"]), late])
	var rec := record_of(sim, nid)
	if int(rec["paid"]) + int(rec["defaulted"]) > 0:
		out.append("Their word: paid %d of %d debts%s" % [int(rec["paid"]), int(rec["paid"]) + int(rec["defaulted"]), (", %d late" % int(rec["late"])) if int(rec["late"]) > 0 else ""])
	return out


static func recent_ledger(sim, nid: String, count: int = 4) -> Array:
	var out: Array = []
	for i in range(sim.ledger.size() - 1, -1, -1):
		var e: Dictionary = sim.ledger[i]
		if str(e["from"]) != nid and str(e["to"]) != nid:
			continue
		out.append("%s · %s" % [str(e["date"]), str(e["why"])])
		if out.size() >= count:
			break
	return out


# --- The curing offer (owner, 29 Nov) -----------------------------------------------
## 1 August of the first neighbours' first summer: meat won't keep in the heat and
## the Hales' salt is going. Ezra Pratt knows smoke-curing and offers to share it
## for two pigs, a male and a female (they're starting a herd). Accept: a
## smokehouse goes up on the Hales' side of the line, and the Hales can cure meat
## without salt. Decline: what the Pratts think of the Hales falls.

static func curing_offer_day(sim) -> int:
	var c: Dictionary = Settlers.data(sim).get("curing_offer", {})
	var arrivals: Array = Settlers.data(sim).get("arrivals", [])
	var y: int = sim.clock.year
	if not arrivals.is_empty():
		y = int(Settlers.arrival_date(sim, arrivals[0])[0]) + int(c.get("year_offset_from_first_arrival", 0))
	return Settlers._day_no(y, int(c.get("month", 8)), int(c.get("day", 1)))


## The hard cut-off (owner, 29 Nov): before the curing offer has been made and
## answered, no neighbour leaves and no new family arrives.
static func cutoff_passed(sim) -> bool:
	for r in sim.requests:
		if str(r["kind"]) == "curing_offer" and str(r["status"]) != "pending":
			return true
	return Settlers.data(sim).get("curing_offer", {}).is_empty()


static func curing_offer_made(sim) -> bool:
	return sim.requests.any(func(r): return str(r["kind"]) == "curing_offer")


## A young pig the Hales could part with: not their breeding sow or boar.
static func _spare_pig(sim, sex: String, intact: bool) -> Dictionary:
	var best := {}
	for p in sim.living_animals("pig"):
		if str(p.get("role", "")) == "breeding" or str(p.get("sex", "")) != sex:
			continue
		if intact and bool(p.get("castrated", false)):
			continue
		if best.is_empty() or sim.animal_age_days(p) < sim.animal_age_days(best):
			best = p
	return best


## The household's working boar: its oldest whole male.
static func _breeding_boar(sim) -> Dictionary:
	var best := {}
	for p in sim.living_animals("pig"):
		if str(p.get("sex", "")) == "male" and not bool(p.get("castrated", false)) \
				and (best.is_empty() or sim.animal_age_days(p) > sim.animal_age_days(best)):
			best = p
	return best


## Whole males other than the working boar (the ones kept whole at six weeks):
## each one a choice in the offer (owner, 29 Nov).
static func _young_boars(sim) -> Array:
	var duke := _breeding_boar(sim)
	return sim.living_animals("pig").filter(func(p): return str(p.get("sex", "")) == "male" and not bool(p.get("castrated", false)) \
		and p != duke and not p.has("promised_to"))


static func _maybe_curing_offer(sim, n: Dictionary) -> void:
	if curing_offer_made(sim) or today(sim) < curing_offer_day(sim):
		return
	var arrivals: Array = Settlers.data(sim).get("arrivals", [])
	if arrivals.is_empty() or str(n["id"]) != str((arrivals[0] as Dictionary).get("id", "")):
		return
	var c: Dictionary = Settlers.data(sim).get("curing_offer", {})
	var who := str(_head(n).get("name", "Ezra Pratt"))
	var salt := float(sim.stock.get("salt", 0.0))
	var sow: Dictionary = _spare_pig(sim, "female", true)
	var young: Array = _young_boars(sim)
	var duke: Dictionary = _breeding_boar(sim)
	var text := "August heat. Fresh pork won't keep a week now, and the %s have %s of salt left for curing. %s comes up to the house: where his people come from, they cure meat in smoke, in a little smokehouse over a slow hardwood fire, and it keeps through the winter with no salt at all. He'll show Abel how, and help raise one on the %s' side of the line, in return for two pigs, a male and a female, to start a herd of their own." % [
		sim.household.plural(), sim.tok("kg", salt), who, sim.household.plural()]
	var options: Array = []
	if not sow.is_empty() and not young.is_empty():
		text += " He asks for %s and a young boar kept whole: %s." % [sow["name"], " or ".join(PackedStringArray(young.map(func(p): return str(p["name"]))))]
		for yb in young:
			options.append({"id": "accept_" + str(yb["id"]), "label": "Accept: %s and %s go to the %s" % [sow["name"], yb["name"], Settlers.plural(n)],
				"detail": "A smokehouse by the line; the %s can cure meat without salt, and keep %s." % [sim.household.plural(), str(duke.get("name", "your boar"))]})
		if not duke.is_empty():
			options.append({"id": "accept_boar", "label": "Accept: %s and %s, your boar" % [sow["name"], duke["name"]],
				"detail": "Their herd starts sooner with a proven boar. You'd keep %s to raise." % " and ".join(PackedStringArray(young.map(func(p): return str(p["name"]))))})
		options.append({"id": "accept_later_boar", "label": "Counter: %s now, and a boar piglet from the spring litter, kept whole" % sow["name"],
			"detail": "You keep every boar you have; their herd starts a year later. The smokehouse goes up by the line either way."})
	else:
		text += " The young boars have all been cut, so Ezra asks for %s, and %s, your boar. He's thought it through: a sow and a proven boar, and their herd starts this winter." % [str(sow.get("name", "a sow")), str(duke.get("name", "the boar"))]
		if not sow.is_empty():
			if not duke.is_empty():
				options.append({"id": "accept_boar", "label": "Accept: %s and %s, as Ezra asks" % [sow["name"], duke["name"]],
					"detail": "Their herd starts this winter. You'd have no boar of your own: Rose would go to theirs."})
			options.append({"id": "accept_later_boar", "label": "Counter: %s now, and a boar piglet from the spring litter, kept whole" % sow["name"],
				"detail": "You keep %s; their herd starts a year later. The smokehouse goes up by the line either way." % str(duke.get("name", "your boar"))})
		else:
			options.append({"id": "accept_later", "label": "Accept: two piglets from the spring litter, a male kept whole and a female",
				"detail": "Owed until next spring. The smokehouse goes up by the line now."})
	options.append({"id": "decline", "label": "Decline", "detail": "Keep salting while the salt lasts. They'll remember it."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "curing_offer", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": str(c.get("title", "Ezra Pratt's offer: curing meat")), "text": text, "options": options, "status": "pending"}
	_ask(sim, req)


static func _answer_curing(sim, n: Dictionary, req: Dictionary, option_id: String) -> void:
	var nid := str(n["id"])
	var who := Settlers.plural(n)
	if option_id == "decline":
		_regard(sim, n, "curing_declined", "The %s turned down what we offered them" % sim.household.plural())
		n["curing_declined"] = sim.clock.date_text()
		sim.log_event("The %s turned down the %s' offer to teach them smoke-curing." % [sim.household.plural(), who])
		return
	var c: Dictionary = Settlers.data(sim).get("curing_offer", {})
	sim.knowledge["curing"] = {"from": nid, "date": sim.clock.date_text()}
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) >= 12:
			for k in (c.get("teach_skill", {"smoke_meat": 0.4}) as Dictionary):
				var sk: Dictionary = m["skills"]
				sk[k] = maxf(float(sk.get(k, 0.0)), float(c["teach_skill"][k]))
	var given: Array = []
	if option_id.begins_with("accept_") and not (option_id in ["accept_boar", "accept_later_boar", "accept_later"]):
		var bid_pig := option_id.substr(7)
		given = [_spare_pig(sim, "female", true)]
		for p in sim.living_animals("pig"):
			if str(p["id"]) == bid_pig:
				given.append(p)
	match option_id:
		"accept":
			given = [_spare_pig(sim, "female", true), _spare_pig(sim, "male", true)]
		"accept_boar":
			given = [_spare_pig(sim, "female", true), _breeding_boar(sim)]
		"accept_later_boar":
			given = [_spare_pig(sim, "female", true)]
			add_debt(sim, HALES, nid, "boar", 1, Settlers._day_no(sim.clock.year + 1, 6, 15) - today(sim), "a boar piglet from the spring litter, kept whole, for the curing knowledge")
		"accept_later":
			add_debt(sim, HALES, nid, "pigs", 2, Settlers._day_no(sim.clock.year + 1, 6, 15) - today(sim), "two piglets from the spring litter for the curing knowledge")
	var names: Array = []
	for p in given:
		if not p.is_empty():
			give_pig(sim, n, p, "For the curing knowledge")
			names.append(str(p["name"]))
	var site := smokehouse_site(sim, n)
	var bid := ""
	if not site.is_empty():
		bid = sim.place_structure("smokehouse", float(site["x"]), float(site["z"]), 0.0)
	_regard(sim, n, "curing_accepted", "The %s took up our offer: curing for pigs" % sim.household.plural())
	sim.log_event("The %s took up the %s' offer: they'll learn smoke-curing%s, and a smokehouse goes up by the line." % [
		sim.household.plural(), who, (", for %s" % " and ".join(PackedStringArray(names))) if not names.is_empty() else ""])
	if bid == "":
		sim.log_event("(No spot for the smokehouse by the line; place one yourself.)")


## Moves one of the Hales' pigs to a neighbour, with its history.
static func give_pig(sim, n: Dictionary, p: Dictionary, why: String) -> void:
	sim.household.animals.erase(p)
	# The Pratts chose them to breed from: a sow and a boar, not pork.
	p["role"] = "breeding" if not bool(p.get("castrated", false)) else "fattening"
	p.erase("promised_to")
	p["owner"] = str(n["id"])
	(p["history"] as Array).append({"date": sim.clock.date_text(), "event": "Went to the %s (%s)" % [Settlers.plural(n), why.to_lower()]})
	if not n.has("animals"):
		n["animals"] = []
	(n["animals"] as Array).append(p)
	_record(sim, HALES, str(n["id"]), {"pigs": 1}, "%s: %s, %s" % [why, p["name"], ("a young sow" if str(p["sex"]) == "female" and sim.animal_age_days(p) < 365.0 else ("a sow" if str(p["sex"]) == "female" else ("a boar" if not bool(p.get("castrated", false)) else "a barrow")))])
	sim.world_changed.emit()


## Pigs the Hales owe from a later litter: paid when there's one to give.
static func _pay_pig_debts(sim) -> void:
	for d in open_debts(sim, HALES):
		if str(d["debtor"]) != HALES or not (str(d["good"]) in ["pigs", "boar"]):
			continue
		var n: Dictionary = Settlers.find(sim, str(d["creditor"]))
		if n.is_empty():
			continue
		var wants: Array = ["male"] if str(d["good"]) == "boar" else (["male", "female"] if owed(d) >= 2.0 else ["female"])
		for sex in wants:
			if owed(d) <= 0.0:
				break
			var p: Dictionary = _promised_pig(sim, str(n["id"]), sex)
			if p.is_empty() or sim.animal_age_days(p) < float(R(sim, "weaning_days", 49)):
				continue
			give_pig(sim, n, p, "Owed for the curing knowledge")
			d["paid"] = float(d["paid"]) + 1.0
		if owed(d) <= 0.01:
			_settle(sim, d)


## Where the smokehouse goes: on the Hales' side of the line they share with
## the neighbour, a few metres back, on dry ground, clear of other buildings.
static func smokehouse_site(sim, n: Dictionary) -> Dictionary:
	var hc: Dictionary = sim.my_claim()
	var nc: Dictionary = Settlers.claim_of(sim, n)
	if hc.is_empty() or nc.is_empty():
		return {}
	var back := float(Settlers.data(sim).get("curing_offer", {}).get("smokehouse_back_from_line_m", 7))
	var h_lo := float(hc["z"]) - float(hc["depth"]) / 2.0
	var h_hi := float(hc["z"]) + float(hc["depth"]) / 2.0
	var line_z := h_hi if float(nc["z"]) > float(hc["z"]) else h_lo
	var z := line_z - back if line_z == h_hi else line_z + back
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var side := float(sim.home_side())
	for step in 40:
		for sign in [1.0, -1.0]:
			var x: float = home.x + float(sign) * float(step) * 3.0
			if not sim.in_claim(hc, x, z) or sim.on_others_land(x, z):
				continue
			if signf(x - sim.terrain.creek_x(z)) != side:
				continue
			var probe := {"position": {"x": x, "y": 0.0, "z": z}, "footprint": {"width": 2.4, "depth": 2.4}, "type": "smokehouse"}
			sim.settle_record(probe)
			if sim.floor_above_banks(probe) < 1.0:
				continue
			var clear := true
			for b in sim.all_buildings():
				var bp := WorldData.vec3(b.get("position", {}))
				if Vector2(bp.x - x, bp.z - z).length() < 6.0:
					clear = false
					break
			if clear:
				return {"x": snappedf(x, 0.1), "z": snappedf(z, 0.1)}
	return {}


static func _promised_pig(sim, nid: String, sex: String) -> Dictionary:
	for p in sim.living_animals("pig"):
		if str(p.get("promised_to", "")) == nid and str(p.get("sex", "")) == sex:
			return p
	return {}


## A litter is born: piglets owed to a neighbour are set aside (kept whole).
static func on_farrow(sim, piglets: Array) -> void:
	for d in open_debts(sim, HALES):
		if str(d["debtor"]) != HALES or not (str(d["good"]) in ["pigs", "boar"]):
			continue
		var nid := str(d["creditor"])
		var wants: Array = ["male"] if str(d["good"]) == "boar" else ["male", "female"]
		for sex in wants:
			if not _promised_pig(sim, nid, sex).is_empty():
				continue
			for p in piglets:
				if str(p["sex"]) == sex and not p.has("promised_to"):
					p["promised_to"] = nid
					p["role"] = "breeding"
					(p["history"] as Array).append({"date": sim.clock.date_text(), "event": "Promised to the %s" % name_of(sim, nid)})
					break


# --- Curing work (owner, 29 Nov) ------------------------------------------------------
## With the smokehouse by the line, Ezra can offer to smoke the Hales' meat for
## food going into the winter. The Hales can take the work or not.

static func _curer(n: Dictionary) -> Dictionary:
	var best := {}
	for m in Settlers.living(n):
		if Household.skill(m, "smoke_meat") >= 0.5 and (best.is_empty() or Household.skill(m, "smoke_meat") > Household.skill(best, "smoke_meat")):
			best = m
	return best


static func _smoke_debt(sim, nid: String) -> Dictionary:
	for d in open_debts(sim, nid):
		if str(d["debtor"]) == nid and str(d["good"]) == "hours" and str(d.get("work", "")) == "smoke_meat":
			return d
	return {}


## True while a neighbour has been taken on to smoke the Hales' meat (so the
## Hales leave it for them, for a couple of days).
static func neighbor_smoking_booked(sim) -> bool:
	for n in sim.neighbors:
		var d := _smoke_debt(sim, str(n["id"]))
		if not d.is_empty() and today(sim) <= int(d["due_no"]):
			return true
	return false


static func _maybe_curing_work(sim, n: Dictionary) -> void:
	var cw: Dictionary = R(sim, "requests", {}).get("curing_work", {})
	if cw.is_empty() or str(sim.knowledge.get("curing", {}).get("from", "")) != str(n["id"]) or sim.smokehouse().is_empty():
		return
	var fresh := float(sim.food_lots.get("fresh_meat", 0.0))
	var curer := _curer(n)
	if curer.is_empty() or fresh < float(cw.get("min_fresh_meat_kg", 15)) or not _smoke_debt(sim, str(n["id"])).is_empty():
		return
	var winterward: bool = sim.clock.month >= int(cw.get("from_month", 9)) or sim.clock.month <= int(cw.get("to_month", 3))
	if not winterward and days_of(sim, str(n["id"]), "food") >= float(cw.get("or_food_days_below", 30)):
		return
	for r in sim.requests:
		if str(r["kind"]) == "curing_work" and (str(r["status"]) == "pending" or today(sim) - int(r.get("day", 0)) < int(cw.get("every_days", 10))):
			return
	var per_task := float(sim.animal_rules.get("smoking", {}).get("kg_per_task", 40))
	var hours: float = clampf(ceilf(fresh / per_task) * float(sim.actions().get("smoke_meat", {}).get("hours", 4)), 4.0, float(cw.get("max_hours", 16)))
	var per_hour := float(R(sim, "values", {}).get("hours", 2.0)) * float(cw.get("skilled_multiplier", 1.5))
	var food := ceilf(hours * per_hour)
	# Only for food they want and have room for.
	food = minf(food, minf(spare(sim, HALES, "food"), room(sim, str(n["id"]), "food")))
	if room(sim, str(n["id"]), "food") < 4.0:
		return
	hours = clampf(ceilf(food / per_hour), 0.0, hours)
	if food < 4.0 or hours < 1.0:
		return  # nothing to pay him with, or nothing he needs: he doesn't ask
	var who := Household.first_name(curer)
	var opts: Array = []
	if food >= 4.0 and hours >= 1.0:
		opts.append({"id": "accept", "label": "Take him on: %s of food for %d hours" % [sim.tok("kg", food), int(hours)],
			"detail": "%s smokes your %s of fresh meat in the smokehouse; you keep all of it." % [who, sim.tok("kg", fresh)]})
	opts.append({"id": "decline", "label": "No thanks: we'll smoke it ourselves", "detail": "Your own people do it, slower while they learn."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "curing_work", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s offers to smoke your meat" % str(curer.get("name", who)),
		"text": "There's %s of fresh meat that won't keep. %s knows the smokehouse fire better than anyone here and offers to cure it for you, for food to carry the %s into the winter." % [sim.tok("kg", fresh), who, Settlers.plural(n)],
		"options": opts, "amount": food, "hours": hours, "status": "pending"}
	_ask(sim, req)


static func _answer_curing_work(sim, n: Dictionary, req: Dictionary, option_id: String) -> void:
	var nid := str(n["id"])
	if option_id == "accept":
		var moved := transfer(sim, HALES, nid, "food", float(req["amount"]), "Food for smoking the %s' meat" % sim.household.plural())
		var per_hour := float(req["amount"]) / maxf(float(req["hours"]), 1.0)
		var hrs := minf(float(req["hours"]), ceilf(moved / maxf(per_hour, 0.1)))
		if hrs <= 0.0:
			sim.log_event("The %s had nothing to give for the work, so %s went home." % [sim.household.plural(), Household.first_name(_curer(n))])
			return
		var d := add_debt(sim, nid, HALES, "hours", hrs, 5, "smoking the %s' meat" % sim.household.plural())
		d["work"] = "smoke_meat"
		d["start_no"] = today(sim)
		# The Hales leave the smoking to him.
		for t in sim.tasks.duplicate():
			if str(t["action"]) == "smoke_meat" and str(t.get("person", "")) == "":
				sim.tasks.erase(t)
		_regard(sim, n, "trade", "The %s took on our work at the smokehouse" % sim.household.plural())
		sim.log_event("The %s took %s on at the smokehouse: %s of food for %d hours' smoking." % [sim.household.plural(), Household.first_name(_curer(n)), sim.tok("kg", moved), int(hrs)])
	else:
		_regard(sim, n, "work_declined", "The %s didn't want our work at the smokehouse" % sim.household.plural())
		sim.log_event("The %s chose to smoke their own meat." % sim.household.plural())


# --- The children are watching (owner, 29 Nov) ---------------------------------------
## Thomas is ten, and he sees how his father deals with the neighbours. Nothing
## acts on this yet: each answer goes into the watching children's histories,
## and a tally of the household's ways (shared, traded, kept, refused) is kept
## on each child, so a later step can let it shape who they grow into.

const WAYS := {
	"food_short": {"lend": "traded", "work": "traded", "give": "shared", "decline": "refused"},
	"firewood_short": {"lend": "traded", "work": "traded", "give": "shared", "decline": "refused"},
	"hay_short": {"lend": "traded", "work": "traded", "give": "shared", "decline": "refused"},
	"bull_service": {"work": "traded", "food": "traded", "decline": "kept"},
	"cow_trade": {"work": "traded", "food": "traded", "decline": "kept"},
	"raising_help": {"trade": "traded", "give": "shared", "decline": "refused"},
	"curing_offer": {"decline": "refused"},
	"curing_work": {"accept": "traded", "decline": "kept"},
}


static func _way_of(kind: String, option_id: String) -> String:
	return str((WAYS.get(kind, {}) as Dictionary).get(option_id, "traded"))


static func witness(sim, n: Dictionary, way: String, what: String) -> void:
	witness_label(sim, "the %s" % Settlers.plural(n), way, what)


## The children watching their father answer anyone: a neighbour, a stranger at the door.
static func witness_label(sim, label: String, way: String, what: String) -> void:
	# The valley's own count of the household's answers, whoever is there to watch (step 54: see Simulation.dealings).
	if sim.dealings.is_empty():
		sim.dealings["since"] = sim.clock.date_text()
	sim.dealings[way] = int(sim.dealings.get(way, 0)) + 1
	var w: Dictionary = R(sim, "witness", {"min_age": 6, "max_age": 15})
	var head: Dictionary = {}
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) >= 18:
			head = m
			break
	var who := Household.first_name(head) if not head.is_empty() else "the family"
	var parent := "father" if str(head.get("sex", "male")) == "male" else "mother"
	for m in sim.household.living():
		var age := Household.age_of(m, sim.clock)
		if age < int(w.get("min_age", 6)) or age > int(w.get("max_age", 15)):
			continue
		var pron := "his" if str(m.get("sex", "")) == "male" else "her"
		Household.add_history(m, sim.clock.date_text(), "Watched %s %s (%s) answer %s: %s" % [pron, parent, who, label, _sentence(what)])
		if not m.has("saw"):
			m["saw"] = {"shared": 0, "traded": 0, "kept": 0, "refused": 0, "exploited": 0, "earned": 0}
		var saw: Dictionary = m["saw"]
		saw[way] = int(saw.get(way, 0)) + 1


static func _sentence(t: String) -> String:
	return t.substr(0, 1).to_lower() + t.substr(1) if t.length() > 1 else t


# --- The young boars (owner, 29 Nov: "a choice on each individual young boar") -------
## When a litter's males reach six weeks, the household decides: cut them all for
## pork, or keep one whole to raise as a boar. Unanswered for a week, they're cut.

static func _young_males(sim) -> Array:
	var r: Dictionary = sim.species_rules("pig")
	return sim.living_animals("pig").filter(func(p): return str(p.get("sex", "")) == "male" and not bool(p.get("castrated", false)) \
		and str(p.get("role", "")) != "breeding" and not bool(p.get("keep_whole", false)) and not bool(p.get("cut_decided", false)) \
		and sim.animal_age_days(p) >= float(r.get("castrate_at_days", 42)) - 1.0)


static func young_boars_decided(sim, a: Dictionary) -> bool:
	if bool(a.get("cut_decided", false)):
		return true
	for r in sim.requests:
		if str(r["kind"]) == "young_boars" and (r.get("animals", []) as Array).has(str(a["id"])):
			if str(r["status"]) != "pending":
				return true
			if today(sim) - int(r.get("day", today(sim))) >= int(R(sim, "young_boars_default_days", 7)):
				_answer_young_boars(sim, r, "cut_all")  # nobody said: they're cut, as usual
				return true
	return false


static func _maybe_young_boars(sim) -> void:
	var males := _young_males(sim)
	if males.is_empty():
		return
	for r in sim.requests:
		if str(r["kind"]) == "young_boars" and str(r["status"]) == "pending":
			return
	var names: Array = males.map(func(p): return str(p["name"]))
	var who := str(names[0]) + " is"
	if names.size() > 1:
		who = ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[names.size() - 1]) + " are"
	var boar: Dictionary = sim.boar()
	var have := ""
	if not boar.is_empty():
		if sim.household.animals.has(boar):
			have = " %s is your boar." % boar["name"]
		else:
			have = " You have no boar of your own; the sow goes to %s' %s." % [name_of(sim, str(boar.get("owner", ""))), boar["name"]]
	var opts: Array = [{"id": "cut_all", "label": "Cut them all", "detail": "Barrows grow calmer and fatten well; the meat isn't tainted."}]
	for p in males:
		opts.append({"id": "keep_" + str(p["id"]), "label": "Keep %s whole, to raise as a boar" % p["name"],
			"detail": "The others are cut."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "young_boars", "from": HALES, "date": sim.clock.date_text(), "day": today(sim),
		"title": "The young boars are six weeks old",
		"text": "%s six weeks old. Young males kept for pork are cut now, but one could be kept whole and raised as a boar.%s" % [who, have],
		"options": opts, "animals": males.map(func(p): return str(p["id"])), "status": "pending"}
	_ask(sim, req)


static func _answer_young_boars(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	for p in sim.living_animals("pig"):
		if not (req.get("animals", []) as Array).has(str(p["id"])):
			continue
		p["cut_decided"] = true
		if option_id == "keep_" + str(p["id"]):
			p["role"] = "breeding"
			(p["history"] as Array).append({"date": sim.clock.date_text(), "event": "Kept whole, to raise as a boar"})
			sim.log_event("%s is kept whole, to raise as a boar." % p["name"])
	sim.changed.emit()


# --- The Hales ask for food (owner, 29 Nov) -------------------------------------------
## Mostly it's the Pratts who ask the Hales. The Hales ask only when they've run
## short ("unless the Hales plan poorly"): under ten days of food, or going without.
static func hales_short_of_food(sim) -> bool:
	return bool(sim.shortages.get("food", false)) or sim.days_of_supply("food") < float(R(sim, "hales_ask_below_days", 10))


## A starting offer for the deal window: about two weeks of the Hales' food, or
## what the neighbour can spare, for enough hours of the Hales' work to pay for it.
static func food_ask(sim, nid: String) -> Dictionary:
	var kg := minf(spare(sim, nid, "food"), sim.daily_use("food") * float(R(sim, "ask_food_days", 14)))
	kg = floorf(kg / 10.0) * 10.0  # the deal window steps in 10 kg
	if kg <= 0.0:
		return {"food": 0.0, "hours": 0.0}
	var n: Dictionary = Settlers.find(sim, nid)
	var cab: Dictionary = Settlers.cabin(n)
	var hour_worth := 1.3 if not cab.is_empty() and str(cab.get("status", "")) != "complete" else 0.8
	var h := ceilf(value_of(sim, "food", kg) / (float(R(sim, "values", {}).get("hours", 2.0)) * hour_worth) / 4.0) * 4.0  # and 4 hours
	return {"food": kg, "hours": h}
