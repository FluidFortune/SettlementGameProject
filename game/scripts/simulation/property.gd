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
		parts.append("the %ss (%s)%s" % [str(f["family_name"]), str(f.get("arrived", "")), gone])
	return "Founding households: %s, recorded with the first agreement, %s" % [" and ".join(PackedStringArray(parts)), str(sim.founding[0].get("recorded", ""))]


# --- Leases ----------------------------------------------------------------------

static func start_lease(sim, building_id: String, tenant_kind: String, tenant_id: String, tenant_name: String, until_no: int, terms: Dictionary, quiet := false) -> Dictionary:
	var b: Dictionary = sim.find_building(building_id)
	var l := {"id": "lease_%03d" % (sim.leases.size() + 1), "building": building_id, "building_name": str(b.get("name", "")),
		"owner": sim.household.id, "tenant_kind": tenant_kind, "tenant": tenant_id, "tenant_name": tenant_name,
		"from": sim.clock.date_text(), "from_no": today(sim), "until_no": until_no, "terms": terms.duplicate(true),
		"status": "active", "paid": {"hours": 0.0, "food_kg": 0.0}, "history": []}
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
	var b: Dictionary = sim.find_building(str(l["building"]))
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
			if days > 0 and days % 7 == 0:
				var terms: Dictionary = l["terms"]
				match str(terms.get("kind", "")):
					"work":
						var h := float(terms.get("hours_per_week", 6))
						Exchange.add_debt(sim, str(n["id"]), HALES, "hours", h, 14, "a week's rent for the %s" % str(l["building_name"]).to_lower())
						l["paid"]["hours"] = float(l["paid"]["hours"]) + h
					"goods":
						var kg := float(terms.get("food_kg_per_week", 10))
						Exchange.add_debt(sim, str(n["id"]), HALES, "food", kg, 14, "a week's rent for the %s" % str(l["building_name"]).to_lower())
						l["paid"]["food_kg"] = float(l["paid"]["food_kg"]) + kg
		if int(l.get("until_no", 0)) > 0 and t >= int(l["until_no"]):
			end_lease(sim, l, "its time was up")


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
