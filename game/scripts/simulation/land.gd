extends RefCounted
## Land changing hands (step 30). Owner, 29 Nov: "Add in selling/trading a part or full
## claim. We may not use it yet but keep in mind that when the second block of land comes
## to be used we may need an easement to access it so getting a portion of or a full claim
## may come in handy."
##
## There's no money and no land office: land goes for goods or work, by agreement between
## households, and the record of it is kept on the claims themselves.
##   - A strip of a claim along one edge (its back, away from the creek, or either end)
##     can be bought from a neighbour or sold to one. The seller's claim shrinks; the strip
##     becomes a parcel held by the buyer.
##   - A right of way (an easement) across a strip of someone's claim can be bought, or
##     granted across the Hales' own: the land stays the holder's, the way is the grantee's.
##   - A family leaving the valley offers its whole claim, cabin and all, for provisions for
##     the road. Declined, it stays theirs, standing empty (owner, 29 Nov: newcomers "can
##     rent those claims from the owners").
## Rules: data/rules/property.json "land".

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Exchange = preload("res://scripts/simulation/exchange.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const HALES := "hales"
const EDGES := ["back", "north", "south"]
const EDGE_TEXT := {"back": "along the back, away from the creek", "north": "across the north end", "south": "across the south end"}
const KINDS := ["buy", "sell", "way_get", "way_give"]


static func R(sim) -> Dictionary:
	return sim.Property.data().get("land", {})


# --- Geometry ------------------------------------------------------------------------

## The unit direction of an edge of a claim, and the half-size along it.
static func _edge(sim, c: Dictionary, edge: String) -> Dictionary:
	var basis := Basis(Vector3.UP, deg_to_rad(float(c.get("rotation_y_degrees", 0.0))))
	var lx: Vector3 = basis * Vector3(1, 0, 0)
	var lz: Vector3 = basis * Vector3(0, 0, 1)
	if edge == "back":
		var away := signf(float(c["x"]) - float(sim.terrain.creek_x(float(c["z"]))))
		if away == 0.0:
			away = 1.0
		return {"dir": lx if lx.x * away > 0.0 else -lx, "half": float(c["width"]) / 2.0, "axis": "width"}
	var north: Vector3 = -lz if lz.z > 0.0 else lz
	return {"dir": north if edge == "north" else -north, "half": float(c["depth"]) / 2.0, "axis": "depth"}


## A strip m metres deep cut from one edge of a claim: {strip, rest} as rectangles, or {why}.
static func split(sim, c: Dictionary, edge: String, m: float) -> Dictionary:
	if c.is_empty():
		return {"why": "There's no claim there."}
	var e := _edge(sim, c, edge)
	var half := float(e["half"])
	var dir: Vector3 = e["dir"]
	if m < float(R(sim).get("min_strip_m", 5)):
		return {"why": "Too narrow a strip."}
	if 2.0 * half - m < float(R(sim).get("min_rest_m", 20)):
		return {"why": "That would leave almost nothing of the claim."}
	var center := Vector3(float(c["x"]), 0.0, float(c["z"]))
	var s := {"x": 0.0, "z": 0.0, "width": float(c["width"]), "depth": float(c["depth"]), "rotation_y_degrees": float(c.get("rotation_y_degrees", 0.0))}
	var rest := s.duplicate()
	var sc := center + dir * (half - m / 2.0)
	var rc := center - dir * (m / 2.0)
	s["x"] = snappedf(sc.x, 0.1)
	s["z"] = snappedf(sc.z, 0.1)
	rest["x"] = snappedf(rc.x, 0.1)
	rest["z"] = snappedf(rc.z, 0.1)
	s[str(e["axis"])] = m
	rest[str(e["axis"])] = 2.0 * half - m
	return {"strip": s, "rest": rest}


## Buildings (and gardens) a party has inside a rectangle.
static func _buildings_in(sim, party: String, rect: Dictionary) -> Array:
	var list: Array = sim.buildings if party == HALES else Settlers.find(sim, party).get("buildings", [])
	return list.filter(func(b): return str(b.get("type", "")) != "camp" and sim.in_claim(rect, float(b["position"]["x"]), float(b["position"]["z"])))


static func claim_for(sim, party: String) -> Dictionary:
	if party == HALES:
		return sim.my_claim()
	var n: Dictionary = Settlers.find(sim, party)
	return Settlers.claim_of(sim, n) if not n.is_empty() else {}


# --- Value and judgement -----------------------------------------------------------------

static func land_value(sim, m2: float) -> float:
	return sim.acres(m2) * float(R(sim).get("value_per_acre_kg", 80))


static func way_value(sim, rect: Dictionary) -> float:
	return maxf(float(rect["width"]), float(rect["depth"])) * float(R(sim).get("way_kg_per_m", 0.15))


static func _goods_value(sim, pay: Dictionary) -> float:
	var v := 0.0
	for g in ["food", "firewood", "hay", "hours"]:
		v += Exchange.value_of(sim, g, float(pay.get(g, 0.0)))
	return v


## What's being dealt: the strip, whose claim it comes from, who gives and who gets.
static func describe(sim, nid: String, kind: String, edge: String, m: float) -> Dictionary:
	var from := nid if kind in ["buy", "way_get"] else HALES
	var c := claim_for(sim, from)
	var sp := split(sim, c, edge, m)
	sp["from"] = from
	sp["claim"] = c
	return sp


## Would the neighbour agree? pay is what the Hales give (buy, way_get) or get (sell, way_give).
static func judge(sim, nid: String, kind: String, edge: String, m: float, pay: Dictionary) -> Dictionary:
	if not KINDS.has(kind) or not EDGES.has(edge):
		return {"ok": false, "reason": "That isn't a deal anyone could make."}
	var n: Dictionary = Settlers.find(sim, nid)
	if n.is_empty() or n.has("left") or Settlers.living(n).is_empty():
		return {"ok": false, "reason": "There's no one there to deal with."}
	var reg := Exchange.regard(n)
	if reg < float(R(sim).get("refuse_below_regard", -15)):
		return {"ok": false, "reason": "They won't deal in land with the %s; they think too badly of them." % sim.household.plural()}
	var d := describe(sim, nid, kind, edge, m)
	if d.has("why"):
		return {"ok": false, "reason": str(d["why"])}
	var strip: Dictionary = d["strip"]
	var from := str(d["from"])
	var inside := _buildings_in(sim, from, strip)
	if not inside.is_empty():
		return {"ok": false, "reason": "The strip takes in %s; move it or make it narrower." % str(inside[0].get("name", "a building")).to_lower()}
	if kind in ["buy", "sell"]:
		var rest_m2 := float(d["rest"]["width"]) * float(d["rest"]["depth"])
		if sim.acres(rest_m2) < float(R(sim).get("min_keep_acres", 2.0)):
			return {"ok": false, "reason": "That would leave %s less than %.1f acres." % ["them" if from == nid else "you", float(R(sim).get("min_keep_acres", 2.0))]}
	var att := float(R(sim).get("attachment", 1.25))
	var v_land: float = land_value(sim, float(strip["width"]) * float(strip["depth"])) if kind in ["buy", "sell"] else way_value(sim, strip)
	var v_pay := _goods_value(sim, pay)
	var v_in := 0.0
	var v_out := 0.0
	if kind in ["buy", "way_get"]:
		# The Hales pay; the neighbour gives up land (or a way across it), which they hold dear.
		for g in ["food", "firewood", "hay"]:
			if float(pay.get(g, 0.0)) > Exchange.has(sim, HALES, g) + 0.01:
				return {"ok": false, "reason": "You haven't that much %s." % g}
			if float(pay.get(g, 0.0)) > Exchange.room(sim, nid, g) + 0.01:
				return {"ok": false, "reason": "They haven't room for that much %s." % g}
		v_in = v_pay
		v_out = v_land * att
	else:
		for g in ["food", "firewood", "hay"]:
			if float(pay.get(g, 0.0)) > Exchange.spare(sim, nid, g) + 0.01:
				return {"ok": false, "reason": "They can't spare that much %s." % g}
		if float(pay.get("hours", 0.0)) + Exchange.hours_owed(sim, nid, HALES) > float(Exchange.R(sim, "max_hours_owed", 48)) * 2.0:
			return {"ok": false, "reason": "They can't promise that much work."}
		v_in = v_land
		v_out = v_pay
	var margin := float(Exchange.R(sim, "accept_margin", 0.95)) - reg * float(Exchange.R(sim, "regard_margin_per_point", 0.0025))
	var out := {"value_in": v_in, "value_out": v_out, "strip": strip, "acres": sim.acres(float(strip["width"]) * float(strip["depth"]))}
	if v_out <= 0.0 and v_in > 0.0:
		out.merge({"ok": true, "reason": "A gift. They're grateful."})
	elif v_in >= v_out * margin and v_out > 0.0:
		out.merge({"ok": true, "reason": "They think it's fair." if v_in < v_out * 1.25 else "They think it's generous."})
	else:
		if kind in ["buy", "way_get"]:
			out.merge({"ok": false, "reason": "Not enough. They'd want goods or work worth about %s of food." % sim.tok("kg", snappedf(v_out * margin, 5.0))})
		else:
			out.merge({"ok": false, "reason": "They don't think it's worth that much to them."})
	return out


## Makes the deal, if they agree.
static func propose(sim, nid: String, kind: String, edge: String, m: float, pay: Dictionary) -> Dictionary:
	var j := judge(sim, nid, kind, edge, m, pay)
	if not bool(j["ok"]):
		return j
	var n: Dictionary = Settlers.find(sim, nid)
	var who := Settlers.plural(n)
	var d := describe(sim, nid, kind, edge, m)
	var strip: Dictionary = d["strip"]
	var what := ""
	var parts: Array = []
	# Goods and work.
	for g in ["food", "firewood", "hay"]:
		var a := float(pay.get(g, 0.0))
		if a <= 0.0:
			continue
		if kind in ["buy", "way_get"]:
			parts.append(Exchange._amount_text(sim, g, Exchange.transfer(sim, HALES, nid, g, a, "Land from the %s" % who)))
		else:
			parts.append(Exchange._amount_text(sim, g, Exchange.transfer(sim, nid, HALES, g, a, "Land from the %s" % sim.household.plural())))
	var h := float(pay.get("hours", 0.0))
	if h > 0.0:
		if kind in ["buy", "way_get"]:
			Exchange.add_debt(sim, HALES, nid, "hours", h, int(Exchange.R(sim, "hours_due_days", 21)) + 14, "work promised for land")
			Exchange.queue_hales_help(sim, n, h, "land")
		else:
			Exchange.add_debt(sim, nid, HALES, "hours", h, int(Exchange.R(sim, "hours_due_days", 21)) + 14, "work promised for land")
		parts.append("%d hours of work" % roundi(h))
	var price := " and ".join(PackedStringArray(parts)) if not parts.is_empty() else "nothing"
	var size := "%s %s" % [sim.tok("land", float(strip["width"]) * float(strip["depth"])), EDGE_TEXT.get(edge, "")]
	match kind:
		"buy", "sell":
			var seller := str(d["from"])
			var buyer := HALES if kind == "buy" else nid
			var c: Dictionary = d["claim"]
			var rest: Dictionary = d["rest"]
			for k in ["x", "z", "width", "depth"]:
				c[k] = rest[k]
			(c["history"] as Array).append({"date": sim.clock.date_text(), "event": "A strip %s (%s) %s to the %s for %s" % [EDGE_TEXT.get(edge, ""), sim.tok("land", float(strip["width"]) * float(strip["depth"])), "sold", sim.household.plural() if buyer == HALES else who, price]})
			var p := strip.duplicate()
			p.merge({"id": "claim_%06d" % (sim.claims.size() + 1), "zone": sim.active_zone, "holder": sim.household.id if buyer == HALES else nid,
				"holder_name": sim.household.family_name if buyer == HALES else str(n["family_name"]), "status": "claimed", "since": sim.clock.date_text(),
				"parcel_of": str(c["id"]), "history": [{"date": sim.clock.date_text(), "event": "Bought from the %s for %s: %s" % [who if seller == nid else sim.household.plural(), price, sim.tok("land", float(strip["width"]) * float(strip["depth"]))]}]})
			sim.claims.append(p)
			what = ("The %s have bought a strip of the %s' claim, %s, for %s." if kind == "buy" else "The %s have sold the %s a strip of their claim, %s, for %s.") % [sim.household.plural(), who, size, price]
		"way_get", "way_give":
			var e := strip.duplicate()
			e.merge({"id": "easement_%03d" % (sim.easements.size() + 1), "zone": sim.active_zone, "over_claim": str(d["claim"]["id"]),
				"over_holder": nid if kind == "way_get" else sim.household.id, "grantee": sim.household.id if kind == "way_get" else nid,
				"grantee_name": sim.household.plural() if kind == "way_get" else who, "since": sim.clock.date_text(), "terms": price, "status": "active",
				"history": [{"date": sim.clock.date_text(), "event": "Granted for %s" % price}]})
			sim.easements.append(e)
			(d["claim"]["history"] as Array).append({"date": sim.clock.date_text(), "event": "A right of way %s granted to the %s for %s" % [EDGE_TEXT.get(edge, ""), e["grantee_name"], price]})
			what = ("The %s have bought a right of way across the %s' claim, %s, for %s. The land stays theirs." if kind == "way_get" else "The %s have granted the %s a right of way across their claim, %s, for %s.") % [sim.household.plural(), who, size, price]
	Exchange._regard(sim, n, "trade", "A fair land deal with the %s" % sim.household.plural())
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": what})
	Exchange.witness(sim, n, "traded", what)
	sim.log_event(what)
	sim.world_changed.emit()
	sim.changed.emit()
	sim.save_soon()
	j["text"] = what
	return j


# --- A family leaving offers its claim ----------------------------------------------------

## Asked as a family leaves: their whole claim, cabin and all, for provisions for the road.
static func offer_on_leaving(sim, n: Dictionary) -> void:
	var c := Settlers.claim_of(sim, n)
	if c.is_empty():
		return
	var head: Dictionary = {}
	for m in n["members"]:
		if Household.is_alive(m):
			head = m
			break
	var lr: Dictionary = R(sim).get("leaving_sale", {})
	var bad := str(n.get("left_why", "")).begins_with("They thought badly")
	var price := land_value(sim, sim.claim_area_m2(c)) * float(lr.get("price_share", 0.5))
	if not Settlers.cabin(n).is_empty() and str(Settlers.cabin(n).get("status", "")) == "complete":
		price += float(lr.get("cabin_kg", 60))
	if bad:
		price *= float(lr.get("grudge_factor", 1.5))
	price = snappedf(price, 5.0)
	var can := floorf(Exchange.spare(sim, HALES, "food") / 5.0) * 5.0
	var text := "Before they go, %s comes to the house. The %s would sell their claim, %s with %s on it, for provisions for the road: %s of food.%s" % [
		str(head.get("name", "their head")), Settlers.plural(n), sim.tok("land", sim.claim_area_m2(c)),
		"their cabin" if not Settlers.cabin(n).is_empty() else "what they built", sim.tok("kg", price),
		" He doesn't make it easy; he hasn't forgotten how the %s treated them." % sim.household.plural() if bad else ""]
	var options: Array = []
	if can >= price:
		options.append({"id": "buy", "label": "Buy it for %s of food" % sim.tok("kg", price), "detail": "The claim and all on it become the %s'." % sim.household.plural()})
	else:
		text += " You could spare only %s." % sim.tok("kg", can)
	options.append({"id": "decline", "label": "Decline", "detail": "It stays theirs, standing empty. A newcomer could rent it from them."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "land_leaving_sale", "from": str(n["id"]), "date": sim.clock.date_text(), "day": Exchange.today(sim),
		"title": "%s offers their claim before they go" % str(head.get("name", "A neighbour")), "text": text, "options": options, "status": "pending", "price": price}
	if sim.household.living().is_empty():
		return  # nobody left at the Hales' to ask (step 45)
	sim.requests.append(req)
	sim.log_event(str(req["title"]))
	sim.request_made.emit(req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var n: Dictionary = Settlers.find(sim, str(req["from"]))
	if n.is_empty():
		return
	var who := Settlers.plural(n)
	if option_id != "buy":
		sim.log_event("The %s didn't buy the %s' claim. It stands empty, still theirs." % [sim.household.plural(), who])
		return
	var price := float(req.get("price", 0.0))
	var took: Dictionary = Exchange._take(sim, HALES, "food", minf(price, Exchange.has(sim, HALES, "food")))
	Exchange._record(sim, HALES, str(n["id"]), {"food": snappedf(float(took["total"]), 0.1)}, "Provisions for the road, for the %s' claim" % who, took["kinds"])
	var c := Settlers.claim_of(sim, n)
	c["holder"] = sim.household.id
	c["holder_name"] = sim.household.family_name
	c["status"] = "marked" if str(c.get("corners", "")) != "" else "claimed"
	c["bought_from"] = str(n["id"])
	(c["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought by the %s from the %s, for %s of food for the road" % [sim.household.plural(), who, sim.tok("kg", float(took["total"]))]})
	for b in (n.get("buildings", []) as Array).duplicate():
		b.erase("owner")
		(b["history"] as Array).append({"date": sim.clock.date_text(), "event": "Bought by the %s with the %s' claim" % [sim.household.plural(), who]})
		sim.buildings.append(b)
	n["buildings"] = []
	n["sold_claim"] = sim.clock.date_text()
	var text := "The %s have bought the %s' claim and all on it, for %s of food for the road." % [sim.household.plural(), who, sim.tok("kg", float(took["total"]))]
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": text})
	Exchange.witness(sim, n, "traded", text)
	sim.log_event(text)
	sim.world_changed.emit()
	sim.changed.emit()
	sim.save_soon()


# --- What the panels say -------------------------------------------------------------------

static func land_lines(sim) -> Array:
	var out: Array = []
	var mine: Array = sim.claims.filter(func(c): return str(c.get("holder", "")) == sim.household.id)
	if mine.size() > 1:
		var extra: Array = []
		for c in mine.slice(1):
			extra.append("%s (%s)" % [sim.tok("land", sim.claim_area_m2(c)), str((c["history"] as Array)[-1].get("event", "")).to_lower() if not (c["history"] as Array).is_empty() else ""])
		out.append("Also held: " + "; ".join(PackedStringArray(extra)))
	for e in sim.easements:
		if str(e.get("status", "")) != "active":
			continue
		if str(e["grantee"]) == sim.household.id:
			var over: Dictionary = Settlers.find(sim, str(e["over_holder"]))
			out.append("A right of way across the %s' claim, since %s (%s)" % [Settlers.plural(over) if not over.is_empty() else "neighbors", str(e["since"]), str(e["terms"])])
		elif str(e["over_holder"]) == sim.household.id:
			out.append("The %s have a right of way across your claim, since %s (%s)" % [str(e["grantee_name"]), str(e["since"]), str(e["terms"])])
	return out
