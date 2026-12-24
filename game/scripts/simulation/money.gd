## The first money in the valley (owner, 30 Nov).
##
## "Starting in 1826, passers-by purchase hay. This could actually be the start of currency.
## This gives the Hales potential profit motive and gives young Thomas Hale a view of what his
## father does with gained wealth from surplus... does he distribute it to help others, or use
## it for his own prosperity only... or some mix of both?"
##
## - From 1826, travellers on the valley road with animals to feed (teamsters, drovers, emigrant
##   wagons, riders) stop to buy hay, paid in coin, if the Hales have hay to spare beyond the winter.
##   The first one asks; the Hales' answer sets the price (the going rate, dear, or not selling).
## - The coin goes in the Hales' purse. The merchant takes coin as well as food: salt and flour for
##   the household, or flour for a neighbour family that's short.
## - Thomas watches: the money coming in, and where it goes. His tally of what he's seen
##   (kept for themselves, or spent on others) is kept with the rest of what he's watched.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")

const HALES := "hales"


static func R(sim) -> Dictionary:
	return sim.Roads.Traffic.C(sim).get("hay_sales", {})


static func purse(sim) -> Dictionary:
	if sim.purse.is_empty():
		sim.purse = {"cents": 0, "earned": 0, "spent_own": 0, "spent_others": 0, "sold_kg": 0.0, "sales": 0, "policy": "", "month": {}}
	return sim.purse


static func dollars(cents: int) -> String:
	if cents < 100:
		return "%d¢" % cents
	return "$%d.%02d" % [cents / 100, cents % 100]


static func cents_for(sim, kg: float, policy: String) -> int:
	var per_ton := float((R(sim).get("price_per_ton", {}) as Dictionary).get(policy, 8.0))
	return roundi(kg / float(R(sim).get("ton_kg", 907.2)) * per_ton * 100.0)


## A passer on the road today (traffic.gd calls this for each).
static func passer(sim, p: Dictionary) -> void:
	sim.Trader.passer(sim, p)
	sim.Settlers.barter_with(sim, p)
	sim.Director.Openings.passer(sim, p)  # and may stop to eat, where the household keeps a table (step 55)
	if sim.clock.year < int(R(sim).get("from_year", 1826)):
		return
	var buy: Array = (R(sim).get("buy_kg", {}) as Dictionary).get(str(p.get("kind", "")), [0, 0])
	if float(buy[1]) <= 0.0:
		return
	var pu := purse(sim)
	var rng: RandomNumberGenerator = sim.Roads.Traffic._rng(sim)
	var kg := snappedf(rng.randf_range(float(buy[0]), float(buy[1])), 5.0)
	if sim.hay_spare() < kg:
		return
	if str(pu["policy"]) == "":
		if not sim.requests.any(func(r): return str(r.get("kind", "")) == "hay_sale_first"):
			_first_ask(sim, p, kg)
		return
	if str(pu["policy"]) == "no":
		return
	var chance := float((R(sim).get("stop_chance", {}) as Dictionary).get(str(pu["policy"]), 0.5))
	if rng.randf() >= chance:
		return
	sell(sim, str(p.get("label", "a traveller")), kg)


static func sell(sim, who: String, kg: float) -> int:
	var pu := purse(sim)
	var c := cents_for(sim, kg, str(pu["policy"]))
	sim.stock["hay"] = maxf(float(sim.stock.get("hay", 0.0)) - kg, 0.0)
	pu["cents"] = int(pu["cents"]) + c
	pu["earned"] = int(pu["earned"]) + c
	pu["sold_kg"] = float(pu["sold_kg"]) + kg
	pu["sales"] = int(pu["sales"]) + 1
	var mk := "%04d-%02d" % [sim.clock.year, sim.clock.month]
	var mo: Dictionary = pu["month"]
	mo[mk] = int(mo.get(mk, 0)) + c
	# "a drover with cattle" → "A drover with cattle" (String.capitalize() would make it "A Drover With Cattle").
	sim.log_event(sim.our("%s bought %s of hay at the Hales' for %s.") % [who.substr(0, 1).to_upper() + who.substr(1), sim.tok("kg", kg), dollars(c)])
	return c


static func _first_ask(sim, p: Dictionary, kg: float) -> void:
	var fair := cents_for(sim, kg, "fair")
	var dear := cents_for(sim, kg, "dear")
	var who := str(p.get("label", "a teamster"))
	var subject := str({"wagon": "A teamster with a freight wagon", "drover": "A drover with cattle", "emigrants": "A man with an emigrant family's wagon",
		"rider": "A rider"}.get(str(p.get("kind", "")), "A traveller"))
	var text := "%s pulls up at the house. The animals have come a long way, and the grazing along the road is poor. He'd buy %s of hay, and pay in coin: there's no money in the valley yet, but there is on the road. Hay is going for about $%d a ton down at Haldane. The %s have %s to spare beyond the winter." % [
		subject, sim.tok("kg", kg), int((R(sim).get("price_per_ton", {}) as Dictionary).get("fair", 8)), sim.household.plural(), sim.tok("kg", sim.hay_spare())]
	var options: Array = [
		{"id": "fair", "label": "Sell at the going rate: %s for %s" % [dollars(fair), sim.tok("kg", kg)], "detail": "And to others who ask, while there's hay to spare."},
		{"id": "dear", "label": "Sell dear: %s" % dollars(dear), "detail": "Half again the going rate. Fewer will stop."},
		{"id": "no", "label": "Don't sell hay", "detail": "Keep it for your own animals."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "hay_sale_first", "from": "road", "subject": subject, "date": sim.clock.date_text(), "day": sim.Exchange.today(sim),
		"title": "A traveller asks to buy hay", "text": text, "options": options, "status": "pending", "amount": kg, "who": who}
	sim.Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var pu := purse(sim)
	pu["policy"] = option_id
	if option_id == "no":
		sim.log_event("The %s won't sell their hay on the road." % sim.household.plural())
		sim.Exchange.witness_label(sim, "a traveller wanting hay", "kept", "kept the hay for their own animals")
	else:
		var c := sell(sim, str(req.get("who", "a traveller")), float(req.get("amount", 0.0)))
		var what := "sold hay for coin%s: %s, the first money in the valley" % [" at a dear price" if option_id == "dear" else "", dollars(c)]
		sim.log_event("The first money in the valley: %s, for hay." % dollars(c))
		sim.Exchange.witness_label(sim, "a traveller wanting hay", "earned", what)
	sim.changed.emit()


## The policy can be changed later (the Stores panel).
static func set_policy(sim, policy: String) -> void:
	purse(sim)["policy"] = policy
	sim.changed.emit()


## At the start of each month, Thomas takes in what last month's hay brought.
static func month_start(sim) -> void:
	if sim.clock.day != 1:
		return
	var pu := purse(sim)
	var y: int = sim.clock.year if sim.clock.month > 1 else sim.clock.year - 1
	var m: int = sim.clock.month - 1 if sim.clock.month > 1 else 12
	var c := int((pu["month"] as Dictionary).get("%04d-%02d" % [y, m], 0))
	if c > 0:
		sim.Exchange.witness_label(sim, "the travellers on the road", "earned", "sold them hay for coin: %s in %s" % [dollars(c), sim.clock.MONTH_NAMES[m - 1]])


## Spending coin (the merchant): for the household, or for a family that's short.
static func spend(sim, cents: int, for_others: bool, what: String, label: String) -> bool:
	var pu := purse(sim)
	if int(pu["cents"]) < cents:
		return false
	pu["cents"] = int(pu["cents"]) - cents
	if for_others:
		pu["spent_others"] = int(pu["spent_others"]) + cents
	else:
		pu["spent_own"] = int(pu["spent_own"]) + cents
	sim.Exchange.witness_label(sim, label, "shared" if for_others else "kept", "spent %s of the hay money on %s" % [dollars(cents), what])
	return true


## For the Stores panel.
static func lines(sim) -> Array:
	var pu := purse(sim)
	if int(pu["earned"]) <= 0 and str(pu["policy"]) == "":
		return []
	var out: Array = []
	out.append("Money: %s in hand · %s from %d hay sales (%s) · spent %s on the household, %s on others" % [
		dollars(int(pu["cents"])), dollars(int(pu["earned"])), int(pu["sales"]), sim.tok("kg", float(pu["sold_kg"])), dollars(int(pu["spent_own"])), dollars(int(pu["spent_others"]))])
	return out


## What a child has seen of the household's ways (for their card).
static func outlook(m: Dictionary) -> String:
	var saw: Dictionary = m.get("saw", {})
	var giving := int(saw.get("shared", 0))
	var keeping := int(saw.get("kept", 0)) + int(saw.get("refused", 0)) + int(saw.get("exploited", 0))
	var trading := int(saw.get("traded", 0))
	var earned := int(saw.get("earned", 0))
	if giving + keeping + trading + earned == 0:
		return ""
	# Whichever way he's seen most, if it clearly leads; otherwise a mix.
	var top := maxi(giving, maxi(keeping, trading))
	var lean := "that you keep what you need and share some of the rest"
	if top > 0 and [giving, keeping, trading].filter(func(x): return x == top).size() == 1:
		if top == giving and giving >= keeping * 2:
			lean = "that what you have is for sharing"
		elif top == keeping and keeping >= giving * 2:
			lean = "that what you have is your own to keep"
		elif top == trading:
			lean = "that a fair trade is how neighbours get along" if giving >= keeping else "that a fair trade is how you get on, and what's yours stays yours"
	var he := "He" if str(m.get("sex", "male")) == "male" else "She"
	return "What %s has seen of the family's ways: shared %d, traded %d, kept or refused %d%s. %s's learning %s." % [
		Household.first_name(m), giving, trading, keeping, (", the hay money coming in %s" % ("once" if earned == 1 else "%d times" % earned)) if earned > 0 else "", he, lean]
