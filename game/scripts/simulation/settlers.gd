extends RefCounted
## Neighbour households: families who come up the valley (data/world/settlers.json).
##
## They're simulated more simply than the player's own household: each morning
## the family plans its day (water, firewood and food first; then their garden,
## marking their claim, and raising their cabin), each job runs for its hours
## and delivers at the end, and at midnight they eat, drink and burn wood, and
## their health follows. They fell real trees and quarry real rocks on their own
## claim, wear real paths, and drink from the creek where they fetch it — which
## carries whatever comes down from upstream.
##
## Static functions taking the simulation (no preload of simulation.gd: that
## would be circular).

const Household = preload("res://scripts/simulation/household.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const SETTLERS_PATH := "res://data/world/settlers.json"
const WORK_START := 7
const WORK_END := 19


static func data(sim) -> Dictionary:
	if sim.settler_data.is_empty():
		sim.settler_data = WorldData.load_json(SETTLERS_PATH)
	return sim.settler_data


## Saves from before step 48: what a family brought with it is read again from the data, so the Whitcombs who came in
## 1826 know their hay meadow too.
static func refresh_brings(sim) -> void:
	var by_id := {}
	for a in data(sim).get("arrivals", []):
		by_id[str(a.get("id", ""))] = a
	for n in sim.neighbors:
		var a: Dictionary = by_id.get(str(n.get("id", "")), {})
		if not a.has("brings") or str(n.get("kind", "")) == "trader":
			continue
		var b: Array = n.get("brings", [])
		for p in a["brings"]:
			if not b.has(p):
				b.append(p)
		n["brings"] = b
	# A save from the first build of step 48: a family that finished a hay meadow "moved into" it. Back home.
	for n in sim.neighbors:
		var h := str(n.get("home", ""))
		if h == "" or str(n.get("kind", "")) == "gone":
			continue
		for b in n.get("buildings", []):
			if str(b["id"]) == h and not str(b.get("type", "")) in ["log_cabin", "trading_post"]:
				var cab := cabin(n)
				n["home"] = str(cab["id"]) if not cab.is_empty() and str(cab.get("status", "")) == "complete" else ""
				if str(b.get("type", "")) == "hay_meadow" and not b.has("meadow_from"):
					b["meadow_from"] = int(b.get("construction_year", sim.clock.year)) + 1


static func arrival_date(sim, a: Dictionary) -> Array:
	var start: Dictionary = sim.rules.get("start_date", {})
	var ar: Dictionary = a.get("arrive", {})
	return [int(start.get("year", 1824)) + int(ar.get("year_offset", 1)), int(ar.get("month", 4)), int(ar.get("day", 26))]


static func _day_no(y: int, m: int, d: int) -> int:
	return Clock.julian_day_number(y, m, d)


static func today_no(sim) -> int:
	return _day_no(sim.clock.year, sim.clock.month, sim.clock.day)


static func find(sim, household_id: String) -> Dictionary:
	for n in sim.neighbors:
		if str(n["id"]) == household_id:
			return n
	return {}


## Here already: a neighbour, or the family the player follows now (step 51), who'd otherwise "arrive" a second time.
static func here(sim, household_id: String) -> bool:
	return str(sim.household.id) == household_id or not find(sim, household_id).is_empty()


## Members alive and still in the valley.
static func living(n: Dictionary) -> Array:
	if n.has("left"):
		return []
	return (n["members"] as Array).filter(func(m): return Household.is_alive(m))


static func plural(n: Dictionary) -> String:
	return str(n.get("plural", str(n["family_name"]) + "s"))


# --- Arrival -------------------------------------------------------------------

## Once a day: has anyone arrived, and is it time for the first agreement?
static func day_start(sim) -> void:
	var d := data(sim)
	for a in d.get("arrivals", []):
		if here(sim, str(a["id"])) or bool(a.get("manual", false)):
			continue
		var due: Array = arrival_date(sim, a)
		var due_no := _day_no(due[0], due[1], due[2])
		var pending := int(sim.settler_pending.get(str(a["id"]), 0))
		if pending > 0:
			due_no = pending
		# Hard cut-off: after the first family, nobody new comes before the curing offer is settled.
		if not sim.neighbors.is_empty() and not may_arrive(sim):
			continue
		if today_no(sim) >= due_no:
			_arrive(sim, a)
	var fa: Dictionary = d.get("first_agreement", {})
	if not fa.is_empty() and sim.agreements.is_empty() and not sim.neighbors.is_empty():
		var first: Dictionary = sim.neighbors[0]
		if today_no(sim) >= int(first.get("arrived_no", 0)) + int(fa.get("days_after_first_arrival", 14)):
			_first_agreement(sim, fa, first)
	for n in sim.neighbors:
		if n.has("left"):
			continue
		died_out(sim, n)  # (a family whose last member has died, however it came about)
		if n.has("left"):
			continue
		_leaving_day(sim, n)
		if n.has("left"):
			continue
		_pigs_day(sim, n)
		_party_share_food(sim, n)
		sim.Property.maybe_ask_lodging(sim, n)
		_plan_day(sim, n)


## Cut-offs (owner, 29 Nov): before the curing offer of 1 August has been made
## and answered, no neighbour leaves (whatever they think of the Hales) and
## no third family moves in. Leaving itself is for later; this is the guard.
static func may_arrive(sim) -> bool:
	return sim.Exchange.cutoff_passed(sim)


static func may_leave(sim, _n: Dictionary) -> bool:
	return sim.Exchange.cutoff_passed(sim)


# --- Leaving (owner, 29 Nov) --------------------------------------------------------
## "Low regard should be the main driving factor. Hunger could come into play...
## only AFTER the curing offer is made." A family's discontent builds each day the
## Hales stand low in their eyes, faster when they're also going hungry, and eases
## when things are good. Halfway, the head of the family says they're thinking of
## moving on; at the top, they go.

static func _leaving_day(sim, n: Dictionary) -> void:
	if not may_leave(sim, n) or living(n).is_empty():
		return  # (a family with nobody living does not pack its wagon: step 59)
	var lr: Dictionary = sim.exchange_rules.get("leaving", {})
	var r: float = sim.Exchange.regard(n)
	var d := float(n.get("discontent", 0.0))
	var floor_r := float(lr.get("regard_floor", -15))
	if r < floor_r:
		d += (floor_r - r) / float(lr.get("regard_points_per_unit", 10))
	var food_days: float = sim.Exchange.days_of(sim, str(n["id"]), "food")
	if food_days < float(lr.get("hungry_below_days", 3)):
		d += float(lr.get("hunger_per_day", 0.5)) * (2.0 if r < 0.0 else 1.0)
	if r >= 0.0 and food_days >= float(lr.get("hungry_below_days", 3)):
		d -= float(lr.get("ease_per_day", 1.0))
	d = maxf(d, 0.0)
	n["discontent"] = snappedf(d, 0.01)
	var head: Dictionary = living(n)[0] if not living(n).is_empty() else {}
	if d >= float(lr.get("warn_at", 20)) and not bool(n.get("warned", false)):
		n["warned"] = true
		var text := "%s tells %s plainly: the %s are thinking of moving on, further west where land is open, or back down the valley. %s" % [
			str(head.get("name", "Their head")), sim.head_name(), plural(n),
			"They don't feel welcome here." if r < floor_r else "They can't keep fed here."]
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Thinking of moving on"})
		sim.announced.emit("The %s may leave" % plural(n), text)
		sim.log_event("The %s are thinking of leaving the valley." % plural(n))
	elif d <= 0.0 and bool(n.get("warned", false)):
		n["warned"] = false
		sim.log_event("The %s have settled down again; there's no more talk of leaving." % plural(n))
	if d >= float(lr.get("leave_at", 40)) and str(n.get("lodging", "")) != "" and sim.Property.winter_now(sim):
		# Lodging through the winter, they've nowhere to go until spring (step 29).
		if not bool(n.get("stuck_logged", false)):
			n["stuck_logged"] = true
			sim.log_event("The %s would leave if they could, but there's nowhere to go before spring." % plural(n))
		return
	if d >= float(lr.get("leave_at", 40)):
		leave(sim, n, "They thought badly of the %s" % sim.household.plural() if r < floor_r else "Hunger")


## The last of a neighbour family has died (step 59). Its record is closed as a household's that died is (step 51,
## when it was the Hales' own and another family carried on): its claim stands with nobody on it, what was owed
## either way and what it had asked lapse, its beasts are gone, and its people lie by their house. It has not left
## the valley, and nothing says it has. (Until this step such a family went on being counted hungry or ill-disposed
## day after day, and in time "packed its wagon" and offered the Hales its claim.)
static func died_out(sim, n: Dictionary) -> void:
	if n.has("left") or (n.get("members", []) as Array).is_empty() or not living(n).is_empty():
		return
	var last_no := 0
	var day: String = sim.clock.date_text()
	for m in n["members"]:
		var d: Dictionary = m.get("died", {})
		if d.is_empty():
			continue
		var no := _day_no(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1)))
		if no > last_no:
			last_no = no
			day = Clock.format_date(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1)))
	var who := plural(n)
	n["left"] = day
	n["left_why"] = "The household died"
	n["died_out"] = true
	n["plan"] = []
	n["discontent"] = 0.0
	n.erase("warned")
	for m in n["members"]:
		m["place"] = "grave"
		m["activity"] = "Buried by the house"
	for a in n.get("animals", []):
		if bool(a.get("alive", true)):
			a["alive"] = false
			a["gone"] = true
	for d in sim.debts:
		if str(d["status"]) == "open" and (str(d["debtor"]) == str(n["id"]) or str(d["creditor"]) == str(n["id"])):
			d["status"] = "lapsed"
			d["lapsed"] = "%s: the %s died" % [day, who]
	for r in sim.requests:
		if str(r.get("status", "")) == "pending" and str(r.get("from", "")) == str(n["id"]):
			r["status"] = "lapsed"
	var claim := claim_of(sim, n)
	if not claim.is_empty() and str(claim.get("holder", "")) == str(n["id"]):
		claim["status"] = "abandoned"
		(claim["history"] as Array).append({"date": day, "event": "The last of the %s died" % who})
	(n["history"] as Array).append({"date": day, "event": "The last of the %s died" % who})
	sim.Director.chronicle(sim, "died", "The last of the %s died." % who)
	sim.log_event("The last of the %s has died. Their place stands as they left it." % who)
	sim.world_changed.emit()
	sim.changed.emit()


## The family goes. Their cabin and garden stay, empty; their claim is open again;
## what they owed the Hales goes unpaid, and what the Hales owed them is moot.
static func leave(sim, n: Dictionary, why: String) -> void:
	n["left"] = sim.clock.date_text()
	n["left_why"] = why
	sim.Director.chronicle(sim, "left", "The %s left the valley: %s." % [plural(n), why.substr(0, 1).to_lower() + why.substr(1)])
	n["plan"] = []
	for m in n["members"]:
		if Household.is_alive(m):
			Household.add_history(m, sim.clock.date_text(), "Left the valley with the %s" % plural(n))
			m["activity"] = "Gone from the valley"
	var took: Array = (n.get("animals", []) as Array).filter(func(a): return bool(a.get("alive", true))).map(func(a): return str(a["name"]))
	for a in n.get("animals", []):
		a["alive"] = false
		a["gone"] = true
	for d in sim.debts:
		if str(d["status"]) == "open" and (str(d["debtor"]) == str(n["id"]) or str(d["creditor"]) == str(n["id"])):
			d["status"] = "left"
			d["closed_on"] = sim.clock.date_text()
	var claim := claim_of(sim, n)
	if not claim.is_empty():
		claim["status"] = "abandoned"
		(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Abandoned: the %s left the valley" % plural(n)})
	# The wagon goes with them; the cabin and garden stay.
	n["buildings"] = (n.get("buildings", []) as Array).filter(func(b): return str(b.get("type", "")) != "camp")
	for b in n.get("buildings", []):
		(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Left empty: the %s moved on" % plural(n)})
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Left the valley: %s" % why})
	for c in sim.household.living():
		if Household.age_of(c, sim.clock) >= 6 and Household.age_of(c, sim.clock) <= 15:
			Household.add_history(c, sim.clock.date_text(), "Saw the %s leave the valley" % plural(n))
	var text := "The %s have packed the wagon and gone%s. Their cabin stands empty; the claim is still theirs, with no one on it." % [
		plural(n), (", taking %s" % " and ".join(PackedStringArray(took))) if not took.is_empty() else ""]
	sim.announced.emit("The %s have left" % plural(n), text)
	sim.log_event(text)
	# Before they go, they offer the Hales their claim (step 30).
	sim.Land.offer_on_leaving(sim, n)
	sim.world_changed.emit()
	sim.changed.emit()


## A neighbour's pigs: they root in the woods in season, and in winter eat from
## the family's food. A sow and a boar breed at the turn of the year.
static func _pigs_day(sim, n: Dictionary) -> void:
	var pigs: Array = (n.get("animals", []) as Array).filter(func(a): return str(a.get("species", "")) == "pig" and bool(a.get("alive", true)))
	if pigs.is_empty():
		return
	var r: Dictionary = sim.species_rules("pig")
	var foraging: bool = not sim.is_housed("pig")
	var st: Dictionary = n["stock"]
	for p in pigs:
		var w := float(p.get("weight_kg", 30))
		if foraging:
			w += float(r.get("growth_kg_per_day_foraging", 0.35))
		else:
			var feed := float(r.get("feed_food_kg_per_day_housed", 1.5))
			if float(st.get("food", 0.0)) >= feed:
				st["food"] = float(st["food"]) - feed
				w += float(r.get("growth_kg_per_day_housed", 0.2))
			else:
				w -= 0.3
		var cap: float = sim.pig_cap(p)
		var was := float(p.get("weight_kg", 0))
		w = minf(w, maxf(cap, was)) if was <= cap else maxf(cap, was - 0.3)
		# To a hundredth: a tenth put every day's 0.35 kg on a rounding midpoint, to fall either way.
		p["weight_kg"] = snappedf(maxf(w, 1.0), 0.01)
		var fr: Dictionary = r.get("farrow", {})
		var br: Dictionary = r.get("breeding", {})
		if str(p.get("sex", "")) != "female" or str(p.get("role", "")) != "breeding":
			continue
		if bool(p.get("in_pig", false)) and sim.clock.month == int(fr.get("month", 4)) and sim.clock.day == int(fr.get("day", 20)):
			p["in_pig"] = false
			_farrow(sim, n, p, fr)
		elif not bool(p.get("in_pig", false)) and sim.clock.month == int(br.get("month", 12)) and sim.clock.day == int(br.get("day", 27)):
			var boar := {}
			for q in pigs:
				if str(q.get("sex", "")) == "male" and not bool(q.get("castrated", false)) and sim.animal_age_days(q) >= float(br.get("boar_min_age_days", 240)):
					boar = q
			if boar.is_empty():
				(p["history"] as Array).append({"date": sim.clock.date_text(), "event": "Not bred: no boar old enough"})
			else:
				p["in_pig"] = true
				(p["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bred to %s" % boar.get("name", "the boar")})
				sim.log_event("The %s' sow %s has been put to %s. Their first litter is due in April." % [plural(n), p.get("name", ""), boar.get("name", "their boar")])


static func _farrow(sim, n: Dictionary, sow: Dictionary, fr: Dictionary) -> void:
	var count := int(fr.get("litter", 5))
	var names: Array = (data(sim).get("pig_names", {}) as Dictionary).get(str(n["id"]), ["Barley", "Biscuit", "Chestnut", "Hickory", "Maple", "Nutmeg", "Rufus", "Speck", "Tansy", "Wren"])
	for i in count:
		var nm: String = sim.unique_animal_name(names, "Piglet")
		var rec := {"id": "%s_pig_%03d" % [n["id"], (n["animals"] as Array).size() + 1], "species": "pig", "name": nm,
			"sex": "male" if i % 2 == 0 else "female", "owner": n["id"],
			"born": {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day},
			"role": "fattening", "weight_kg": float(fr.get("piglet_kg", 2.0)), "castrated": false, "alive": true, "health": 100.0,
			"history": [{"date": sim.clock.date_text(), "event": "Born to %s" % sow.get("name", "the sow")}]}
		(n["animals"] as Array).append(rec)
	(sow["history"] as Array).append({"date": sim.clock.date_text(), "event": "Farrowed %d piglets" % count})
	sim.log_event("The %s' sow %s has farrowed: %d piglets. Their own herd has begun." % [plural(n), sow.get("name", ""), count])


## A save already past an arrival date: the family turns up a few days later.
## Older saves: a family's skills from the data are a floor (the Pratts were
## made excellent farmers on 29 Nov); skill learned since is kept.
static func upgrade_skills(sim) -> void:
	for a in data(sim).get("arrivals", []):
		var n := find(sim, str(a["id"]))
		if n.is_empty():
			continue
		for src in a.get("members", []):
			for m in n["members"]:
				if str(m.get("name", "")) != str(src.get("name", "")):
					continue
				var sk: Dictionary = m.get("skills", {})
				for k in (src.get("skills", {}) as Dictionary):
					sk[k] = maxf(float(sk.get(k, 0.0)), float(src["skills"][k]))
				m["skills"] = sk


static func schedule_late_arrivals(sim) -> void:
	for a in data(sim).get("arrivals", []):
		if here(sim, str(a["id"])) or sim.settler_pending.has(str(a["id"])) or bool(a.get("manual", false)):
			continue  # here already, already expected, or someone who comes by a story of his own (Clark Beddows)
		var due: Array = arrival_date(sim, a)
		if today_no(sim) > _day_no(due[0], due[1], due[2]):
			sim.settler_pending[str(a["id"])] = today_no(sim) + 3


static func _arrive(sim, a: Dictionary) -> void:
	var n := {
		"id": str(a["id"]), "zone": sim.active_zone, "family_name": str(a["family_name"]),
		"members": [], "stock": (a.get("stock", {}) as Dictionary).duplicate(),
		"capacity": (a.get("camp_capacity", {}) as Dictionary).duplicate(),
		"home_capacity": (a.get("home_capacity", {}) as Dictionary).duplicate(),
		"arrived": sim.clock.date_text(), "arrived_no": today_no(sim),
		"buildings": [], "plan": [], "home": "", "claim": "", "garden": {"state": "none", "hours": 0.0},
		"history": [{"date": sim.clock.date_text(), "event": "Came %s" % str(a.get("from", "up the valley"))}],
		"builds": str(a.get("builds", "log_cabin")),
	}
	if a.has("plural"):
		n["plural"] = str(a["plural"])
	if bool(a.get("asks_lodging", false)):
		n["asks_lodging"] = true
	for k in ["party", "share_lot"]:
		if a.has(k):
			n[k] = a[k]
	# Practices they bring with them, to build once settled; the others may copy them (step 33).
	if a.has("brings"):
		n["brings"] = (a["brings"] as Array).duplicate()
	for src in a.get("members", []):
		var m: Dictionary = (src as Dictionary).duplicate(true)
		Household.ensure_defaults(m)
		m["household"] = n["id"]
		Household.add_history(m, sim.clock.date_text(), "Came to the valley with the %s" % plural(n))
		n["members"].append(m)
	if a.has("animals"):
		n["animals"] = (a["animals"] as Array).duplicate(true)
		for an in n["animals"]:
			(an["history"] as Array).append({"date": sim.clock.date_text(), "event": "Came to the valley with the %s" % plural(n)})
	if a.has("trade"):
		n["trade"] = str(a["trade"])
	sim.neighbors.append(n)
	sim.Sickness.family_came(sim, n)  # who of them has had what; and one may have taken a sickness on the road (step 60)
	sim.Finding.family_came(sim, n, str(a.get("from", "")))  # they looked at the land on their way: they may speak of it (step 62)
	sim.settler_pending.erase(str(a["id"]))
	if bool(a.get("lot", false)) and sim.Township.take_lot(sim, n):
		# The township's newcomers take its lots, first come nearest the creek (step 38).
		n["township_family"] = true
		sim.Trader.outfit(sim, n)
	elif sim.agreements.is_empty():
		_stake_claim(sim, n, allowed_acres(sim, a), float(a.get("claim_frontage_m", 110)))
	else:
		_stake_claim_under_rule(sim, n, allowed_acres(sim, a), sim.agreements[0])
	sim.announce("Neighbors", str(a.get("announcement", "A family has come up the valley.")))
	sim.log_event("The %s have arrived and camped on their new claim." % plural(n))
	sim.Director.chronicle(sim, "came", "The %s came to the valley." % plural(n))
	sim.world_changed.emit()


## A claim along the creek, right against the nearest claim (downstream if
## there's room, otherwise upstream). No gap: there's no rule yet.
## How much a newcomer's first claim may be: a home lot (claim_target_acres,
## about 6), and never more than the founding family's own claim. This isn't
## farmland yet; the valley is small and more families are coming.
static func allowed_acres(sim, a: Dictionary) -> float:
	var acre := float(sim.land_rules.get("acre_m2", 4046.86))
	var want := float(a.get("claim_target_acres", 6))
	var founders: Dictionary = sim.founders_claim()
	if not founders.is_empty():
		want = minf(want, sim.claim_area_m2(founders) / acre)
	return maxf(want, float(sim.land_rules.get("min_acres", 1)))


static func arrival_of(sim, n: Dictionary) -> Dictionary:
	for a in data(sim).get("arrivals", []):
		if str(a.get("id", "")) == str(n.get("id", "")):
			return a
	return {}


static func _stake_claim(sim, n: Dictionary, acres: float, frontage: float = 110.0) -> void:
	var t = sim.terrain
	var zone: Dictionary = sim.zone()
	var o: Dictionary = zone.get("origin", {})
	var size := float(zone.get("size_m", 256))
	var ox := float(o.get("x", 0))
	var oz := float(o.get("z", 0))
	var lo_z := INF
	var hi_z := -INF
	for c in sim.claims:
		for p in sim.claim_corners(c):
			lo_z = minf(lo_z, p.z)
			hi_z = maxf(hi_z, p.z)
	var acre := float(sim.land_rules.get("acre_m2", 4046.86))
	var want_m2 := minf(acres, float(sim.land_rules.get("max_acres", 40))) * acre
	var down_room := oz + size - hi_z - 2.0
	var up_room := lo_z - oz - 2.0
	var depth: float
	var cz: float
	# "depth" runs along the creek here (the bank they get); the width crosses it.
	if down_room >= up_room:
		depth = clampf(frontage, 40.0, maxf(down_room, 40.0))
		cz = hi_z + 0.05 + depth / 2.0
	else:
		depth = clampf(frontage, 40.0, maxf(up_room, 40.0))
		cz = lo_z - 0.05 - depth / 2.0
	var width := clampf(want_m2 / depth, 120.0, minf(420.0, size - 4.0))
	var cx: float = t.creek_x(cz)
	cx = clampf(cx, ox + width / 2.0 + 1.0, ox + size - width / 2.0 - 1.0)
	var claim := {"id": "claim_%06d" % (sim.claims.size() + 1), "zone": sim.active_zone, "holder": n["id"],
		"holder_name": str(n["family_name"]), "status": "claimed", "since": sim.clock.date_text(),
		"x": snappedf(cx, 0.1), "z": snappedf(cz, 0.1), "width": snappedf(width, 0.5), "depth": snappedf(depth, 0.5),
		"rotation_y_degrees": 0.0, "history": []}
	# Shrink a little if it would touch an existing claim (it sits right against it).
	for _i in 10:
		var overlap := false
		for other in sim.claims:
			if sim.claims_overlap(claim, other):
				overlap = true
		if not overlap:
			break
		claim["depth"] = float(claim["depth"]) - 1.0
		claim["z"] = float(claim["z"]) + (0.5 if down_room >= up_room else -0.5)
	# Their home goes on the Hales' side of the creek; across the creek they may
	# hold no more than the Hales do.
	n["home_side"] = sim.founders_side()
	fit_far_side(sim, claim, int(n["home_side"]))
	(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Claimed by the %s: %s, along the creek, with no gap between it and the next claim" % [plural(n), sim.tok("land", sim.claim_area_m2(claim))]})
	sim.claims.append(claim)
	n["claim"] = claim["id"]
	_choose_sites(sim, n, claim)


## A claim staked after the first agreement keeps its rule: one side of the creek (the
## Hales' side), and a public way to the water between it and the next claim. It runs back
## from the creek no farther than the valley trail's line (the line between the creek-side
## lots and the higher ground), so as much bank as it needs for its acres.
static func _stake_claim_under_rule(sim, n: Dictionary, acres: float, ag: Dictionary) -> void:
	var t = sim.terrain
	var zone: Dictionary = sim.zone()
	var o: Dictionary = zone.get("origin", {})
	var size := float(zone.get("size_m", 256))
	var oz := float(o.get("z", 0))
	var gap := float((ag.get("rule", {}) as Dictionary).get("width_m", 10))
	var side := float(sim.founders_side())
	var lo_z := INF
	var hi_z := -INF
	for c in sim.claims:
		for p in sim.claim_corners(c):
			lo_z = minf(lo_z, p.z)
			hi_z = maxf(hi_z, p.z)
	var acre := float(sim.land_rules.get("acre_m2", 4046.86))
	var want_m2 := minf(acres, float(sim.land_rules.get("max_acres", 40))) * acre
	var back := float(sim.Roads.plan_line(sim).get("offset_m", 100.0)) - 4.0
	var r: Dictionary = sim.Roads.trail(sim)
	if not r.is_empty():
		back = float(r.get("offset_m", back + 4.0)) - 4.0
	var down_room := oz + size - hi_z - gap - 2.0
	var up_room := lo_z - oz - gap - 2.0
	var downstream := down_room >= up_room
	var room := down_room if downstream else up_room
	var depth := 110.0
	var x_near := 0.0
	var x_far := 0.0
	var cz := 0.0
	for _pass in 3:
		var z0 := (hi_z + gap) if downstream else (lo_z - gap - depth)
		var z1 := z0 + depth
		cz = (z0 + z1) / 2.0
		# The bank side: clear of the creek all along the claim.
		x_near = -INF if side > 0.0 else INF
		var z := z0
		while z <= z1:
			var edge: float = t.creek_x(z) + side * (t.channel_half_width + 3.0)
			x_near = maxf(x_near, edge) if side > 0.0 else minf(x_near, edge)
			z += 4.0
		# The back: no farther than the trail's line anywhere along the claim.
		x_far = INF if side > 0.0 else -INF
		z = z0
		while z <= z1:
			var lim: float = t.creek_x(z) + side * back
			x_far = minf(x_far, lim) if side > 0.0 else maxf(x_far, lim)
			z += 4.0
		var width := maxf(absf(x_far - x_near), 40.0)
		depth = clampf(want_m2 / width, 60.0, maxf(room, 60.0))
	var width2 := maxf(absf(x_far - x_near), 40.0)
	var cx := x_near + side * width2 / 2.0
	var claim := {"id": "claim_%06d" % (sim.claims.size() + 1), "zone": sim.active_zone, "holder": n["id"],
		"holder_name": str(n["family_name"]), "status": "claimed", "since": sim.clock.date_text(),
		"x": snappedf(cx, 0.1), "z": snappedf(cz, 0.1), "width": snappedf(width2, 0.5), "depth": snappedf(depth, 0.5),
		"rotation_y_degrees": 0.0, "history": [], "under_rule": str(ag.get("id", ""))}
	n["home_side"] = int(side)
	(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Claimed by the %s under the first agreement: %s on one side of the creek, with a public way to the water (%s) between it and the next claim" % [plural(n), sim.tok("land", sim.claim_area_m2(claim)), sim.tok("m", gap)]})
	sim.claims.append(claim)
	n["claim"] = claim["id"]
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Staked their claim under the valley's first rule"})
	_choose_sites(sim, n, claim)


static func claim_of(sim, n: Dictionary) -> Dictionary:
	for c in sim.claims:
		if str(c["id"]) == str(n.get("claim", "")):
			return c
	return {}


## Where the cabin goes (dry, fairly flat ground near the water), the camp
## beside it, and their usual spots for water, wood and foraging.
static func _choose_sites(sim, n: Dictionary, claim: Dictionary) -> void:
	var t = sim.terrain
	var best := Vector3.ZERO
	var best_score := -INF
	var cz := float(claim["z"])
	var half_d := float(claim["depth"]) / 2.0 - 12.0
	var z := cz - half_d
	while z <= cz + half_d:
		for side in ([float(n["home_side"])] if n.has("home_side") else [-1.0, 1.0]):
			for dist in [30.0, 40.0, 50.0, 65.0, 80.0]:
				var x: float = t.creek_x(z) + side * dist
				var p := Vector3(x, 0, z)
				if not sim.in_claim(claim, x, z):
					continue
				var g: Dictionary = t.ground_under(p, 6.0, 5.0, 0.0)
				if float(g["range"]) > 0.9:
					continue
				var margin: float = float(g["mean"]) + 0.3 - t.bank_top(z)
				if margin < 1.5:
					continue
				if _near_tree_or_rock(sim, p, 5.0):
					continue
				var score: float = -dist * 0.05 - float(g["range"]) * 4.0 + minf(margin, 4.0)
				if score > best_score:
					best_score = score
					best = p
		z += 8.0
	if best_score == -INF:
		best = Vector3(t.creek_x(cz) + 45.0, 0, cz)
	n["site"] = {"x": snappedf(best.x, 0.1), "z": snappedf(best.z, 0.1)}
	var side_sign: float = signf(best.x - t.creek_x(best.z))
	n["camp"] = {"x": snappedf(best.x - side_sign * 9.0, 0.1), "z": snappedf(best.z + 7.0, 0.1)}
	n["water_spot"] = {"x": snappedf(t.creek_x(best.z) + side_sign * 2.4, 0.1), "z": snappedf(best.z, 0.1)}
	n["forage_spot"] = {"x": snappedf(best.x + side_sign * 40.0, 0.1), "z": snappedf(best.z - 30.0, 0.1)}
	var camp_rec := {"id": "%s_camp" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "camp", "name": "The %s' camp" % plural(n),
		"status": "complete", "position": {"x": n["camp"]["x"], "y": 0.0, "z": n["camp"]["z"]}, "rotation_y_degrees": 0.0,
		"footprint": {"width": 4.0, "depth": 3.0}, "history": [{"date": sim.clock.date_text(), "event": "Wagon unloaded, camp made"}]}
	sim.settle_record(camp_rec)
	n["buildings"].append(camp_rec)


static func _near_tree_or_rock(sim, p: Vector3, r: float) -> bool:
	for tr in sim.trees:
		if Vector2(float(tr["x"]) - p.x, float(tr["z"]) - p.z).length() < r and not sim.is_felled(int(tr["i"])):
			return true
	for rk in sim.rocks:
		if Vector2(float(rk["x"]) - p.x, float(rk["z"]) - p.z).length() < r:
			return true
	return false


# --- The first agreement -----------------------------------------------------------

static func _first_agreement(sim, fa: Dictionary, n: Dictionary) -> void:
	var head := {}
	for m in living(n):
		if str(m.get("role", "")) == "head":
			head = m
	var hale: Dictionary = sim.household.living()[0] if not sim.household.living().is_empty() else {}
	var parties: Array = []
	if not hale.is_empty():
		parties.append(str(hale["name"]))
	if not head.is_empty():
		parties.append(str(head["name"]))
	var ag := {"id": "agreement_%03d" % (sim.agreements.size() + 1), "date": sim.clock.date_text(), "date_no": today_no(sim),
		"title": str(fa.get("title", "The first agreement")), "text": str(fa.get("announcement", "")),
		"parties": parties, "rule": (fa.get("rule", {}) as Dictionary).duplicate()}
	sim.agreements.append(ag)
	sim.Property.record_founding(sim, ag)
	for who in [hale, head]:
		if not who.is_empty():
			Household.add_history(who, sim.clock.date_text(), "Agreed the valley's first rule: ways to the water between claims, and new claims on one side of the creek")
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Agreed the first rule with the Hales: ways to the water, one side of the creek for new claims")})
	sim.announce(str(ag["title"]), str(ag["text"]))
	sim.log_event("The valley's first rule: %s and %s agree that new claims along the creek must leave a public way to the water, and keep to one side of the creek." % (parties if parties.size() >= 2 else [parties[0] if parties.size() > 0 else "Abel Hale", "the newcomers"]))


# --- A day's work ----------------------------------------------------------------

static func use_per_day(sim, n: Dictionary, resource: String) -> float:
	var live := living(n)
	if live.is_empty():
		return 0.0
	if resource == "firewood":
		return sim.firewood_use_today()
	var per: float = float(sim.rules.get("consumption_per_person_per_day", {}).get(resource, 0))
	var child_under := int(sim.rules.get("child_age_under", 14))
	var w := 0.0
	for m in live:
		w += float(sim.rules.get("child_consumption_factor", 0.6)) if Household.age_of(m, sim.clock) < child_under else 1.0
	return per * w


static func _hours_today(sim, m: Dictionary) -> float:
	if not Household.is_alive(m) or m.has("illness") or str(m.get("condition", "")) == "sick":
		return 0.0
	# (Less the hours given to the sick of the house, or to a neighbour's by night: step 60.)
	return maxf(Household.labor_for_age(Household.age_of(m, sim.clock), sim.rules) - sim.School.school_hours(sim, m) - sim.Sickness.tending_hours(m), 0.0)


## Builds today's plan: jobs with a person, start hour, length, kind and place.
static func _plan_day(sim, n: Dictionary) -> void:
	n["plan"] = []
	var live := living(n)
	if live.is_empty():
		return
	var left := {}
	var next_hour := {}
	for m in live:
		left[m["id"]] = _hours_today(sim, m)
		# In the winter term the children and the teacher are in the schoolroom till one; their work comes after.
		next_hour[m["id"]] = maxi(WORK_START, sim.School.ends_at(sim)) if sim.School.goes(sim, m) else WORK_START
	var add := func(kind: String, hours: float, min_age: int, site: Dictionary, label: String, extra := {}) -> bool:
		# Youngest able person with time left takes light work; adults take the rest.
		var pick := {}
		for m in live:
			if Household.age_of(m, sim.clock) < min_age or float(left[m["id"]]) < hours:
				continue
			if int(next_hour[m["id"]]) + ceili(hours) > WORK_END:
				continue
			if extra.has("only") and str(m["id"]) != str(extra["only"]):
				continue  # work that is one person's to do: the hand a household took on for the season (step 55)
			if extra.has("prefer_skill"):
				var sk := str(extra["prefer_skill"])
				if pick.is_empty() or Household.skill(m, sk) > Household.skill(pick, sk):
					pick = m
			elif bool(extra.get("prefer_young", false)):
				# Light work a child can do goes to the youngest old enough (step 53: minding the herd, as children did).
				if pick.is_empty() or Household.age_of(m, sim.clock) < Household.age_of(pick, sim.clock):
					pick = m
			elif pick.is_empty() or float(left[m["id"]]) > float(left[pick["id"]]):
				pick = m
		if pick.is_empty():
			return false
		var start := int(next_hour[pick["id"]])
		if start <= 12 and start + ceili(hours) > 12:
			start = 13 if start >= 12 else start
		var job := {"person": pick["id"], "start": start, "hours": hours, "kind": kind, "site": site, "label": label}
		job.merge(extra)
		(n["plan"] as Array).append(job)
		left[pick["id"]] = float(left[pick["id"]]) - hours
		next_hour[pick["id"]] = start + ceili(hours)
		return true
	var st: Dictionary = n["stock"]
	var cap: Dictionary = n["capacity"]
	var water_need := maxf(use_per_day(sim, n, "water") * 2.0 - float(st.get("water", 0)), 0.0)
	var trips := mini(ceili(water_need / 60.0), 4)
	for i in trips:
		if not add.call("water", 1.0, 8, n["water_spot"], "Fetching water at the creek"):
			# Nobody fit to work: someone still drags a bucket up from the creek.
			if i == 0 and float(st.get("water", 0)) < use_per_day(sim, n, "water"):
				for m in live:
					if Household.age_of(m, sim.clock) >= 8:
						(n["plan"] as Array).append({"person": m["id"], "start": 9, "hours": 1.0, "kind": "water", "site": n["water_spot"], "label": "Struggling to the creek for water"})
						break
			break
	# Firewood: a few days' worth most of the year; in the autumn they lay in for the winter
	# (owner, 29 Nov: "They plan, then ask").
	var wr: Dictionary = winter_rules(sim)
	var wood_days := 10.0 if sim.clock.season() == "autumn" or sim.clock.season() == "winter" else 6.0
	var max_chops := 3
	# Once they've learned from a cold winter, they start in August and lay in more (step 33).
	var sp: Array = sim.Learning.stockpile(n, wr.get("stockpile_months", [9, 10, 11]), float(wr.get("stockpile_days", 45)), int(wr.get("stockpile_max_chops", 4)))
	if month_in(sim, sp[0]):
		wood_days = float(sp[1])
		max_chops = int(sp[2])
	var wood_target := use_per_day(sim, n, "firewood") * wood_days
	wood_target = minf(wood_target, float(cap.get("firewood", 300)))
	var chops := mini(ceili(maxf(wood_target - float(st.get("firewood", 0)), 0.0) / 45.0), max_chops)
	for i in chops:
		if not add.call("wood", 3.0, 14, _wood_spot(sim, n), "Cutting firewood"):
			break
	var food_days := float(st.get("food", 0)) / maxf(use_per_day(sim, n, "food"), 0.1)
	var season: String = sim.clock.season()
	if food_days < sim.Learning.hunt_below_days(n) and (season == "autumn" or season == "winter"):
		add.call("hunt", 6.0, 14, n["forage_spot"], "Hunting in the woods")
	if food_days < sim.Learning.forage_below_days(n):
		for i in 2:
			if not add.call("forage", 4.0, 8, n["forage_spot"], "Foraging and fishing"):
				break
	# Work they owe the Hales (exchange.gd), before their own building.
	sim.Exchange.plan_neighbor_help(sim, n, add)
	# Their share of the schoolhouse (step 39).
	sim.School.plan_neighbor(sim, n, add)
	# Their turn minding the valley's herd on the summer pasture (step 53).
	sim.Pasture.plan_neighbor(sim, n, add)
	# Their morning to stake a piece of the meadows below, where those go to whoever stakes them first (step 63).
	sim.Meadows.plan_neighbor(sim, n, add)
	# A party member's raising, before their own work (owner, 1 Dec: families who came together co-op).
	_plan_party_help(sim, n, add)
	# The garden: dug in spring, tended through the summer, lifted in autumn.
	var g: Dictionary = n["garden"]
	var month: int = sim.clock.month
	if str(g["state"]) == "none" and month >= 4 and month <= 6:
		add.call("garden", 4.0, 14, _garden_site(n), "Digging a garden", {})
		add.call("garden", 4.0, 14, _garden_site(n), "Digging a garden", {})
	elif str(g["state"]) == "none" and str(n.get("lodging", "")) != "" and (month == 10 or month == 11) and float(g.get("broken", 0.0)) < 24.0 and sim.clock.season() != "winter":
		# Lodging over the winter: break the ground for next year's garden before the frost (owner, 30 Nov).
		add.call("garden", 4.0, 14, _garden_site(n), "Breaking ground for next year's garden", {"break": true})
	elif str(g["state"]) == "planted" and month >= 5 and month <= 9:
		add.call("garden", 1.0, 8, _garden_site(n), "Weeding the garden", {"tend": true})
		# Learned this spring, after the garden was already dug: the field goes in now, in time for corn (owner, 1 Dec).
		if sim.Learning.knows(n, "plant_field") and not bool(n.get("field_grown", false)) and month >= 4 and month <= 5:
			add.call("garden", 4.0, 14, _garden_site(n), "Clearing a field beside the garden", {"field": true})
			add.call("garden", 4.0, 14, _garden_site(n), "Clearing a field beside the garden", {"field": true})
	# Their cattle: browse if the hay's gone, and haying through the window (step 28).
	sim.Cattle.plan(sim, n, add)
	# Marking their claim (once).
	var claim := claim_of(sim, n)
	if not claim.is_empty() and str(claim.get("status", "")) != "marked":
		add.call("mark", 6.0, 14, {"x": float(claim["x"]), "z": float(claim["z"]) - float(claim["depth"]) / 2.0}, "Walking the bounds of their claim")
	# Their cabin: timber, then stone, then the building (adults only).
	# Their share of the wagon trail, while it's being cut (adults).
	var road: Dictionary = sim.Roads.trail(sim)
	if not road.is_empty() and sim.Roads.neighbors_cut(sim, road, n):
		for i in 2:
			if not add.call("trail", float(sim.Roads.T().get("neighbor_hours_per_day", 4)), 16, sim.Roads.work_site(sim, road), "Mending the valley trail" if str(road.get("status", "")) == "complete" else "Cutting the wagon trail"):
				break
	if str(n.get("home", "")) == "":
		# Lodging over the winter (step 29): the walls wait for the spring, but winter is the time to fell and
		# haul the timber, and to put up a woodshed (owner, 30 Nov).
		if str(n.get("lodging", "")) == "" or not month_in(sim, sim.Property.LD().get("winter_months", [10, 11, 12, 1, 2, 3])):
			_plan_cabin(sim, n, add)
		else:
			_plan_cabin(sim, n, add, true)
			if str(woodshed(n).get("status", "")) != "complete":
				_plan_woodshed(sim, n, add)
	elif str(n.get("kind", "")) == "trader":
		# Jonas Reed's store, once he's staked it (step 40).
		for b in n["buildings"]:
			if str(b.get("type", "")) == "store" and str(b.get("status", "")) != "complete":
				_plan_practice(sim, n, "store", add)
	# Then, before winter, a woodshed (once the cabin stands).
	elif month_in(sim, wr.get("woodshed_months", [6, 7, 8, 9, 10, 11])) and str(woodshed(n).get("status", "")) != "complete":
		_plan_woodshed(sim, n, add)
	elif not sim.Learning.to_build(n).is_empty() and sim.clock.season() != "winter":
		# What they've learned from others, or brought with them: a root cellar, a rain barrel (step 33).
		_plan_practice(sim, n, str(sim.Learning.to_build(n)[0]), add)
	# Hours left over (step 33): offering the Hales work in the first year; laying in ahead once they've learned.
	sim.Learning.plan_spare(sim, n, add)


## Their garden: a potato patch big enough to feed the family (about 650 kg),
## beside the cabin, on the side away from the creek.
static func _garden_site(n: Dictionary) -> Dictionary:
	var hs := float(n.get("home_side", 1))
	return {"x": float(n["site"]["x"]) + 16.0 * hs, "z": float(n["site"]["z"]) - 6.0}


static func garden_plan(sim, n: Dictionary) -> Dictionary:
	var a: Dictionary = {}
	for x in data(sim).get("arrivals", []):
		if str(x["id"]) == str(n["id"]):
			a = x
	return a.get("garden", {"width": 20.0, "depth": 15.0, "bed_area_m2": 70.0, "beds": ["potatoes", "potatoes", "potatoes", "turnips"]})


static func garden_record(n: Dictionary) -> Dictionary:
	for b in n.get("buildings", []):
		if str(b.get("type", "")) == "garden_plot":
			return b
	return {}


static func _new_beds(plan: Dictionary) -> Array:
	var beds: Array = []
	for c in plan.get("beds", []):
		beds.append({"plan": str(c), "crop": "", "state": "empty", "planted_at": 0, "ready_at": 0, "last_tended": 0, "condition": 1.0})
	return beds


static func _wood_spot(sim, n: Dictionary) -> Dictionary:
	var near := Vector3(float(n["site"]["x"]), 0, float(n["site"]["z"]))
	var tr := _nearest_tree_on_claim(sim, n, near, {})
	if tr.is_empty():
		return n["forage_spot"]
	return {"x": float(tr["x"]) + 1.2, "z": float(tr["z"])}


## The nearest standing tree on their own claim; failing that, on unclaimed
## land (the common woods, as any settler would). Never on another family's claim.
static func _nearest_tree_on_claim(sim, n: Dictionary, near: Vector3, reserved: Dictionary) -> Dictionary:
	var claim := claim_of(sim, n)
	var reach := _reach(sim, claim)
	for own in [true, false]:
		var best := {}
		var best_d := INF
		for tr in sim.trees:
			# Distance first: only a tree nearer than the best so far is worth the other questions.
			var d := Vector2(float(tr["x"]) - near.x, float(tr["z"]) - near.z).length_squared()
			if d >= best_d:
				continue
			var i := int(tr["i"])
			if sim.is_felled(i) or reserved.has(i):
				continue
			if not _usable(sim, claim, float(tr["x"]), float(tr["z"]), own, reach):
				continue
			best_d = d
			best = tr
		if not best.is_empty():
			return best
	return {}


## Own claim (own = true), or unclaimed land (own = false). `reach` is _reach() for this claim, worked out
## once by the caller when it has many places to ask about.
static func _usable(sim, claim: Dictionary, x: float, z: float, own: bool, reach: Dictionary = {}) -> bool:
	# The creek is in the way for neighbours too: nothing across it that their
	# grown-ups can't wade to (or reach by a footbridge) today.
	if not claim.is_empty() and not _reachable(sim, claim, x, z, reach):
		return false
	if own:
		return claim.is_empty() or sim.in_claim(claim, x, z)
	for c in sim.claims:
		if sim.in_claim(c, x, z):
			return false
	return true


## Where the family on this claim sets out from, and whether a grown person can get across the creek today.
## Every place on the far side has the same answer, so it is worked out once for a whole search.
static func _reach(sim, claim: Dictionary) -> Dictionary:
	if claim.is_empty():
		return {}
	var home := Vector2(float(claim.get("home_x", claim["x"])), float(claim.get("home_z", claim["z"])))
	for n in sim.neighbors:
		if str(n.get("claim", "")) == str(claim.get("id", "")) and n.has("site"):
			home = Vector2(float(n["site"]["x"]), float(n["site"]["z"]))
	var grown := {"born": {"year": sim.clock.year - 30, "month": 1, "day": 1}}
	return {"home": home, "far": not sim.footbridges().is_empty() or sim.why_cannot_ford(grown) == ""}


static func _reachable(sim, claim: Dictionary, x: float, z: float, reach: Dictionary = {}) -> bool:
	if reach.is_empty():
		reach = _reach(sim, claim)
	return bool(reach["far"]) or not sim.crosses_creek(reach["home"], Vector2(x, z))


static func cabin(n: Dictionary) -> Dictionary:
	for b in n["buildings"]:
		if str(b.get("type", "")) in ["log_cabin", "trading_post"]:
			return b
	return {}


## True if this month is one of a list read from JSON (whose numbers come in as floats).
static func month_in(sim, months: Array) -> bool:
	return months.any(func(x): return int(x) == int(sim.clock.month))


static func winter_rules(sim) -> Dictionary:
	return sim.Exchange.R(sim, "neighbor_winter", {})


static func woodshed(n: Dictionary) -> Dictionary:
	for b in n["buildings"]:
		if str(b.get("type", "")) == "woodshed":
			return b
	return {}


## A neighbour's building that a job is for: the one it names, else their cabin.
static func _job_building(n: Dictionary, j: Dictionary) -> Dictionary:
	var id := str(j.get("building", ""))
	if id != "":
		for b in n["buildings"]:
			if str(b["id"]) == id:
				return b
		return {}
	return cabin(n)


## A woodshed beside the cabin, on the side away from the creek: timber, then the building.
static func _plan_woodshed(sim, n: Dictionary, add: Callable) -> void:
	var b := woodshed(n)
	if b.is_empty():
		var t: Dictionary = sim.structure_types.get("woodshed", {})
		var hs := float(n.get("home_side", 1))
		b = {"id": "%s_woodshed" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "woodshed", "name": "The %s' woodshed" % plural(n),
			"status": "under_construction", "position": {"x": float(n["site"]["x"]) + 7.0 * hs, "y": 0.0, "z": float(n["site"]["z"]) + 7.0}, "rotation_y_degrees": 0.0,
			"footprint": (t.get("footprint", {}) as Dictionary).duplicate(),
			"construction": {"labor_needed": float(t.get("labor_hours", 60)), "labor_done": 0.0, "timber_needed": float(t.get("timber_logs", 12)),
				"timber_delivered": 0.0, "stone_needed": 0.0, "stone_delivered": 0.0, "builders": [], "started": sim.clock.date_text()},
			"history": [{"date": sim.clock.date_text(), "event": "Staked out, before the winter"}]}
		sim.settle_record(b)
		n["buildings"].append(b)
		sim.log_event("The %s have staked out a woodshed, to have dry wood for the winter." % plural(n))
		sim.world_changed.emit()
	var c: Dictionary = b["construction"]
	var site := {"x": float(b["position"]["x"]), "z": float(b["position"]["z"])}
	var reserved := {}
	for i in 2:
		if float(c["timber_delivered"]) + 6.0 * reserved.size() < float(c["timber_needed"]):
			var tr := _nearest_tree_on_claim(sim, n, Vector3(site["x"], 0, site["z"]), reserved)
			if tr.is_empty():
				break
			reserved[int(tr["i"])] = true
			if not add.call("fell", 6.0, 16, {"x": float(tr["x"]) + 1.2, "z": float(tr["z"])}, "Felling a tree for the woodshed", {"tree": int(tr["i"]), "building": b["id"]}):
				break
		else:
			if not add.call("build", 3.0, 14, site, "Building the woodshed", {"building": b["id"]}):
				break


## A practice learned or brought (step 33): staked by the cabin, timber felled if it needs any, then built.
static func _plan_practice(sim, n: Dictionary, type: String, add: Callable) -> void:
	var b: Dictionary = {}
	for x in n["buildings"]:
		if str(x.get("type", "")) == type:
			b = x
	var t: Dictionary = sim.structure_types.get(type, {})
	var label := str(t.get("label", type.capitalize())).to_lower()
	if b.is_empty():
		var hs := float(n.get("home_side", 1))
		var off := {"root_cellar": Vector2(-6.0, 8.0), "rain_barrel": Vector2(3.2, -2.5)}.get(type, Vector2(-6.0, -6.0)) as Vector2
		# Stone for a cellar is gathered as part of the work: an hour for each 40 kg.
		var hours := float(t.get("labor_hours", 20)) + float(t.get("stone_kg", 0)) / 40.0
		var pos := {"x": float(n["site"]["x"]) + off.x * hs, "y": 0.0, "z": float(n["site"]["z"]) + off.y}
		var fp: Dictionary = (t.get("footprint", {}) as Dictionary).duplicate()
		if type == "hay_meadow":
			# On the creek flat where they cut their hay, smaller than the Hales' (step 48).
			var ms: Dictionary = sim.Cattle.meadow_spot(n)
			pos = {"x": float(ms["x"]), "y": 0.0, "z": float(ms["z"])}
			fp = (t.get("neighbor_footprint", fp) as Dictionary).duplicate()
		b = {"id": "%s_%s" % [n["id"], type], "owner": n["id"], "zone": sim.active_zone, "type": type, "name": "The %s' %s" % [plural(n), label],
			"status": "under_construction", "position": pos, "rotation_y_degrees": 0.0,
			"footprint": fp,
			"construction": {"labor_needed": hours, "labor_done": 0.0, "timber_needed": float(t.get("timber_logs", 0)),
				"timber_delivered": 0.0, "stone_needed": 0.0, "stone_delivered": 0.0, "builders": [], "started": sim.clock.date_text()},
			"history": [{"date": sim.clock.date_text(), "event": "Staked out"}]}
		sim.settle_record(b)
		n["buildings"].append(b)
		sim.log_event("The %s have staked out a %s." % [plural(n), label])
		sim.world_changed.emit()
	var c: Dictionary = b["construction"]
	var site := {"x": float(b["position"]["x"]), "z": float(b["position"]["z"])}
	if float(c["timber_delivered"]) < float(c["timber_needed"]):
		var tr := _nearest_tree_on_claim(sim, n, Vector3(site["x"], 0, site["z"]), {})
		if not tr.is_empty():
			add.call("fell", 6.0, 16, {"x": float(tr["x"]) + 1.2, "z": float(tr["z"])}, "Felling a tree for the %s" % label, {"tree": int(tr["i"]), "building": b["id"]})
			return
	for i in 2:
		if not add.call("build", 4.0, 14, site, "Building the %s" % label, {"building": b["id"]}):
			break


static func _finish_practice(sim, n: Dictionary, b: Dictionary) -> void:
	b["status"] = "complete"
	b["completed"] = sim.clock.date_text()
	b["construction_year"] = sim.clock.year
	if str(b.get("type", "")) == "hay_meadow":
		b["meadow_from"] = sim.meadow_from_year()
		for i in sim.trees_on(float(b["position"]["x"]), float(b["position"]["z"]), 0.0, b.get("footprint", {})):
			sim.felled_trees.append(int(i))
			sim.tree_felled.emit(int(i))
	var names: Array = b["construction"].get("builders", [])
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built by %s" % " and ".join(PackedStringArray(names))})
	sim.Learning.built(sim, n, str(b["type"]))
	var label := str(sim.structure_types.get(str(b["type"]), {}).get("label", str(b["type"]).capitalize())).to_lower()
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built a %s" % label})
	sim.log_event("The %s have finished their %s." % [plural(n), label])
	sim.world_changed.emit()


static func _finish_woodshed(sim, n: Dictionary, b: Dictionary) -> void:
	b["status"] = "complete"
	b["completed"] = sim.clock.date_text()
	b["construction_year"] = sim.clock.year
	var names: Array = b["construction"].get("builders", [])
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built by %s" % " and ".join(PackedStringArray(names))})
	var extra := float((sim.structure_types.get("woodshed", {}).get("effects", {}).get("storage_capacity", {}) as Dictionary).get("firewood", 1600))
	n["capacity"]["firewood"] = float(n["capacity"].get("firewood", 600)) + extra
	n["home_capacity"]["firewood"] = float(n["home_capacity"].get("firewood", 600)) + extra
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built a woodshed"})
	sim.log_event("The %s have finished their woodshed." % plural(n))
	sim.world_changed.emit()


static func _plan_cabin(sim, n: Dictionary, add: Callable, timber_only := false) -> void:
	var b := cabin(n)
	if b.is_empty():
		var t: Dictionary = sim.structure_types.get(str(n.get("builds", "log_cabin")), {})
		var btype := str(n.get("builds", "log_cabin"))
		b = {"id": "%s_cabin" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": btype, "name": ("Reed's trading post" if btype == "trading_post" else "The %s' cabin" % plural(n)),
			"status": "under_construction", "position": {"x": n["site"]["x"], "y": 0.0, "z": n["site"]["z"]}, "rotation_y_degrees": float(n.get("face_deg", 0.0)),
			"footprint": (t.get("footprint", {}) as Dictionary).duplicate(),
			"construction": {"labor_needed": float(t.get("labor_hours", 420)), "labor_done": 0.0, "timber_needed": float(t.get("timber_logs", 60)),
				"timber_delivered": 0.0, "stone_needed": float(t.get("stone_kg", 1200)), "stone_delivered": 0.0, "builders": [], "started": sim.clock.date_text()},
			"history": [{"date": sim.clock.date_text(), "event": "Staked out"}]}
		sim.settle_record(b)
		n["buildings"].append(b)
	var c: Dictionary = b["construction"]
	var site := {"x": float(b["position"]["x"]), "z": float(b["position"]["z"])}
	var reserved := {}
	for i in 4:
		if float(c["timber_delivered"]) + 6.0 * reserved.size() < float(c["timber_needed"]):
			var tr := _nearest_tree_on_claim(sim, n, Vector3(site["x"], 0, site["z"]), reserved)
			if tr.is_empty():
				break
			reserved[int(tr["i"])] = true
			if not add.call("fell", 6.0, 16, {"x": float(tr["x"]) + 1.2, "z": float(tr["z"])}, "Felling a tree for the cabin", {"tree": int(tr["i"])}):
				break
		elif float(c["stone_delivered"]) < float(c["stone_needed"]):
			var rock: Dictionary = _nearest_rock_on_claim(sim, n, Vector3(site["x"], 0, site["z"]))
			if rock.is_empty():
				c["stone_delivered"] = float(c["stone_needed"])  # field stone gathered by hand
				break
			if not add.call("quarry", 4.0, 16, {"x": float(rock["x"]), "z": float(rock["z"])}, "Breaking stone for the cabin", {"rock": int(rock["i"])}):
				break
		else:
			if timber_only:
				break  # the walls wait for the spring
			if not add.call("build", 3.0, 14, site, "Raising their cabin" if str(b.get("type", "")) != "trading_post" else "Building the trading post"):
				break


static func _nearest_rock_on_claim(sim, n: Dictionary, near: Vector3) -> Dictionary:
	var claim := claim_of(sim, n)
	var reach := _reach(sim, claim)
	for own in [true, false]:
		var best := {}
		var best_d := INF
		for rk in sim.rocks:
			var d := Vector2(float(rk["x"]) - near.x, float(rk["z"]) - near.z).length_squared()
			if d >= best_d:
				continue
			if sim.rock_stone_left(int(rk["i"])) <= 1.0:
				continue
			if not _usable(sim, claim, float(rk["x"]), float(rk["z"]), own, reach):
				continue
			best_d = d
			best = rk
		if not best.is_empty():
			return best
	return {}


# --- Hour by hour --------------------------------------------------------------------

## Who's where, and jobs that finish this hour deliver.
## The skill each kind of job practises (the same skills the Hales have).
const JOB_SKILL := {"party_build": "build", "school": "build", "trail": "cut_trail", "water": "fetch_water", "wood": "chop_firewood", "forage": "forage", "hunt": "hunt",
	"garden": "tend_bed", "mark": "mark_bounds", "fell": "fell_timber", "quarry": "quarry_stone", "build": "build"}


static func hour(sim) -> void:
	var gain := float(sim.rules.get("skill_gain_per_hour", 0.005))
	for n in sim.neighbors:
		var door := door_of(n)
		for m in living(n):
			var job := {}
			for j in n["plan"]:
				if str(j["person"]) == str(m["id"]) and sim.clock.hour >= int(j["start"]) and sim.clock.hour < int(j["start"]) + ceili(float(j["hours"])):
					job = j
			if not job.is_empty():
				m["activity"] = str(job["label"])
				m["place"] = "site"
				m["site_pos"] = job["site"]
				# An hour's practice, like the Hales: people get better at what they do.
				var sk := str(job.get("skill", JOB_SKILL.get(str(job["kind"]), "")))
				if sk != "":
					if not m.has("skills"):
						m["skills"] = {}
					var skills: Dictionary = m["skills"]
					skills[sk] = minf(float(skills.get(sk, 0.0)) + gain, 1.0)
			elif sim.is_sleep_hour(sim.clock.hour):
				m["activity"] = "Asleep"
				m["place"] = "asleep"
				m["site_pos"] = door
			elif m.has("illness") or str(m.get("condition", "")) == "sick":
				m["activity"] = "Resting, unwell"
				m["place"] = "asleep"
				m["site_pos"] = door
			elif sim.School.activity(sim, m) != "":
				m["activity"] = sim.School.activity(sim, m)
				m["place"] = "school"
				m["site_pos"] = sim.School.where(sim)
			elif Household.age_of(m, sim.clock) < 8:
				m["activity"] = "Playing near the camp" if str(n.get("home", "")) == "" else "Playing near the house"
				m["place"] = "play"
				m["site_pos"] = door
			else:
				m["activity"] = "Busy about the camp" if str(n.get("home", "")) == "" else "Tending the homestead"
				m["place"] = "home"
				m["site_pos"] = door
		# Jobs that end now.
		var done: Array = (n["plan"] as Array).filter(func(j): return int(j["start"]) + ceili(float(j["hours"])) == sim.clock.hour + 1)
		for j in done:
			_deliver(sim, n, j)


static func door_of(n: Dictionary) -> Dictionary:
	if str(n.get("home", "")) != "":
		for b in n["buildings"]:
			if str(b["id"]) == str(n["home"]):
				return {"x": float(b["position"]["x"]), "z": float(b["position"]["z"]) + 3.2}
	if n.has("lodging_pos"):
		# Lodging in someone else's house (the Hales' old cabin, step 29).
		return {"x": float(n["lodging_pos"]["x"]), "z": float(n["lodging_pos"]["z"]) + 3.2}
	return {"x": float(n["camp"]["x"]), "z": float(n["camp"]["z"]) + 2.5}


static func _deliver(sim, n: Dictionary, j: Dictionary) -> void:
	var m := {}
	for p in living(n):
		if str(p["id"]) == str(j["person"]):
			m = p
	if m.is_empty():
		return
	var st: Dictionary = n["stock"]
	var cap: Dictionary = n["capacity"]
	var rate: float = sim.weather_work_rate()
	var door := door_of(n)
	if not str(j["kind"]) in ["hay", "herd", "stake"]:  # out to wherever the grass stands (or the herd grazes), a different place each day: no path (step 49)
		sim.wear_between(Vector2(float(door["x"]), float(door["z"])), Vector2(float(j["site"]["x"]), float(j["site"]["z"])), 2)
	match str(j["kind"]):
		"herd":
			sim.Pasture.turn_done(sim, str(n["id"]), m)  # their turn minding the valley's herd (step 53)
		"stake":
			sim.Meadows.neighbor_staked(sim, n, m)  # a piece of the meadows below marked for the family (step 63)
		"water":
			st["water"] = minf(float(st.get("water", 0)) + 60.0, float(cap.get("water", 160)))
		"wood":
			st["firewood"] = minf(float(st.get("firewood", 0)) + 45.0 * rate, float(cap.get("firewood", 300)))
		"forage":
			st["food"] = minf(float(st.get("food", 0)) + sim.expected_amount("forage") * rate, float(cap.get("food", 400)))
		"hunt":
			sim.Finding.by_the_way(sim, "hunt", str(m.get("name", "")), str(n["id"]), Vector2.ZERO)  # a hunter ranges beyond the valley (step 62)
			var h: Dictionary = sim.animal_rules.get("hunting", {})
			if sim.rng.randf() < float(h.get("chance_by_season", {}).get(sim.clock.season(), 0.3)) * float(sim.Scenarios.hunt_factor(sim)):
				var meat := float(h.get("deer_meat_kg", 25))
				st["food"] = minf(float(st.get("food", 0)) + meat, float(cap.get("food", 400)))
				sim.log_event("%s shot a deer." % str(m["name"]))
		"garden":
			var g: Dictionary = n["garden"]
			if bool(j.get("field", false)):
				g["field_hours"] = float(g.get("field_hours", 0.0)) + float(j["hours"])
				var fr := garden_record(n)
				if float(g["field_hours"]) >= 24.0 and not bool(n.get("field_grown", false)) and fr.has("garden"):
					sim.Learning.add_field(sim, n, fr)
			elif bool(j.get("tend", false)):
				g["tended"] = int(g.get("tended", 0)) + 1
				var gr := garden_record(n)
				if gr.has("garden"):
					for bed in gr["garden"]["beds"]:
						if str(bed["state"]) in ["growing", "ready"]:
							bed["last_tended"] = sim.clock.total_hours
			elif bool(j.get("break", false)):
				if not g.has("broken"):
					(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Began breaking ground for next year's garden"})
				g["broken"] = float(g.get("broken", 0.0)) + float(j["hours"])
			else:
				g["hours"] = float(g.get("hours", 0.0)) + float(j["hours"])
				if float(g["hours"]) >= 40.0 - float(g.get("broken", 0.0)) and str(g["state"]) == "none":
					g["state"] = "planted"
					g["planted"] = sim.clock.date_text()
					g["hours"] = 0.0
					var plan := garden_plan(sim, n)
					var rec := garden_record(n)
					if rec.is_empty():
						var gs := _garden_site(n)
						rec = {"id": "%s_garden" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "garden_plot", "name": "The %s' garden" % plural(n),
							"status": "complete", "position": {"x": gs["x"], "y": 0.0, "z": gs["z"]}, "rotation_y_degrees": 0.0,
							"footprint": {"width": float(plan.get("width", 20)), "depth": float(plan.get("depth", 15))}, "history": []}
						sim.settle_record(rec)
						n["buildings"].append(rec)
					rec["garden"] = {"beds": _new_beds(plan), "bed_area_m2": float(rec.get("garden", {}).get("bed_area_m2", plan.get("bed_area_m2", 70)))}
					sim.Learning.grow_garden(sim, n, rec)
					(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Dug for planting"})
					sim.log_event("The %s have dug their garden." % plural(n))
					_garden_beds_day(sim, n)
		"help_hales":
			sim.Exchange.neighbor_help_done(sim, n, j, m)
		"school":
			sim.School.add_hours(sim, float(j["hours"]), str(n["id"]), Household.first_name(m))
		"party_build":
			_deliver_party_help(sim, n, j, m)
		"hay", "browse":
			sim.Cattle.deliver(sim, n, j, m)
			if str(j["kind"]) == "hay" and not (j.get("site", {}) as Dictionary).has("meadows"):  # mowing at the valley's edge, a mower may see what lies beyond it (step 62)
				sim.Finding.by_the_way(sim, "hay", str(m.get("name", "")), str(n["id"]), Vector2(float(j["site"]["x"]), float(j["site"]["z"])))
		"trail":
			var rd: Dictionary = sim.Roads.trail(sim)
			if not rd.is_empty():
				sim.Roads.add_hours(sim, rd, float(j["hours"]), Household.first_name(m), str(n["id"]))
				Household.add_history(m, sim.clock.date_text(), "Worked on the wagon trail" if str(rd.get("status", "")) != "complete" else "Helped mend the valley trail")
		"mark":
			var claim := claim_of(sim, n)
			if not claim.is_empty():
				claim["status"] = "marked"
				claim["marked"] = sim.clock.date_text()
				claim["corners"] = "posts"
				(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bounds walked and marked by %s: corner posts set" % Household.first_name(m)})
				Household.add_history(m, sim.clock.date_text(), "Marked the bounds of the %s claim" % str(n["family_name"]))
		"fell":
			var i := int(j.get("tree", -1))
			var b := _job_building(n, j)
			if i >= 0 and not sim.is_felled(i):
				sim.felled_trees.append(i)
				sim.tree_felled.emit(i)
				if not b.is_empty():
					b["construction"]["timber_delivered"] = minf(float(b["construction"]["timber_delivered"]) + 6.0, float(b["construction"]["timber_needed"]))
					_add_builder(b["construction"], Household.first_name(m))
		"quarry":
			var r := int(j.get("rock", -1))
			var b2 := _job_building(n, j)
			if r >= 0 and not b2.is_empty():
				var got := minf(150.0, sim.rock_stone_left(r))
				sim.quarried[str(r)] = float(sim.quarried.get(str(r), 0.0)) + got
				sim.rock_quarried.emit(r, sim.rock_fraction_left(r))
				var c2: Dictionary = b2["construction"]
				c2["stone_delivered"] = minf(float(c2["stone_delivered"]) + got, float(c2["stone_needed"]))
				_add_builder(c2, Household.first_name(m))
		"build":
			var b3 := _job_building(n, j)
			# Anything but a house is finished the way its kind is (a hay meadow was taken for a cabin, and the family
			# "moved into" it, step 48).
			if not b3.is_empty() and str(b3.get("status", "")) != "complete" and not str(b3.get("type", "")) in ["log_cabin", "trading_post"]:
				var cw: Dictionary = b3["construction"]
				cw["labor_done"] = float(cw["labor_done"]) + float(j["hours"])
				var bn: Array = cw.get("builders", [])
				if not bn.has(Household.first_name(m)):
					bn.append(Household.first_name(m))
				cw["builders"] = bn
				if float(cw["labor_done"]) >= float(cw["labor_needed"]):
					finish_building(sim, n, b3)
			elif not b3.is_empty() and str(b3.get("status", "")) != "complete":
				var c3: Dictionary = b3["construction"]
				var hours := float(j["hours"])
				# The upper walls need two pairs of hands.
				var ph: Dictionary = sim.build_phase(b3)
				if int(ph.get("needs_crew", 1)) > 1:
					var crew := (n["plan"] as Array).filter(func(x): return str(x["kind"]) == "build").map(func(x): return str(x["person"]))
					var uniq := {}
					for p in crew:
						uniq[p] = true
					# A Hale lending a hand that day makes the second pair (step 46).
					if uniq.size() < 2 and int(c3.get("helped_on", -1)) != sim.Exchange.today(sim):
						hours *= 0.5
				c3["labor_done"] = float(c3["labor_done"]) + hours
				var names: Array = c3.get("builders", [])
				if not names.has(Household.first_name(m)):
					names.append(Household.first_name(m))
				c3["builders"] = names
				if float(c3["labor_done"]) >= float(c3["labor_needed"]):
					_finish_cabin(sim, n, b3)
	sim.world_changed.emit()


## The Hales' lent hours on a neighbour's building (step 46): into whatever it's waiting on, at the family's own
## rates: logs felled for it on their claim (a tree, six logs, in six hours), then stone gathered (as quarrying goes),
## then the building itself; the hours run on from one to the next. Returns what was done, for the journal.
static func volunteer_work(sim, n: Dictionary, b: Dictionary, hours: float, m: Dictionary, at_tree := -1) -> String:
	var c: Dictionary = b["construction"]
	var label: String = sim.Exchange._their_building(b)
	var where := WorldData.vec3(b.get("position", {}))
	var left := hours
	var done: Array[String] = []
	var need_logs := float(c.get("timber_needed", 0)) - float(c.get("timber_delivered", 0))
	if need_logs > 0.01 and left > 0.01:
		var before := float(c.get("volunteer_logs", 0.0))
		var logs := minf(left, need_logs)
		c["timber_delivered"] = float(c["timber_delivered"]) + logs
		c["volunteer_logs"] = before + logs
		# A tree down for every six logs: the one they were working at first, then the nearest on their claim that
		# the family hasn't picked out for themselves.
		var reserved := _planned_trees(n)
		for k in floori((before + logs) / 6.0) - floori(before / 6.0):
			var ti := at_tree if k == 0 and at_tree >= 0 and not sim.is_felled(at_tree) else -1
			if ti < 0:
				var tr := _nearest_tree_on_claim(sim, n, where, reserved)
				if tr.is_empty():
					break
				ti = int(tr["i"])
			reserved[ti] = true
			sim.felled_trees.append(ti)
			sim.tree_felled.emit(ti)
		left -= logs
		done.append("%d log%s felled" % [roundi(logs), "" if roundi(logs) == 1 else "s"])
	var need_stone := float(c.get("stone_needed", 0)) - float(c.get("stone_delivered", 0))
	if need_stone > 0.01 and left > 0.01:
		var q: Dictionary = sim.actions().get("quarry_stone", {})
		var rate := float(q.get("amount", 150)) / maxf(float(q.get("hours", 4)), 1.0)
		var kg := minf(left * rate, need_stone)
		c["stone_delivered"] = float(c["stone_delivered"]) + kg
		left -= kg / rate
		done.append("%s of stone gathered" % sim.tok("kg", kg))
	if left > 0.01:
		var h := left
		# The upper walls of a cabin need two pairs of hands: with one of the family at it the same day, the Hale
		# makes the pair (and their own hours that day count in full); alone, half as much gets done.
		var ph: Dictionary = sim.build_phase(b)
		if int(ph.get("needs_crew", 1)) > 1:
			var family_at_it := false
			for job in n.get("plan", []):
				if str(job.get("kind", "")) == "build":
					family_at_it = true
			if not family_at_it:
				h *= 0.5
			c["helped_on"] = sim.Exchange.today(sim)
		c["labor_done"] = float(c["labor_done"]) + h
		done.append("%d hour%s of building" % [roundi(left), "" if roundi(left) == 1 else "s"])
	_add_builder(c, str(m.get("name", Household.first_name(m))))
	var what := "%s for %s" % [" and ".join(PackedStringArray(done)), label]
	if float(c["labor_done"]) >= float(c["labor_needed"]) and float(c["timber_delivered"]) >= float(c["timber_needed"]) - 0.01 \
			and float(c.get("stone_delivered", 0)) >= float(c.get("stone_needed", 0)) - 0.01:
		finish_building(sim, n, b)
		what = "%s, and it's finished" % what
	return what


## Where a Hale lending a hand works next on this building (step 46): at the tree that comes down next for it, at a
## rock on their claim while it waits on stone, else at the stakes. {x, z} and, for a tree, "tree".
static func volunteer_spot(sim, n: Dictionary, b: Dictionary) -> Dictionary:
	var c: Dictionary = b["construction"]
	var where := WorldData.vec3(b.get("position", {}))
	if float(c.get("timber_delivered", 0)) < float(c.get("timber_needed", 0)):
		var tr := _nearest_tree_on_claim(sim, n, where, _planned_trees(n))
		if not tr.is_empty():
			return {"x": float(tr["x"]) + 1.2, "z": float(tr["z"]), "tree": int(tr["i"])}
	elif float(c.get("stone_delivered", 0)) < float(c.get("stone_needed", 0)):
		var rk := _nearest_rock_on_claim(sim, n, where)
		if not rk.is_empty():
			return {"x": float(rk["x"]) + 1.0, "z": float(rk["z"])}
	return {"x": where.x + 2.5, "z": where.z + 2.5}


## Trees a family has picked out in today's plan.
static func _planned_trees(n: Dictionary) -> Dictionary:
	var out := {}
	for job in n.get("plan", []):
		if int(job.get("tree", -1)) >= 0:
			out[int(job["tree"])] = true
	return out


static func _add_builder(c: Dictionary, who: String) -> void:
	var names: Array = c.get("builders", [])
	if not names.has(who):
		names.append(who)
	c["builders"] = names


## Finishes any of a family's buildings, the way its own kind is finished.
static func finish_building(sim, n: Dictionary, b: Dictionary) -> void:
	match str(b.get("type", "")):
		"log_cabin", "trading_post":
			_finish_cabin(sim, n, b)
		"woodshed":
			_finish_woodshed(sim, n, b)
		"store":
			sim.Trader.finish(sim, n, b)
		_:
			_finish_practice(sim, n, b)
	sim.world_changed.emit()


static func _finish_cabin(sim, n: Dictionary, b: Dictionary) -> void:
	if str(b.get("type", "")) == "trading_post":
		sim.Trader.finish(sim, n, b)
		return
	b["status"] = "complete"
	b["completed"] = sim.clock.date_text()
	b["construction_year"] = sim.clock.year
	b["occupancy_capacity"] = 6
	var names: Array = b["construction"].get("builders", [])
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Built by %s" % " and ".join(PackedStringArray(names))})
	n["home"] = b["id"]
	n["capacity"] = (n["home_capacity"] as Dictionary).duplicate()
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Moved into their cabin"})
	sim.Property.lodger_moved_out(sim, n)
	n.erase("lodging_pos")
	for m in living(n):
		Household.add_history(m, sim.clock.date_text(), "Moved into the new cabin")
	sim.log_event("The %s have finished their cabin and moved in." % plural(n))


# --- Midnight: eat, drink, keep warm, health -----------------------------------------------

static func day_end(sim) -> void:
	for n in sim.neighbors:
		var live := living(n)
		if live.is_empty():
			continue
		var st: Dictionary = n["stock"]
		var short := {}
		var exposed: bool = sim.Property.exposed(sim, n)
		var ex: Dictionary = sim.Property.LD().get("exposure", {})
		for r in ["water", "food", "firewood"]:
			var use := use_per_day(sim, n, r)
			if r == "firewood" and exposed:
				use *= float(ex.get("firewood_factor", 1.5))
			if r == "food":
				# What spoils: a little, like the Hales' fresh food.
				st["food"] = float(st.get("food", 0)) * (1.0 - 0.01 * sim.Learning.food_spoil_factor(n))
			if float(st.get(r, 0)) < use:
				short[r] = true
			st[r] = maxf(float(st.get(r, 0)) - use, 0.0)
		# The garden: beds planted in their season, grow, and are lifted when ripe.
		var g: Dictionary = n["garden"]
		_garden_beds_day(sim, n)
		if str(g["state"]) == "harvested" and sim.clock.month == 3:
			g["state"] = "none"
			g["hours"] = 0.0
			g["hours"] = 30.0 - sim.Learning.garden_extra_hours(n)  # the ground is already broken (more to clear if they've learned to dig a bigger garden)
		# The water they drink comes from where they fetch it.
		var conc: float = sim.creek_conc(float(n["water_spot"]["z"]))
		n["water_conc"] = conc
		var ill: Dictionary = sim.water_rules.get("illness", {})
		var cold: bool = sim.is_cold_now() or float(sim.weather.get("temp_c", 10.0)) < 5.0
		for m in live:
			var v: float = sim.vulnerability(m)
			var harm := 0.0
			var cause := ""
			if short.has("water"):
				harm += 30.0 * v
				cause = "thirst"
			if short.has("food"):
				harm += 6.0 * v
				cause = "hunger" if cause == "" else cause
			if short.has("firewood") and cold:
				harm += 10.0 * v
				cause = "cold" if cause == "" else cause
			if exposed:
				# Wintering in a wagon (turned away from the old cabin, step 29).
				harm += float(ex.get("health_per_day", 3.0)) * v
				cause = "cold" if cause == "" else cause
			if m.has("illness"):
				var sid: String = sim.Sickness.ill_with(m)  # a sickness taken from somebody (step 60), or "" for the flux
				if sid != "":
					harm += float(sim.Sickness.harm_today(sim, m))
					cause = sid if cause == "" else cause
				else:
					harm += float(ill.get("health_loss_per_hour", 0.25)) * 24.0 * v
					cause = "flux" if cause == "" else cause
				var left := int(m["illness"].get("days_left", 1)) - 1
				if left > 0:
					m["illness"]["days_left"] = left
				elif sid != "":
					if float(m.get("health", 100.0)) - harm > 0.0:
						sim.Sickness.over(sim, m)  # (not on the day it kills them)
				else:
					m.erase("illness")
					Household.add_history(m, sim.clock.date_text(), "Recovered from the flux")
			elif conc > float(ill.get("safe_below", 0.03)):
				if sim.rng.randf() < float(ill.get("chance_per_day_per_unit", 0.05)) * (conc - float(ill.get("safe_below", 0.03))) * v:
					m["illness"] = {"name": "the flux", "days_left": sim.rng.randi_range(int(ill.get("days_min", 4)), int(ill.get("days_max", 9))), "since": sim.clock.date_text()}
					Household.add_history(m, sim.clock.date_text(), "Fell ill with the flux")
					sim.log_event("%s has the flux." % str(m["name"]))
			var h := float(m.get("health", 100.0))
			h = h - harm if harm > 0.0 else minf(h + 6.0, 100.0)
			m["health"] = clampf(h, 0.0, 100.0)
			m["condition"] = "sick" if h < 40.0 or m.has("illness") else "well"
			if h <= 0.0:
				m["alive"] = false
				m["condition"] = "dead"
				m["died"] = {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day, "cause": cause}
				Household.add_history(m, sim.clock.date_text(), "Died %s" % sim.death_text(cause))
				sim.log_event("%s has died %s." % [str(m["name"]), sim.death_text(cause)])
		if living(n).is_empty():
			died_out(sim, n)  # the last of them, today
			continue
		n["short"] = short
		# Said once, the day a family first has nothing to put on the table (step 59: until then a neighbour's hunger
		# went unsaid until someone died of it), and not again until they have been three days fed.
		if short.has("food") and not bool(n.get("hungry_told", false)):
			n["hungry_told"] = true
			var left: Array = living(n)
			if not left.is_empty():
				var who := "%s is" % str(left[0].get("name", "")) if left.size() == 1 else "The %s are" % plural(n)
				sim.log_event("%s out of food." % who)
				sim.announce("%s out of food" % who, "Word comes up the creek: %s nothing left to eat." % (
					"%s has" % str(left[0].get("name", "")) if left.size() == 1 else "the %s have" % plural(n)))
		elif not short.has("food") and bool(n.get("hungry_told", false)) and float(st.get("food", 0.0)) >= use_per_day(sim, n, "food") * 3.0:
			n.erase("hungry_told")
		sim.Cattle.day_end(sim, n)
		sim.Learning.day_end(sim, n)


## Waste from a neighbour household (no privy yet): scattered round their camp or house.
static func pollution_sources(sim, wash: Dictionary, wet: bool) -> Array:
	var out: Array = []
	for n in sim.neighbors:
		var live := living(n)
		if live.is_empty():
			continue
		var d := door_of(n)
		out.append({"kind": "neighbours", "name": "the %s' camp" % str(n["family_name"]) if str(n.get("home", "")) == "" else "the %s' house" % str(n["family_name"]),
			"pos": Vector3(float(d["x"]), 0, float(d["z"])), "load": float(live.size()) * float(sim.water_rules.get("waste_load_per_person_per_day", 1.0)),
			"seep": float(sim.water_rules.get("surface_seep_length_m", 18.0)),
			"wash": float(wash.get("surface_wet" if wet else "surface_dry", 1.0))})
	return out


## Older saves (before 29 Nov): a newcomer's claim could be far bigger than the
## Hales' (the Pratts took 30 acres beside the Hales' 7). Refit it on load to
## the home-lot rule, keeping the edge it shares with its neighbour and
## everything the family already uses (camp, cabin, garden, water and forage
## spots) inside. Also fixes "The Pratt' camp" style names.
static func refit_claims(sim) -> void:
	var acre := float(sim.land_rules.get("acre_m2", 4046.86))
	for n in sim.neighbors:
		for b in n.get("buildings", []):
			var nm := str(b.get("name", ""))
			var bad := "The %s' " % str(n["family_name"])
			if nm.begins_with(bad):
				b["name"] = "The %s' " % plural(n) + nm.substr(bad.length())
		var c: Dictionary = claim_of(sim, n)
		if c.is_empty() or str(n.get("kind", "")) == "gone":
			continue  # (a household that died keeps its claim as it was: step 51)
		var allowed: float = allowed_acres(sim, arrival_of(sim, n))
		if not n.has("home_side") and n.has("site"):
			n["home_side"] = 1 if float(n["site"]["x"]) >= float(sim.terrain.creek_x(float(n["site"]["z"]))) else -1
		var before: float = sim.claim_area_m2(c)
		var before_far: float = sim.claim_side_area_m2(c, -int(n.get("home_side", 1)))
		if sim.claim_area_m2(c) <= allowed * acre * 1.05:
			_refit_far(sim, n, c, before, before_far)
			continue
		var lo := float(c["z"]) - float(c["depth"]) / 2.0
		var hi := float(c["z"]) + float(c["depth"]) / 2.0
		# Which edge touches another claim? Keep that one.
		var anchor_low := true
		for o in sim.claims:
			if str(o["id"]) == str(c["id"]):
				continue
			var o_hi := float(o["z"]) + float(o["depth"]) / 2.0
			var o_lo := float(o["z"]) - float(o["depth"]) / 2.0
			if absf(o_lo - hi) < 2.0:
				anchor_low = false
			if absf(o_hi - lo) < 2.0:
				anchor_low = true
		var pts: Array = []
		for key in ["site", "camp", "water_spot", "forage_spot"]:
			if n.has(key) and n[key] is Dictionary and (n[key] as Dictionary).has("x"):
				pts.append(n[key])
		if n.has("site"):
			pts.append(_garden_site(n))
		for b in n.get("buildings", []):
			pts.append({"x": float(b["position"]["x"]), "z": float(b["position"]["z"])})
		# Only what lies on their own land counts (foraging can range anywhere).
		pts = pts.filter(func(p): return sim.in_claim(c, float(p["x"]), float(p["z"])))
		var margin := 20.0
		var min_x := INF
		var max_x := -INF
		var far := 0.0
		for p in pts:
			min_x = minf(min_x, float(p["x"]) - margin)
			max_x = maxf(max_x, float(p["x"]) + margin)
			far = maxf(far, (float(p["z"]) - lo) if anchor_low else (hi - float(p["z"])))
		var frontage := maxf(float(arrival_of(sim, n).get("claim_frontage_m", 110)), far + margin)
		frontage = minf(frontage, float(c["depth"]))
		var width := maxf(allowed * acre / frontage, 120.0)
		if max_x > min_x:
			width = maxf(width, max_x - min_x)
		width = minf(width, float(c["width"]))
		var cx: float = float(sim.terrain.creek_x(lo + frontage / 2.0 if anchor_low else hi - frontage / 2.0))
		if max_x > min_x:
			cx = clampf(cx, max_x - width / 2.0, min_x + width / 2.0)
		var ox := float(c["x"])
		var ow := float(c["width"])
		cx = clampf(cx, ox - ow / 2.0 + width / 2.0, ox + ow / 2.0 - width / 2.0)
		c["depth"] = snappedf(frontage, 0.5)
		c["z"] = snappedf(lo + frontage / 2.0 if anchor_low else hi - frontage / 2.0, 0.05)
		c["width"] = snappedf(width, 0.5)
		c["x"] = snappedf(cx, 0.1)
		if not c.has("history"):
			c["history"] = []
		(c["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bounds refitted from %s to %s (game update: a newcomer's first claim is a home lot, no bigger than the founders')" % [sim.tok("land", before), sim.tok("land", sim.claim_area_m2(c))]})
		_refit_far(sim, n, c, sim.claim_area_m2(c), sim.claim_side_area_m2(c, -int(n.get("home_side", 1))))


static func _refit_far(sim, n: Dictionary, c: Dictionary, before: float, before_far: float) -> void:
	if before_far <= far_side_limit_m2(sim) + 1.0:
		return
	var keep: Array = []
	for key in ["site", "camp"]:
		if n.has(key) and (n[key] as Dictionary).has("x") and sim.in_claim(c, float(n[key]["x"]), float(n[key]["z"])):
			keep.append(n[key])
	for b in n.get("buildings", []):
		keep.append({"x": float(b["position"]["x"]), "z": float(b["position"]["z"])})
	if fit_far_side(sim, c, int(n.get("home_side", 1)), keep):
		if not c.has("history"):
			c["history"] = []
		(c["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Bounds refitted across the creek: %s there, no more than the Hales hold across from their home (game update)") % sim.tok("land", sim.claim_side_area_m2(c, -int(n.get("home_side", 1))))})


## The far side of the creek: a newcomer may not hold more land across the
## creek from their home than the Hales hold across from theirs (owner, 29 Nov).
## Moves the claim toward its home side (keeping its size) until it fits.
static func far_side_limit_m2(sim) -> float:
	var hales: Dictionary = sim.founders_claim()
	return sim.claim_side_area_m2(hales, -sim.founders_side()) if not hales.is_empty() else INF


static func fit_far_side(sim, c: Dictionary, home_side: int, keep: Array = []) -> bool:
	var limit := far_side_limit_m2(sim)
	var moved := false
	for _i in 200:
		if sim.claim_side_area_m2(c, -home_side) <= limit + 1.0:
			break
		var nx := float(c["x"]) + 2.0 * home_side
		var ok := true
		for p in keep:
			var hw := float(c["width"]) / 2.0
			if absf(float(p["x"]) - nx) > hw:
				ok = false
		if not ok:
			# Can't slide further without losing what they use: trim the far edge instead.
			if float(c["width"]) <= 60.0:
				break
			c["width"] = float(c["width"]) - 2.0
			c["x"] = float(c["x"]) + 1.0 * home_side
		else:
			c["x"] = nx
		moved = true
	c["x"] = snappedf(float(c["x"]), 0.1)
	c["width"] = snappedf(float(c["width"]), 0.5)
	return moved


## Each day: plant beds whose season has come, let tended beds keep their
## condition (neglected ones lose it, as the Hales' do), and lift ripe beds.
## When the last bed is lifted, the garden is done for the year.
static func _garden_beds_day(sim, n: Dictionary) -> void:
	var g: Dictionary = n["garden"]
	var rec := garden_record(n)
	if str(g["state"]) != "planted" or not rec.has("garden"):
		return
	var gs: Dictionary = sim.garden_settings()
	var area := float(rec["garden"].get("bed_area_m2", 70))
	var lifted: Array = []
	var total := 0.0
	for bed in rec["garden"]["beds"]:
		var st := str(bed["state"])
		if st == "empty" and str(bed.get("plan", "")) != "" and sim.in_planting_window(str(bed["plan"])):
			var crop: Dictionary = sim.crops().get(str(bed["plan"]), {})
			bed["crop"] = str(bed["plan"])
			bed["state"] = "growing"
			bed["planted_at"] = sim.clock.total_hours
			bed["ready_at"] = sim.clock.total_hours + int(float(crop.get("days_to_ready", 100)) * 24.0)
			bed["last_tended"] = sim.clock.total_hours
			bed["condition"] = 1.0
			(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Planted %s" % str(crop.get("label", bed["crop"])).to_lower()})
		elif st == "growing":
			if sim.days_since(int(bed["last_tended"])) > float(gs.get("tend_every_days", 7)):
				bed["condition"] = maxf(float(bed["condition"]) - float(gs.get("neglect_loss_per_day", 0.03)), 0.2)
			if sim.clock.total_hours >= int(bed["ready_at"]):
				var crop2: Dictionary = sim.crops().get(str(bed["crop"]), {})
				var kg := area * float(crop2.get("yield_kg_per_m2", 2.0)) * float(bed["condition"])
				var stf: Dictionary = n["stock"]
				var room := maxf(float(n["capacity"].get("food", 400)) - float(stf.get("food", 0)), 0.0)
				stf["food"] = float(stf.get("food", 0)) + minf(kg, room)
				total += kg
				var lab := str(crop2.get("label", bed["crop"])).to_lower()
				if not lifted.has(lab):
					lifted.append(lab)
				bed["state"] = "lifted"
	if not lifted.is_empty():
		g["harvest_kg"] = snappedf(float(g.get("harvest_kg", 0.0)) + total, 1.0)
		sim.Property.harvest_share(sim, n, minf(total, float(n["stock"].get("food", 0.0))))
		(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Lifted %s: %s" % [" and ".join(PackedStringArray(lifted)), sim.tok("kg", total)]})
		sim.log_event("The %s have lifted their %s: %s." % [plural(n), " and ".join(PackedStringArray(lifted)), sim.tok("kg", total)])
	var waiting := (rec["garden"]["beds"] as Array).any(func(b): return str(b["state"]) in ["empty", "growing"])
	if not waiting:
		g["state"] = "harvested"
		sim.Property.harvest_done(sim, n)
		for bed in rec["garden"]["beds"]:
			bed["state"] = "empty"
			bed["crop"] = ""


## Next day a bed of theirs ripens (a day number), or -1.
static func next_harvest_day(sim, n: Dictionary) -> int:
	var rec := garden_record(n)
	if not rec.has("garden"):
		return -1
	var best := -1
	for bed in rec["garden"]["beds"]:
		if str(bed["state"]) == "growing":
			var d := today_no(sim) + int(ceil(float(int(bed["ready_at"]) - sim.clock.total_hours) / 24.0))
			if best < 0 or d < best:
				best = d
	return best


## Older saves: a garden that was only a counter (no beds) gets real beds, sized
## for what it feeds, moved clear of the cabin; crops already in the ground are
## given their planting date (the day the season opened, or the day it was dug).
static func upgrade_gardens(sim) -> void:
	for n in sim.neighbors:
		var g: Dictionary = n.get("garden", {})
		var rec := garden_record(n)
		if rec.is_empty() or rec.has("garden"):
			continue
		var plan := garden_plan(sim, n)
		var gs := _garden_site(n)
		rec["position"] = {"x": gs["x"], "y": 0.0, "z": gs["z"]}
		rec["footprint"] = {"width": float(plan.get("width", 20)), "depth": float(plan.get("depth", 15))}
		rec["name"] = "The %s' garden" % plural(n)
		sim.settle_record(rec)
		rec["garden"] = {"beds": _new_beds(plan), "bed_area_m2": float(plan.get("bed_area_m2", 70))}
		if not rec.has("history"):
			rec["history"] = []
		(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Laid out in beds (game update)"})
		if str(g.get("state", "")) != "planted":
			continue
		var t: int = sim.clock.total_hours
		for bed in rec["garden"]["beds"]:
			var crop: Dictionary = sim.crops().get(str(bed["plan"]), {})
			var w: Array = crop.get("plant_window", [])
			if w.size() < 2:
				continue
			var opens := _day_no(sim.clock.year, int(w[0][0]), int(w[0][1]))
			var today := today_no(sim)
			if today < opens:
				continue
			var days_in := today - opens
			bed["crop"] = str(bed["plan"])
			bed["state"] = "growing"
			bed["planted_at"] = t - days_in * 24 - sim.clock.hour
			bed["ready_at"] = int(bed["planted_at"]) + int(float(crop.get("days_to_ready", 100)) * 24.0)
			bed["last_tended"] = t
			bed["condition"] = 1.0
		_garden_beds_day(sim, n)



# --- Families who came together (owner, 1 Dec) ------------------------------------------------
## "The ten families should be more interdependent on each other. Possibly some arrive together and either share
## claims or stake claims next to one another deliberately to co-op their new lives."

static func party_of(sim, n: Dictionary) -> Array:
	var party := str(n.get("party", ""))
	if party == "":
		return []
	return sim.neighbors.filter(func(o): return o != n and str(o.get("party", "")) == party and not o.has("left") and not living(o).is_empty())


static func party_names(sim, n: Dictionary) -> String:
	return " and ".join(PackedStringArray(party_of(sim, n).map(func(o): return "the " + plural(o))))


## Hands for a party member's cabin: when it's up to the heavy logs, or whenever they have hours to spare.
static func _plan_party_help(sim, n: Dictionary, add: Callable) -> void:
	for o in party_of(sim, n):
		var b := cabin(o)
		if b.is_empty() or str(b.get("status", "")) == "complete":
			continue
		var c: Dictionary = b["construction"]
		if float(c.get("timber_delivered", 0.0)) < float(c.get("timber_needed", 0.0)):
			continue  # the logs come first; the raising is what the hands are for
		var crew := int(sim.build_phase(b).get("needs_crew", 1)) > 1
		var mine := cabin(n)
		var mine_waits := not mine.is_empty() and str(mine.get("status", "")) != "complete" and int(sim.build_phase(mine).get("needs_crew", 1)) <= 1
		if not crew and not (mine.is_empty() or str(mine.get("status", "")) == "complete" or mine_waits):
			continue
		var site := {"x": float(b["position"]["x"]) + 2.0, "z": float(b["position"]["z"]) + 2.0}
		add.call("party_build", float(data(sim).get("party_help", {}).get("raise_hours_per_day", 4)), 14, site, "Helping the %s raise their cabin" % plural(o), {"for": str(o["id"])})
		return


static func _deliver_party_help(sim, n: Dictionary, j: Dictionary, m: Dictionary) -> void:
	var o: Dictionary = find(sim, str(j.get("for", "")))
	if o.is_empty():
		return
	var b := cabin(o)
	if b.is_empty() or str(b.get("status", "")) == "complete":
		return
	var c: Dictionary = b["construction"]
	c["labor_done"] = float(c["labor_done"]) + float(j["hours"])
	var helpers: Array = c.get("helpers", [])
	var who := "%s (%s)" % [Household.first_name(m), plural(n)]
	if not helpers.has(who):
		helpers.append(who)
		(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "%s came to help raise the cabin" % str(m.get("name", who))})
	c["helpers"] = helpers
	n["party_hours"] = float(n.get("party_hours", 0.0)) + float(j["hours"])
	sim.Learning.add_tie(sim, n, o, float(sim.Learning.LA(sim).get("tie_per_help", 1.0)))  # working together (step 50)
	if float(c["labor_done"]) >= float(c["labor_needed"]):
		_finish_cabin(sim, o, b)


## Food goes from the one with plenty to the one running short, within a party.
static func _party_share_food(sim, n: Dictionary) -> void:
	var ph: Dictionary = data(sim).get("party_help", {})
	var below := float(ph.get("share_food_below_days", 12))
	if party_of(sim, n).is_empty() or sim.Exchange.days_of(sim, str(n["id"]), "food") >= below:
		return
	for o in party_of(sim, n):
		var spare: float = (sim.Exchange.days_of(sim, str(o["id"]), "food") - float(ph.get("share_food_above_days", 30))) * use_per_day(sim, o, "food")
		if spare <= 5.0:
			continue
		var want: float = (below * 2.0 - sim.Exchange.days_of(sim, str(n["id"]), "food")) * use_per_day(sim, n, "food")
		var kg := snappedf(minf(spare, maxf(want, 0.0)), 1.0)
		if kg <= 0.0:
			continue
		o["stock"]["food"] = float(o["stock"]["food"]) - kg
		n["stock"]["food"] = float(n["stock"].get("food", 0.0)) + kg
		var line := "The %s shared %s of food with the %s, who came up the road with them" % [plural(o), sim.tok("kg", kg), plural(n)]
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "The %s shared %s of food with them" % [plural(o), sim.tok("kg", kg)]})
		(o["history"] as Array).append({"date": sim.clock.date_text(), "event": "Shared %s of food with the %s" % [sim.tok("kg", kg), plural(n)]})
		n["party_food_kg"] = float(n.get("party_food_kg", 0.0)) + kg
		sim.Learning.add_tie(sim, n, o, float(sim.Learning.LA(sim).get("tie_per_share", 2.0)))  # (step 50)
		sim.log_event(line + ".")
		return


# --- Bartering with passers-by (owner, 1 Dec) --------------------------------------------------------

## A traveller on the road (money.gd calls this for each passer): a family short of food may trade them work or
## what they have spare for flour or meal.
static func barter_with(sim, p: Dictionary) -> void:
	var b: Dictionary = data(sim).get("passer_barter", {})
	if b.is_empty() or sim.clock.year < int(b.get("from_year", 1826)):
		return
	var rng: RandomNumberGenerator = sim.Roads.Traffic._rng(sim)
	for n in sim.neighbors:
		if n.has("left") or living(n).is_empty() or str(n.get("kind", "")) == "trader":
			continue
		if sim.Exchange.days_of(sim, str(n["id"]), "food") >= float(b.get("below_days", 45)):
			continue
		if today_no(sim) - int(n.get("bartered_no", -999)) < int(b.get("cooldown_days", 6)):
			continue
		if rng.randf() >= float(b.get("chance", 0.2)):
			continue
		var fr: Array = b.get("flour_kg", [15, 40])
		var kg := float(rng.randi_range(int(fr[0]), int(fr[1])))
		var st: Dictionary = n["stock"]
		var what := ""
		if float(st.get("hay", 0.0)) > 0.0 and sim.Cattle.hay_spare(sim, n) >= 60.0:
			st["hay"] = float(st["hay"]) - 60.0
			what = "%s of hay for the team" % sim.tok("kg", 60.0)
		elif float(st.get("firewood", 0.0)) > 150.0:
			st["firewood"] = float(st["firewood"]) - 50.0
			what = "%s of split firewood" % sim.tok("kg", 50.0)
		else:
			var wh: Array = b.get("work_hours", [2, 4])
			var hrs := rng.randi_range(int(wh[0]), int(wh[1]))
			what = ("%d hours' work on their wagon and team" if bool(p.get("wagon", false)) else "%d hours' work") % hrs
		st["food"] = float(st.get("food", 0.0)) + kg
		n["bartered_no"] = today_no(sim)
		n["bartered_kg"] = float(n.get("bartered_kg", 0.0)) + kg
		var who := str(p.get("label", p.get("kind", "a traveller")))
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Traded %s for %s of flour with %s on the road" % [what, sim.tok("kg", kg), who]})
		# They were some hours with the party: what it carries up the road may stay behind with them (step 60).
		sim.Sickness.stranger(sim, str(p.get("kind", "wagon")), living(n), 2.0, "barter", "%d-%s" % [int(p.get("start", 0)), str(n["id"])],
			"It came with %s, trading on the road with the %s." % [who, plural(n)])
		sim.log_event("The %s traded %s for %s of flour with %s on the road." % [plural(n), what, sim.tok("kg", kg), who])
		return
