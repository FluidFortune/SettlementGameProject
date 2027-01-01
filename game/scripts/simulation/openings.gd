extends RefCounted
## The openings (step 55): the paths the director can bring forward (director.gd).
##
## Each opening has three parts. open(sim) says whether it stands today, and what stands behind it: {} when it
## doesn't, else a title, a reason in plain words, how pressing it is (need, 0 to 1) and whatever ask() wants.
## ask(sim, info) is the question put to the household: a title, a text and a few answers. answer(sim, req, option)
## does what the answer says and returns what it leaves: the way of dealing (for the count of the household's
## dealings) and a mark (the road the family took).
##
## Nothing in an opening happens unless the simulation has rules for it. The numbers are in town.json
## (director.openings). The plan and the openings still to come: docs/plan-the-director.md.

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")

const HALES := "hales"
const IDS := ["hired_hand", "travellers_table"]

## Stand-ins a check puts in to try the director with more than one opening:
## id → {"open": Callable(sim), "ask": Callable(sim, info), "answer": Callable(sim, req, option), "rules": {}}.
static var extra: Dictionary = {}


static func ids() -> Array:
	var out: Array = IDS.duplicate()
	for id in extra:
		out.append(id)
	return out


static func O(sim, id: String) -> Dictionary:
	return sim.Director.O(sim, id)


static func open(sim, id: String) -> Dictionary:
	if extra.has(id):
		return (extra[id]["open"] as Callable).call(sim)
	match id:
		"hired_hand":
			return _hand_open(sim)
		"travellers_table":
			return _table_open(sim)
	return {}


static func ask(sim, id: String, info: Dictionary) -> Dictionary:
	if extra.has(id):
		return (extra[id]["ask"] as Callable).call(sim, info)
	match id:
		"hired_hand":
			return _hand_ask(sim, info)
		"travellers_table":
			return _table_ask(sim, info)
	return {}


static func answer(sim, req: Dictionary, option_id: String) -> Dictionary:
	var id := str(req.get("opening", ""))
	if extra.has(id):
		return (extra[id]["answer"] as Callable).call(sim, req, option_id)
	match id:
		"hired_hand":
			return _hand_answer(sim, req, option_id)
		"travellers_table":
			return _table_answer(sim, req, option_id)
	return {}


## An arrangement's day; true when it has ended and can be dropped.
static func arrangement_day(sim, a: Dictionary, t: int) -> bool:
	match str(a.get("kind", "")):
		"hand":
			return _hand_day(sim, a, t)
		"table":
			return _table_day(sim, a, t)
	return true


static func end_arrangement(sim, a: Dictionary, why: String) -> void:
	match str(a.get("kind", "")):
		"hand":
			_hand_end(sim, a, why)
		"table":
			_table_end(sim, a, why)


## For the panel: what the household is bound to, in a line each.
static func arrangement_lines(sim) -> Array:
	var out: Array = []
	for a in sim.Director.arrangements(sim):
		if str(a.get("kind", "")) == "hand":
			var his := str(a.get("his", "his"))
			var pay := "for %s keep" % his if str(a["pay"]) == "keep" else ("for wages in coin" if str(a["pay"]) == "coin" else "for half %s keep" % his)
			out.append("%s works for the household %s: week %d of %d, %d hours worked so far." % [str(a["who"]), pay, int(a["week"]), int(a["weeks"]), roundi(_hand_worked(sim, a))])
		elif str(a.get("kind", "")) == "table":
			out.append("The household keeps a table for travellers since %s, %s: %d fed, %s of food%s." % [str(a["since"]), "for coin" if str(a["pay"]) == "coin" else "asking nothing",
				int(a["covers"]), sim.tok("kg", float(a["kg"])), (", %s taken" % sim.Money.dollars(int(a["cents"]))) if str(a["pay"]) == "coin" else ""])
	return out


# --- A hand for the season ------------------------------------------------------------------
# A family with hands to spare and a thin larder; a household with work waiting and food or coin to pay for it.
# The work is real: the hours are owed and worked off as any hours owed to the household are (exchange.gd), by the
# hand himself, on the building that is waiting, the hay, or the firewood. The pay is real: food or coin for each
# hour worked, each week.

## What the household has waiting for hands: {} when nothing is.
static func work_waiting(sim) -> Dictionary:
	var q := O(sim, "hired_hand")
	for b in sim.projects(true):
		var c: Dictionary = b["construction"]
		if float(c.get("timber_delivered", 0)) >= float(c.get("timber_needed", 0)) and float(c.get("stone_delivered", 0)) >= float(c.get("stone_needed", 0)) \
				and float(c.get("labor_done", 0)) < float(c.get("labor_needed", 0)):
			return {"kind": "build", "text": "%s is waiting for hands" % _a_building(b), "need": 0.7}
	if sim.action_available("make_hay") and sim.living_animals().size() > 0:
		var want: float = sim.animal_hay_need(true) * float(sim.winter_feed_days())
		var have := float(sim.stock.get("hay", 0.0))
		if want > 0.0 and have < want:
			return {"kind": "make_hay", "text": "the hay isn't in: %s made of the %s the winter will take" % [sim.tok("kg", have), sim.tok("kg", want)], "need": clampf(1.0 - have / want, 0.3, 1.0)}
	if (q.get("firewood_months", [9, 10, 11]) as Array).any(func(m): return int(m) == sim.clock.month):
		var days: float = sim.Exchange.days_of(sim, HALES, "firewood")
		var below := float(q.get("firewood_days_below", 60))
		if days < below:
			return {"kind": "chop_firewood", "text": "the woodpile is %d days deep, with the winter coming" % roundi(days), "need": clampf(1.0 - days / below, 0.3, 1.0)}
	return {}


static func _a_building(b: Dictionary) -> String:
	var name := str(b.get("name", str(b.get("type", "building")).replace("_", " "))).to_lower()
	return "the %s" % name


static func _hand_open(sim) -> Dictionary:
	var q := O(sim, "hired_hand")
	if sim.Director.arrangements(sim).any(func(a): return str(a.get("kind", "")) == "hand"):
		return {}
	var work := work_waiting(sim)
	if work.is_empty():
		return {}
	var X = sim.Exchange
	var hours_week := float(q.get("hours_a_week", 12))
	var weeks := int(q.get("weeks", 12))
	var kg_hour := float(q.get("food_kg_per_hour", 2.0))
	var cents_hour := float(q.get("cents_per_hour", 5))
	var ahead := float(q.get("pay_weeks_in_hand", 4))
	var can_keep: bool = X.spare(sim, HALES, "food") >= hours_week * kg_hour * ahead
	var can_coin: bool = int(sim.purse.get("cents", 0)) >= roundi(hours_week * cents_hour * ahead)
	if not can_keep and not can_coin:
		return {}
	var floor_regard := float((X.R(sim, "leaving", {}) as Dictionary).get("regard_floor", -15))
	var below := float(q.get("when_food_days_below", 45))
	var best: Dictionary = {}
	var best_days := below
	for n in sim.neighbors:
		if n.has("left") or str(n.get("kind", "family")) in ["trader", "gone"]:
			continue
		var grown: Array = Settlers.living(n).filter(func(m): return Household.age_of(m, sim.clock) >= int(q.get("min_age", 14)))
		if grown.size() < int(q.get("min_hands", 3)):
			continue
		var cab: Dictionary = Settlers.cabin(n)
		if cab.is_empty() or str(cab.get("status", "")) != "complete":
			continue  # a family still building has no hands to spare
		if float((n.get("regard", {}) as Dictionary).get("value", 0.0)) < floor_regard:
			continue
		var nid := str(n["id"])
		if sim.requests.any(func(r): return str(r.get("from", "")) == nid and str(r.get("status", "")) == "pending"):
			continue
		if X.hours_owed(sim, nid, HALES) > 0.0:
			continue
		var days: float = X.days_of(sim, nid, "food")
		if days < best_days:
			best = n
			best_days = days
	if best.is_empty():
		return {}
	var who := _hand_of(sim, best, int(q.get("min_age", 14)))
	var need := clampf(0.5 * float(work["need"]) + 0.5 * (1.0 - best_days / below), 0.0, 1.0)
	return {"title": "A hand for the season", "need": need, "family": str(best["id"]), "who": str(who.get("name", "")), "who_id": str(who.get("id", "")),
		"her": str(who.get("sex", "male")) == "female",
		"work": str(work["kind"]), "work_text": str(work["text"]), "food_days": roundi(best_days), "can_keep": can_keep, "can_coin": can_coin,
		"hours_week": hours_week, "weeks": weeks, "kg_hour": kg_hour, "cents_hour": cents_hour,
		"why": "The %s have hands to spare and about %d days of food; at the %s' %s." % [Settlers.plural(best), roundi(best_days), sim.household.plural(), str(work["text"])]}


## Who would come: the youngest of the family old enough who isn't its head; the head if there is no one else.
static func _hand_of(sim, n: Dictionary, min_age: int) -> Dictionary:
	var living: Array = Settlers.living(n)
	var head: Dictionary = living[0] if not living.is_empty() else {}
	var best: Dictionary = {}
	for m in living:
		var age := Household.age_of(m, sim.clock)
		if age < min_age or m == head:
			continue
		if best.is_empty() or age < Household.age_of(best, sim.clock):
			best = m
	return best if not best.is_empty() else head


static func _hand_ask(sim, info: Dictionary) -> Dictionary:
	var n: Dictionary = Settlers.find(sim, str(info["family"]))
	if n.is_empty():
		return {}
	var us: String = sim.household.plural()
	var fam := Settlers.plural(n)
	var living: Array = Settlers.living(n)
	var head: Dictionary = living[0] if not living.is_empty() else {}
	var who := str(info["who"])
	var first := who.split(" ")[0]
	var hand: Dictionary = {}
	for m in living:
		if str(m.get("id", "")) == str(info["who_id"]):
			hand = m
	var hw := float(info["hours_week"])
	var weeks := int(info["weeks"])
	var total := hw * float(weeks)
	var his := "her" if bool(info.get("her", false)) else "his"
	var text := ""
	if hand == head or hand.is_empty():
		text = "%s comes to the door. " % str(head.get("name", "One of the %s" % fam))
	else:
		text = "%s comes to the door with %s, who is %d. " % [str(head.get("name", "One of the %s" % fam)), first, Household.age_of(hand, sim.clock)]
	text += "The %s are %d at table with about %d days of food in the house, and %s has hands to spare. " % [fam, living.size(), int(info["food_days"]), first]
	text += "At the %s' %s. %s would work for you %d hours a week for %d weeks, about %d hours in all, paid each week for the hours worked." % [us, str(info["work_text"]), first, roundi(hw), weeks, roundi(total)]
	var options: Array = []
	var kg := float(info["kg_hour"])
	if bool(info["can_keep"]):
		options.append({"id": "keep", "label": "Take %s on, for %s keep" % [first, his],
			"detail": "%s of food for each hour worked, the going rate: about %s over the season, from the stores." % [sim.tok("kg", kg), sim.tok("kg", kg * total)]})
	if bool(info["can_coin"]):
		var c := float(info["cents_hour"])
		options.append({"id": "coin", "label": "Take %s on, for wages in coin" % first,
			"detail": "%d cents for each hour worked: about %s over the season, from the purse." % [roundi(c), sim.Money.dollars(roundi(c * total))]})
	if bool(info["can_keep"]):
		options.append({"id": "hard", "label": "Take %s on, for half %s keep" % [first, his],
			"detail": "%s of food an hour. They are short enough to take it, and the %s won't forget it." % [sim.tok("kg", kg * 0.5), fam]})
	options.append({"id": "decline", "label": "We'll manage ourselves", "detail": "%s looks for work elsewhere." % first})
	return {"from": str(n["id"]), "title": "A hand for the season: %s" % who, "text": text, "options": options,
		"who": who, "who_id": str(info.get("who_id", "")), "his": his, "hours_week": hw, "weeks": weeks, "kg_hour": kg, "cents_hour": float(info["cents_hour"])}


static func _hand_answer(sim, req: Dictionary, option_id: String) -> Dictionary:
	var X = sim.Exchange
	var n: Dictionary = Settlers.find(sim, str(req["from"]))
	if n.is_empty():
		return {}
	var us: String = sim.household.plural()
	var fam := Settlers.plural(n)
	var who := str(req.get("who", "one of theirs"))
	var first := who.split(" ")[0]
	if option_id == "decline":
		X._regard(sim, n, "work_declined", "The %s had no work for %s" % [us, first])
		sim.log_event("The %s had no work for %s." % [us, who])
		return {"way": "kept", "label": "the %s" % fam, "what": "had no work for %s, who asked for it" % who}
	var rate := float(req["kg_hour"]) if option_id == "keep" else (float(req["cents_hour"]) if option_id == "coin" else float(req["kg_hour"]) * 0.5)
	var t: int = X.today(sim)
	var d: Dictionary = sim.Director.rec(sim)
	var a := {"id": "arr_%03d" % (int(d.get("arranged", 0)) + 1), "kind": "hand", "opening": "hired_hand", "with": str(n["id"]), "who": who, "who_id": str(req.get("who_id", "")),
		"since": sim.clock.date_text(), "since_day": t, "weeks": int(req["weeks"]), "week": 0, "next_day": t,
		"hours_a_week": float(req["hours_week"]), "pay": option_id, "rate": rate, "his": str(req.get("his", "his")), "debts": [], "paid_hours": 0.0, "paid_total": 0.0}
	d["arranged"] = int(d.get("arranged", 0)) + 1
	(d["arrangements"] as Array).append(a)
	_hand_day(sim, a, t)  # the first week's hours start today
	var his := str(req.get("his", "his"))
	var terms := "for %s keep" % his if option_id == "keep" else ("for wages in coin" if option_id == "coin" else "for half %s keep" % his)
	if option_id == "hard":
		X._regard(sim, n, float(O(sim, "hired_hand").get("hard_regard", -3)), "The %s took %s on at half %s keep, knowing we were short" % [us, first, his])
	else:
		X._regard(sim, n, "trade", "The %s took %s on for the season" % [us, first])
	sim.log_event("The %s took %s on for the season, %s: %d hours a week for %d weeks." % [us, who, terms, roundi(float(a["hours_a_week"])), int(a["weeks"])])
	return {"way": "exploited" if option_id == "hard" else "traded", "label": "the %s" % fam, "what": "took %s on for the season, %s" % [who, terms],
		"kind": "treats", "mark": "The %s took %s on for the season, %s." % [us, who, terms]}


static func _hand_worked(sim, a: Dictionary) -> float:
	var ids: Array = a.get("debts", [])
	var h := 0.0
	for d in sim.debts:
		if ids.has(str(d["id"])):
			h += float(d.get("paid", 0.0))
	return h


## Each week: pay for the hours worked since the last payday, then the next week's hours. True when the season is over.
static func _hand_day(sim, a: Dictionary, t: int) -> bool:
	if t < int(a["next_day"]):
		return false
	var X = sim.Exchange
	var n: Dictionary = Settlers.find(sim, str(a["with"]))
	if n.is_empty() or n.has("left") or Settlers.living(n).is_empty():
		_hand_end(sim, a, "the %s are gone" % (Settlers.plural(n) if not n.is_empty() else "family"))
		return true
	if not _hand_pay(sim, a, n):
		_hand_end(sim, a, "the %s couldn't pay" % sim.household.plural())
		return true
	if int(a["week"]) >= int(a["weeks"]):
		_hand_end(sim, a, "")
		return true
	var left := int(a["weeks"]) - int(a["week"])
	var debt: Dictionary = X.add_debt(sim, str(a["with"]), HALES, "hours", float(a["hours_a_week"]), 7 * left + 30,
		"Hired for the season by the %s" % sim.household.plural())
	debt["quiet"] = true  # worked off week by week: no line in the journal each time a week's hours are done
	debt["hand"] = str(a.get("who_id", ""))  # and his to work, nobody else's of the family (exchange.gd, plan_neighbor_help)
	(a["debts"] as Array).append(str(debt["id"]))
	a["week"] = int(a["week"]) + 1
	a["next_day"] = t + 7
	return false


## Pays for the hours worked and not yet paid for. False when the household couldn't.
static func _hand_pay(sim, a: Dictionary, n: Dictionary) -> bool:
	var X = sim.Exchange
	var due := _hand_worked(sim, a) - float(a["paid_hours"])
	if due < 0.05:
		return true
	var who := str(a["who"])
	if str(a["pay"]) == "coin":
		var c := roundi(due * float(a["rate"]))
		var pu: Dictionary = sim.Money.purse(sim)
		var can := mini(c, int(pu["cents"]))
		pu["cents"] = int(pu["cents"]) - can
		pu["spent_own"] = int(pu.get("spent_own", 0)) + can
		n["stock"]["coin"] = int(n["stock"].get("coin", 0)) + can
		a["paid_total"] = float(a["paid_total"]) + float(can)
		a["paid_hours"] = float(a["paid_hours"]) + (due if can >= c else float(can) / maxf(float(a["rate"]), 0.01))
		return can >= c
	var kg := due * float(a["rate"])
	var moved: float = X.transfer(sim, HALES, str(a["with"]), "food", kg, "Wages in food for %s" % who)
	a["paid_total"] = float(a["paid_total"]) + moved
	a["paid_hours"] = float(a["paid_hours"]) + (due if moved >= kg - 0.5 else moved / maxf(float(a["rate"]), 0.01))
	return moved >= kg - 0.5


## The season over (why == ""), or cut short. Hours not worked are let go: they were never paid for.
static func _hand_end(sim, a: Dictionary, why: String) -> void:
	if a.has("ended"):
		return
	a["ended"] = sim.clock.date_text()
	var X = sim.Exchange
	var worked := _hand_worked(sim, a)
	var ids: Array = a.get("debts", [])
	for d in sim.debts:
		if ids.has(str(d["id"])) and str(d.get("status", "")) == "open":
			d["amount"] = snappedf(float(d.get("paid", 0.0)), 0.1)
			d["status"] = "paid"
			d["paid_on"] = sim.clock.date_text()
			d["closed"] = "the season ended"
	var us: String = sim.household.plural()
	var who := str(a["who"])
	var paid: String = sim.Money.dollars(roundi(float(a["paid_total"]))) if str(a["pay"]) == "coin" else "%s of food" % sim.tok("kg", float(a["paid_total"]))
	var n: Dictionary = Settlers.find(sim, str(a["with"]))
	var text := ""
	if why == "":
		text = "%s's season at the %s' ended: %d hours worked, for %s." % [who, us, roundi(worked), paid]
		if not n.is_empty() and str(a["pay"]) != "hard":
			X._regard(sim, n, "help_paid", "%s's season at the %s' was paid as agreed" % [who.split(" ")[0], us])
	else:
		text = "%s's season at the %s' was cut short (%s): %d hours worked, for %s." % [who, us, why, roundi(worked), paid]
		if not n.is_empty() and why.ends_with("couldn't pay"):
			X._regard(sim, n, float(O(sim, "hired_hand").get("unpaid_regard", -4)), "The %s couldn't pay %s what he was owed" % [us, who.split(" ")[0]])
	sim.log_event(text)
	sim.Director.chronicle(sim, "arrangement", text)


# --- A table for travellers --------------------------------------------------------------------
# The road brings people past the door (traffic.gd). A household with food to spare can feed them: for coin, or
# asking nothing. Each party that stops takes food from the stores and an hour of somebody's day; a party nobody had
# time for goes on unfed. A year on, the household is asked whether to keep it.

static func table(sim) -> Dictionary:
	for a in sim.Director.arrangements(sim):
		if str(a.get("kind", "")) == "table":
			return a
	return {}


static func _table_open(sim) -> Dictionary:
	var q := O(sim, "travellers_table")
	var us: String = sim.household.plural()
	var a := table(sim)
	if not a.is_empty():
		# A year on (the director offers nothing again sooner): keep it, or close it.
		return {"title": "The travellers' table, a year on", "need": 0.3, "review": true,
			"why": "The %s have kept a table for travellers since %s." % [us, str(a["since"])]}
	var r: Dictionary = sim.Roads.Traffic.open_trail(sim)
	if r.is_empty():
		return {}
	var passed := int((r.get("passed_by_year", {}) as Dictionary).get(str(sim.clock.year), 0))
	var lasty := int((r.get("passed_by_year", {}) as Dictionary).get(str(sim.clock.year - 1), 0))
	var want := int(q.get("min_passed_year", 20))
	if maxi(passed, lasty) < want:
		return {}
	var spare: float = sim.Exchange.spare(sim, HALES, "food")
	if spare < float(q.get("min_spare_kg", 100)):
		return {}
	var cook := _cook(sim)
	if cook.is_empty():
		return {}
	var cities: Dictionary = sim.Roads.Traffic.C(sim).get("cities", {})
	return {"title": "A table for travellers", "need": clampf(float(maxi(passed, lasty)) / 80.0, 0.3, 0.8), "cook": str(cook.get("name", "")), "passed": maxi(passed, lasty), "spare": spare,
		"down": str(cities.get("down", "the lower towns")),
		"why": "%d have passed on the road %s, and the %s have %s of food beyond what they keep by." % [maxi(passed, lasty), "this year" if passed >= lasty else "in a year", us, sim.tok("kg", spare)]}


## Who would keep the table: the woman of the house if there is one grown, else the eldest of 14 or more who isn't the head.
static func _cook(sim) -> Dictionary:
	var living: Array = sim.household.living()
	var best: Dictionary = {}
	for m in living:
		var age := Household.age_of(m, sim.clock)
		if age < 14:
			continue
		if str(m.get("sex", "")) == "female" and age >= 18:
			return m
		if best.is_empty() or (m != living[0] and best == living[0]):
			best = m
	return best


static func _table_ask(sim, info: Dictionary) -> Dictionary:
	var q := O(sim, "travellers_table")
	var us: String = sim.household.plural()
	var kg := float(q.get("kg_per_cover", 0.8))
	var cents := int(q.get("cents_per_cover", 12))
	if bool(info.get("review", false)):
		var a := table(sim)
		var took := (" and took %s" % sim.Money.dollars(int(a["cents"]))) if str(a["pay"]) == "coin" else ", asking nothing"
		var text := "The %s have kept a table for travellers since %s. In that time they fed %d, in %d parties, from %s of food%s. %d parties went on unfed for want of a free hand." % [
			us, str(a["since"]), int(a["covers"]), int(a["parties"]), sim.tok("kg", float(a["kg"])), took, int(a["turned"])]
		return {"from": "road", "title": "The travellers' table, a year on", "text": text, "review": true, "options": [
			{"id": "go_on", "label": "Keep the table", "detail": "As it has been."},
			{"id": "close", "label": "Close it", "detail": "The door is a farmhouse door again. Strangers in need still come to it as they always have."}]}
	var first := str(info.get("cook", "")).split(" ")[0]
	var text2 := "Travellers on the road have been asking at the door for a meal: %s. The nearest table is in %s. %s could keep one. " % [str(info["why"]).trim_suffix("."), str(info["down"]), first]
	text2 += "A party that stops is one to six people; each takes about %s of food from the stores, and the party an hour of somebody's day. A party nobody has time for goes on unfed." % sim.tok("kg", kg)
	return {"from": "road", "title": "A table for travellers", "text": text2, "cook": str(info.get("cook", "")), "options": [
		{"id": "coin", "label": "Keep a table, for coin", "detail": "A plain meal at a shilling a head (%d cents): what a country house asked." % cents},
		{"id": "free", "label": "Feed whoever asks, and take nothing", "detail": "More will stop. The food goes out and nothing comes in but the name of an open house."},
		{"id": "no", "label": "The door stays a farmhouse door", "detail": "They ride on to %s. Strangers in need still come to the door as they always have." % str(info["down"])}]}


static func _table_answer(sim, req: Dictionary, option_id: String) -> Dictionary:
	var us: String = sim.household.plural()
	var d: Dictionary = sim.Director.rec(sim)
	if bool(req.get("review", false)):
		var a := table(sim)
		if option_id == "close" and not a.is_empty():
			_table_end(sim, a, "")
			(d["arrangements"] as Array).erase(a)
			return {"kind": "lives", "mark": "The %s closed their table for travellers, after %d fed." % [us, int(a["covers"])]}
		return {}
	if option_id == "no":
		sim.log_event("The %s keep no table for the road." % us)
		return {"way": "kept", "label": "the travellers on the road", "what": "kept no table for them"}
	var t: int = sim.Exchange.today(sim)
	var a2 := {"id": "arr_%03d" % (int(d.get("arranged", 0)) + 1), "kind": "table", "opening": "travellers_table", "pay": option_id, "cook": str(req.get("cook", "")),
		"since": sim.clock.date_text(), "since_day": t, "covers": 0, "parties": 0, "turned": 0, "cents": 0, "kg": 0.0, "month_covers": 0, "month_cents": 0}
	d["arranged"] = int(d.get("arranged", 0)) + 1
	(d["arrangements"] as Array).append(a2)
	var terms := "for coin, a shilling a head" if option_id == "coin" else "asking nothing"
	sim.log_event("The %s keep a table for travellers on the road, %s." % [us, terms])
	return {"way": "traded" if option_id == "coin" else "shared", "label": "the travellers on the road", "what": "began to keep a table for them, %s" % terms,
		"kind": "lives" if option_id == "coin" else "treats", "mark": "The %s began to keep a table for travellers on the road, %s." % [us, terms]}


## A traveller passes (money.gd, for each passer the day it is on the road): the party may stop to eat.
static func passer(sim, p: Dictionary) -> void:
	var a := table(sim)
	if a.is_empty() or sim.household.living().is_empty() or sim.Sickness.shut(sim):
		return  # (no table kept; or the household is keeping to itself until a sickness has passed: step 60)
	var q := O(sim, "travellers_table")
	var kind := str(p.get("kind", ""))
	var chance := float((q.get("stop_chance", {}) as Dictionary).get(kind, 0.5))
	if str(a["pay"]) == "free":
		chance = minf(chance * float(q.get("free_stop_factor", 1.5)), 1.0)
	# Settled by the day, the party and the world's seed: the same game plays the same.
	var roll := absi(hash("table-%d-%s-%s-%d-%s" % [int(p.get("day", 0)), kind, str(p.get("dir", "")), int(p.get("start", 0)), str(sim.rng.seed)]))
	if float(roll % 1000) / 1000.0 >= chance:
		return
	var waiting: int = sim.tasks.filter(func(t): return str(t.get("action", "")) == "keep_table").size()
	var cr: Array = (q.get("covers", {}) as Dictionary).get(kind, [1, 2])
	var covers := int(cr[0]) + (roll / 1000) % (int(cr[1]) - int(cr[0]) + 1)
	var kg := float(covers) * float(q.get("kg_per_cover", 0.8))
	if waiting >= int(q.get("max_parties_a_day", 3)) or sim.Exchange.spare(sim, HALES, "food") < kg:
		a["turned"] = int(a["turned"]) + 1
		return
	var door: Vector2 = sim.hay_home()
	sim._queue("keep_table", false, {"hours": float(q.get("hours_per_party", 1.0)), "site": {"x": door.x, "z": door.y}, "covers": covers, "kg": kg,
		"cents": covers * int(q.get("cents_per_cover", 12)) if str(a["pay"]) == "coin" else 0, "party": str(p.get("label", "travellers")), "day": int(p.get("day", sim.Exchange.today(sim))),
		"traveller": kind, "start": int(p.get("start", 0))})
	sim._assign_tasks()


## Somebody of the household gave the hour: the party is fed, from the stores, and pays if the table is kept for coin.
static func table_served(sim, task: Dictionary, m: Dictionary) -> void:
	var a := table(sim)
	if a.is_empty():
		return
	var X = sim.Exchange
	var took: Dictionary = X._take(sim, HALES, "food", float(task.get("kg", 0.0)))
	var kg := float(took.get("total", 0.0))
	var covers := int(task.get("covers", 1))
	var cents := int(task.get("cents", 0))
	a["covers"] = int(a["covers"]) + covers
	a["parties"] = int(a["parties"]) + 1
	a["kg"] = float(a["kg"]) + kg
	a["month_covers"] = int(a["month_covers"]) + covers
	var party := str(task.get("party", "travellers"))
	party = party.substr(0, 1).to_upper() + party.substr(1)
	if cents > 0:
		var pu: Dictionary = sim.Money.purse(sim)
		pu["cents"] = int(pu["cents"]) + cents
		pu["earned"] = int(pu["earned"]) + cents
		a["cents"] = int(a["cents"]) + cents
		a["month_cents"] = int(a["month_cents"]) + cents
		sim.log_event(sim.our("%s ate at the Hales' table: %d fed, for %s. %s kept it.") % [party, covers, sim.Money.dollars(cents), Household.first_name(m)])
	else:
		sim.log_event(sim.our("%s ate at the Hales' table: %d fed, nothing asked. %s kept it.") % [party, covers, Household.first_name(m)])
	Household.add_history(m, sim.clock.date_text(), "Kept the table for %s (%d fed)" % [str(task.get("party", "travellers")), covers])
	# They ate in the house, among the family: what they carry up the road may stay behind (step 60).
	sim.Sickness.stranger(sim, str(task.get("traveller", "wagon")), sim.household.living(), float(task.get("hours", 1.0)), "table",
		"%d-%s" % [int(task.get("start", 0)), str(task.get("party", ""))], sim.our("It came with travellers fed at the Hales' table: %s.") % str(task.get("party", "travellers")))
	# And over the meal they may speak of the country they came through (step 62).
	sim.Finding.told(sim, "at_the_table", "%s at the household's table" % sim.Finding.speaker(str(task.get("traveller", ""))), "drover" if str(task.get("traveller", "")) == "drover" else "up",
		"table-%d-%s" % [int(task.get("start", 0)), str(task.get("party", ""))])


## Each dawn: yesterday's parties that nobody had an hour for have gone on. On the 1st: what the children saw of it.
static func _table_day(sim, a: Dictionary, t: int) -> bool:
	if a.has("ended"):
		return true
	for task in sim.tasks.duplicate():
		if str(task.get("action", "")) == "keep_table" and int(task.get("day", t)) < t:
			for m in sim.household.members:
				if int(m.get("task", 0)) == int(task["id"]):
					m["task"] = 0
			sim.tasks.erase(task)
			a["turned"] = int(a["turned"]) + 1
	if sim.clock.day == 1 and int(a["month_covers"]) > 0:
		if str(a["pay"]) == "coin":
			sim.Exchange.witness_label(sim, "the travellers on the road", "earned", "fed %d of them for coin last month: %s" % [int(a["month_covers"]), sim.Money.dollars(int(a["month_cents"]))])
		else:
			sim.Exchange.witness_label(sim, "the travellers on the road", "shared", "fed %d of them last month, nothing asked" % int(a["month_covers"]))
		a["month_covers"] = 0
		a["month_cents"] = 0
	return false


static func _table_end(sim, a: Dictionary, _why: String) -> void:
	if a.has("ended"):
		return
	a["ended"] = sim.clock.date_text()
	for task in sim.tasks.duplicate():
		if str(task.get("action", "")) == "keep_table":
			for m in sim.household.members:
				if int(m.get("task", 0)) == int(task["id"]):
					m["task"] = 0
			sim.tasks.erase(task)
	var text: String = "The %s' table for travellers closed: %d fed since %s, from %s of food%s." % [sim.household.plural(), int(a["covers"]), str(a["since"]), sim.tok("kg", float(a["kg"])),
		(", for %s" % sim.Money.dollars(int(a["cents"]))) if str(a["pay"]) == "coin" else ""]
	sim.log_event(text)
	sim.Director.chronicle(sim, "arrangement", text)
