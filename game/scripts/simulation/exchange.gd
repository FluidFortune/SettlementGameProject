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
	if party == HALES:
		return maxf(sim.daily_use(good), 0.1)
	var n: Dictionary = Settlers.find(sim, party)
	return maxf(Settlers.use_per_day(sim, n, good), 0.1) if not n.is_empty() else 0.1


static func days_of(sim, party: String, good: String) -> float:
	return has(sim, party, good) / use_per_day(sim, party, good)


## What a party can give without going below its reserve.
static func spare(sim, party: String, good: String) -> float:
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
	var what := _apply_work_to_neighbor(sim, n, hours)
	_pay_hours(sim, HALES, str(n["id"]), hours)
	_record(sim, HALES, str(n["id"]), {"hours": hours}, "%s worked %d hours for them: %s" % [Household.first_name(m), roundi(hours), what])
	Household.add_history(m, sim.clock.date_text(), "Helped the %s: %s" % [Settlers.plural(n), what])


static func _apply_work_to_neighbor(sim, n: Dictionary, hours: float) -> String:
	var cab: Dictionary = Settlers.cabin(n)
	if not cab.is_empty() and str(cab.get("status", "")) != "complete":
		var c: Dictionary = cab["construction"]
		c["labor_done"] = float(c["labor_done"]) + hours
		var builders: Array = c.get("helpers", [])
		c["helpers"] = builders
		if float(c["labor_done"]) >= float(c["labor_needed"]):
			Settlers._finish_cabin(sim, n, cab)
		return "on their cabin"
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
	var what := _apply_work_to_hales(sim, hours, m)
	_pay_hours(sim, str(n["id"]), HALES, hours)
	_record(sim, str(n["id"]), HALES, {"hours": hours}, "%s worked for the %s: %s" % [Household.first_name(m), sim.household.plural(), what])
	Household.add_history(m, sim.clock.date_text(), "Worked for the %s: %s" % [sim.household.plural(), what])
	sim.log_event("%s helped the %s: %s." % [str(m.get("name", Household.first_name(m))), sim.household.plural(), what])


## What the Hales most need doing, for someone who comes to work: a building
## with its materials in, else haying in season, else firewood.
static func hales_work_kind(sim) -> String:
	for b in sim.buildings:
		if str(b.get("status", "")) != "under_construction":
			continue
		var c: Dictionary = b["construction"]
		if float(c.get("timber_delivered", 0)) >= float(c.get("timber_needed", 0)) and float(c.get("stone_delivered", 0)) >= float(c.get("stone_needed", 0)):
			return "build"
	if sim.action_available("make_hay") and sim.living_animals().size() > 0:
		return "make_hay"
	return "chop_firewood"


static func _apply_work_to_hales(sim, hours: float, m: Dictionary = {}) -> String:
	# Skill counts, as it does for the Hales: 0.75 + 0.5 × skill.
	var factor: float = 1.0
	if not m.is_empty():
		factor = 0.75 + 0.5 * Household.skill(m, hales_work_kind(sim))
	hours *= factor
	for b in sim.buildings:
		if str(b.get("status", "")) != "under_construction":
			continue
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
	return "cutting firewood (%s)" % sim.tok("kg", wood)


static func _pay_hours(sim, debtor: String, creditor: String, hours: float) -> void:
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
	else:
		sim.log_event("%s have paid what they owed (%s)." % [name_of(sim, debtor).capitalize(), _amount_text(sim, str(d["good"]), float(d["amount"]))])


static func _amount_text(sim, good: String, amount: float) -> String:
	match good:
		"hours":
			return "%d hours of work" % roundi(amount)
		"food":
			return "%s of food" % sim.tok("kg", amount)
		"firewood":
			return "%s of firewood" % sim.tok("kg", amount)
	return "%s %s" % [str(amount), good]


## Plans a neighbour's work for the Hales on days when they owe hours
## (after water, firewood and food; before their own building).
static func plan_neighbor_help(sim, n: Dictionary, add: Callable) -> void:
	var owe := hours_owed(sim, str(n["id"]), HALES)
	if owe <= 0.0:
		return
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
	var what: String = str({"build": "building", "make_hay": "haying", "chop_firewood": "cutting firewood"}.get(kind, ""))
	var planned := 0.0
	for i in 2:
		if planned >= owe:
			break
		var h := minf(per, owe - planned)
		if not add.call("help_hales", h, 14, site, "Working for the %s: %s" % [sim.household.plural(), what], {"skill": kind}):
			break
		planned += h


# --- Each morning: debts that fall due, and requests ---------------------------------

static func day_start(sim) -> void:
	_debts_day(sim)
	for n in sim.neighbors:
		if Settlers.living(n).is_empty():
			continue
		_maybe_food_request(sim, n)
		_maybe_raising_request(sim, n)


static func _debts_day(sim) -> void:
	var t := today(sim)
	var grace := int(R(sim, "debt_grace_days", 30))
	for d in open_debts(sim):
		var good := str(d["good"])
		var debtor := str(d["debtor"])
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
				sim.log_event("%s haven't paid what they owe (%s). It's long overdue." % [name_of(sim, debtor).capitalize(), _amount_text(sim, good, owed(d))])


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


static func _maybe_raising_request(sim, n: Dictionary) -> void:
	var cab: Dictionary = Settlers.cabin(n)
	if cab.is_empty() or str(cab.get("status", "")) == "complete" or bool(n.get("asked_raising", false)):
		return
	if int(sim.build_phase(cab).get("needs_crew", 1)) <= 1:
		return
	n["asked_raising"] = true
	var q: Dictionary = R(sim, "requests", {}).get("raising_help", {})
	var hours := float(q.get("hours", 16))
	var back := float(q.get("return_hours", 16))
	var who := str(_head(n).get("name", "Their head of household"))
	var text := "%s has the walls of their cabin up to the height where the heavy logs go on. A raising goes faster and safer with more hands. He asks if someone from the %s can come and help for a couple of days." % [who, sim.household.plural()]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "raising_help", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": "A cabin raising at the %s'" % Settlers.plural(n), "text": text, "status": "pending", "hours": hours, "return_hours": back,
		"options": [
			{"id": "trade", "label": "Send help, %d hours; they help you back" % int(hours), "detail": "They owe you %d hours of work, at haying or building." % int(back)},
			{"id": "give", "label": "Send help as good neighbors", "detail": "%d hours of your work, nothing asked in return." % int(hours)},
			{"id": "decline", "label": "Decline", "detail": "They raise it on their own."}]}
	_ask(sim, req)


static func _head(n: Dictionary) -> Dictionary:
	for m in Settlers.living(n):
		return m
	return {}


static func _ask(sim, req: Dictionary) -> void:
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
	for good in ["food", "firewood", "hours"]:
		var g := float(give.get(good, 0.0))
		var t := float(get_.get(good, 0.0))
		var m := 1.0
		if good != "hours" and days_of(sim, nid, good) < float(short_days.get(good, 7)):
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
	for good in ["food", "firewood"]:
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
