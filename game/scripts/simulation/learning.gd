## Families learn (owner, 30 Nov).
##
## "Year 1 should be intentionally hard on the Pratts (not harder than it is, but the
## shortcomings should stay, the learning comes Year 2)." So:
## - Their troubles are counted from the day they arrive: asking for food, firewood or hay,
##   going hungry, going cold.
## - Each spring (15 April), a family that has wintered in the valley takes its lessons from
##   them, and plans by them from then on: a bigger food reserve and a bigger garden, the
##   woodpile started in August, more hay put up.
## - They learn from each other, and from the Hales (step 50, owner, 3 Dec: "They should do what they see and
##   hopefully come with knowledge which they also share"; "The more 'well' the others think of the Hales, the more
##   likely they should be to copy things they do, although other pre-knowledge factors and community relationships
##   can also deepen their learning and understanding."). Once a week each family looks around, from the day it comes:
##   the best example of a practice it can see adds to its understanding, and at full understanding it has learned it.
##   See look_around(). Newcomers bring practices of their own, and show them to others.
## - Spare hours are put to use. In the first year, a family with a thin larder and hands to
##   spare offers the Hales work for food. Once they've learned, spare hours go to laying in
##   wood and food ahead, and clearing ground.
extends RefCounted

const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const HALES := "hales"

## What each lesson is, in their words (for the panel and the journal).
const LESSON_TEXT := {
	"keep_food": "keep a bigger store of food, foraging before the larder runs low",
	"bigger_garden": "dig a bigger garden",
	"plant_field": "clear a field for corn, potatoes and beans, with a crib to keep the harvest",
	"wood_early": "start the winter woodpile in August, and lay in more",
	"more_hay": "put up more hay than they think they'll need",
	"root_cellar": "dig a root cellar, so food keeps",
	"rain_barrel": "set a barrel under the eaves to catch the rain",
	"hay_meadow": "lay down a meadow of timothy and clover for hay",
}


static func L(sim) -> Dictionary:
	return sim.Exchange.R(sim, "learning", {})


static func knows(n: Dictionary, lesson: String) -> bool:
	return (n.get("lessons", {}) as Dictionary).has(lesson) or (n.get("brings", []) as Array).has(lesson)


## A trouble the family had (counted toward next spring's lessons).
static func trouble(n: Dictionary, kind: String) -> void:
	var t: Dictionary = n.get("troubles", {})
	t[kind] = int(t.get(kind, 0)) + 1
	n["troubles"] = t


## Has the family wintered in the valley (arrived before the last 1 November)?
static func wintered(sim, n: Dictionary) -> bool:
	var y: int = sim.clock.year if sim.clock.month >= 11 else sim.clock.year - 1
	return int(n.get("arrived_no", 0)) < Settlers._day_no(y, 11, 1)


static func learn(sim, n: Dictionary, lesson: String, from: String) -> bool:
	if knows(n, lesson):
		return false
	var ls: Dictionary = n.get("lessons", {})
	ls[lesson] = {"date": sim.clock.date_text(), "from": from}
	n["lessons"] = ls
	var what := str(LESSON_TEXT.get(lesson, lesson))
	var line := ("Learned to %s (%s)" % [what, from])
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": line})
	return true


## Each day: count troubles, and in spring take the lessons.
static func day_end(sim, n: Dictionary) -> void:
	if n.has("left") or Settlers.living(n).is_empty() or str(n.get("kind", "")) == "trader":
		return
	var short: Dictionary = n.get("short", {})
	if short.has("food"):
		trouble(n, "hungry")
	if short.has("firewood") and (sim.is_cold_now() or float(sim.weather.get("temp_c", 10.0)) < 5.0):
		trouble(n, "cold")
	# Rain in their barrel.
	if bool(n.get("rain_barrel", false)) and str(sim.weather.get("type", "")).ends_with("rain"):
		var t: Dictionary = sim.structure_types.get("rain_barrel", {}).get("effects", {})
		var litres := float(sim.weather.get("precip_mm", 0.0)) * float(t.get("rain_catch_m2", 38)) * float(t.get("rain_catch_efficiency", 0.8))
		var st: Dictionary = n["stock"]
		st["water"] = minf(float(st.get("water", 0.0)) + litres, float(n["capacity"].get("water", 200)))
	var day: Array = L(sim).get("reckoning_day", [4, 15])
	if sim.clock.month == int(day[0]) and sim.clock.day == int(day[1]):
		reckon(sim, n)
	if Settlers.today_no(sim) % 7 == int(L(sim).get("look_weekday", 0)):
		look_around(sim, n)


## The spring reckoning: what last year taught them, and what they've seen work for others.
static func reckon(sim, n: Dictionary) -> void:
	if not wintered(sim, n):
		return  # the first year stays hard: they learn once they've been through a winter
	var t: Dictionary = (n.get("troubles", {}) as Dictionary).duplicate()
	# What they asked the Hales for since they came (or since last spring) counts too; read from the
	# requests themselves, so a save from before this step still has its troubles.
	var since := int(n.get("reckoned_no", n.get("arrived_no", 0)))
	for r in sim.requests:
		if str(r.get("from", "")) == str(n["id"]) and int(r.get("day", 0)) >= since:
			var k := {"food_short": "asked_food", "firewood_short": "asked_wood", "hay_short": "asked_hay"}.get(str(r.get("kind", "")), "") as String
			if k != "":
				t[k] = int(t.get(k, 0)) + 1
	n["reckoned_no"] = sim.Exchange.today(sim)
	var learned: Array = []
	if int(t.get("asked_food", 0)) + int(t.get("hungry", 0)) > 0:
		# Farmers (or anyone short a second year running) also clear a field (owner, 1 Dec: "Aren't the Pratts
		# supposed to learn stuff? ... Developing more food production").
		var farmer := living_skill(n, "plant_bed") >= float(L(sim).get("field_farmer_skill", 0.7))
		var lessons: Array = ["keep_food", "bigger_garden"]
		if farmer or knows(n, "bigger_garden"):
			lessons.append("plant_field")
		for l in lessons:
			if learn(sim, n, l, "from going short of food"):
				learned.append(l)
	if int(t.get("asked_wood", 0)) + int(t.get("cold", 0)) > 0:
		if learn(sim, n, "wood_early", "from a cold winter"):
			learned.append("wood_early")
	if int(t.get("asked_hay", 0)) > 0:
		if learn(sim, n, "more_hay", "from running short of hay"):
			learned.append("more_hay")
	n["troubles"] = {}
	# If this spring's garden isn't dug yet, the bigger one starts now.
	if learned.has("bigger_garden") and str(n["garden"].get("state", "")) == "none":
		n["garden"]["hours"] = float(n["garden"].get("hours", 0.0)) - garden_extra_hours(n)
	# (What they see working, they learn through the year: look_around, step 50.)
	if learned.is_empty():
		return
	var texts: Array = learned.map(func(l): return "to " + str(LESSON_TEXT.get(l, l)))
	sim.log_event("The %s have taken their lessons from the year: %s." % [Settlers.plural(n), "; ".join(PackedStringArray(texts))])


# --- Looking around (step 50) ----------------------------------------------------------------------------------

## The practices a family can take up, and what's close to each (knowing one helps with the other).
const PRACTICES := ["keep_food", "bigger_garden", "plant_field", "wood_early", "more_hay", "root_cellar", "rain_barrel", "hay_meadow"]
const RELATED := {"keep_food": ["root_cellar"], "root_cellar": ["keep_food"], "hay_meadow": ["more_hay"], "more_hay": ["hay_meadow"],
	"plant_field": ["bigger_garden"], "bigger_garden": ["plant_field"], "wood_early": ["keep_food"]}
const FARM_WORK := ["bigger_garden", "plant_field"]
const HAY_WORK := ["hay_meadow", "more_hay"]


static func LA(sim) -> Dictionary:
	return L(sim).get("looking", {})


## Once a week: for each practice they don't know, the best example they can see adds to their understanding.
static func look_around(sim, n: Dictionary) -> void:
	if n.has("left") or Settlers.living(n).is_empty() or str(n.get("kind", "")) == "trader":
		return
	var kn: Dictionary = n.get("knowing", {})
	for p in PRACTICES:
		if knows(n, p) or has_built(n, p):
			kn.erase(p)
			continue
		if p in HAY_WORK and not _has_cows(n):
			continue
		var ex := best_example(sim, n, p)
		if ex.is_empty():
			continue
		var u := float((kn.get(p, {}) as Dictionary).get("u", 0.0)) + float(ex["gain"])
		if u >= 1.0:
			kn.erase(p)
			var who := str(ex["from"])
			var how := ("shown by the %s" % who) if bool(ex["shown"]) else ("from what they saw at the %s" % (who + ("'" if who.ends_with("s") else "'s")))
			if learn(sim, n, p, how):
				sim.log_event("The %s have learned to %s, %s." % [Settlers.plural(n), str(LESSON_TEXT.get(p, p)), how])
				if str(ex.get("id", "")) == HALES:
					sim.Exchange._regard(sim, n, float(LA(sim).get("regard_for_learning", 1.0)), "Learned to %s from the %s" % [str(LESSON_TEXT.get(p, p)), sim.household.plural()])
		else:
			kn[p] = {"u": snappedf(u, 0.001), "from": str(ex["from"])}
	n["knowing"] = kn


static func _has_cows(n: Dictionary) -> bool:
	return (n.get("animals", []) as Array).any(func(a): return str(a.get("species", "")) == "cow" and bool(a.get("alive", true)))


## The example that teaches them most this week: {"gain", "from" (a plural name), "id", "shown"}, or {}.
static func best_example(sim, n: Dictionary, p: String) -> Dictionary:
	var la := LA(sim)
	var base := float(la.get("weekly", 0.05)) * readiness(sim, n, p)
	var best := {}
	# The Hales: everyone sees what the Hales do (the founding family, on the road, the school on their barn).
	if hales_show(sim, n, p):
		var t := trust_hales(sim, n)
		var shown := Exchange_regard(sim, n) >= float(la.get("hales_show_regard", 40.0))
		var g := base * t * (float(la.get("shown_factor", 2.0)) if shown else 1.0)
		if g > 0.0:
			best = {"gain": g, "from": sim.household.plural(), "id": HALES, "shown": shown}
	for o in sim.neighbors:
		if o == n or o.has("left") or Settlers.living(o).is_empty() or str(o.get("kind", "")) == "trader":
			continue
		if not (knows(o, p) and (not p in ["root_cellar", "rain_barrel", "hay_meadow"] or has_built(o, p))):
			continue  # a building is seen once it's built; a way of doing things, once they do it
		var tie := tie_of(sim, n, o)
		if not (tie >= float(la.get("sight_tie", 10.0)) or _distance(n, o) <= float(la.get("sight_m", 400.0))):
			continue
		var shown := tie >= float(la.get("show_tie", 30.0))
		var g := base * minf(float(la.get("family_trust_base", 0.5)) + tie / float(la.get("trust_per_tie", 40.0)), float(la.get("family_trust_max", 2.0))) \
			* (float(la.get("shown_factor", 2.0)) if shown else 1.0)
		if best.is_empty() or g > float(best["gain"]):
			best = {"gain": g, "from": Settlers.plural(o), "id": str(o["id"]), "shown": shown}
	return best


static func Exchange_regard(sim, n: Dictionary) -> float:
	return sim.Exchange.regard(n)


## How far they'd copy the Hales: nothing if they're resentful of them, about two-thirds when neutral, half as much
## again when warm (owner: "The more 'well' the others think of the Hales, the more likely they should be to copy").
static func trust_hales(sim, n: Dictionary) -> float:
	var la := LA(sim)
	return clampf((sim.Exchange.regard(n) - float(la.get("trust_zero_at", -40.0))) / float(la.get("trust_span", 55.0)), 0.0, float(la.get("trust_max", 1.6)))


## How ready they are to take it up: what they already know and can do (owner: "pre-knowledge factors").
static func readiness(sim, n: Dictionary, p: String) -> float:
	var la := LA(sim)
	var f := 1.0
	var skilled := float(la.get("skilled", 0.6))
	if p in FARM_WORK and living_skill(n, "plant_bed") >= skilled:
		f *= float(la.get("skill_factor", 1.5))
	if p in HAY_WORK and maxf(living_skill(n, "tend_animals"), living_skill(n, "make_hay")) >= skilled:
		f *= float(la.get("skill_factor", 1.5))
	for q in RELATED.get(p, []):
		if knows(n, q) or has_built(n, q):
			f *= float(la.get("related_factor", 1.25))
			break
	if not wintered(sim, n):
		f *= float(la.get("first_year_factor", 0.5))  # finding their feet: the first year stays hard
	return f


## What the Hales show: what anyone can see at their place.
static func hales_show(sim, n: Dictionary, p: String) -> bool:
	match p:
		"root_cellar", "rain_barrel", "hay_meadow":
			return sim.buildings.any(func(b): return str(b.get("type", "")) == p and str(b.get("status", "complete")) == "complete")
		"wood_early":
			return sim.clock.month >= 8 and sim.clock.month <= 11 and sim.gauge_days("firewood") >= float(LA(sim).get("hales_wood_days", 60.0))
		"keep_food":
			return sim.gauge_days("food") >= float(LA(sim).get("hales_food_days", 45.0))
		"more_hay":
			return sim.clock.month >= 9 and sim.clock.month <= 11 and sim.animal_hay_need(true) > 0.0 and sim.hay_spare() > 0.0
		"bigger_garden":
			var area := 0.0
			for b in sim.buildings:
				if str(b.get("type", "")) == "garden_plot" and str(b.get("status", "complete")) == "complete":
					area += float(b.get("footprint", {}).get("width", 0)) * float(b.get("footprint", {}).get("depth", 0))
			var theirs := 0.0
			for b in n.get("buildings", []):
				if b.has("garden"):
					theirs += float(b.get("footprint", {}).get("width", 0)) * float(b.get("footprint", {}).get("depth", 0))
			return area >= maxf(theirs * 1.5, 1.0)
	return false


static func _distance(n: Dictionary, o: Dictionary) -> float:
	var a: Dictionary = Settlers.door_of(n)
	var b: Dictionary = Settlers.door_of(o)
	return Vector2(float(a.get("x", 0.0)), float(a.get("z", 0.0))).distance_to(Vector2(float(b.get("x", 0.0)), float(b.get("z", 0.0))))


# --- Ties between families (step 50) -----------------------------------------------------------------------------

## How close two families are, 0 to 100: the families they came with start at 40; working and dealing together adds.
static func tie_of(sim, n: Dictionary, o: Dictionary) -> float:
	var t := float((n.get("ties", {}) as Dictionary).get(str(o["id"]), 0.0))
	if str(n.get("party", "")) != "" and str(n.get("party", "")) == str(o.get("party", "")):
		t += float(LA(sim).get("party_tie", 40.0))
	return minf(t, 100.0)


static func add_tie(sim, n: Dictionary, o: Dictionary, d: float) -> void:
	if n.is_empty() or o.is_empty() or n == o:
		return
	for pair in [[n, o], [o, n]]:
		var ties: Dictionary = pair[0].get("ties", {})
		ties[str(pair[1]["id"])] = minf(snappedf(float(ties.get(str(pair[1]["id"]), 0.0)) + d, 0.1), 100.0)
		pair[0]["ties"] = ties


static func has_built(n: Dictionary, type: String) -> bool:
	return (n.get("buildings", []) as Array).any(func(b): return str(b.get("type", "")) == type and str(b.get("status", "complete")) == "complete")


# --- What the lessons change in their planning (settlers.gd asks) ---------------------

## Forage when food falls below this many days (14 before they've learned).
static func forage_below_days(n: Dictionary) -> float:
	return 35.0 if knows(n, "keep_food") else 14.0


## Hunt in autumn and winter when food falls below this many days (30 before they've learned).
static func hunt_below_days(n: Dictionary) -> float:
	return 60.0 if knows(n, "keep_food") else 30.0


## The months they lay in for winter, and how many days' worth.
static func stockpile(n: Dictionary, months: Array, days: float, max_chops: int) -> Array:
	if knows(n, "wood_early"):
		return [[8, 9, 10, 11], maxf(days, 100.0), maxi(max_chops, 6)]
	return [months, days, max_chops]


## Extra margin on the hay they plan to put up.
static func hay_margin(n: Dictionary) -> float:
	return 1.3 if knows(n, "more_hay") else 1.0


## Food spoils more slowly with a root cellar.
static func food_spoil_factor(n: Dictionary) -> float:
	return 0.3 if bool(n.get("root_cellar", false)) else 1.0


## Practices a family should build now (copied or brought with them), once their cabin and woodshed stand.
static func to_build(n: Dictionary) -> Array:
	var out: Array = []
	for p in ["root_cellar", "rain_barrel", "hay_meadow"]:
		if (knows(n, p) or (n.get("brings", []) as Array).has(p)) and not has_built(n, p):
			# A meadow is for a family that keeps cattle (step 48).
			if p == "hay_meadow" and not (n.get("animals", []) as Array).any(func(a): return str(a.get("species", "")) == "cow" and bool(a.get("alive", true))):
				continue
			out.append(p)
	return out


## Finished: what it does for them.
static func built(sim, n: Dictionary, type: String) -> void:
	var eff: Dictionary = sim.structure_types.get(type, {}).get("effects", {})
	for r in (eff.get("storage_capacity", {}) as Dictionary):
		n["capacity"][r] = float(n["capacity"].get(r, 0.0)) + float(eff["storage_capacity"][r])
		n["home_capacity"][r] = float(n["home_capacity"].get(r, 0.0)) + float(eff["storage_capacity"][r])
	if type == "root_cellar":
		n["root_cellar"] = true
	if type == "rain_barrel":
		n["rain_barrel"] = true


## The garden: once they've learned, the next spring's digging clears more ground.
static func garden_extra_hours(n: Dictionary) -> float:
	var h := 16.0 if knows(n, "bigger_garden") and not bool(n.get("garden_grown", false)) else 0.0
	if knows(n, "plant_field") and not bool(n.get("field_grown", false)):
		h += 24.0  # clearing and breaking the field
	return h


static func living_skill(n: Dictionary, skill: String) -> float:
	var best := 0.0
	for m in Settlers.living(n):
		best = maxf(best, Household.skill(m, skill))
	return best


const FIELD_BEDS := ["corn", "potatoes", "corn", "beans"]


static func grow_garden(sim, n: Dictionary, rec: Dictionary) -> void:
	if not rec.has("garden"):
		return
	_grow_bigger(sim, n, rec)
	if knows(n, "plant_field"):
		add_field(sim, n, rec)


## The field's beds go into this year's garden (and its first time, the plot grows and a crib goes up).
static func add_field(sim, n: Dictionary, rec: Dictionary) -> void:
	for c in FIELD_BEDS:
		(rec["garden"]["beds"] as Array).append({"plan": c, "crop": "", "state": "empty", "planted_at": 0, "ready_at": 0, "last_tended": 0, "condition": 1.0})
	if bool(n.get("field_grown", false)):
		return
	n["field_grown"] = true
	rec["footprint"]["width"] = float(rec["footprint"].get("width", 20.0)) * 2.0
	var crib := float(L(sim).get("field_crib_kg", 700))
	n["home_capacity"]["food"] = float(n["home_capacity"].get("food", 900)) + crib
	if str(n.get("home", "")) != "":
		n["capacity"]["food"] = float(n["capacity"].get("food", 900)) + crib
	(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "A field cleared beside it for corn, potatoes and beans"})
	(n["history"] as Array).append({"date": sim.clock.date_text(), "event": "Cleared a field and built a corn crib"})
	sim.log_event("The %s have cleared a field beside their garden, for corn, potatoes and beans, and built a crib to keep the harvest." % Settlers.plural(n))


static func _grow_bigger(sim, n: Dictionary, rec: Dictionary) -> void:
	if not knows(n, "bigger_garden") or bool(n.get("garden_grown", false)):
		return
	var k := float(L(sim).get("garden_growth", 1.5))
	rec["garden"]["bed_area_m2"] = float(rec["garden"].get("bed_area_m2", 70.0)) * k
	rec["footprint"]["depth"] = float(rec["footprint"].get("depth", 15.0)) * k
	n["garden_grown"] = true
	(rec["history"] as Array).append({"date": sim.clock.date_text(), "event": "Dug half as big again"})
	sim.log_event("The %s have dug a bigger garden this spring." % Settlers.plural(n))


# --- Spare hours ----------------------------------------------------------------------

## After their own work is planned: what the hours left over go to.
static func plan_spare(sim, n: Dictionary, add: Callable) -> void:
	if str(n.get("kind", "")) == "trader":
		return
	var cab: Dictionary = Settlers.cabin(n)
	if cab.is_empty() or str(cab.get("status", "")) != "complete":
		return
	var st: Dictionary = n["stock"]
	var cap: Dictionary = n["capacity"]
	if not wintered(sim, n):
		_maybe_offer_work(sim, n)
		return
	# Once they've learned: lay in ahead while there's daylight to spare.
	var season: String = sim.clock.season()
	if knows(n, "wood_early") and float(st.get("firewood", 0)) < float(cap.get("firewood", 600)) * 0.9 and season != "winter":
		add.call("wood", 3.0, 14, Settlers._wood_spot(sim, n), "Laying in firewood ahead")
	if knows(n, "keep_food") and float(st.get("food", 0)) < float(cap.get("food", 400)) * 0.8 and season in ["summer", "autumn"]:
		add.call("forage", 4.0, 8, n["forage_spot"], "Fishing and drying food for the winter")


## In the first year: hands to spare and a thin larder, so they offer the Hales work for food.
static func _maybe_offer_work(sim, n: Dictionary) -> void:
	var q: Dictionary = L(sim).get("work_offer", {})
	var X = sim.Exchange
	var nid := str(n["id"])
	if X.days_of(sim, nid, "food") >= float(q.get("when_food_days_below", 25)):
		return
	if X.days_of(sim, nid, "food") < float(X.R(sim, "requests", {}).get("food_short", {}).get("when_food_days_below", 10)):
		return  # that's an ask for food outright
	if sim.requests.any(func(r): return str(r.get("from", "")) == nid and str(r.get("status", "")) == "pending"):
		return
	var last := -100000
	for r in sim.requests:
		if str(r.get("from", "")) == nid and str(r.get("kind", "")) == "work_offer":
			last = maxi(last, int(r.get("day", 0)))
	if X.today(sim) - last < int(q.get("cooldown_days", 21)):
		return
	var spare: float = X.spare(sim, HALES, "food")
	var kg := snappedf(minf(float(q.get("food_kg", 40)), spare), 5.0)
	if kg < 10.0:
		return
	var hours: float = ceilf(X.value_of(sim, "food", kg) / float(X.R(sim, "values", {}).get("hours", 2.0)))
	var head: Dictionary = X._head(n)
	var who := str(head.get("name", "Their head of household"))
	var text := "%s comes by with his hat in his hand. \"We've hands to spare and a thin larder, %s. Is there work we could do for you, for some food?\" They have %s of food, about %d days." % [
		who, sim.household.family_name, sim.tok("kg", X.has(sim, nid, "food")), floori(X.days_of(sim, nid, "food"))]
	var options: Array = [
		{"id": "work", "label": "Take the work: %s of food for %d hours" % [sim.tok("kg", kg), int(hours)], "detail": "They come and work for you over the next weeks."},
		{"id": "decline", "label": "Not now", "detail": "No work to give them."}]
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "work_offer", "from": nid, "date": sim.clock.date_text(), "day": X.today(sim),
		"title": "%s offers work for food" % who, "text": text, "options": options, "status": "pending", "amount": kg, "hours": hours}
	X._ask(sim, req)


static func answer(sim, req: Dictionary, option_id: String) -> void:
	var X = sim.Exchange
	var n: Dictionary = Settlers.find(sim, str(req["from"]))
	if n.is_empty():
		return
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var who := Settlers.plural(n)
	if option_id == "work":
		var moved: float = X.transfer(sim, HALES, str(n["id"]), "food", float(req.get("amount", 0.0)), "Food for work, to the %s" % who)
		var h := float(req.get("hours", 0.0))
		X.add_debt(sim, str(n["id"]), HALES, "hours", h, int(X.R(sim, "hours_due_days", 21)) + 14, "work offered for food")
		X._regard(sim, n, "trade", "The %s took our work for food" % sim.household.plural())
		X.witness(sim, n, "traded", "The %s took the %s' work for food" % [sim.household.plural(), who])
		sim.log_event("The %s took the %s' offer: %s of food for %d hours of work." % [sim.household.plural(), who, sim.tok("kg", moved), int(h)])
	else:
		sim.log_event("The %s had no work to give the %s." % [sim.household.plural(), who])
	sim.changed.emit()


## For the Neighbors panel.
static func card_lines(sim, n: Dictionary) -> Array:
	var out: Array = []
	var br: Array = (n.get("brings", []) as Array).filter(func(b): return LESSON_TEXT.has(str(b)))
	if not br.is_empty():
		out.append("Came knowing how to " + "; ".join(PackedStringArray(br.map(func(b): return str(LESSON_TEXT[str(b)])))))
	var ls: Dictionary = n.get("lessons", {})
	if not ls.is_empty():
		var texts: Array = []
		for l in ls:
			texts.append("%s (%s)" % [str(LESSON_TEXT.get(l, l)), str(ls[l].get("from", ""))])
		out.append("Learned: " + "; ".join(PackedStringArray(texts)))
	# What they're taking in now (step 50).
	var kn: Dictionary = n.get("knowing", {})
	if not kn.is_empty():
		var texts2: Array = []
		for p in kn:
			var u := float((kn[p] as Dictionary).get("u", 0.0))
			var how := "a little" if u < 0.34 else ("about half" if u < 0.67 else "nearly")
			texts2.append("to %s (%s, from the %s)" % [str(LESSON_TEXT.get(p, p)), how, str(kn[p].get("from", ""))])
		out.append("Learning " + "; ".join(PackedStringArray(texts2)))
	var close: Array = []
	for o in sim.neighbors:
		if o == n or o.has("left") or str(o.get("kind", "")) == "trader":
			continue
		var t := tie_of(sim, n, o)
		if t >= float(LA(sim).get("show_tie", 30.0)):
			close.append("the %s" % Settlers.plural(o))
	if not close.is_empty():
		out.append("Close to " + ", ".join(PackedStringArray(close)))
	return out
