## Jonas Reed's trading post, then his store (owner, 30 Nov).
##
## "Some time in 1826 there should be a trading post set up. The trading post won't be a family, it will be an
## individual. He won't require a full cabin or a large claim. The post and the man's residence should be set up
## on the wagon trail that gets built in 1826 and the negotiation for a spot should be across the trail from the
## Hale plot." Jonas Reed, the merchant who has come up the valley twice a year, settles once the trail is cut.
## The Hales set the terms for the spot (or refuse, and he goes up the road). He buys hay, food and firewood for
## coin and sells flour and salt; travellers stop at his post; the families trade with him. In 1827, as the
## newcomers come, the post becomes a store, with tools and credit on the books.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const HALES := "hales"


static func R(sim) -> Dictionary:
	return sim.Township.T(sim).get("trader", {})


static func trader(sim) -> Dictionary:
	for n in sim.neighbors:
		if str(n.get("kind", "")) == "trader":
			return n
	return {}


static func settled(sim) -> bool:
	var n := trader(sim)
	return not n.is_empty() and not n.has("left")


static func post(sim) -> Dictionary:
	var n := trader(sim)
	if n.is_empty():
		return {}
	for b in n.get("buildings", []):
		if str(b.get("type", "")) in ["store", "trading_post"] and str(b.get("status", "")) == "complete":
			if str(b["type"]) == "store":
				return b
	for b in n.get("buildings", []):
		if str(b.get("type", "")) == "trading_post" and str(b.get("status", "")) == "complete":
			return b
	return {}


static func has_store(sim) -> bool:
	return str(post(sim).get("type", "")) == "store"


## Open for trade: his post (or store) is built, or he trades from his wagon while it goes up.
static func open(sim) -> bool:
	return settled(sim)


# --- He comes, and asks for a spot ----------------------------------------------------------

static func day_start(sim) -> void:
	if not trader(sim).is_empty():
		_month_day(sim)
		_maybe_store(sim)
		return
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "trader_spot"):
		return
	if sim.clock.year < 1826:
		return
	var road: Dictionary = sim.Roads.trail(sim)
	var t := Settlers.today_no(sim)
	var ready := false
	if not road.is_empty() and str(road.get("status", "")) == "complete":
		var built := str(road.get("built", ""))
		var after := int(R(sim).get("arrive_after_trail_days", 10))
		ready = Settlers.month_in(sim, R(sim).get("months", [5, 6, 7, 8, 9, 10])) and t >= int(road.get("built_no", t - after)) + after
	var fb: Dictionary = R(sim).get("fallback", {"month": 10, "day": 1})
	if t >= Settlers._day_no(1826, int(fb.get("month", 10)), int(fb.get("day", 1))):
		ready = true
	if ready:
		_ask_spot(sim)


## Across the trail from the Hales' house: the trail point nearest the house, on the side away from their lot.
static func spot(sim, far := false) -> Dictionary:
	var pts: Array = sim.Township._trail_points(sim)
	if pts.is_empty():
		return {}
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var side := float(sim.Roads.plan_line(sim).get("side", 1.0))
	var best := 0
	var bd := INF
	for i in pts.size():
		var d := Vector2(float(pts[i][0]), float(pts[i][1])).distance_to(Vector2(home.x, home.z))
		if d < bd:
			bd = d
			best = i
	if far:
		best = clampi(best + (pts.size() / 3 if best < pts.size() / 2 else -pts.size() / 3), 0, pts.size() - 1)
	var lm: Dictionary = R(sim).get("lot_m", {"frontage": 40, "depth": 45})
	var depth := float(lm.get("depth", 45))
	var px := float(pts[best][0])
	var pz := float(pts[best][1])
	var lot := {"x": snappedf(px + side * (float(R(sim).get("across_trail_m", 8)) + depth / 2.0), 0.1), "z": snappedf(pz, 0.1),
		"width": depth, "depth": float(lm.get("frontage", 40)), "rotation_y_degrees": 0.0}
	# Slide along the road until it's clear of every claim.
	for k in 40:
		var clear := true
		for c in sim.claims:
			if sim.claims_overlap(lot, c):
				clear = false
		if clear:
			break
		lot["z"] = float(lot["z"]) + (6.0 if k % 2 == 0 else -6.0) * float(k + 1)
	return lot


static func _ask_spot(sim) -> void:
	var tm: Dictionary = R(sim).get("terms", {})
	var c := int(tm.get("coin", {}).get("cents", 500))
	var fk := float(tm.get("goods", {}).get("flour_kg", 44))
	var pct := int(tm.get("share", {}).get("percent", 10))
	var road_word := "the new road" if not sim.Roads.trail(sim).is_empty() else "the line the road will take"
	var text := "Jonas Reed, the merchant who has come up the valley with his mule and packs twice a year, comes to the house without them. He means to stay. With a road through the valley and families coming, he wants to keep a trading post: a small log building on %s, with his room behind the counter, across the road from your lot. He would buy hay, food and firewood for coin, and sell flour and salt and what the wagons bring up from Haldane. He asks the Hales for leave to build there: the land is nobody's yet, but it's at your door." % road_word
	text = sim.our(text)
	var options: Array = [
		{"id": "free", "label": "Give him the spot, freely", "detail": sim.our("He won't forget it: the Hales get a better price at his counter.")},
		{"id": "coin", "label": "For %s in coin" % sim.Money.dollars(c), "detail": "Paid now."},
		{"id": "goods", "label": "For half a barrel of flour (%s)" % sim.tok("kg", fk), "detail": "Paid now, from his first wagon."},
		{"id": "share", "label": "For a tenth of his takings", "detail": "Paid each month in coin. He'll agree, and grumble."},
		{"id": "refuse", "label": "Refuse", "detail": "He builds farther up the road, and remembers."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "trader_spot", "from": "road", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Jonas Reed asks for a spot on the road", "text": text, "options": options, "status": "pending"}
	sim.Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var tm: Dictionary = (R(sim).get("terms", {}) as Dictionary).get(option_id, {})
	var n := _arrive(sim, option_id == "refuse")
	n["terms"] = option_id
	n["hales_price"] = float(tm.get("hales_price", 1.0))
	n["terms_with"] = sim.household.plural()  # (whoever the deal was made with: step 51)
	sim.Exchange._regard(sim, n, float(tm.get("regard", 0.0)), sim.our({"free": "The Hales gave me my spot on the road", "coin": "Paid the Hales for my spot",
		"goods": "Paid the Hales half a barrel of flour for my spot", "share": "The Hales take a tenth of my takings", "refuse": "The Hales wouldn't have me across the road"}.get(option_id, "")))
	var pu: Dictionary = sim.Money.purse(sim)
	match option_id:
		"coin":
			var c := int(tm.get("cents", 500))
			pu["cents"] = int(pu["cents"]) + c
			n["stock"]["coin"] = int(n["stock"].get("coin", 0)) - c
			sim.log_event(sim.our("Jonas Reed paid the Hales %s for his spot across the road.") % sim.Money.dollars(c))
		"goods":
			sim.add_food("provisions", float(tm.get("flour_kg", 44)))
			sim.log_event(sim.our("Jonas Reed paid the Hales half a barrel of flour for his spot across the road."))
		"share":
			n["share_percent"] = int(tm.get("percent", 10))
			sim.log_event(sim.our("Jonas Reed will pay the Hales a tenth of his takings, monthly, for his spot across the road."))
		"free":
			sim.log_event(sim.our("The Hales gave Jonas Reed his spot across the road, freely."))
		_:
			sim.log_event(sim.our("The Hales refused Jonas Reed. He's building farther up the road."))
	var way := {"free": "shared", "coin": "traded", "goods": "traded", "share": "traded", "refuse": "refused"}.get(option_id, "traded") as String
	sim.Exchange.witness_label(sim, "Jonas Reed, the merchant", way, {"free": "gave him the spot on the road", "refuse": "turned him away from the spot across the road"}.get(option_id, "let him the spot on the road for a price"))
	sim.world_changed.emit()
	sim.changed.emit()


static func _arrive(sim, far: bool) -> Dictionary:
	var r := R(sim)
	var lot := spot(sim, far)
	var m := {"id": str(r.get("person_id", "person_000501")), "name": str(r.get("name", "Jonas Reed")), "sex": "male", "born": (r.get("born", {}) as Dictionary).duplicate(),
		"role": "head", "skills": {"fell_timber": 0.4, "build": 0.45, "chop_firewood": 0.5, "fetch_water": 0.5}}
	Household.ensure_defaults(m)
	var n := {"id": str(r.get("id", "household_000005")), "kind": "trader", "zone": sim.active_zone, "family_name": "Reed", "plural": "Reed household",
		"members": [], "stock": (r.get("stock", {}) as Dictionary).duplicate(), "capacity": (r.get("capacity", {}) as Dictionary).duplicate(),
		"home_capacity": (r.get("capacity", {}) as Dictionary).duplicate(), "arrived": sim.clock.date_text(), "arrived_no": Settlers.today_no(sim),
		"buildings": [], "plan": [], "home": "", "claim": "", "garden": {"state": "trader", "hours": 0.0},
		"history": [{"date": sim.clock.date_text(), "event": "Jonas Reed settled in the valley, to keep a trading post on the road"}],
		"builds": "trading_post", "ledger": {"takings": 0, "month": {}}}
	m["household"] = n["id"]
	Household.add_history(m, sim.clock.date_text(), "Settled in the valley to keep a trading post")
	n["members"].append(m)
	sim.neighbors.append(n)
	var claim := {"id": "claim_%06d" % (sim.claims.size() + 1), "zone": sim.active_zone, "holder": n["id"], "holder_name": "Reed",
		"status": "claimed", "since": sim.clock.date_text(), "x": lot["x"], "z": lot["z"], "width": lot["width"], "depth": lot["depth"],
		"rotation_y_degrees": 0.0, "history": [], "lot": "trader"}
	(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Jonas Reed's lot on the road, %s, %s" % [sim.tok("land", sim.claim_area_m2(claim)), "farther up the road" if far else sim.our("across the road from the Hales")]})
	sim.claims.append(claim)
	n["claim"] = claim["id"]
	n["home_side"] = int(signf(float(lot["x"]) - sim.terrain.creek_x(float(lot["z"]))))
	sim.Township.sites_on_lot(sim, n, claim)
	# The post faces the road: put it at the road edge of the lot.
	var side := float(sim.Roads.plan_line(sim).get("side", 1.0))
	n["site"] = {"x": snappedf(float(lot["x"]) - side * (float(lot["width"]) / 2.0 - 7.0), 0.1), "z": snappedf(float(lot["z"]), 0.1)}
	n["face_deg"] = -90.0 * side  # the front (and the porch) toward the road
	sim.announce("Jonas Reed stays", "Jonas Reed has settled in the valley to keep a trading post on the road%s. Until it's built he trades from his wagon." % (" farther up the valley" if far else sim.our(", across from the Hales")))
	return n


# --- Trade --------------------------------------------------------------------------------

static func price(sim, key: String) -> float:
	return float((R(sim).get("prices", {}) as Dictionary).get(key, 0.0))


## What the Hales can do at his counter now: [{id, label, detail, ok}].
static func offers(sim) -> Array:
	var out: Array = []
	if not open(sim):
		return out
	var n := trader(sim)
	var hp := float(n.get("hales_price", 1.0))
	var pu: Dictionary = sim.Money.purse(sim)
	var cents := int(pu.get("cents", 0))
	var his := int(n["stock"].get("coin", 0))
	var hay_kg := 200.0
	var hay_c := roundi(hay_kg / 907.2 * price(sim, "hay_cents_per_ton") / hp)
	out.append({"id": "sell_hay", "label": "Sell %s of hay: %s" % [sim.tok("kg", hay_kg), sim.Money.dollars(hay_c)], "ok": sim.hay_spare() >= hay_kg and his >= hay_c and hay_room(sim) >= hay_kg,
		"detail": "From what's spare beyond the winter (%s)." % sim.tok("kg", sim.hay_spare()), "kg": hay_kg, "cents": hay_c})
	# Step 48: he sells hay too, from what the families have sold him.
	var bh_kg := float(HR(sim).get("lot_kg", 200))
	var bh_c := roundi(hay_sell_cents(sim, bh_kg) * hp)
	out.append({"id": "buy_hay", "label": "Buy %s of hay: %s" % [sim.tok("kg", bh_kg), sim.Money.dollars(bh_c)],
		"ok": float(n["stock"].get("hay", 0.0)) >= bh_kg and cents >= bh_c and sim.capacity("hay") - float(sim.stock.get("hay", 0.0)) >= bh_kg,
		"detail": "He has %s in his stack." % sim.tok("kg", float(n["stock"].get("hay", 0.0))), "kg": bh_kg, "cents": bh_c})
	var food_kg := 40.0
	var food_c := roundi(food_kg * price(sim, "food_cents_per_kg") / hp)
	out.append({"id": "sell_food", "label": "Sell %s of food: %s" % [sim.tok("kg", food_kg), sim.Money.dollars(food_c)], "ok": sim.Exchange.spare(sim, HALES, "food") >= food_kg and his >= food_c,
		"detail": "From what's spare beyond what the household keeps in hand.", "kg": food_kg, "cents": food_c})
	var wood_kg := 200.0
	var wood_c := roundi(wood_kg / 100.0 * price(sim, "firewood_cents_per_100kg") / hp)
	out.append({"id": "sell_firewood", "label": "Sell %s of firewood: %s" % [sim.tok("kg", wood_kg), sim.Money.dollars(wood_c)], "ok": sim.Exchange.spare(sim, HALES, "firewood") >= wood_kg and his >= wood_c,
		"detail": "Cut and split.", "kg": wood_kg, "cents": wood_c})
	var fl_kg := 88.0
	var fl_c := roundi(fl_kg * price(sim, "flour_cents_per_kg") * hp)
	out.append({"id": "buy_flour", "label": "Buy a barrel of flour (%s): %s" % [sim.tok("kg", fl_kg), sim.Money.dollars(fl_c)], "ok": cents >= fl_c and float(n["stock"].get("flour", 0)) >= fl_kg,
		"detail": "For the household.", "kg": fl_kg, "cents": fl_c})
	for o in sim.neighbors:
		if o.has("left") or str(o.get("kind", "")) == "trader" or Settlers.living(o).is_empty():
			continue
		if sim.Exchange.days_of(sim, str(o["id"]), "food") < 20.0:
			out.append({"id": "buy_flour_for:%s" % o["id"], "label": "Buy a barrel of flour for the %s: %s" % [Settlers.plural(o), sim.Money.dollars(fl_c)],
				"ok": cents >= fl_c and float(n["stock"].get("flour", 0)) >= fl_kg, "detail": "They have about %d days of food." % floori(sim.Exchange.days_of(sim, str(o["id"]), "food")), "kg": fl_kg, "cents": fl_c})
	var s_kg := 12.0
	var s_c := roundi(s_kg * price(sim, "salt_cents_per_kg") * hp)
	out.append({"id": "buy_salt", "label": "Buy %s of salt: %s" % [sim.tok("kg", s_kg), sim.Money.dollars(s_c)], "ok": cents >= s_c and float(n["stock"].get("salt", 0)) >= s_kg,
		"detail": "For curing meat.", "kg": s_kg, "cents": s_c})
	if has_store(sim) and not sim.knowledge.has("good_tools"):
		var tc := roundi(price(sim, "tools_cents") * hp)
		out.append({"id": "buy_tools", "label": "Buy a set of good tools: %s" % sim.Money.dollars(tc), "ok": cents >= tc,
			"detail": str(R(sim).get("store", {}).get("tools_note", "")), "cents": tc})
	return out


static func trade(sim, id: String) -> String:
	var o: Dictionary = {}
	for x in offers(sim):
		if str(x["id"]) == id:
			o = x
	if o.is_empty() or not bool(o.get("ok", false)):
		return "Not now."
	var n := trader(sim)
	var c := int(o.get("cents", 0))
	var pu: Dictionary = sim.Money.purse(sim)
	var st: Dictionary = n["stock"]
	var kg := float(o.get("kg", 0.0))
	var text := ""
	if id.begins_with("sell_"):
		var good := id.substr(5)
		if good == "hay":
			sim.stock["hay"] = float(sim.stock.get("hay", 0.0)) - kg
			st["hay"] = float(st.get("hay", 0.0)) + kg
		elif good == "food":
			sim.Exchange._take(sim, HALES, "food", kg)
			st["food"] = float(st.get("food", 0.0)) + kg
		else:
			sim.stock["firewood"] = float(sim.stock.get("firewood", 0.0)) - kg
			st["firewood"] = float(st.get("firewood", 0.0)) + kg
		st["coin"] = int(st.get("coin", 0)) - c
		pu["cents"] = int(pu["cents"]) + c
		pu["earned"] = int(pu["earned"]) + c
		text = "Sold %s of %s at Reed's for %s." % [sim.tok("kg", kg), good, sim.Money.dollars(c)]
		sim.Exchange.witness_label(sim, "Jonas Reed at his counter", "earned", "sold %s at Reed's for coin" % good)
	else:
		var for_n: Dictionary = Settlers.find(sim, id.get_slice(":", 1)) if id.begins_with("buy_flour_for:") else {}
		var what := "flour for the household"
		if id == "buy_salt":
			what = "salt"
		elif id == "buy_hay":
			what = "%s of hay" % sim.tok("kg", kg)
		elif id == "buy_tools":
			what = "a set of good tools"
		elif not for_n.is_empty():
			what = "flour for the %s" % Settlers.plural(for_n)
		if not sim.Money.spend(sim, c, not for_n.is_empty(), what, "Jonas Reed at his counter"):
			return "Not enough coin."
		st["coin"] = int(st.get("coin", 0)) + c
		_takings(sim, n, c)
		match id:
			"buy_salt":
				st["salt"] = float(st.get("salt", 0.0)) - kg
				sim.stock["salt"] = maxf(float(sim.stock.get("salt", 0.0)), minf(float(sim.stock.get("salt", 0.0)) + kg, sim.capacity("salt")))
			"buy_tools":
				sim.knowledge["good_tools"] = {"date": sim.clock.date_text(), "from": "Reed's store"}
			"buy_hay":
				st["hay"] = float(st.get("hay", 0.0)) - kg
				sim.stock["hay"] = maxf(float(sim.stock.get("hay", 0.0)), minf(float(sim.stock.get("hay", 0.0)) + kg, sim.capacity("hay")))
			_:
				st["flour"] = float(st.get("flour", 0.0)) - kg
				if for_n.is_empty():
					sim.add_food("provisions", kg)
				else:
					for_n["stock"]["food"] = float(for_n["stock"].get("food", 0.0)) + kg
					sim.Exchange._regard(sim, for_n, 10.0, "The %s bought us flour at Reed's when we were short" % sim.household.plural())
					(for_n["history"] as Array).append({"date": sim.clock.date_text(), "event": "The %s bought them a barrel of flour at Reed's" % sim.household.plural()})
		text = "Bought %s at Reed's for %s." % [what, sim.Money.dollars(c)]
	sim.log_event(text)
	sim.changed.emit()
	return text


static func _takings(sim, n: Dictionary, cents: int) -> void:
	var lg: Dictionary = n["ledger"]
	lg["takings"] = int(lg.get("takings", 0)) + cents
	var mk := "%04d-%02d" % [sim.clock.year, sim.clock.month]
	var mo: Dictionary = lg["month"]
	mo[mk] = int(mo.get(mk, 0)) + cents


## A traveller on the road may stop at the post (money.gd calls this for each passer).
static func passer(sim, p: Dictionary) -> void:
	if not open(sim):
		return
	var n := trader(sim)
	var rng: RandomNumberGenerator = sim.Roads.Traffic._rng(sim)
	if rng.randf() >= float(R(sim).get("post_revenue_chance", 0.5)):
		return
	var rr: Array = R(sim).get("post_revenue_per_passer_cents", [10, 80])
	var c := rng.randi_range(int(rr[0]), int(rr[1])) * (2 if has_store(sim) else 1)
	n["stock"]["coin"] = int(n["stock"].get("coin", 0)) + c
	_takings(sim, n, c)


# --- His month: restock, trade with the families, the Hales' share ----------------------------

static func _month_day(sim) -> void:
	var n := trader(sim)
	if n.has("left") or sim.clock.day != 1:
		return
	var st: Dictionary = n["stock"]
	var rs: Dictionary = R(sim).get("restock", {})
	# The wagon from Haldane.
	var fl := minf(float(rs.get("flour", 250)), float(rs.get("flour_cap", 900)) - float(st.get("flour", 0.0)))
	var sa := minf(float(rs.get("salt", 40)), float(rs.get("salt_cap", 200)) - float(st.get("salt", 0.0)))
	var cost := roundi((maxf(fl, 0.0) * price(sim, "flour_cents_per_kg") + maxf(sa, 0.0) * price(sim, "salt_cents_per_kg")) * float(rs.get("cost_share", 0.7)))
	if int(st.get("coin", 0)) >= cost:
		st["flour"] = float(st.get("flour", 0.0)) + maxf(fl, 0.0)
		st["salt"] = float(st.get("salt", 0.0)) + maxf(sa, 0.0)
		st["coin"] = int(st.get("coin", 0)) - cost
	# He eats his own flour.
	var need := Settlers.use_per_day(sim, n, "food") * 30.0
	var take := minf(maxf(need - float(st.get("food", 0.0)), 0.0), float(st.get("flour", 0.0)))
	st["flour"] = float(st.get("flour", 0.0)) - take
	st["food"] = float(st.get("food", 0.0)) + take
	# The families: those with plenty sell him some; those short and with coin buy flour.
	for o in sim.neighbors:
		if o.has("left") or str(o.get("kind", "")) == "trader" or Settlers.living(o).is_empty():
			continue
		var days: float = sim.Exchange.days_of(sim, str(o["id"]), "food")
		var os: Dictionary = o["stock"]
		if days > float(R(sim).get("neighbor_sell_above_days", 75)):
			var kg := snappedf(float(os.get("food", 0.0)) * 0.1, 1.0)
			var c := roundi(kg * price(sim, "food_cents_per_kg"))
			if int(st.get("coin", 0)) >= c and kg > 0.0:
				os["food"] = float(os.get("food", 0.0)) - kg
				os["coin"] = int(os.get("coin", 0)) + c
				st["coin"] = int(st.get("coin", 0)) - c
				st["food"] = float(st.get("food", 0.0)) + kg
		elif days < float(R(sim).get("neighbor_buy_below_days", 15)):
			buy_flour_for(sim, o)
	# Hay (step 48): families with more than their winter takes sell him some; his open stack weathers.
	_hay_month(sim, n)
	# Harvest: the accounts on his book are settled, in coin or in kind (owner, 1 Dec).
	var col: Dictionary = CR(sim).get("collect", {"month": 10, "day": 1})
	if sim.clock.month == int(col.get("month", 10)):
		collect(sim)
	# The Hales' tenth.
	if int(n.get("share_percent", 0)) > 0:
		var y: int = sim.clock.year if sim.clock.month > 1 else sim.clock.year - 1
		var m: int = sim.clock.month - 1 if sim.clock.month > 1 else 12
		var tk := int((n["ledger"]["month"] as Dictionary).get("%04d-%02d" % [y, m], 0))
		var share := tk * int(n["share_percent"]) / 100
		if share > 0 and int(st.get("coin", 0)) >= share:
			st["coin"] = int(st.get("coin", 0)) - share
			var pu: Dictionary = sim.Money.purse(sim)
			pu["cents"] = int(pu["cents"]) + share
			pu["earned"] = int(pu["earned"]) + share
			sim.log_event(sim.our("Jonas Reed paid the Hales their tenth of his takings: %s.") % sim.Money.dollars(share))


# --- Hay (step 48) ---------------------------------------------------------------------
# The owner, 3 Dec, on hay for 1827: "All options." Reed buys hay from families with more than they need and sells it
# to those short, the Hales included, at half again what he pays, from an open stack by the store.

static func HR(sim) -> Dictionary:
	return R(sim).get("hay", {})


static func hay_buy_cents(sim, kg: float) -> int:
	return roundi(kg / 907.2 * price(sim, "hay_cents_per_ton"))


static func hay_sell_cents(sim, kg: float) -> int:
	return roundi(hay_buy_cents(sim, kg) * float(HR(sim).get("sell_markup", 1.5)))


static func hay_room(sim) -> float:
	var n := trader(sim)
	if n.is_empty():
		return 0.0
	return maxf(float(HR(sim).get("stack_cap_kg", 8000)) - float(n["stock"].get("hay", 0.0)), 0.0)


static func _hay_month(sim, n: Dictionary) -> void:
	var st: Dictionary = n["stock"]
	var rate := float(sim.animal_rules.get("hay", {}).get("spoil_per_day_outside", 0.0008))
	st["hay"] = float(st.get("hay", 0.0)) * pow(1.0 - rate, 30.0)
	var above := float(HR(sim).get("buy_when_spare_above_kg", 400))
	for o in sim.neighbors:
		if o.has("left") or str(o.get("kind", "")) == "trader" or Settlers.living(o).is_empty():
			continue
		var spare: float = sim.Cattle.hay_spare(sim, o) if not sim.Cattle.herd(o).is_empty() else 0.0
		if spare < above:
			continue
		var kg := floorf(minf(spare * float(HR(sim).get("buy_share", 0.4)), hay_room(sim)) / 50.0) * 50.0
		var c := hay_buy_cents(sim, kg)
		if kg < 100.0 or int(st.get("coin", 0)) < c:
			continue
		o["stock"]["hay"] = float(o["stock"]["hay"]) - kg
		o["stock"]["coin"] = int(o["stock"].get("coin", 0)) + c
		st["coin"] = int(st.get("coin", 0)) - c
		st["hay"] = float(st.get("hay", 0.0)) + kg
		(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Sold %s of hay to Jonas Reed for %s" % [sim.tok("kg", kg), sim.Money.dollars(c)]})
		sim.log_event("The %s sold Jonas Reed %s of hay they could spare, for %s." % [Settlers.plural(o), sim.tok("kg", kg), sim.Money.dollars(c)])


## A family short of hay buys it at his stack, for coin or on his book if he trusts them. Returns the kg sold.
static func sell_hay_to(sim, o: Dictionary, want_kg: float) -> float:
	if not open(sim):
		return 0.0
	var n := trader(sim)
	var st: Dictionary = n["stock"]
	var os: Dictionary = o["stock"]
	var kg := floorf(minf(want_kg, float(st.get("hay", 0.0))) / 50.0) * 50.0
	kg = minf(kg, maxf(float(o.get("capacity", {}).get("hay", 9000)) - float(os.get("hay", 0.0)), 0.0))
	if kg < 50.0:
		return 0.0
	var c := hay_sell_cents(sim, kg)
	var credit := false
	if int(os.get("coin", 0)) < c:
		if not may_carry(sim, o, c):
			return 0.0
		credit = true
	if credit:
		var bk := book(sim, o)
		if int(bk.get("owed", 0)) == 0:
			bk["since_no"] = Settlers.today_no(sim)
		bk["owed"] = int(bk.get("owed", 0)) + c
		o["store_debt"] = int(bk["owed"])
		(bk["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s of hay on account, %s" % [sim.tok("kg", kg), sim.Money.dollars(c)]})
	else:
		os["coin"] = int(os.get("coin", 0)) - c
		st["coin"] = int(st.get("coin", 0)) + c
	_takings(sim, n, c)
	st["hay"] = float(st.get("hay", 0.0)) - kg
	os["hay"] = float(os.get("hay", 0.0)) + kg
	(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought %s of hay at Reed's%s" % [sim.tok("kg", kg), " on credit" if credit else ""]})
	sim.log_event("The %s bought %s of hay at Reed's%s." % [Settlers.plural(o), sim.tok("kg", kg), " on credit" if credit else ""])
	return kg


## A family short of food buys a barrel of flour at the post if they have the coin, or on his book if he trusts them.
static func buy_flour_for(sim, o: Dictionary) -> bool:
	if not open(sim):
		return false
	var n := trader(sim)
	var st: Dictionary = n["stock"]
	var os: Dictionary = o["stock"]
	var kg := 88.0
	var c := roundi(kg * price(sim, "flour_cents_per_kg"))
	if float(st.get("flour", 0.0)) < kg:
		return false
	var credit := false
	if int(os.get("coin", 0)) < c:
		if not may_carry(sim, o, c):
			var bk := book(sim, o)
			if not bool(bk.get("refused_noted", false)) and standing(sim, o) < float(CR(sim).get("refuse_below", 25)):
				bk["refused_noted"] = true
				(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Jonas Reed wouldn't put more on their account"})
			return false
		credit = true
	if credit:
		var bk2 := book(sim, o)
		if int(bk2.get("owed", 0)) == 0:
			bk2["since_no"] = Settlers.today_no(sim)
		bk2["owed"] = int(bk2.get("owed", 0)) + c
		o["store_debt"] = int(bk2["owed"])
		(bk2["history"] as Array).append({"date": sim.clock.date_text(), "event": "A barrel of flour on account, %s" % sim.Money.dollars(c)})
	else:
		os["coin"] = int(os.get("coin", 0)) - c
		st["coin"] = int(st.get("coin", 0)) + c
	_takings(sim, n, c)
	st["flour"] = float(st.get("flour", 0.0)) - kg
	os["food"] = float(os.get("food", 0.0)) + kg
	(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought a barrel of flour at Reed's%s" % (" on credit" if credit else "")})
	sim.log_event("The %s bought a barrel of flour at Reed's%s." % [Settlers.plural(o), " on credit" if credit else ""])
	return true


# --- The store (1827) ---------------------------------------------------------------------

static func _maybe_store(sim) -> void:
	var n := trader(sim)
	if n.has("left") or post(sim).is_empty() or has_store(sim) or n.has("store_planned"):
		return
	var sr: Dictionary = R(sim).get("store", {})
	var newcomers: int = sim.neighbors.filter(func(o): return bool(o.get("township_family", false))).size()
	var by: Dictionary = sr.get("by", {"month": 8, "day": 1})
	if newcomers < int(sr.get("after_households", 4)) and Settlers.today_no(sim) < Settlers._day_no(1827, int(by.get("month", 8)), int(by.get("day", 1))):
		return
	if sim.clock.year < 1827:
		return
	n["store_planned"] = sim.clock.date_text()
	var p: Dictionary = post(sim)
	var t: Dictionary = sim.structure_types.get("store", {})
	var pp := WorldData.vec3(p["position"])
	var b := {"id": "%s_store" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "store", "name": "Reed's store",
		"status": "under_construction", "position": {"x": pp.x, "y": 0.0, "z": pp.z + 11.0}, "rotation_y_degrees": float(n.get("face_deg", 0.0)),
		"footprint": (t.get("footprint", {}) as Dictionary).duplicate(),
		"construction": {"labor_needed": float(t.get("labor_hours", 200)), "labor_done": 0.0, "timber_needed": float(t.get("timber_logs", 30)),
			"timber_delivered": 0.0, "stone_needed": 0.0, "stone_delivered": 0.0, "builders": [], "started": sim.clock.date_text()},
		"history": [{"date": sim.clock.date_text(), "event": "Staked out beside the post: the valley needs a store"}]}
	sim.settle_record(b)
	n["buildings"].append(b)
	n["brings"] = ["store"]
	var hours := float(sr.get("help_hours", 24))
	var credit := int(sr.get("help_credit_cents", 150))
	var text := "With the new families coming up the road, Jonas Reed means to build a proper store beside his post: a frame building with a porch, shelves for tools, nails and cloth, and room to keep accounts for families who pay at harvest. He asks if the Hales can spare %d hours to help raise it, for %s of credit at his counter." % [int(hours), sim.Money.dollars(credit)]
	text = sim.our(text)
	var options: Array = [
		{"id": "help", "label": "Help raise it: %d hours for %s of credit" % [int(hours), sim.Money.dollars(credit)], "detail": "Paid into your purse when it's up."},
		{"id": "give", "label": "Help as neighbors", "detail": "%d hours, nothing asked." % int(hours)},
		{"id": "decline", "label": "Not now", "detail": "He builds it himself, slower."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "store_raising", "from": str(n["id"]), "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Reed's store", "text": text, "options": options, "status": "pending", "hours": hours, "credit": credit}
	sim.Exchange._ask(sim, req)
	sim.log_event("Jonas Reed has staked out a store beside his post.")
	sim.world_changed.emit()


static func answer_store(sim, req: Dictionary, option_id: String) -> void:
	var n := trader(sim)
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	if n.is_empty():
		return
	if option_id == "decline":
		sim.Exchange._regard(sim, n, -2.0, sim.our("The Hales wouldn't help raise the store"))
		return
	var h := float(req.get("hours", 24))
	sim.Exchange.queue_hales_help(sim, n, h, "store")
	if option_id == "help":
		n["store_credit_due"] = int(req.get("credit", 150))
		sim.Exchange._regard(sim, n, 2.0, sim.our("The Hales are helping raise the store, for credit"))
	else:
		sim.Exchange._regard(sim, n, 8.0, sim.our("The Hales are helping raise the store as neighbors"))
	sim.Exchange.witness_label(sim, "Jonas Reed", "traded" if option_id == "help" else "shared", "helped raise his store")


## The Hales' help hours land on whatever he's building (exchange.gd routes them here for the trader).
static func help_hours(sim, hours: float, who: String) -> void:
	var n := trader(sim)
	for b in n.get("buildings", []):
		if str(b.get("status", "")) != "complete" and str(b.get("type", "")) in ["store", "trading_post"]:
			var c: Dictionary = b["construction"]
			c["labor_done"] = float(c["labor_done"]) + hours
			var names: Array = c.get("builders", [])
			if not names.has(who):
				names.append(who)
			c["builders"] = names
			if float(c["labor_done"]) >= float(c["labor_needed"]) and float(c["timber_delivered"]) >= float(c["timber_needed"]):
				finish(sim, n, b)
			return


static func finish(sim, n: Dictionary, b: Dictionary) -> void:
	b["status"] = "complete"
	b["completed"] = sim.clock.date_text()
	b["construction_year"] = sim.clock.year
	var names: Array = b["construction"].get("builders", [])
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built by %s" % " and ".join(PackedStringArray(names))})
	if str(b["type"]) == "trading_post":
		n["home"] = b["id"]
		b["name"] = "Reed's trading post"
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Opened his trading post on the road"})
		sim.announce("Reed's trading post", "Jonas Reed has opened his trading post on the road. He buys hay, food and firewood for coin and sells flour and salt. Trade there from the Stores section.")
		sim.log_event("Jonas Reed has opened his trading post.")
	else:
		n.erase("brings")
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Opened his store"})
		var due := int(n.get("store_credit_due", 0))
		if due > 0:
			var pu: Dictionary = sim.Money.purse(sim)
			pu["cents"] = int(pu["cents"]) + due
			n.erase("store_credit_due")
		sim.announce("Reed's store", "Jonas Reed's store is open on the road: flour, salt, tools, nails and cloth, and accounts kept on the books for families who pay at harvest.%s" % (sim.our(" The Hales' %s of credit is in their purse.") % sim.Money.dollars(due) if due > 0 else ""))
		sim.log_event("Reed's store is open.")
	sim.world_changed.emit()
	sim.changed.emit()


# --- For the panels ---------------------------------------------------------------------------

static func lines(sim) -> Array:
	var n := trader(sim)
	if n.is_empty():
		return []
	var p := post(sim)
	var where := "store" if has_store(sim) else ("trading post" if not p.is_empty() else "trading post (going up; he trades from his wagon)")
	var lg: Dictionary = n.get("ledger", {})
	var out := ["Jonas Reed's %s: %s of flour, %s of salt on hand · takings %s" % [where, sim.tok("kg", float(n["stock"].get("flour", 0.0))),
		sim.tok("kg", float(n["stock"].get("salt", 0.0))), sim.Money.dollars(int(lg.get("takings", 0)))]]
	var terms := {"free": "his spot given freely", "coin": "his spot paid for in coin", "goods": "his spot paid for in flour", "share": "a tenth of his takings to the Hales", "refuse": "refused a spot across from the Hales"}.get(str(n.get("terms", "")), "") as String
	terms = terms.replace("the Hales", "the " + str(n.get("terms_with", "Hales")))  # (with whom the deal was made: step 51)
	if int(n.get("share_percent", 0)) <= 0 and str(n.get("terms", "")) == "share":
		terms += " (ended with them)"
	if terms != "":
		out.append("Terms: %s" % terms)
	var on_book: Array = sim.neighbors.filter(func(o): return int(book(sim, o).get("owed", 0)) > 0)
	if not on_book.is_empty():
		var tot := 0
		for o in on_book:
			tot += int(book(sim, o)["owed"])
		out.append("On his book: %s owed by %d %s, due at harvest" % [sim.Money.dollars(tot), on_book.size(), "family" if on_book.size() == 1 else "families"])
	return out



# --- His book: credit, and a family's standing with him (owner, 1 Dec) ------------------------------

static func CR(sim) -> Dictionary:
	return R(sim).get("credit", {})


static func book(sim, o: Dictionary) -> Dictionary:
	if not o.has("book"):
		o["book"] = {"standing": float(CR(sim).get("start_standing", 50)), "owed": int(o.get("store_debt", 0)), "history": []}
	return o["book"]


static func standing(sim, o: Dictionary) -> float:
	return float(book(sim, o).get("standing", 50.0))


static func standing_label(sim, o: Dictionary) -> String:
	var s := standing(sim, o)
	for pair in CR(sim).get("labels", [[70, "good"], [40, "fair"], [25, "poor"], [0, "closed"]]):
		if s >= float(pair[0]):
			return str(pair[1])
	return "closed"


## How much he'll carry for them: more as they prove good for it; half as much before he has a store.
static func limit(sim, o: Dictionary) -> int:
	var cr := CR(sim)
	var l := float(cr.get("limit_base_cents", 300)) + standing(sim, o) * float(cr.get("limit_per_point_cents", 12))
	if not has_store(sim):
		l *= float(cr.get("post_factor", 0.5))
	return roundi(l)


static func may_carry(sim, o: Dictionary, cents: int) -> bool:
	if standing(sim, o) < float(CR(sim).get("refuse_below", 25)):
		return false
	return int(book(sim, o).get("owed", 0)) + cents <= limit(sim, o)


## 1 October: each family settles what it can, coin first, then food, hay and firewood it can spare at his prices.
static func collect(sim) -> void:
	if sim.clock.day != int((CR(sim).get("collect", {}) as Dictionary).get("day", 1)):
		return
	var cr := CR(sim)
	var n := trader(sim)
	for o in sim.neighbors:
		if o == n or o.has("left") or not o.has("book"):
			continue
		var bk: Dictionary = o["book"]
		var owed := int(bk.get("owed", 0))
		if owed <= 0:
			continue
		var os: Dictionary = o["stock"]
		var paid := mini(int(os.get("coin", 0)), owed)
		os["coin"] = int(os.get("coin", 0)) - paid
		n["stock"]["coin"] = int(n["stock"].get("coin", 0)) + paid
		var kinds: Array = []
		if paid > 0:
			kinds.append("%s in coin" % sim.Money.dollars(paid))
		var food_spare := float(os.get("food", 0.0)) - Settlers.use_per_day(sim, o, "food") * float(cr.get("keep_food_days", 60))
		if paid < owed and food_spare > 0.0:
			var kg := minf(food_spare, float(owed - paid) / maxf(price(sim, "food_cents_per_kg"), 0.1))
			kg = snappedf(kg, 1.0)
			if kg > 0.0:
				os["food"] = float(os["food"]) - kg
				n["stock"]["food"] = float(n["stock"].get("food", 0.0)) + kg
				paid += roundi(kg * price(sim, "food_cents_per_kg"))
				kinds.append("%s of food" % sim.tok("kg", kg))
		var hay_spare: float = sim.Cattle.hay_spare(sim, o) if float(os.get("hay", 0.0)) > 0.0 else 0.0
		if paid < owed and hay_spare > 0.0:
			var per_kg := price(sim, "hay_cents_per_ton") / 907.2
			var hk := snappedf(minf(hay_spare, float(owed - paid) / per_kg), 1.0)
			if hk > 0.0:
				os["hay"] = float(os["hay"]) - hk
				paid += roundi(hk * per_kg)
				kinds.append("%s of hay" % sim.tok("kg", hk))
		var wood_spare := float(os.get("firewood", 0.0)) - float(cr.get("keep_firewood_kg", 400))
		if paid < owed and wood_spare > 0.0:
			var per := price(sim, "firewood_cents_per_100kg") / 100.0
			var wk := snappedf(minf(wood_spare, float(owed - paid) / per), 1.0)
			if wk > 0.0:
				os["firewood"] = float(os["firewood"]) - wk
				paid += roundi(wk * per)
				kinds.append("%s of firewood" % sim.tok("kg", wk))
		paid = mini(paid, owed)
		if owed - paid > 0 and owed - paid < 10:
			paid = owed  # he lets the odd cents go
		var frac := float(paid) / float(owed)
		var delta := float(cr.get("paid_full", 15)) if frac >= 0.999 else (float(cr.get("paid_most", 0)) if frac >= 0.5 else (float(cr.get("paid_little", -10)) if paid > 0 else float(cr.get("paid_none", -20))))
		if frac < 0.999 and Settlers.today_no(sim) - int(bk.get("since_no", Settlers.today_no(sim))) > 300:
			delta += float(cr.get("carried_year", -10))
		bk["owed"] = owed - paid
		o["store_debt"] = int(bk["owed"])
		bk["standing"] = clampf(float(bk.get("standing", 50.0)) + delta, 0.0, 100.0)
		bk.erase("refused_noted")
		if int(bk["owed"]) == 0:
			bk.erase("since_no")
		var what := "paid in full" if frac >= 0.999 else ("paid %s of %s" % [sim.Money.dollars(paid), sim.Money.dollars(owed)])
		(bk["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s at harvest (%s); standing %s" % [what, ", ".join(PackedStringArray(kinds)) if not kinds.is_empty() else "nothing to give", standing_label(sim, o)]})
		(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Settled with Jonas Reed at harvest: %s" % what})
		sim.log_event("The %s settled their account at Reed's: %s. Jonas thinks them %s for credit." % [Settlers.plural(o), what, {"good": "good", "fair": "fair", "poor": "a poor risk", "closed": "no longer good"}.get(standing_label(sim, o), "fair")])



## A newcomer family outfits itself at Reed's on arrival: flour and salt, in coin if they can spare it, else on his book.
static func outfit(sim, o: Dictionary) -> void:
	if not open(sim) or str(o.get("kind", "")) == "trader":
		return
	var of: Dictionary = R(sim).get("outfit", {})
	var n := trader(sim)
	var st: Dictionary = n["stock"]
	var fk := minf(float(of.get("flour_kg", 44)), float(st.get("flour", 0.0)))
	var sk := minf(float(of.get("salt_kg", 10)), float(st.get("salt", 0.0)))
	var c := roundi(fk * price(sim, "flour_cents_per_kg") + sk * price(sim, "salt_cents_per_kg"))
	if c <= 0:
		return
	var os: Dictionary = o["stock"]
	var how := ""
	if int(os.get("coin", 0)) - c >= int(of.get("keep_coin_cents", 250)):
		os["coin"] = int(os["coin"]) - c
		st["coin"] = int(st.get("coin", 0)) + c
		how = "paid in coin"
	elif may_carry(sim, o, c):
		var bk := book(sim, o)
		if int(bk.get("owed", 0)) == 0:
			bk["since_no"] = Settlers.today_no(sim)
		bk["owed"] = int(bk.get("owed", 0)) + c
		o["store_debt"] = int(bk["owed"])
		(bk["history"] as Array).append({"date": sim.clock.date_text(), "event": "Outfitted on account: flour and salt, %s" % sim.Money.dollars(c)})
		how = "on his book"
	else:
		return
	_takings(sim, n, c)
	st["flour"] = float(st.get("flour", 0.0)) - fk
	st["salt"] = float(st.get("salt", 0.0)) - sk
	os["food"] = float(os.get("food", 0.0)) + fk
	(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Outfitted at Reed's with flour and salt (%s), %s" % [sim.Money.dollars(c), how]})
	sim.log_event("The %s outfitted themselves at Reed's with flour and salt, %s (%s)." % [Settlers.plural(o), how, sim.Money.dollars(c)])
