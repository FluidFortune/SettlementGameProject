extends RefCounted
## Property (0.0.4): claims as property records, the founding households, and leases.
## There's no land office yet, so a claim is held by staking it out and living on it.
## Everything here is a record kept as it happens, so later disputes (founders'
## privileges, who held what first) have the facts to work from and a save upgrade
## never has to invent them (Early-Game Expansion; the handoff, Part V).
##
## sim.founding: [{household, family_name, arrived, recorded, by}]
## sim.leases:   [{id, building, building_name, owner, tenant_kind ("household" | "visitor"),
##                 tenant, tenant_name, from, from_no, until_no, terms {kind, ...}, status
##                 ("active" | "ended"), ended, paid {hours, food_kg}, history}]

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Exchange = preload("res://scripts/simulation/exchange.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const Household = preload("res://scripts/simulation/household.gd")

const HALES := "hales"
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = WorldData.load_json("res://data/rules/property.json")
	return _data


static func today(sim) -> int:
	return Settlers.today_no(sim)


# --- Founding households ---------------------------------------------------------

## Recorded when the valley's first agreement is made: the households that made it are
## the founding households. Their claims were staked before it and stay as they are.
static func record_founding(sim, ag: Dictionary) -> void:
	if not sim.founding.is_empty():
		return
	sim.founding.append({"household": sim.household.id, "family_name": sim.household.family_name,
		"arrived": _hales_arrived(sim), "recorded": str(ag.get("date", sim.clock.date_text())), "by": str(ag.get("id", ""))})
	for n in sim.neighbors:
		if int(n.get("arrived_no", 0)) <= int(ag.get("date_no", today(sim))):
			sim.founding.append({"household": str(n["id"]), "family_name": str(n["family_name"]),
				"arrived": str(n.get("arrived", "")), "recorded": str(ag.get("date", sim.clock.date_text())), "by": str(ag.get("id", ""))})
			n["founding"] = true
			(n["history"] as Array).append({"date": str(ag.get("date", sim.clock.date_text())), "event": "Recorded as a founding household of the valley"})
	for c in sim.claims:
		if is_founding(sim, str(c.get("holder", ""))) and not c.has("held_since_founding"):
			c["held_since_founding"] = true
			(c.get("history", []) as Array).append({"date": str(ag.get("date", sim.clock.date_text())), "event": "Staked before the first agreement; it stays as it is"})


static func _hales_arrived(sim) -> String:
	for m in sim.household.members:
		for h in m.get("history", []):
			if str(h.get("event", "")).begins_with("Settled at the homestead"):
				return str(h.get("date", ""))
	var sd: Dictionary = sim.rules.get("start_date", {})
	return sim.Clock.format_date(int(sd.get("year", 1824)), int(sd.get("month", 3)), int(sd.get("day", 1)))


static func is_founding(sim, household_id: String) -> bool:
	var id: String = str(sim.household.id) if household_id == HALES else household_id
	return sim.founding.any(func(f): return str(f["household"]) == id)


static func founding_text(sim) -> String:
	if sim.founding.is_empty():
		return ""
	var parts: Array = []
	for f in sim.founding:
		var n: Dictionary = Settlers.find(sim, str(f["household"]))
		var gone := (" (since left)" if not n.is_empty() and n.has("left") else "")
		parts.append("the %s (%s)%s" % [str(f.get("plural", str(f["family_name"]) + "s")), str(f.get("arrived", "")), gone])
	return "Founding households: %s, recorded with the first agreement, %s" % [" and ".join(PackedStringArray(parts)), str(sim.founding[0].get("recorded", ""))]


# --- Leases ----------------------------------------------------------------------

static func start_lease(sim, building_id: String, tenant_kind: String, tenant_id: String, tenant_name: String, until_no: int, terms: Dictionary, quiet := false) -> Dictionary:
	var b: Dictionary = sim.find_building(building_id)
	var l := {"id": "lease_%03d" % (sim.leases.size() + 1), "building": building_id, "building_name": str(b.get("name", "")),
		"owner": sim.household.id, "tenant_kind": tenant_kind, "tenant": tenant_id, "tenant_name": tenant_name,
		"from": sim.clock.date_text(), "from_no": today(sim), "until_no": until_no, "terms": terms.duplicate(true),
		"status": "active", "paid": {"hours": 0.0, "food_kg": 0.0}, "history": [], "from_year": sim.clock.year}
	sim.leases.append(l)
	if not b.is_empty():
		b["occupant"] = tenant_name
		(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Leased to %s: %s" % [tenant_name, terms_text(sim, terms)]})
	if not quiet:
		sim.log_event("The %s have leased the %s to %s: %s." % [sim.household.plural(), str(b.get("name", "building")).to_lower(), tenant_name, terms_text(sim, terms)])
	sim.changed.emit()
	return l


static func end_lease(sim, l: Dictionary, why := "") -> void:
	if str(l.get("status", "")) != "active":
		return
	l["status"] = "ended"
	l["ended"] = sim.clock.date_text()
	var b: Dictionary = sim.find_any_building(str(l["building"]))
	if not b.is_empty():
		b.erase("occupant")
		(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Lease to %s ended%s" % [str(l["tenant_name"]), (": " + why) if why != "" else ""]})
	sim.changed.emit()


static func active_lease(sim, building_id: String) -> Dictionary:
	for l in sim.leases:
		if str(l["building"]) == building_id and str(l["status"]) == "active":
			return l
	return {}


static func terms_text(sim, terms: Dictionary) -> String:
	match str(terms.get("kind", "")):
		"work":
			if terms.has("hours_per_day"):
				return "for his work, %d hours a day%s" % [int(terms["hours_per_day"]), (", " + str(terms["also"])) if terms.has("also") else ""]
			return "for %d hours of their work a week" % int(terms.get("hours_per_week", 6))
		"goods":
			return "for %s of food a week" % sim.tok("kg", float(terms.get("food_kg_per_week", 10)))
		"share":
			return "for a share (%d%%) of their first harvest" % roundi(100.0 * float(terms.get("share", 0.1)))
		"free":
			return "freely"
		"absent":
			return "for a rent paid to the %s by letter" % str(terms.get("to", "owners"))
		"hard":
			return "for %d hours of their work a week and %d%% of their first harvest" % [int(terms.get("hours_per_week", 30)), roundi(100.0 * float(terms.get("share", 0.33)))]
	return str(terms.get("kind", ""))


## Each morning: a household tenant owes its rent once a week (as a debt, like any other),
## and a lease ends on its day.
static func day_start(sim) -> void:
	var t := today(sim)
	for l in sim.leases:
		if str(l["status"]) != "active":
			continue
		if str(l["tenant_kind"]) == "household":
			var n: Dictionary = Settlers.find(sim, str(l["tenant"]))
			if n.is_empty() or n.has("left"):
				end_lease(sim, l, "they left the valley")
				continue
			var days := t - int(l["from_no"])
			# Rent to the household only on what's the household's (a household that died asks none: step 51).
			if days > 0 and days % 7 == 0 and str(l.get("owner", sim.household.id)) == str(sim.household.id):
				var terms: Dictionary = l["terms"]
				match str(terms.get("kind", "")):
					"work", "hard":
						var h := float(terms.get("hours_per_week", 6))
						if str(terms.get("kind", "")) == "hard" and not winter_now(sim):
							h = 0.0  # the winter's work is done; the harvest share is still owed
						if h > 0.0:
							Exchange.add_debt(sim, str(n["id"]), HALES, "hours", h, 14, "a week's rent for the %s" % str(l["building_name"]).to_lower())
							l["paid"]["hours"] = float(l["paid"]["hours"]) + h
					"goods":
						var kg := float(terms.get("food_kg_per_week", 10))
						Exchange.add_debt(sim, str(n["id"]), HALES, "food", kg, 14, "a week's rent for the %s" % str(l["building_name"]).to_lower())
						l["paid"]["food_kg"] = float(l["paid"]["food_kg"]) + kg
		if int(l.get("until_no", 0)) > 0 and t >= int(l["until_no"]):
			end_lease(sim, l, "its time was up")


# --- Lodging: a family that comes too late to build (step 29) ------------------------
## Owner, 29 Nov: the fourth family arrives in autumn 1826, too late to build before
## winter, and asks to lease the old cabin. The Hales set the rent, from free to taking
## advantage of them; all are offered. Lodgers start their own cabin in the spring.

static func LD() -> Dictionary:
	return data().get("lodging", {})


static func winter_now(sim) -> bool:
	return Settlers.month_in(sim, LD().get("winter_months", [10, 11, 12, 1, 2, 3]))


## Where a household is lodging (a building id), or "".
static func lodging_of(n: Dictionary) -> String:
	return str(n.get("lodging", ""))


## Each morning: a family that came wanting lodging asks for the old cabin (once).
static func maybe_ask_lodging(sim, n: Dictionary) -> void:
	if not bool(n.get("asks_lodging", false)) or bool(n.get("asked_lodging", false)) or str(n.get("home", "")) != "":
		return
	n["asked_lodging"] = true
	var oc: Dictionary = sim.Visitors.old_cabin(sim)
	var head: Dictionary = Settlers.living(n)[0] if not Settlers.living(n).is_empty() else {}
	var who := str(head.get("name", "Their head of household"))
	var alt := absentee_cabin(sim)
	if (oc.is_empty() or str(oc.get("occupant", "")) != "") and not alt.is_empty():
		# Owner, 29 Nov: a newcomer can rent an abandoned claim from its owners.
		lodge_absentee(sim, n, alt)
		return
	if oc.is_empty() or str(oc.get("occupant", "")) != "":
		var why: String = sim.our("the Hales still live in their first cabin") if oc.is_empty() else "the old cabin is already taken"
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Hoped to lease the Hales' old cabin, but %s") % why})
		sim.log_event(sim.our("The %s hoped to lease the Hales' old cabin for the winter, but %s. They'll winter in their wagon.") % [Settlers.plural(n), why])
		return
	var options: Array = []
	var alt_who := Settlers.plural(alt["n"]) if not alt.is_empty() else ""
	for r in LD().get("rents", []):
		var o := {"id": str(r["id"]), "label": str(r["label"]), "detail": str(r.get("detail", ""))}
		if not alt.is_empty() and str(r["id"]) == "hard":
			o["detail"] = "With the %s' cabin standing empty, they needn't take it." % alt_who
		if not alt.is_empty() and str(r["id"]) == "decline":
			o = {"id": "elsewhere", "label": "Send them to the %s' empty cabin" % alt_who, "detail": "They'd rent it from the %s, by letter, wherever they've gone." % alt_who}
		options.append(o)
	var text := "%s comes up to the house with his hat in his hands. The %s came up the valley too late to raise a cabin before the cold, and the other families have no room to take them in. They have %s of food and little else. He asks to lease the %s for the winter, until they can build on their own claim in the spring. What rent do the %s ask?" % [
		who, Settlers.plural(n), sim.tok("kg", float(n["stock"].get("food", 0.0))), str(oc.get("name", "old cabin")).to_lower(), sim.household.plural()]
	if not alt.is_empty():
		text += " (The %s' cabin stands empty since they left; the %s could rent it from them instead.)" % [alt_who, Settlers.plural(n)]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "lease_lodging", "from": str(n["id"]), "date": sim.clock.date_text(), "day": today(sim),
		"title": "%s asks to lease the old cabin" % who, "text": text, "options": options, "status": "pending", "building": str(oc["id"])}
	if sim.household.living().is_empty():
		return  # nobody left at the Hales' to ask (step 45)
	sim.requests.append(req)
	sim.log_event(str(req["title"]))
	sim.request_made.emit(req)


static func _rent(id: String) -> Dictionary:
	for r in LD().get("rents", []):
		if str(r["id"]) == id:
			return r
	return {}


## The Hales' answer: the rent they set (or turning the family away).
static func answer(sim, req: Dictionary, option_id: String) -> void:
	var n: Dictionary = Settlers.find(sim, str(req["from"]))
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	if n.is_empty():
		return
	var r := _rent(option_id)
	var who := Settlers.plural(n)
	var b: Dictionary = sim.find_building(str(req.get("building", "")))
	var alt := absentee_cabin(sim)
	if not alt.is_empty() and option_id in ["elsewhere", "hard"]:
		if option_id == "hard":
			Exchange._regard(sim, n, float(LD().get("insult_regard", -20)), "The %s tried to take hard advantage of us" % sim.household.plural())
			(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Refused the Hales' hard terms for the old cabin")})
			sim.log_event("The %s won't take the %s' hard terms: they'll rent the %s' empty cabin instead." % [who, sim.household.plural(), Settlers.plural(alt["n"])])
			Exchange.witness(sim, n, "exploited", "hard terms for the old cabin, refused")
		lodge_absentee(sim, n, alt)
		return
	if option_id == "decline" or r.is_empty() or b.is_empty() or str(b.get("occupant", "")) != "":
		Exchange._regard(sim, n, float(r.get("regard", -10)), "The %s turned us away when we had nowhere to winter" % sim.household.plural())
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Turned away from the Hales' old cabin; wintering in the wagon")})
		sim.log_event("The %s turned the %s away. They'll winter in their wagon on their claim." % [sim.household.plural(), who])
		Exchange.witness(sim, n, "refused", "turned away from the old cabin, to winter in their wagon")
		sim.changed.emit()
		return
	var terms: Dictionary = (r.get("terms", {}) as Dictionary).duplicate(true)
	var l := start_lease(sim, str(b["id"]), "household", str(n["id"]), "the %s" % who, 0, terms)
	l["until"] = "until their own cabin stands"
	n["lodging"] = str(b["id"])
	n["lodging_pos"] = {"x": float(b["position"]["x"]), "z": float(b["position"]["z"])}
	n["capacity"] = (n["home_capacity"] as Dictionary).duplicate()
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Leased the Hales' %s for the winter, %s") % [str(b.get("name", "old cabin")).to_lower(), terms_text(sim, terms)]})
	for m in Settlers.living(n):
		Household.add_history(m, sim.clock.date_text(), sim.our("Moved into the Hales' old cabin for the winter"))
	var reg := float(r.get("regard", 0))
	Exchange._regard(sim, n, reg, ("The %s took hard advantage of us when we had nowhere else to go" if reg < 0.0 else "The %s gave us a roof for the winter") % sim.household.plural())
	if r.has("others_regard"):
		for o in sim.neighbors:
			if o == n or o.has("left") or Settlers.living(o).is_empty():
				continue
			Exchange._regard(sim, o, float(r["others_regard"]), "The %s took hard advantage of the %s" % [sim.household.plural(), who])
			(o["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Heard what the Hales asked of the %s for the old cabin") % who})
		sim.log_event("Word goes round the valley of what the %s asked of the %s." % [sim.household.plural(), who])
	Exchange.witness(sim, n, str(r.get("way", "traded")), "the old cabin leased to them %s" % terms_text(sim, terms))
	sim.world_changed.emit()


## An empty cabin on the claim of a family that left (and didn't sell it): {n, cabin}.
static func absentee_cabin(sim) -> Dictionary:
	for o in sim.neighbors:
		if not o.has("left") or o.has("sold_claim"):
			continue
		var cab: Dictionary = Settlers.cabin(o)
		if not cab.is_empty() and str(cab.get("status", "")) == "complete" and str(cab.get("occupant", "")) == "":
			return {"n": o, "cabin": cab}
	return {}


## Renting a family's empty cabin from them, by letter (owner, 29 Nov: "they can rent those
## claims from the owners, although it may create tensions between them and the Hales if the
## reason the abandoned claim exists was a conflict between Hale and the previous owner").
static func lodge_absentee(sim, n: Dictionary, alt: Dictionary) -> void:
	var o: Dictionary = alt["n"]
	var b: Dictionary = alt["cabin"]
	var owner := Settlers.plural(o)
	var dead := str(o.get("kind", "")) == "gone" or o.has("died_out")  # a household that died (steps 51, 59): nobody to write to, no rent
	var terms := {"kind": "free"} if dead else {"kind": "absent", "to": owner}
	var l := {"id": "lease_%03d" % (sim.leases.size() + 1), "building": str(b["id"]), "building_name": str(b.get("name", "cabin")),
		"owner": str(o["id"]), "tenant_kind": "household", "tenant": str(n["id"]), "tenant_name": "the %s" % Settlers.plural(n),
		"from": sim.clock.date_text(), "from_no": today(sim), "until_no": 0, "terms": terms, "status": "active",
		"paid": {"hours": 0.0, "food_kg": 0.0}, "history": [], "from_year": sim.clock.year}
	sim.leases.append(l)
	b["occupant"] = "the %s" % Settlers.plural(n)
	(b["history"] as Array).append({"date": sim.clock.date_text(), "event": ("Taken for the winter by the %s, its owners the %s gone" if dead else "Leased to the %s by its owners, the %s, by letter") % [Settlers.plural(n), owner]})
	n["lodging"] = str(b["id"])
	n["lodging_pos"] = {"x": float(b["position"]["x"]), "z": float(b["position"]["z"])}
	n["capacity"] = (n["home_capacity"] as Dictionary).duplicate()
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": ("Wintered in the %s' empty cabin; with the %s gone, nobody asked rent" if dead else "Rented the %s' empty cabin for the winter, from the %s by letter") % [owner, owner]})
	for m in Settlers.living(n):
		Household.add_history(m, sim.clock.date_text(), "Moved into the %s' empty cabin for the winter" % owner)
	if dead:
		sim.log_event("The %s have moved into the %s' empty cabin for the winter: with the %s gone, nobody asks rent." % [Settlers.plural(n), owner, owner])
	else:
		sim.log_event("The %s have rented the %s' empty cabin for the winter, from the %s themselves, by letter." % [Settlers.plural(n), owner, owner])
	if str(o.get("left_why", "")).begins_with("They thought badly"):
		Exchange._regard(sim, n, float(LD().get("grudge_regard", -10)), "The %s wrote to us of how the %s had treated them" % [owner, sim.household.plural()])
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Heard from the %s how the %s had treated them" % [owner, sim.household.plural()]})
		sim.log_event(sim.our("The %s' letters say how the %s treated them. The %s come to the Hales warily.") % [owner, sim.household.plural(), Settlers.plural(n)])
	sim.world_changed.emit()
	sim.changed.emit()


## Their own cabin stands: they move out and the lease ends.
static func lodger_moved_out(sim, n: Dictionary) -> void:
	var bid := lodging_of(n)
	if bid == "":
		return
	n.erase("lodging")
	n.erase("lodging_pos")
	var l := active_lease(sim, bid)
	if not l.is_empty() and str(l["tenant"]) == str(n["id"]):
		end_lease(sim, l, "their own cabin was finished")
		sim.log_event("The %s have moved out of the %s into their own cabin." % [Settlers.plural(n), str(l["building_name"]).to_lower()])


## A share of a first harvest owed as rent: taken as the beds are lifted, in their first
## growing year after the lease began.
static func harvest_share(sim, n: Dictionary, kg: float) -> void:
	for l in sim.leases:
		if str(l["tenant"]) != str(n["id"]) or bool(l.get("share_done", false)):
			continue
		var share := float(l["terms"].get("share", 0.0))
		if share <= 0.0:
			continue
		var from_y := int(l.get("from_year", 0))
		if from_y == 0:
			from_y = int(str(l.get("from", "0")).split(" ")[-1])
		if sim.clock.year <= from_y:
			continue
		var moved: float = Exchange.transfer(sim, str(n["id"]), HALES, "food", kg * share, "Rent: a share of the %s' first harvest" % Settlers.plural(n))
		l["share_paid_kg"] = float(l.get("share_paid_kg", 0.0)) + moved
		l["paid"]["food_kg"] = float(l["paid"]["food_kg"]) + moved
		if moved > 0.0:
			sim.log_event("The %s gave the %s %s of their harvest, as the rent asked." % [Settlers.plural(n), sim.household.plural(), sim.tok("kg", moved)])


## The first harvest is in: the share is settled.
static func harvest_done(sim, n: Dictionary) -> void:
	for l in sim.leases:
		if str(l["tenant"]) == str(n["id"]) and float(l["terms"].get("share", 0.0)) > 0.0 and not bool(l.get("share_done", false)):
			if float(l.get("share_paid_kg", 0.0)) > 0.0:
				l["share_done"] = true


## Camped through the winter with no roof: below freezing, health lost and more wood burnt.
static func exposed(sim, n: Dictionary) -> bool:
	return str(n.get("home", "")) == "" and lodging_of(n) == "" and float(sim.weather.get("temp_c", 10.0)) < float(LD().get("exposure", {}).get("below_c", 0.0))


# --- Records for older saves -------------------------------------------------------

## A save from before property records: the facts are already there (the first agreement,
## Clark's winter), so they're recorded from them, with their own dates, not invented.
static func upgrade(sim) -> void:
	if sim.founding.is_empty() and not sim.agreements.is_empty():
		record_founding(sim, sim.agreements[0])
	for v in sim.visits:
		if str(v.get("kind", "")) != "clark" or str(v.get("lodging", "")) == "":
			continue
		if sim.leases.any(func(l): return str(l.get("tenant", "")) == str(v["id"])):
			continue
		var l := {"id": "lease_%03d" % (sim.leases.size() + 1), "building": str(v["lodging"]), "building_name": str(sim.find_building(str(v["lodging"])).get("name", "")),
			"owner": sim.household.id, "tenant_kind": "visitor", "tenant": str(v["id"]), "tenant_name": str(v["name"]),
			"from": str(v.get("date", "")), "from_no": int(v.get("day", 0)), "until_no": int(v.get("until", 0)), "terms": clark_terms(sim),
			"status": "active" if str(v.get("status", "")) == "staying" else "ended", "paid": {"hours": float(v.get("hours", 0.0)), "food_kg": 0.0}, "history": []}
		if str(v.get("status", "")) != "staying":
			l["ended"] = str(v.get("left", ""))
		sim.leases.append(l)


static func clark_terms(sim) -> Dictionary:
	var c: Dictionary = sim.Visitors.D("clark")
	return {"kind": "work", "hours_per_day": int(c.get("work_hours_per_day", 6)), "also": "his bull for Bessie, and showing Abel the improved stove"}


# --- What the panels say -------------------------------------------------------------

## The household's holdings, for the Land panel.
static func land_lines(sim) -> Array:
	var out: Array = []
	var ft := founding_text(sim)
	if ft != "":
		out.append(ft)
	var mine: Array = sim.buildings.filter(func(b): return str(b.get("status", "complete")) == "complete" and not str(b.get("type", "")) in ["improved_stove"])
	var names: Array = []
	for b in mine:
		var l := active_lease(sim, str(b["id"]))
		var nm := str(b.get("name", "")).to_lower()
		if not l.is_empty():
			nm += " (leased to %s)" % str(l["tenant_name"])
		names.append(nm)
	if not names.is_empty():
		out.append("The %s hold their lot and: %s" % [sim.household.plural(), ", ".join(PackedStringArray(names))])
	return out


## For a building's card: who owns it, and its leases.
static func building_lines(sim, b: Dictionary) -> Array:
	var out: Array = []
	if str(b.get("owner", "")) == "":
		out.append("Held by the %s%s" % [sim.household.plural(), " (a founding household)" if is_founding(sim, HALES) else ""])
	for l in sim.leases:
		if str(l["building"]) != str(b["id"]):
			continue
		var until := ""
		if str(l["status"]) == "active" and int(l.get("until_no", 0)) > 0:
			until = " until %s" % Exchange._date_in(sim, int(l["until_no"]) - today(sim))
		var when: String = ("since %s%s" % [str(l["from"]), until]) if str(l["status"]) == "active" else ("%s – %s" % [str(l["from"]), str(l.get("ended", ""))])
		out.append("Leased to %s, %s, %s" % [str(l["tenant_name"]), when, terms_text(sim, l["terms"])])
	return out
