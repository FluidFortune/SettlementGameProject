## Clark Beddows comes back (owner, 1 Dec): "Clark Beddows could always come back through in 1827 seeing a chance to
## thin his herd and settle down for a while." In May 1827 he rides up the road with his bull, two cows in milk and two
## heifers. He asks the Hales where he might settle: a township lot, lodging in their old cabin while he builds if it
## stands empty, or nowhere (he sells a few head and rides on). Families with no milk cow can buy one from him; the
## Hales are offered a heifer.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")

const ID := "household_000016"


static func arrival(sim) -> Dictionary:
	for a in Settlers.data(sim).get("arrivals", []):
		if str(a["id"]) == ID:
			return a
	return {}


static func clark(sim) -> Dictionary:
	return Settlers.find(sim, ID)


static func came_before(sim) -> String:
	for v in sim.visits:
		if str(v.get("kind", "")) == "clark":
			return str(v.get("status", ""))
	return ""


static func day_start(sim) -> void:
	if sim.household == null or sim.features.has("clark_returned"):
		return
	var a := arrival(sim)
	if a.is_empty():
		return
	var due: Array = Settlers.arrival_date(sim, a)
	if Settlers.today_no(sim) < Settlers._day_no(due[0], due[1], due[2]):
		return
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "clark_returns"):
		return
	_ask(sim)


static func old_cabin_free(sim) -> Dictionary:
	var oc: Dictionary = sim.find_building("building_000001")
	if oc.is_empty() or str(oc.get("id", "")) == str(sim.household.home):
		return {}
	if not sim.Property.active_lease(sim, str(oc["id"])).is_empty():
		return {}
	return oc


static func _ask(sim) -> void:
	var before := came_before(sim)
	var head := ("Clark Beddows, the drover who wintered in your old cabin in 1824," if sim.household.plural() == "Hales" else "Clark Beddows, the drover who wintered in the Hales' old cabin in 1824,") \
		if before in ["staying", "gone"] else "Clark Beddows, the drover the back country calls The Phantom,"
	if before != "" and not before in ["staying", "gone"]:
		head = "Clark Beddows, the drover the Hales turned away in the winter of 1824,"
	var text: String = sim.our("%s rides up the new road driving his bull, two cows in milk and two heifers. He's tired of the back country. With families coming into the valley who have no milk cow, he means to thin his herd here and settle down a while. He asks the Hales where a man might stake a place.") % head
	var options: Array = []
	var oc := old_cabin_free(sim)
	if not oc.is_empty():
		options.append({"id": "lodge", "label": "Take a township lot, and lodge in our old cabin while he builds", "detail": "He pays in work, as he did before."})
	options.append({"id": "lot", "label": "Point him to a township lot", "detail": "He camps on it and builds."})
	options.append({"id": "pass", "label": "There's no room for him here", "detail": "He sells a few head and rides on."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "clark_returns", "from": "road", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Clark Beddows is back", "text": text, "options": options, "status": "pending"}
	sim.Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	sim.features["clark_returned"] = sim.clock.date_text()
	var a := arrival(sim)
	if option_id == "pass":
		sim.log_event("Clark Beddows sells what he can and rides on up the valley.")
		_sell(sim, {}, a)
		_offer_heifer(sim, {}, a)
		sim.Exchange.witness_label(sim, "Clark Beddows", "refused", "told him there was no room for him in the valley")
		return
	Settlers._arrive(sim, a)
	var n := clark(sim)
	if n.is_empty():
		return
	var before := came_before(sim)
	sim.Exchange._regard(sim, n, 8.0 if before in ["staying", "gone"] else 2.0, sim.our("The Hales found me a place to settle"))
	if option_id == "lodge":
		var oc := old_cabin_free(sim)
		if not oc.is_empty():
			var terms := {"kind": "work", "hours_per_week": 6, "also": "a heifer calf next spring"}
			sim.Property.start_lease(sim, str(oc["id"]), "household", ID, "Clark Beddows", 0, terms)
			n["lodging"] = str(oc["id"])
			n["lodging_pos"] = {"x": float(oc["position"]["x"]), "z": float(oc["position"]["z"])}
			n["capacity"] = (n["home_capacity"] as Dictionary).duplicate()
			(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Lodged again in the Hales' old cabin, while he builds on his lot")})
	sim.Exchange.witness_label(sim, "Clark Beddows", "shared" if option_id == "lot" else "traded", "found him a place to settle")
	_sell(sim, n, a)
	_offer_heifer(sim, n, a)


## His cows go to families with none who can pay: in coin, or on Jonas Reed's book if Jonas trusts them.
static func _sell(sim, n: Dictionary, a: Dictionary) -> void:
	var herd: Array = (n.get("animals", []) if not n.is_empty() else (a.get("animals", []) as Array).duplicate(true)) as Array
	var for_sale: Array = herd.filter(func(x): return str(x.get("role", "")) == "milk" and bool(x.get("alive", true)) and not str(x.get("name", "")) in ["Fawn", "Ivy"])
	var price := int(Settlers.data(sim).get("clark_cow_cents", 800))
	var sold := 0
	for o in sim.neighbors:
		if sold >= 2 or for_sale.is_empty():
			break
		if o == n or o.has("left") or Settlers.living(o).is_empty() or str(o.get("kind", "")) == "trader":
			continue
		if (o.get("animals", []) as Array).any(func(x): return str(x.get("species", "")) == "cow" and str(x.get("sex", "female")) == "female" and bool(x.get("alive", true))):
			continue
		var coin := int(o["stock"].get("coin", 0))
		var how := ""
		if coin >= price:
			o["stock"]["coin"] = coin - price
			how = "for %s in coin" % sim.Money.dollars(price)
		else:
			# Coin as far as it goes, the rest on Jonas Reed's book if he'll carry it.
			var rest := price - coin
			if not (sim.Trader.settled(sim) and sim.Trader.may_carry(sim, o, rest)):
				continue
			o["stock"]["coin"] = 0
			var bk: Dictionary = sim.Trader.book(sim, o)
			if int(bk.get("owed", 0)) == 0:
				bk["since_no"] = Settlers.today_no(sim)
			bk["owed"] = int(bk.get("owed", 0)) + rest
			o["store_debt"] = int(bk["owed"])
			(bk["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s of a cow from Clark Beddows on account" % sim.Money.dollars(rest)})
			how = ("for %s in coin and %s on Jonas Reed's book" % [sim.Money.dollars(coin), sim.Money.dollars(rest)]) if coin > 0 else "on Jonas Reed's book, %s" % sim.Money.dollars(price)
		if not n.is_empty():
			n["stock"]["coin"] = int(n["stock"].get("coin", 0)) + price
		var cow: Dictionary = for_sale.pop_back() if not for_sale.is_empty() else {}
		if cow.is_empty():
			break
		herd.erase(cow)
		cow["owner"] = str(o["id"])
		cow["id"] = "%s_cow_c%d" % [o["id"], sold + 1]
		(cow["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought from Clark Beddows by the %s" % Settlers.plural(o)})
		if not o.has("animals"):
			o["animals"] = []
		(o["animals"] as Array).append(cow)
		sim.Cattle.ensure(sim, o)
		(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought %s, a cow, from Clark Beddows %s" % [str(cow.get("name", "a cow")), how]})
		sim.log_event("The %s bought %s from Clark Beddows %s." % [Settlers.plural(o), str(cow.get("name", "a cow")), how])
		sold += 1


static func _offer_heifer(sim, n: Dictionary, a: Dictionary) -> void:
	var herd: Array = (n.get("animals", []) if not n.is_empty() else a.get("animals", [])) as Array
	var heifer: Dictionary = {}
	for x in herd:
		if str(x.get("name", "")) in ["Fawn", "Ivy"] and bool(x.get("alive", true)):
			heifer = x
	if heifer.is_empty():
		return
	var c := int(Settlers.data(sim).get("clark_heifer_cents", 600))
	var opts: Array = []
	if int(sim.Money.purse(sim).get("cents", 0)) >= c:
		opts.append({"id": "coin", "label": "Buy her for %s" % sim.Money.dollars(c), "detail": "From the purse."})
	opts.append({"id": "work", "label": "Buy her for 40 hours of work", "detail": "Owed to him over the summer."})
	opts.append({"id": "decline", "label": "Not now", "detail": "He keeps her."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "clark_heifer", "from": ID if not n.is_empty() else "road", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Clark Beddows offers a heifer", "text": sim.our("Clark offers the Hales %s, a two-year-old heifer, to bring into milk when she calves: another cow in milk for the household, and a calf a year after.") % str(heifer["name"]),
		"options": opts, "status": "pending", "heifer": str(heifer["id"]), "cents": c}
	sim.Exchange._ask(sim, req)


static func answer_heifer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	if option_id == "decline":
		return
	var n := clark(sim)
	var herd: Array = (n.get("animals", []) if not n.is_empty() else (arrival(sim).get("animals", []) as Array).duplicate(true)) as Array
	var h: Dictionary = {}
	for x in herd:
		if str(x["id"]) == str(req.get("heifer", "")):
			h = x
	if h.is_empty():
		return
	herd.erase(h)
	if option_id == "coin":
		if not sim.Money.spend(sim, int(req.get("cents", 600)), false, "a heifer from Clark Beddows", "Clark Beddows"):
			return
		if not n.is_empty():
			n["stock"]["coin"] = int(n["stock"].get("coin", 0)) + int(req.get("cents", 600))
	elif not n.is_empty():
		sim.Exchange.add_debt(sim, "hales", ID, "hours", 40.0, 75, "a heifer from Clark Beddows")
	var rec := (h as Dictionary).duplicate(true)
	rec.erase("owner")
	rec["id"] = "animal_clark_%s" % str(h.get("name", "heifer")).to_lower()
	rec["role"] = "milk"
	(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Came to the %s from Clark Beddows" % sim.household.plural()})
	sim.ensure_animal_defaults(rec)
	sim.household.animals.append(rec)
	sim.log_event("The %s have bought %s, a heifer, from Clark Beddows." % [sim.household.plural(), str(h.get("name", ""))])
	sim.Exchange.witness_label(sim, "Clark Beddows", "traded", "bought a heifer from him")
	sim.world_changed.emit()
	sim.changed.emit()
