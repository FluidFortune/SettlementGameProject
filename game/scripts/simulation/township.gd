## The township (owner, 30 Nov): in the winter of 1826 word comes that more families are coming, and the valley
## lays out lots for them. Who leads is a choice: Abel with Thomas at his side, Thomas himself, or Abel now and
## Thomas the next round. Lots are larger and lower, near the creek, for the first to come; smaller and farther
## back for the later ones; village lots along the trail; a site for a school. Between lots, the first rule's public ways.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const RULES_PATH := "res://data/rules/town.json"
const LEAD_TEXT := {
	"abel_thomas": "Abel, with Thomas at his side",
	"thomas": "Thomas, eleven, with the adults listening",
	"abel": "Abel; Thomas will lead the next round",
}


static func T(sim) -> Dictionary:
	if sim.town_rules.is_empty():
		sim.town_rules = WorldData.load_json(RULES_PATH)
	return sim.town_rules


static func R(sim) -> Dictionary:
	return T(sim).get("township", {})


static func planned(sim) -> bool:
	return not sim.township.is_empty() and sim.township.has("lots")


static func day_start(sim) -> void:
	if sim.household == null:
		return
	_irrigation_day(sim)
	if planned(sim):
		return
	var ask: Dictionary = R(sim).get("ask", {"month": 12, "day": 1})
	var due := Settlers._day_no(1826, int(ask.get("month", 12)), int(ask.get("day", 1)))
	if Settlers.today_no(sim) < due:
		return
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "township_plan" and str(r.get("status", "")) == "pending"):
		return
	var who := "Jonas Reed brings the word from Haldane" if not sim.Trader.trader(sim).is_empty() else "A traveller brings the word up the valley"
	var text := "%s: families are wintering down the valley who mean to come up in the spring, eight or ten of them, and more behind. If they stake wherever they please, the valley fills in any order. If the families here lay out lots now, the newcomers can take them as they come: the bigger ones on the low ground by the creek to the first, smaller ones farther back to the later, village lots along the road, a place kept for a school, and public ways between. Abel calls the families to the house to plan it. Who leads it?" % who
	var options: Array = [
		{"id": "abel_thomas", "label": "Abel leads, with Thomas at his side", "detail": "Thomas, eleven, walks the lots with the men and draws the plan."},
		{"id": "thomas", "label": "Thomas leads", "detail": "A boy of eleven, and the adults take him seriously."},
		{"id": "abel", "label": "Abel plans it; Thomas leads the next round", "detail": "Thomas watches this time."}]
	if _person(sim, "Abel").is_empty() or _person(sim, "Thomas").is_empty() or sim.household.plural() != "Hales":
		# Abel and Thomas aren't there to lead it (the household that carries on after the Hales: step 51).
		text = text.replace("Abel calls", "%s calls" % sim.head_name())
		options = [{"id": "head", "label": "%s leads" % sim.head_name(), "detail": "The %s walk the lots with the other families and draw the plan." % sim.household.plural()},
			{"id": "families", "label": "The families lead it together", "detail": "Every family has its say."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "township_plan", "from": "valley", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Laying out the township", "text": text, "options": options, "status": "pending"}
	sim.Exchange._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	if str(req.get("kind", "")) == "irrigation_talk":
		_answer_irrigation(sim, req, option_id)
		return
	make_plan(sim, option_id)


# --- Talk of irrigation (owner, 30 Nov: "discussion of irrigation needs to start in 1826 when the Ashbys come as by
# this point it becomes clear that the settlement is developing and more are coming") ----------------------------

static func _irrigation_day(sim) -> void:
	var irr: Dictionary = sim.township.get("irrigation", {})
	if str(irr.get("choice", "")) in ["shared", "each"]:
		return
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "irrigation_talk" and str(r.get("status", "")) == "pending"):
		return
	var ir: Dictionary = T(sim).get("irrigation", {})
	if str(irr.get("choice", "")) == "later":
		var again: Dictionary = ir.get("again", {"year": 1827, "month": 4, "day": 1})
		if irr.has("asked_again") or Settlers.today_no(sim) < Settlers._day_no(int(again.get("year", 1827)), int(again.get("month", 4)), int(again.get("day", 1))):
			return
		irr["asked_again"] = sim.clock.date_text()
	else:
		var ashbys: Dictionary = Settlers.find(sim, str(ir.get("with_family", "household_000004")))
		var after := int(ir.get("days_after_arrival", 10))
		if ashbys.is_empty() or Settlers.today_no(sim) < int(ashbys.get("arrived_no", 0)) + after:
			# If the fourth family never comes, the talk starts anyway once the township is being planned.
			if not (planned(sim) and sim.clock.year >= 1827):
				return
	var fams: Array = sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) != "trader" and not Settlers.living(n).is_empty())
	var who := "Josiah Ashby" if not Settlers.find(sim, "household_000004").is_empty() and not Settlers.find(sim, "household_000004").has("left") else "Ezra Pratt"
	var text: String = sim.our("With %d families in the valley now and word of more coming, the talk at the Hales' turns to water. %s asks what happens in a dry August when every garden along the creek wants it at once, and the lots back from the creek can't reach it with a bucket. A ditch taken off the creek above the claims could carry water along the back of the lots, but it needs a line kept for it and every family's labor to dig. Or each family can see to its own, as they do now.") % [fams.size() + 1, who]
	var options: Array = [
		{"id": "shared", "label": "Plan a shared ditch", "detail": "A line kept along the back of the lots for a ditch off the creek, dug by all the families when the valley is ready."},
		{"id": "each", "label": "Each family sees to its own", "detail": "Buckets, barrels and their own channels; no shared works."},
		{"id": "later", "label": "Talk again in the spring", "detail": "When the newcomers are here to have their say."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "irrigation_talk", "from": "valley", "date": sim.clock.date_text(),
		"day": Settlers.today_no(sim), "title": "Talk of irrigation", "text": text, "options": options, "status": "pending"}
	sim.Exchange._ask(sim, req)


static func _answer_irrigation(sim, req: Dictionary, option_id: String) -> void:
	var irr: Dictionary = sim.township.get("irrigation", {})
	if irr.is_empty():
		irr = {"history": []}
	irr["choice"] = option_id
	irr["talked"] = sim.clock.date_text()
	var what := {"shared": "The families agreed to plan a shared ditch off the creek, along the back of the lots",
		"each": "The families agreed each would see to its own water",
		"later": "The families put off the talk of irrigation until the spring"}.get(option_id, "") as String
	(irr["history"] as Array).append({"date": sim.clock.date_text(), "event": what})
	sim.township["irrigation"] = irr
	var thomas := _person(sim, "Thomas")
	if not thomas.is_empty() and option_id != "later":
		Household.add_history(thomas, sim.clock.date_text(), "Listened to the families talk about water: %s" % ("a shared ditch" if option_id == "shared" else "each to their own"))
	if option_id == "shared":
		for n in sim.neighbors:
			if not n.has("left") and str(n.get("kind", "")) != "trader":
				sim.Exchange._regard(sim, n, 2.0, sim.our("The Hales want a ditch that waters every lot, not just theirs"))
	sim.log_event("%s." % what)
	sim.changed.emit()


## Lays out the lots (also used directly if the families come before anyone planned).
static func make_plan(sim, lead: String) -> void:
	var lots := _lay_out(sim)
	var irr: Dictionary = sim.township.get("irrigation", {})
	var lead_text := str(LEAD_TEXT.get(lead, lead))
	if lead == "head":
		lead_text = "%s %s" % [sim.head_name(), sim.household.family_name]
	elif lead == "families":
		lead_text = "the families together"
	sim.township = {"planned": sim.clock.date_text(), "led_by": lead, "led_by_text": lead_text, "lots": lots, "history": [{"date": sim.clock.date_text(),
		"event": "Township laid out by %s: %d lots and a school site" % [lead_text, lots.filter(func(l): return str(l["tier"]) != "school").size()]}]}
	if not irr.is_empty():
		sim.township["irrigation"] = irr
	var thomas := _person(sim, "Thomas")
	if not thomas.is_empty():
		var what := {"abel_thomas": "Walked the new lots with his father and drew the township plan",
			"thomas": "Led the families in laying out the township, at eleven",
			"abel": "Watched his father and the neighbors lay out the township"}.get(lead, "Saw the township laid out") as String
		Household.add_history(thomas, sim.clock.date_text(), what)
		thomas["township"] = lead
	var abel := _person(sim, "Abel")
	if not abel.is_empty():
		Household.add_history(abel, sim.clock.date_text(), "Called the families together to lay out the township")
	for n in sim.neighbors:
		if not n.has("left"):
			(n["history"] as Array).append({"date": sim.clock.date_text(), "event": sim.our("Helped lay out the township at the Hales'")})
	sim.log_event("The township is laid out (%s): %d lots for the families coming in the spring, and a site for a school." % [lead_text, lots.size() - 1])
	sim.world_changed.emit()
	sim.changed.emit()


static func _person(sim, first: String) -> Dictionary:
	for m in sim.household.living():
		if Household.first_name(m) == first:
			return m
	return {}


# --- The layout ---------------------------------------------------------------------------

static func _trail_points(sim) -> Array:
	var r: Dictionary = sim.Roads.trail(sim)
	if not r.is_empty():
		return r.get("points", [])
	return sim.Roads.plan_line(sim).get("points", [])


static func _dist_to_trail(pts: Array, x: float, z: float) -> float:
	var best := INF
	for i in range(1, pts.size()):
		var a := Vector2(float(pts[i - 1][0]), float(pts[i - 1][1]))
		var b := Vector2(float(pts[i][0]), float(pts[i][1]))
		best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b).distance_to(Vector2(x, z)))
	return best


## A rectangle is usable if it's in the valley, on one side of the creek, clear of the trail, of every claim and
## planned lot (by the public-way gap), dry and not too steep.
static func _fits(sim, r: Dictionary, taken: Array, pts: Array) -> bool:
	var t = sim.terrain
	var o: Vector3 = sim.zone_origin()
	var size: float = sim.zone_size()
	var gap := float(R(sim).get("gap_m", 10))
	var hw := float(r["width"]) / 2.0
	var hd := float(r["depth"]) / 2.0
	var x := float(r["x"])
	var z := float(r["z"])
	if x - hw < o.x + 4.0 or x + hw > o.x + size - 4.0 or z - hd < o.z + 4.0 or z + hd > o.z + size - 4.0:
		return false
	var grown := r.duplicate()
	grown["width"] = float(r["width"]) + gap
	grown["depth"] = float(r["depth"]) + gap
	for c in sim.claims:
		if sim.claims_overlap(grown, c):
			return false
	for l in taken:
		if sim.claims_overlap(grown, l):
			return false
	var side := 0.0
	var max_fall := float(R(sim).get("max_fall_per_10m", 1.6))
	for i in 5:
		for j in 5:
			var px := x - hw + float(i) / 4.0 * hw * 2.0
			var pz := z - hd + float(j) / 4.0 * hd * 2.0
			var cx: float = t.creek_x(pz)
			var s := signf(px - cx)
			if side == 0.0:
				side = s
			elif s != side:
				return false  # straddles the creek
			if absf(px - cx) < float(t.channel_half_width) + 4.0:
				return false
			if _dist_to_trail(pts, px, pz) < 7.0:
				return false
			if sim.Pasture.covers(sim, px, pz):
				return false  # the summer pasture is the valley's (step 53)
			var h: float = t.height(px, pz)
			if h - t.bank_top(pz) < 0.8:
				return false
			if absf(t.height(px + 10.0, pz) - h) > max_fall or absf(t.height(px, pz + 10.0) - h) > max_fall:
				return false
	return true


static func _lay_out(sim) -> Array:
	var t = sim.terrain
	var acre := float(sim.land_rules.get("acre_m2", 4046.86))
	var o: Vector3 = sim.zone_origin()
	var size: float = sim.zone_size()
	var grid := float(R(sim).get("grid_m", 6))
	var pts := _trail_points(sim)
	var lots: Array = []
	var n := 0
	var tiers: Array = R(sim).get("lots", [])
	# The school site first, by the trail near the middle of the settled stretch (it's the valley's, not anyone's).
	var school_m2 := float(R(sim).get("school_site_acres", 1.0)) * acre
	var placed := _best(sim, {"tier": "school", "along": 50.0, "m2": school_m2, "by_trail": true}, lots, pts, o, size, grid)
	if not placed.is_empty():
		placed["id"] = "lot_school"
		lots.append(placed)
	for tier in tiers:
		for k in int(tier.get("count", 1)):
			var want := {"tier": str(tier["tier"]), "along": float(tier.get("along_m", 80)), "m2": float(tier["acres"]) * acre,
				"by_trail": str(tier["tier"]) == "village lot"}
			var l := _best(sim, want, lots, pts, o, size, grid)
			if l.is_empty():
				continue
			n += 1
			l["id"] = "lot_%02d" % n
			l["order"] = n
			lots.append(l)
	return lots


## The best spot for one lot: nearest the creek (lower land) for farms; nearest the trail for village lots and the school.
static func _best(sim, want: Dictionary, taken: Array, pts: Array, o: Vector3, size: float, grid: float) -> Dictionary:
	var t = sim.terrain
	var along := float(want["along"])
	var across := float(want["m2"]) / along
	# Score every spot cheaply (the trail sampled every few points), then take the best one that fits.
	var coarse: Array = []
	for i in pts.size():
		if i % 4 == 0 or i == pts.size() - 1:
			coarse.append(pts[i])
	var cands: Array = []
	var z := o.z + along / 2.0 + 6.0
	while z <= o.z + size - along / 2.0 - 6.0:
		var x := o.x + across / 2.0 + 6.0
		while x <= o.x + size - across / 2.0 - 6.0:
			var d_creek := absf(x - t.creek_x(z)) - across / 2.0
			var score := (_dist_to_trail(coarse, x, z) - across / 2.0) if bool(want["by_trail"]) else d_creek
			cands.append([score, x, z])
			x += grid
		z += grid
	cands.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var best: Dictionary = {}
	for c in cands:
		var r := {"x": snappedf(float(c[1]), 0.1), "z": snappedf(float(c[2]), 0.1), "width": snappedf(across, 0.5), "depth": snappedf(along, 0.5), "rotation_y_degrees": 0.0}
		if _fits(sim, r, taken, pts):
			best = r
			break
	if best.is_empty():
		return {}
	best["tier"] = str(want["tier"])
	best["acres"] = snappedf(float(best["width"]) * float(best["depth"]) / float(sim.land_rules.get("acre_m2", 4046.86)), 0.1)
	best["taken_by"] = ""
	return best


# --- Newcomers take lots ---------------------------------------------------------------------

## The next free lot, in the plan's order (first come, best placed).
static func next_lot(sim, village := false, near: Dictionary = {}) -> Dictionary:
	# Tradesmen want a village lot on the road; farmers the next farm lot (owner, 30 Nov). Families who came
	# together want the free lot nearest the one their party already holds (owner, 1 Dec).
	for pass_no in 2:
		var best: Dictionary = {}
		var bd := INF
		for l in sim.township.get("lots", []):
			if str(l["tier"]) == "school" or str(l.get("taken_by", "")) != "":
				continue
			if pass_no == 0 and (str(l["tier"]) == "village lot") != village:
				continue
			if near.is_empty():
				return l
			var d := Vector2(float(l["x"]), float(l["z"])).distance_to(Vector2(float(near["x"]), float(near["z"])))
			if d < bd:
				bd = d
				best = l
		if not best.is_empty():
			return best
	return {}


## The claim another family of this one's party already holds, or {}.
static func party_claim(sim, n: Dictionary) -> Dictionary:
	var party := str(n.get("party", ""))
	if party == "":
		return {}
	for o in sim.neighbors:
		if o == n or str(o.get("party", "")) != party or str(o.get("claim", "")) == "":
			continue
		for c in sim.claims:
			if str(c["id"]) == str(o["claim"]):
				return c
	return {}


## A newcomer family takes the next lot: their claim is the lot, their house goes where the lot allows.
static func take_lot(sim, n: Dictionary) -> bool:
	if not planned(sim):
		make_plan(sim, "abel")
	var pc := party_claim(sim, n)
	if bool(n.get("share_lot", false)) and not pc.is_empty():
		# Sharing a party member's lot: their own cabin on it, the claim stays the holder's (owner, 1 Dec).
		n["claim"] = pc["id"]
		n["shares_claim_of"] = str(pc["holder"])
		n["home_side"] = int(signf(float(pc["x"]) - sim.terrain.creek_x(float(pc["z"]))))
		(pc["history"] as Array).append({"date": sim.clock.date_text(), "event": "Shared with the %s, who build their own cabin on it" % Settlers.plural(n)})
		(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Settled on the %s' lot, sharing it" % Settlers.plural(Settlers.find(sim, str(pc["holder"])))})
		sites_on_lot(sim, n, pc, true)
		return true
	var l := next_lot(sim, str(n.get("trade", "")) != "", pc)
	if l.is_empty():
		return false
	l["taken_by"] = str(n["id"])
	l["taken"] = sim.clock.date_text()
	var claim := {"id": "claim_%06d" % (sim.claims.size() + 1), "zone": sim.active_zone, "holder": n["id"],
		"holder_name": str(n["family_name"]), "status": "claimed", "since": sim.clock.date_text(),
		"x": l["x"], "z": l["z"], "width": l["width"], "depth": l["depth"], "rotation_y_degrees": 0.0, "history": [], "lot": str(l["id"])}
	(claim["history"] as Array).append({"date": sim.clock.date_text(), "event": "Taken up by the %s: %s of the township, %s" % [Settlers.plural(n), str(l["tier"]), sim.tok("land", sim.claim_area_m2(claim))]})
	sim.claims.append(claim)
	n["claim"] = claim["id"]
	n["home_side"] = int(signf(float(l["x"]) - sim.terrain.creek_x(float(l["z"]))))
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Took up %s in the township (%s)" % [str(l["id"]).replace("lot_", "lot "), str(l["tier"])]})
	sites_on_lot(sim, n, claim)
	return true


## House, camp and usual spots on a lot: the house on its best ground, nearer the trail if the lot is by it.
static func sites_on_lot(sim, n: Dictionary, claim: Dictionary, second := false) -> void:
	var t = sim.terrain
	var best := Vector3(float(claim["x"]), 0, float(claim["z"]))
	var best_score := -INF
	var taken: Array = []
	if second:
		for o in sim.neighbors:
			if o != n and str(o.get("claim", "")) == str(claim["id"]) and o.has("site"):
				taken.append(Vector3(float(o["site"]["x"]), 0, float(o["site"]["z"])))
	var hw := float(claim["width"]) / 2.0 - 8.0
	var hd := float(claim["depth"]) / 2.0 - 8.0
	for i in 7:
		for j in 7:
			var x := float(claim["x"]) - hw + float(i) / 6.0 * hw * 2.0
			var z := float(claim["z"]) - hd + float(j) / 6.0 * hd * 2.0
			var p := Vector3(x, 0, z)
			var g: Dictionary = t.ground_under(p, 6.0, 5.0, 0.0)
			if float(g["range"]) > 1.0:
				continue
			if Settlers._near_tree_or_rock(sim, p, 5.0):
				continue
			if taken.any(func(q): return Vector2(q.x, q.z).distance_to(Vector2(p.x, p.z)) < 28.0):
				continue
			var margin: float = float(g["mean"]) - t.bank_top(z)
			var score: float = -float(g["range"]) * 4.0 + minf(margin, 4.0) - absf(x - t.creek_x(z)) * 0.01
			if score > best_score:
				best_score = score
				best = p
	n["site"] = {"x": snappedf(best.x, 0.1), "z": snappedf(best.z, 0.1)}
	var s: float = signf(best.x - t.creek_x(best.z))
	n["camp"] = {"x": snappedf(best.x + s * 6.0, 0.1), "z": snappedf(best.z + 7.0, 0.1)}
	n["water_spot"] = {"x": snappedf(t.creek_x(best.z) + s * 2.4, 0.1), "z": snappedf(best.z, 0.1)}
	n["forage_spot"] = {"x": snappedf(best.x + s * 40.0, 0.1), "z": snappedf(best.z - 30.0, 0.1)}
	var camp_rec := {"id": "%s_camp" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "camp", "name": "The %s' camp" % Settlers.plural(n),
		"status": "complete", "position": {"x": n["camp"]["x"], "y": 0.0, "z": n["camp"]["z"]}, "rotation_y_degrees": 0.0,
		"footprint": {"width": 4.0, "depth": 3.0}, "history": [{"date": sim.clock.date_text(), "event": "Wagon unloaded, camp made"}]}
	sim.settle_record(camp_rec)
	n["buildings"].append(camp_rec)


static func school_site(sim) -> Dictionary:
	for l in sim.township.get("lots", []):
		if str(l["tier"]) == "school":
			return l
	return {}


## For the Land panel.
static func land_lines(sim) -> Array:
	if not planned(sim):
		var ir0: Dictionary = sim.township.get("irrigation", {})
		return [] if ir0.is_empty() else ["Irrigation: %s" % {"shared": "a shared ditch planned off the creek", "each": "each family sees to its own", "later": "to be talked over again in the spring"}.get(str(ir0.get("choice", "")), "talked over")]
	var lots: Array = (sim.township["lots"] as Array).filter(func(l): return str(l["tier"]) != "school")
	var taken := lots.filter(func(l): return str(l.get("taken_by", "")) != "").size()
	var lead := str(sim.township.get("led_by_text", LEAD_TEXT.get(str(sim.township.get("led_by", "")), "")))
	var out: Array = ["The township, laid out %s by %s: %d lots, %d taken up; a site kept for the school" % [str(sim.township.get("planned", "")), lead, lots.size(), taken]]
	var irr: Dictionary = sim.township.get("irrigation", {})
	if not irr.is_empty():
		out.append("Irrigation: %s" % {"shared": "a shared ditch planned along the back of the lots", "each": "each family sees to its own", "later": "to be talked over again in the spring"}.get(str(irr.get("choice", "")), "talked over"))
	return out
