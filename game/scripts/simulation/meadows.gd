## The meadows below (step 63). The owner, 1 Jan 2027, asked whether to go on to them: "yeah add the meadows". The
## plan for 1828 (docs/plan-1828-the-country.md, section 6): "Mow or pasture the meadows below. This is the hay
## answer. Whose they are is your first political question (29 Nov): common, shares, or first to stake." And his
## answer of 24 Dec: "The meadows below should be a community decision unless the Hales turn out to be
## authoritarian."
##
## The meadows are a site in the country (finding.gd; the region record): wide flats below the quick reach, a mile
## down the road, that flood most springs and grow what the creek flats in the valley grow. Nothing is done with
## them until somebody from the valley has stood in them. Then, once there are other families in the valley and the
## herd has had a summer on the high ground (so that the grass by the houses has to make all the hay), the
## question comes up, between the first of March and the end of haying: whose are they to be?
##
##   - The families settle it, each household one voice, the household's own among them. A family's voice comes
##     from its circumstances (its cattle, its hands, whether it has run short of hay, how the valley has settled
##     things before); a family with no strong reason of its own, that thinks well of the household, goes with it.
##   - Where the household has the say (traits.gd rule(): it has refused or set hard terms more often than it has
##     shared or traded fairly, three times or more), nobody calls a meeting. What it says is how it is.
##
## Three answers. In common: any household mows there once haying opens, and when the hay is off the valley's herd
## is brought down to what is left. In shares: a share to every household, dealt again each June; each mows its
## own. First to stake: whoever marks a piece holds it, a day's work for about four acres; the families begin on
## the second morning, and the household stakes when the player sends somebody.
##
## Nothing out there is worked hour by hour (the plan, section 10). The meadows keep one account a year: what has
## grown (the valley's own grass calendar), what each household has cut, what the herd has eaten, what a flood has
## spoiled. The work is the valley's own: a stint of mowing there is a stint of mowing, and the walk.
##
## Saved: sim.meadows = {} until something is to be said of them, then {"status": "asked" | "held", "asked", "m2",
## "by": "families" | "household" (who settled it), "holding": "common" | "shares" | "stake", "decided",
## "decided_no", "voice" (the household's own: an answer, or "out"), "voices": [{"party", "name", "voice", "why",
## "with_us"}], "count": {answer: voices}, "shares": {party: share of the whole}, "dealt" (year), "stakes":
## [{"party", "m2", "date"}], "year": {"year", "cut": {party: kg}, "early": {party: kg cut before the second
## growth's day}, "lost": {party or "all": kg}, "grazed", "flood" (the flood it was last spoiled by), "herd_down"},
## "years": [...], "history": [{"date", "event"}], "hinted" (year)}. The rules are in data/rules/town.json, meadows.
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Grass = preload("res://scripts/simulation/grass.gd")
const Cattle = preload("res://scripts/simulation/cattle.gd")

const ANSWERS := ["common", "shares", "stake"]
const WORD := {"common": "held in common", "shares": "divided in shares", "stake": "for whoever stakes them first"}
const SHORT := {"common": "in common", "shares": "in shares", "stake": "first to stake"}
const SPOKE_FOR := {"common": "holding them in common", "shares": "dividing them in shares", "stake": "letting them be staked"}
const TITLE := {"common": "The meadows below are to be held in common", "shares": "The meadows below are to be divided in shares",
	"stake": "The meadows below go to whoever stakes them first"}


static func R(sim) -> Dictionary:
	return sim.Township.T(sim).get("meadows", {})


## The site itself, from the region record.
static func site(sim) -> Dictionary:
	return sim.Finding.site(sim, str(R(sim).get("site", "meadows_below")))


static func site_id(sim) -> String:
	return str(R(sim).get("site", "meadows_below"))


static func us(sim) -> String:
	return str(sim.household.id)


static func asked(sim) -> bool:
	return str(sim.meadows.get("status", "")) != ""


static func held(sim) -> bool:
	return str(sim.meadows.get("status", "")) == "held"


static func holding(sim) -> String:
	return str(sim.meadows.get("holding", "")) if held(sim) else ""


static func _today(sim) -> int:
	return Settlers.today_no(sim)


static func _md(sim, md: Array) -> int:
	return Settlers._day_no(sim.clock.year, int(md[0]), int(md[1]))


static func _window(sim) -> Array:
	return sim.actions().get("make_hay", {}).get("window", [[6, 15], [9, 15]])


## Haying is open today (the valley's own window for it).
static func haying(sim) -> bool:
	return sim._in_window(_window(sim))


# --- The ground and what it grows -------------------------------------------------------------------------------

## The flat ground, in square metres: measured from the land itself when the question is put, and kept.
static func m2(sim) -> float:
	return float(sim.meadows.get("m2", 0.0))


## What the whole of it grows in a full summer, as hay.
static func full_kg(sim) -> float:
	return m2(sim) * float((Grass.G(sim).get("kg_per_m2", {}) as Dictionary).get("flat", 0.25))


## What has grown by today (nothing in winter; the valley's own calendar for grass).
static func grown(sim) -> float:
	return full_kg(sim) * Grass.growth(sim)


## This year's account, for reading (an empty one in a year nothing has yet been written in).
static func year(sim) -> Dictionary:
	var y: Dictionary = sim.meadows.get("year", {})
	if int(y.get("year", 0)) != int(sim.clock.year):
		return {"year": sim.clock.year, "cut": {}, "early": {}, "lost": {}, "grazed": 0.0}
	return y


static func _year_to_write(sim) -> Dictionary:
	var y: Dictionary = sim.meadows.get("year", {})
	if int(y.get("year", 0)) != int(sim.clock.year):
		_close_year(sim)
		y = {"year": sim.clock.year, "cut": {}, "early": {}, "lost": {}, "grazed": 0.0}
		sim.meadows["year"] = y
	return y


static func _sum(d: Dictionary) -> float:
	var t := 0.0
	for k in d:
		t += float(d[k])
	return t


## The part of the meadows a household mows from: all of it in common (one standing crop for everybody), its share,
## or what it has staked.
static func part_of(sim, party: String) -> float:
	match holding(sim):
		"common":
			return 1.0
		"shares":
			return float((sim.meadows.get("shares", {}) as Dictionary).get(party, 0.0))
		"stake":
			return staked_m2(sim, party) / maxf(m2(sim), 1.0)
	return 0.0


static func staked_m2(sim, party := "") -> float:
	var t := 0.0
	for st in sim.meadows.get("stakes", []):
		if party == "" or str(st.get("party", "")) == party:
			t += float(st.get("m2", 0.0))
	return t


## What stands today for a household to mow, as hay.
static func standing_for(sim, party: String) -> float:
	if not held(sim):
		return 0.0
	var y := year(sim)
	var cut: Dictionary = y.get("cut", {})
	var lost: Dictionary = y.get("lost", {})
	if holding(sim) == "common":
		return maxf(grown(sim) - _sum(cut) - float(lost.get("all", 0.0)), 0.0)
	return maxf(part_of(sim, party) * grown(sim) - float(cut.get(party, 0.0)) - float(lost.get(party, 0.0)), 0.0)


## What stands in the whole of it today, cut by nobody.
static func standing(sim) -> float:
	var y := year(sim)
	return maxf(grown(sim) - _sum(y.get("cut", {})) - _sum(y.get("lost", {})), 0.0)


## The second growth: a share of what was cut early comes again by the time haying closes.
static func rowen(sim) -> float:
	return _sum(year(sim).get("early", {})) * float(Grass.G(sim).get("rowen_share", 0.3))


## What a stint of mowing there would bring a household today (kg_max: what the stint brings on full grass).
static func stint_kg(sim, party: String, kg_max := -1.0) -> float:
	var g: Dictionary = Grass.G(sim)
	if kg_max < 0.0:
		kg_max = float(g.get("stint_kg", 150.0))
	var density := float((g.get("kg_per_m2", {}) as Dictionary).get("flat", 0.25)) * Grass.growth(sim)
	var ground := float(g.get("stint_m2", 600.0)) * kg_max / maxf(float(g.get("stint_kg", 150.0)), 1.0)
	return minf(minf(kg_max, ground * density), standing_for(sim, party))


## Where a household from `home` mows: on its own side of the creek, moving down the flats as the summer's cutting
## goes on (so the mowers aren't seen in one spot all summer).
static func spot(sim, home: Vector2, party := "") -> Dictionary:
	var s := site(sim)
	var at: Vector2 = sim.Finding.position(sim, s)
	var t = sim.terrain
	var side := 1.0 if home.x >= float(t.creek_x(home.y)) else -1.0
	var done := clampf(_sum(year(sim).get("cut", {})) / maxf(full_kg(sim), 1.0), 0.0, 1.0)
	var k := float(absi(hash(party)) % 5) / 4.0
	var z := at.y - 90.0 + 180.0 * done + 24.0 * (k - 0.5)
	var wide := clampf(float(t.floor_width(at.x, z)), 40.0, 170.0)
	var x := float(t.creek_x(z)) + side * (22.0 + (wide - 36.0) * (0.2 + 0.6 * k))
	return {"x": snappedf(x, 0.1), "z": snappedf(z, 0.1), "meadows": site_id(sim)}


## The walk there and back from `home`, in hours.
static func walk_hours(sim, home: Vector2) -> float:
	var sp := spot(sim, home)
	var kmh := float((R(sim).get("hay", {}) as Dictionary).get("walk_kmh", 3.0))
	return 2.0 * home.distance_to(Vector2(float(sp["x"]), float(sp["z"]))) / maxf(kmh * 1000.0, 1.0)


## Where a household would mow in the meadows today: {"x", "z", "meadows"}, or {} if it has no right there, nothing
## worth the walk stands for it, or haying is not open.
static func site_for(sim, party: String, home: Vector2) -> Dictionary:
	if not held(sim) or not haying(sim):
		return {}
	if standing_for(sim, party) < float((R(sim).get("hay", {}) as Dictionary).get("min_stint_kg", 30.0)):
		return {}
	return spot(sim, home, party)


## Is a stint down there worth more than one on the nearest grass by the house (which would bring near_kg)? The walk
## comes off the day: hay for the hours, both ways.
static func better(sim, party: String, home: Vector2, near_kg: float, stint_hours: float) -> bool:
	var below := stint_kg(sim, party) * stint_hours / (stint_hours + walk_hours(sim, home))
	return below > near_kg * float((R(sim).get("hay", {}) as Dictionary).get("worth_share", 1.0))


## A stint of mowing done there by a household: takes what it may of what stands. Returns the hay made.
static func mow(sim, party: String, kg_max: float) -> float:
	if not held(sim) or kg_max <= 0.0:
		return 0.0
	var kg := snappedf(stint_kg(sim, party, kg_max), 0.1)
	if kg <= 0.0:
		return 0.0
	var y := _year_to_write(sim)
	var cut: Dictionary = y["cut"]
	if cut.is_empty():
		_note(sim, "The first hay of %d cut in the meadows below, by %s" % [sim.clock.year, _name(sim, party)])
		sim.log_event(sim.our("The first hay of the year is cut in the meadows below, by %s.") % _name(sim, party))
	cut[party] = snappedf(float(cut.get(party, 0.0)) + kg, 0.1)
	if _today(sim) < _md(sim, (R(sim).get("aftermath", {}) as Dictionary).get("rowen_before", [8, 1])):
		var early: Dictionary = y["early"]
		early[party] = snappedf(float(early.get(party, 0.0)) + kg, 0.1)
	return kg


# --- The herd on the aftermath (held in common) -----------------------------------------------------------------

## The hay is off and the meadows are the herd's: held in common, from the day haying closes.
static func aftermath_open(sim) -> bool:
	return holding(sim) == "common" and _today(sim) > _md(sim, _window(sim)[1]) and Grass.growth(sim) > 0.0


## What is there for the herd: what stands uncut, and the second growth, less what it has eaten.
static func aftermath_kg(sim) -> float:
	if not aftermath_open(sim):
		return 0.0
	return maxf(standing(sim) + rowen(sim) - float(year(sim).get("grazed", 0.0)), 0.0)


## A day's grazing there for the valley's herd: up to kg (as hay). Returns what it found.
static func graze(sim, kg: float) -> float:
	var got := snappedf(minf(kg, aftermath_kg(sim)), 0.1)
	if got <= 0.0:
		return 0.0
	var y := _year_to_write(sim)
	if not bool(y.get("herd_down", false)):
		y["herd_down"] = true
		_note(sim, "The hay off, the valley's herd was brought down to the aftermath")
		sim.log_event("With the high ground eaten down and the hay off the meadows below, the valley's herd is brought down to graze what is left there.")
	y["grazed"] = snappedf(float(y.get("grazed", 0.0)) + got, 0.1)
	return got


## Hay cut there so far this year, by everybody (kg).
static func cut_kg(sim) -> float:
	var y: Dictionary = year(sim)
	return _sum(y.get("cut", {})) if int(y.get("year", 0)) == int(sim.clock.year) else 0.0


## The valley's herd is down there now: brought to the aftermath this fall, and not yet come home.
static func herd_down(sim) -> bool:
	return aftermath_open(sim) and bool(year(sim).get("herd_down", false)) and sim.Pasture.up(sim)


## Where the herd grazes down there (for the turn minding it, and the view).
static func herd_spot(sim) -> Dictionary:
	var at: Vector2 = sim.Finding.position(sim, site(sim))
	return {"x": snappedf(float(sim.terrain.creek_x(at.y)) + 60.0, 0.1), "z": snappedf(at.y, 0.1)}


# --- Each day ---------------------------------------------------------------------------------------------------

## At dawn, before the families plan their day: the question, when it is time for it; the shares dealt each June;
## the families' staking.
static func day_start(sim) -> void:
	if sim.household == null or bool(R(sim).get("off", false)):
		return
	if not asked(sim):
		_maybe_ask(sim)
		return
	if not held(sim):
		return
	if int(sim.meadows.get("year", {}).get("year", sim.clock.year)) != int(sim.clock.year):
		_year_to_write(sim)
	match holding(sim):
		"shares":
			if int(sim.meadows.get("dealt", 0)) != int(sim.clock.year) and _today(sim) >= _md(sim, (R(sim).get("shares", {}) as Dictionary).get("dealt", [6, 1])):
				_deal(sim)
		"stake":
			_families_stake(sim)


## At the end of the day: a flood over the flats in the hay season.
static func day_end(sim) -> void:
	if not held(sim) or not bool(sim.creek.get("flooding", false)):
		return
	var fr: Dictionary = R(sim).get("flood", {})
	var t := _today(sim)
	if t < _md(sim, fr.get("from", [6, 1])) or t > _md(sim, _window(sim)[1]):
		return
	var y := _year_to_write(sim)
	var event: int = sim.flood_event_id()
	if int(y.get("flood", 0)) == event:
		return
	y["flood"] = event
	var spoils := clampf(float(fr.get("spoils", 0.5)), 0.0, 1.0)
	var lost: Dictionary = y["lost"]
	var total := 0.0
	if holding(sim) == "common":
		var gone := snappedf(standing_for(sim, us(sim)) * spoils, 0.1)
		lost["all"] = snappedf(float(lost.get("all", 0.0)) + gone, 0.1)
		total = gone
	else:
		for party in _parties(sim):
			var gone2 := snappedf(standing_for(sim, str(party)) * spoils, 0.1)
			if gone2 > 0.0:
				lost[party] = snappedf(float(lost.get(party, 0.0)) + gone2, 0.1)
				total += gone2
	if total > 0.0:
		_note(sim, "The creek went over its banks in the hay season: about %s of standing grass laid flat and silted" % sim.tok("kg", snappedf(total, 10.0)))
		sim.log_event("The creek is over the meadows below: about %s of the grass standing there is laid flat and silted, and lost." % sim.tok("kg", snappedf(total, 10.0)))


## The households with a part in the meadows this year (shares or stakes).
static func _parties(sim) -> Array:
	var out: Array = []
	if holding(sim) == "shares":
		out = (sim.meadows.get("shares", {}) as Dictionary).keys()
	elif holding(sim) == "stake":
		for st in sim.meadows.get("stakes", []):
			if not out.has(str(st["party"])):
				out.append(str(st["party"]))
	return out


## The year that has ended, put away as one line of the record.
static func _close_year(sim) -> void:
	var y: Dictionary = sim.meadows.get("year", {})
	if y.is_empty() or not held(sim):
		return
	var cut: Dictionary = y.get("cut", {})
	var total := _sum(cut)
	var summary := {"year": int(y.get("year", 0)), "cut": cut.duplicate(), "total": snappedf(total, 0.1), "grazed": float(y.get("grazed", 0.0)),
		"lost": snappedf(_sum(y.get("lost", {})), 0.1), "full": snappedf(full_kg(sim), 1.0), "holding": holding(sim)}
	var years: Array = sim.meadows.get("years", [])
	years.append(summary)
	sim.meadows["years"] = years
	if total > 0.0 or float(y.get("grazed", 0.0)) > 0.0:
		var parts: Array = []
		var ids: Array = cut.keys()
		ids.sort_custom(func(a, b): return float(cut[a]) > float(cut[b]) or (float(cut[a]) == float(cut[b]) and str(a) < str(b)))
		for id in ids.slice(0, 4):
			parts.append("%s %s" % [_name(sim, str(id)), sim.tok("kg", snappedf(float(cut[id]), 10.0))])
		var text := "In %d the meadows gave %s of hay of the %s they grew" % [int(y.get("year", 0)), sim.tok("kg", snappedf(total, 10.0)), sim.tok("kg", snappedf(full_kg(sim), 10.0))]
		if not parts.is_empty():
			text += " (%s%s)" % [", ".join(PackedStringArray(parts)), ", and others" if ids.size() > 4 else ""]
		if float(y.get("grazed", 0.0)) > 0.0:
			text += "; the herd grazed %s of the aftermath" % sim.tok("kg", snappedf(float(y["grazed"]), 10.0))
		_note(sim, text, "31 October %d" % int(y.get("year", 0)))


static func _note(sim, event: String, date := "") -> void:
	var h: Array = sim.meadows.get("history", [])
	h.append({"date": date if date != "" else sim.clock.date_text(), "event": sim.our(event)})
	sim.meadows["history"] = h


## A household's name, for a line of the record: "the Hales", "the Pratts".
static func _name(sim, party: String) -> String:
	if party == us(sim):
		return "the %s" % sim.household.plural()
	var n: Dictionary = Settlers.find(sim, party)
	if not n.is_empty():
		return "the %s" % Settlers.plural(n)
	# Gone from the valley since: the name it had when the meadows were settled, if it was here then.
	for e in sim.meadows.get("voices", []):
		if str(e.get("party", "")) == party:
			return str(e.get("name", "a household since gone"))
	return "a household since gone"


# --- The question -----------------------------------------------------------------------------------------------

## The other households living in the valley now.
static func families(sim) -> Array:
	return sim.Traits.families(sim)


## Has the valley reason to want more hay ground: the herd has had a summer on the high ground, or a family has
## run short of hay.
static func need(sim) -> bool:
	if not (sim.pasture.get("years", []) as Array).is_empty():
		return true
	for n in families(sim):
		if ran_short(sim, n):
			return true
	return false


## Has this family run short of hay in the valley: it asked the household for some, or took the lesson of laying in
## more from a winter it came up short (not from seeing it done, or from where it lived before).
static func ran_short(sim, n: Dictionary) -> bool:
	var nid := str(n["id"])
	if sim.requests.any(func(r): return str(r.get("kind", "")) == "hay_short" and str(r.get("from", "")) == nid):
		return true
	var lesson: Dictionary = (n.get("lessons", {}) as Dictionary).get("more_hay", {})
	return str(lesson.get("from", "")).contains("short of hay")


static func _maybe_ask(sim) -> void:
	var r := R(sim)
	var t := _today(sim)
	if t < _md(sim, r.get("ask_from", [3, 1])) or t > _md(sim, r.get("ask_until", [9, 15])):
		return
	var fams := families(sim)
	if fams.size() < int(r.get("min_families", 2)) or not need(sim):
		return
	var F = sim.Finding
	if not F.at_least(sim, site_id(sim), "seen"):
		# Heard of and never seen: the talk of hay says so, once a year, and nothing is found for anybody.
		if bool(r.get("hint", true)) and F.at_least(sim, site_id(sim), "heard") and int(sim.meadows.get("hinted", 0)) != int(sim.clock.year):
			sim.meadows["hinted"] = int(sim.clock.year)
			sim.log_event(sim.our("The talk among the families is of next winter's hay: the grass within reach of the houses has to make all of it. There is word of wide meadows down the creek. Nobody from the valley has stood in them."))
		return
	if sim.requests.any(func(q): return str(q.get("kind", "")) == "meadows_below" and str(q.get("status", "")) == "pending"):
		return
	var s := site(sim)
	var area: float = F.meadow_m2(sim, s)
	if area <= 0.0:
		return
	var hinted := int(sim.meadows.get("hinted", 0))
	sim.meadows = {"status": "asked", "asked": sim.clock.date_text(), "m2": snappedf(area, 1.0), "history": [], "years": []}
	if hinted > 0:
		sim.meadows["hinted"] = hinted
	var alone := bool(sim.Traits.rule(sim).get("authoritarian", false))
	sim.meadows["by"] = "household" if alone else "families"
	if sim.household.living().is_empty():
		# Nobody left in the household to speak (the valley goes on, and the player watches: step 51).
		sim.meadows["by"] = "families"
		decide(sim, "out")
		return
	var measured: bool = F.at_least(sim, site_id(sim), "measured")
	var seen: Dictionary = (sim.country_known.get("sites", {}) as Dictionary).get(site_id(sim), {}).get("seen", {})
	var what := ("%s of flat ground" % sim.tok("land", area)) if measured else "wide flats that nobody has measured"
	var text := "Below the quick reach the creek comes out into the meadows %s saw (%s): %s, under water most springs and in grass all summer. They are nobody's. " % [
		str(seen.get("by", "somebody from the valley")), str(seen.get("date", "")), what]
	if measured:
		text += "At the ton to the acre such ground gives, that is about %s of hay in a summer, a mile down the road. " % sim.tok("kg", snappedf(area * float((Grass.G(sim).get("kg_per_m2", {}) as Dictionary).get("flat", 0.25)), 100.0))
	else:
		text += "Such ground gives a ton of hay to the acre, a mile down the road. "
	if not (sim.pasture.get("years", []) as Array).is_empty():
		text += "The high ground is the herd's now, and every household mows what grass it can reach from its own door. "
	var n_f := fams.size()
	if alone:
		text += "There are %d other families in the valley. Nobody has called them together: here it is the Hales who say how such things go, and the families are waiting to hear it. Whose are the meadows to be?" % n_f
	else:
		text += "The %d other families have come together with the Hales to settle whose the meadows are to be. Each household has one voice, the Hales' among them, and most voices carry it." % n_f
	var options: Array = [
		{"id": "common", "label": "Hold them in common", "detail": "Nobody holds any part. Any household may mow there once haying opens, and what it cuts is its own. When the hay is off, the valley's herd grazes what is left."},
		{"id": "shares", "label": "Divide them in shares", "detail": "A share to every household in the valley, all the same size, dealt again each June. Each mows its own and no more; what a household leaves standing, stands."},
		{"id": "stake", "label": "Let them be staked", "detail": "As the claims in the valley were taken: whoever marks a piece holds it, a day's work for about %s. Those who come late get what is left, or nothing." % sim.tok("land", float((r.get("stake", {}) as Dictionary).get("piece_m2", 16000.0)))}]
	if alone:
		options.append({"id": "out", "label": "Put it to the families", "detail": "Call them together and let them settle it among themselves, the Hales keeping out of it."})
	else:
		options.append({"id": "out", "label": "Keep out of it", "detail": "Say nothing either way. The other families settle it among themselves."})
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "meadows_below", "from": "valley", "date": sim.clock.date_text(),
		"day": t, "title": "The meadows below: whose are they to be?", "text": sim.our(text), "status": "pending",
		"options": options.map(func(o): return {"id": str(o["id"]), "label": sim.our(str(o["label"])), "detail": sim.our(str(o["detail"]))})}
	sim.Exchange._ask(sim, req)


## The player's answer: the household's voice (or its word, where it has the say).
static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	decide(sim, option_id)


## The people of a family who can swing a scythe.
static func mowers(sim, people: Array) -> int:
	var min_age := int(sim.actions().get("make_hay", {}).get("min_age", 14))
	return people.filter(func(m): return Household.is_alive(m) and Household.age_of(m, sim.clock) >= min_age).size()


static func _count_word(n: int, one: String, many: String) -> String:
	var words := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
	return "%s %s" % [words[n] if n >= 0 and n < words.size() else str(n), one if n == 1 else many]


## The way the valley has settled its common matters so far, as an answer here: together, in common; each to its
## own, first to stake; neither, shares.
static func _valley_way(sim) -> String:
	return {"together": "common", "apart": "stake"}.get(str(sim.Traits.rule(sim).get("way", "")), "shares") as String


## A family's own voice, from its circumstances: {"voice", "why", "firm", "never": [answers it will not be talked
## into]}.
static func voice_of(sim, n: Dictionary) -> Dictionary:
	var v: Dictionary = R(sim).get("voices", {})
	var head: int = Cattle.herd(n).size()
	var hands := mowers(sim, Settlers.living(n))
	if head > 0:
		if ran_short(sim, n):
			return {"voice": "shares", "firm": true, "never": [], "why": "%s to winter, and they have run short of hay here before: a piece that is surely theirs" % _count_word(head, "head", "head")}
		if float(head) > float(v.get("cattle_per_mower", 2.0)) * float(hands):
			return {"voice": "shares", "firm": true, "never": [], "why": "%s to winter and %s to mow for them: a piece that is surely theirs" % [_count_word(head, "head", "head"), _count_word(hands, "pair of hands", "pairs of hands")]}
		if hands >= int(v.get("strong_mowers", 3)):
			return {"voice": "stake", "firm": true, "never": [], "why": "%s to winter and %s to mow: they can mow what they mark" % [_count_word(head, "head", "head"), _count_word(hands, "pair of hands", "pairs of hands")]}
	else:
		return {"voice": "common", "firm": false, "never": ["stake"], "why": "no cattle to winter yet: they would keep it open"}
	var way := str(sim.Traits.rule(sim).get("way", ""))
	var how := {"together": "the valley has settled its common matters together so far", "apart": "each family has seen to its own so far"}.get(way, "nothing much has been settled between the families yet, and a share is a share") as String
	return {"voice": _valley_way(sim), "firm": false, "never": [], "why": how}


## Every household's voice, the household's own given (an answer, or "out"): [{"party", "name", "voice", "why",
## "with_us"}], the household first if it spoke.
static func voices(sim, ours: String) -> Array:
	var out: Array = []
	var pull := float((R(sim).get("voices", {}) as Dictionary).get("pull_regard", 15.0))
	if ours in ANSWERS:
		out.append({"party": us(sim), "name": "the %s" % sim.household.plural(), "voice": ours, "why": "", "with_us": false})
	for n in families(sim):
		var own := voice_of(sim, n)
		var e := {"party": str(n["id"]), "name": "the %s" % Settlers.plural(n), "voice": str(own["voice"]), "why": str(own["why"]), "with_us": false}
		if ours in ANSWERS and not bool(own["firm"]) and str(own["voice"]) != ours and not (own["never"] as Array).has(ours) \
				and float((n.get("regard", {}) as Dictionary).get("value", 0.0)) >= pull:
			e["voice"] = ours
			e["why"] = sim.our("they are %s, and went with them" % sim.Exchange.regard_label(sim, n).replace("friendly", "friendly with the Hales"))
			e["with_us"] = true
		out.append(e)
	return out


## The answer most voices carry: {"holding", "count": {answer: n}, "even": bool (it stood even and was broken)}.
static func carry(sim, vs: Array, ours: String) -> Dictionary:
	var count := {"common": 0, "shares": 0, "stake": 0}
	for e in vs:
		count[str(e["voice"])] = int(count[str(e["voice"])]) + 1
	var most := 0
	for a in ANSWERS:
		most = maxi(most, int(count[a]))
	var top: Array = ANSWERS.filter(func(a): return int(count[a]) == most)
	if top.size() == 1:
		return {"holding": str(top[0]), "count": count, "even": false}
	var pick := str(top[0])
	if ours in top:
		pick = ours
	elif _valley_way(sim) in top:
		pick = _valley_way(sim)
	elif "shares" in top:
		pick = "shares"
	return {"holding": pick, "count": count, "even": true}


## It is settled: by the families with the household's voice among them, or by the household alone.
static func decide(sim, ours: String) -> void:
	var rg: Dictionary = R(sim).get("regard", {})
	var alone := str(sim.meadows.get("by", "families")) == "household"
	var left_to_them := alone and ours == "out"
	if left_to_them:
		sim.meadows["by"] = "families"
		sim.meadows["left_to_families"] = true
	var us_name: String = sim.household.plural()
	var vs := voices(sim, ours)
	var res := carry(sim, vs, ours)
	var hold := str(res["holding"])
	if alone and not left_to_them:
		# Nobody was asked: what is kept is what each family would have said left to itself, and the household's word.
		vs = voices(sim, "out")
		res = carry(sim, vs, "out")
		vs.push_front({"party": us(sim), "name": "the %s" % us_name, "voice": ours, "why": "", "with_us": false})
		hold = ours
	sim.meadows["status"] = "held"
	sim.meadows["holding"] = hold
	sim.meadows["decided"] = sim.clock.date_text()
	sim.meadows["decided_no"] = _today(sim)
	sim.meadows["voice"] = ours
	sim.meadows["voices"] = vs
	sim.meadows["count"] = res["count"]
	sim.meadows["year"] = {"year": sim.clock.year, "cut": {}, "early": {}, "lost": {}, "grazed": 0.0}
	var total: int = vs.size()
	var for_it := int((res["count"] as Dictionary)[hold])
	var title := str(TITLE[hold])
	var text := ""
	if alone and not left_to_them:
		var against: Array = vs.filter(func(e): return str(e["party"]) != us(sim) and str(e["voice"]) != hold)
		_note(sim, "Settled by the %s alone: %s" % [us_name, str(WORD[hold])])
		text = "The %s said how it is to be, and nobody was asked: the meadows below are %s." % [us_name, str(WORD[hold])]
		if against.is_empty():
			text += " As it happens, it is what every family would have said."
		elif against.size() == vs.size() - 1:
			text += " Left to themselves, every other family would have had it otherwise."
		else:
			text += " Left to themselves, %s of the %s other families would have had it otherwise." % [_count_word(against.size(), "", "").strip_edges(), _count_word(vs.size() - 1, "", "").strip_edges()]
		for n in families(sim):
			var theirs := ""
			for e in vs:
				if str(e["party"]) == str(n["id"]):
					theirs = str(e["voice"])
			if theirs != hold:
				sim.Exchange._regard(sim, n, float(rg.get("over_our_heads", -3.0)), sim.our("The Hales settled the meadows below over our heads"))
			else:
				sim.Exchange._regard(sim, n, float(rg.get("as_we_wanted", 1.0)), sim.our("The Hales settled the meadows below as we would have"))
	else:
		_note(sim, "Settled by the families%s, %d of %d voices: %s" % ["" if ours in ANSWERS else (" (the %s keeping out of it)" % us_name), for_it, total, str(WORD[hold])])
		text = "The families have settled it%s: the meadows below are %s, by %d of %d voices%s." % [
			"" if ours in ANSWERS else (", the %s keeping out of it" % us_name), str(WORD[hold]), for_it, total,
			(" (they stood even, and %s)" % ("the %s' voice carried it" % us_name if ours == hold else "it went the way the valley has gone before")) if bool(res["even"]) else ""]
		if ours in ANSWERS and ours != hold:
			text += " The %s spoke for %s, and were outvoted." % [us_name, str(SPOKE_FOR[ours])]
		for n in families(sim):
			for e in vs:
				if str(e["party"]) == str(n["id"]):
					if left_to_them:
						sim.Exchange._regard(sim, n, float(rg.get("left_to_us", 2.0)), sim.our("The Hales left the meadows below to the families to settle"))
					elif ours in ANSWERS and str(e["voice"]) == ours:
						sim.Exchange._regard(sim, n, float(rg.get("spoke_with_us", 1.0)), sim.our("The Hales spoke as we did over the meadows below"))
	text += "\n\n" + (("What each would have said:\n" + said(sim, true)) if alone and not left_to_them else said(sim))
	# The site's own record, and the children who listened.
	var st: Dictionary = sim.Finding._state(sim, site_id(sim))
	(st["lines"] as Array).append({"date": sim.clock.date_text(), "text": sim.our("Whose they are was settled %s: %s." % [
		("by the %s alone" % us_name) if alone and not left_to_them else "by the families", str(WORD[hold])])})
	for m in sim.household.living():
		var age: int = Household.age_of(m, sim.clock)
		if age >= 6 and age <= 15:
			Household.add_history(m, sim.clock.date_text(), ("Heard how the meadows below were settled: %s, %s" % [str(WORD[hold]),
				("on the %s' word alone" % us_name) if alone and not left_to_them else "by the families together"]))
	match hold:
		"shares":
			_deal(sim)
		"stake":
			sim.meadows["stakes"] = []
	sim.log_event("%s." % sim.our(title))
	sim.announce(sim.our(title), sim.our(text))
	sim.world_changed.emit()
	sim.changed.emit()


static func _and(names: Array) -> String:
	if names.size() <= 1:
		return str(names[0]) if names.size() == 1 else ""
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), str(names[-1])]


## How the voices fell, in a few lines: for the card, and the Land section. (families_only: leaving the household's
## own word out, where it settled the thing alone.)
static func said(sim, families_only := false) -> String:
	var lines: Array = []
	var vs: Array = sim.meadows.get("voices", [])
	if families_only:
		vs = vs.filter(func(e): return str(e["party"]) != us(sim))
	for a in ANSWERS:
		var who: Array = vs.filter(func(e): return str(e["voice"]) == a).map(func(e): return str(e["name"]))
		if not who.is_empty():
			var label := str(SHORT[a])
			lines.append("%s%s (%d): %s." % [label.left(1).to_upper(), label.substr(1), who.size(), _and(who)])
	return "\n".join(PackedStringArray(lines))


# --- Shares -----------------------------------------------------------------------------------------------------

## The meadows dealt in equal shares, one to every household living in the valley today.
static func _deal(sim) -> void:
	var parties: Array = []
	if not sim.household.living().is_empty():
		parties.append(us(sim))
	for n in families(sim):
		parties.append(str(n["id"]))
	if parties.is_empty():
		return
	var shares := {}
	for p in parties:
		shares[p] = 1.0 / float(parties.size())
	sim.meadows["shares"] = shares
	sim.meadows["dealt"] = int(sim.clock.year)
	_note(sim, "Dealt in %d shares of %s, one to every household in the valley" % [parties.size(), sim.tok("land", m2(sim) / float(parties.size()))])
	sim.log_event("The meadows below are dealt for the year: %d shares of %s, one to every household in the valley." % [parties.size(), sim.tok("land", m2(sim) / float(parties.size()))])


# --- First to stake ---------------------------------------------------------------------------------------------

static func piece_m2(sim) -> float:
	return float((R(sim).get("stake", {}) as Dictionary).get("piece_m2", 16000.0))


## What is left unstaked, in square metres.
static func unstaked_m2(sim) -> float:
	return maxf(m2(sim) - staked_m2(sim), 0.0) if holding(sim) == "stake" else 0.0


## The pieces a family wants: enough to winter its cattle, and no more than its mowers can mow.
static func pieces_wanted(sim, n: Dictionary) -> int:
	var head: int = Cattle.herd(n).size()
	if head <= 0:
		return 0
	var per_piece := piece_m2(sim) * float((Grass.G(sim).get("kg_per_m2", {}) as Dictionary).get("flat", 0.25))
	var winter := 0.0
	for a in Cattle.herd(n):
		winter += Cattle.head_hay(sim, a)
	winter *= float(sim.winter_feed_days()) * float(Cattle.C(sim).get("plan_margin", 1.1))
	var most := int((R(sim).get("stake", {}) as Dictionary).get("pieces_per_mower", 2)) * mowers(sim, Settlers.living(n))
	return clampi(ceili(winter / maxf(per_piece, 1.0)), 1, maxi(most, 1))


static func pieces_of(sim, party: String) -> int:
	return (sim.meadows.get("stakes", []) as Array).filter(func(st): return str(st["party"]) == party).size()


## A piece marked by a household: what is left, up to a piece. Returns the square metres it took (0: none left).
## `at`: where the one who marked it stood (a stake is left there).
static func stake(sim, party: String, who := "", at: Dictionary = {}) -> float:
	if holding(sim) != "stake":
		return 0.0
	var take := snappedf(minf(piece_m2(sim), unstaked_m2(sim)), 1.0)
	if take <= 0.0:
		return 0.0
	var rec := {"party": party, "m2": take, "date": sim.clock.date_text()}
	if at.has("x"):
		# (each a little further along the flats than the one before, so the stakes don't stand on one spot)
		var n: int = (sim.meadows["stakes"] as Array).size()
		rec["x"] = snappedf(float(at["x"]), 0.1)
		rec["z"] = snappedf(float(at["z"]) - 60.0 + 34.0 * float(n % 9), 0.1)
	(sim.meadows["stakes"] as Array).append(rec)
	_note(sim, "%s staked %s%s" % [_cap(_name(sim, party)), sim.tok("land", take), (": marked by %s" % who) if who != "" else ""])
	var all_gone := unstaked_m2(sim) <= 0.0
	sim.log_event("%s %s staked %s of the meadows below%s." % [_cap(_name(sim, party)), "have", sim.tok("land", take),
		": that is the last of them" if all_gone else (" (%s left unstaked)" % sim.tok("land", unstaked_m2(sim)))])
	if all_gone:
		_note(sim, "All staked: %s" % holders_text(sim))
	sim.world_changed.emit()
	sim.changed.emit()
	return take


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Who holds how much: "the Hales 8 acres, the Pratts 4 acres".
static func holders_text(sim) -> String:
	var by := {}
	var order: Array = []
	for st in sim.meadows.get("stakes", []):
		var p := str(st["party"])
		if not by.has(p):
			by[p] = 0.0
			order.append(p)
		by[p] = float(by[p]) + float(st["m2"])
	return ", ".join(PackedStringArray(order.map(func(p): return "%s %s" % [_name(sim, str(p)), sim.tok("land", float(by[p]))])))


## The family that stakes this morning, if any: the one shortest of what it wants (then the one longest in the
## valley). One piece a morning between the families, from the second morning after it was settled.
static func staking_family(sim) -> Dictionary:
	if holding(sim) != "stake" or unstaked_m2(sim) <= 0.0:
		return {}
	if _today(sim) < int(sim.meadows.get("decided_no", 0)) + int((R(sim).get("stake", {}) as Dictionary).get("families_begin_after_days", 2)):
		return {}
	var pick: Dictionary = {}
	var pick_short := 0
	var passed: Dictionary = sim.meadows.get("passed", {})
	for n in families(sim):
		if int(passed.get(str(n["id"]), -9)) == _today(sim) - 1:
			continue  # it had nobody to send yesterday: another family's morning
		var short := pieces_wanted(sim, n) - pieces_of(sim, str(n["id"]))
		if short > pick_short or (short == pick_short and short > 0 and int(n.get("arrived_no", 0)) < int(pick.get("arrived_no", 0))):
			pick = n
			pick_short = short
	return pick if pick_short > 0 else {}


static func _families_stake(sim) -> void:
	# A family that has left the valley, or died out, leaves its piece open again.
	var here := {us(sim): true}
	for n in families(sim):
		here[str(n["id"])] = true
	var kept: Array = []
	for st in sim.meadows.get("stakes", []):
		if here.has(str(st["party"])):
			kept.append(st)
		else:
			_note(sim, "%s are gone from the valley: the %s they had staked lies open again" % [_cap(_name(sim, str(st["party"]))), sim.tok("land", float(st["m2"]))])
	if kept.size() != (sim.meadows.get("stakes", []) as Array).size():
		sim.meadows["stakes"] = kept
		sim.world_changed.emit()
	sim.meadows["staking_today"] = str(staking_family(sim).get("id", ""))


## A family's day: its turn to stake, a grown hand goes down for the day.
static func plan_neighbor(sim, n: Dictionary, add: Callable) -> void:
	if holding(sim) != "stake" or str(sim.meadows.get("staking_today", "")) != str(n["id"]):
		return
	var d: Dictionary = Settlers.door_of(n)
	var sp := spot(sim, Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0))), str(n["id"]))
	if not add.call("stake", float((R(sim).get("stake", {}) as Dictionary).get("mark_hours", 8)), 16, {"x": float(sp["x"]), "z": float(sp["z"])}, "Staking a piece of the meadows below"):
		# Nobody grown has the day free: tomorrow is another family's morning.
		var passed: Dictionary = sim.meadows.get("passed", {})
		passed[str(n["id"])] = _today(sim)
		sim.meadows["passed"] = passed


## The day's marking done by a family's hand (Settlers._deliver).
static func neighbor_staked(sim, n: Dictionary, m: Dictionary) -> void:
	var d: Dictionary = Settlers.door_of(n)
	if stake(sim, str(n["id"]), Household.first_name(m), spot(sim, Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0))), str(n["id"]))) > 0.0:
		Household.add_history(m, sim.clock.date_text(), "Staked a piece of the meadows below for the %s" % str(n["family_name"]))


## The household's own staking (the Land section): a grown person's day.
static func stake_task(sim) -> Dictionary:
	for t in sim.tasks:
		if str(t.get("action", "")) == "stake_meadow":
			return t
	return {}


static func why_not_stake(sim) -> String:
	if holding(sim) != "stake":
		return "The meadows are not held by staking."
	if unstaked_m2(sim) <= 0.0:
		return "The meadows are all staked."
	if not stake_task(sim).is_empty():
		return "Somebody is already going down to stake a piece."
	var min_age := int(sim.actions().get("stake_meadow", {}).get("min_age", 16))
	if not sim.household.living().any(func(m): return Household.age_of(m, sim.clock) >= min_age):
		return "Nobody in the household is old enough to go."
	return ""


static func send_stake(sim) -> bool:
	if why_not_stake(sim) != "":
		return false
	sim._queue("stake_meadow", false, {"hours": float((R(sim).get("stake", {}) as Dictionary).get("mark_hours", 8)), "site": spot(sim, sim.hay_home(), us(sim))})
	sim.log_event("Somebody is to go down to the meadows below for a day, to stake a piece.")
	sim._assign_tasks()
	sim._update_activities()
	sim.changed.emit()
	return true


static func cancel_stake(sim) -> bool:
	var t := stake_task(sim)
	if t.is_empty() or float(t.get("done", 0.0)) > 0.0:
		return false
	sim._drop_task(t)
	sim.changed.emit()
	return true


## The household's day of marking done (Simulation._complete).
static func stake_done(sim, task: Dictionary, m: Dictionary) -> void:
	sim.tasks.erase(task)
	m["task"] = 0
	var who := Household.first_name(m)
	var got := stake(sim, us(sim), who, task.get("site", {}))
	if got > 0.0:
		Household.add_history(m, sim.clock.date_text(), "Staked a piece of the meadows below for the household")
	else:
		sim.log_event("%s went down to stake a piece of the meadows below and found them all staked." % who)


# --- For the Land section, and the page of the valley so far -----------------------------------------------------

## What to say of the meadows under their entry in the list of the country: lines of text.
static func land_lines(sim) -> Array:
	var out: Array = []
	if not asked(sim):
		return out
	if not held(sim):
		out.append("Whose they are to be is before the valley now.")
		return out
	var us_name: String = sim.household.plural()
	var by := ("the %s alone" % us_name) if str(sim.meadows.get("by", "")) == "household" else "the families"
	match holding(sim):
		"common":
			out.append("Held in common since %s (settled by %s). Any household mows there once haying opens; the herd has what is left." % [str(sim.meadows.get("decided", "")), by])
		"shares":
			var n: int = (sim.meadows.get("shares", {}) as Dictionary).size()
			var mine := part_of(sim, us(sim))
			out.append("Divided in shares since %s (settled by %s): %d shares of %s this year%s." % [str(sim.meadows.get("decided", "")), by, n, sim.tok("land", m2(sim) / maxf(float(n), 1.0)),
				(", one of them the %s'" % us_name) if mine > 0.0 else (". The %s have none until the next dealing" % us_name)])
		"stake":
			var left := unstaked_m2(sim)
			var held_by := holders_text(sim)
			out.append("For whoever stakes them, since %s (settled by %s). %s%s" % [str(sim.meadows.get("decided", "")), by,
				("Staked so far: %s. " % held_by) if held_by != "" else "Nobody has staked any yet. ",
				("%s left unstaked." % sim.tok("land", left)) if left > 0.0 else "None is left unstaked."])
	var y := year(sim)
	var cut_all := _sum(y.get("cut", {}))
	var ours := float((y.get("cut", {}) as Dictionary).get(us(sim), 0.0))
	if Grass.growth(sim) > 0.0:
		var line := "This summer: %s grown so far, %s cut" % [sim.tok("kg", snappedf(grown(sim), 10.0)), sim.tok("kg", snappedf(cut_all, 10.0))]
		if ours > 0.0:
			line += " (%s of it by the %s)" % [sim.tok("kg", snappedf(ours, 10.0)), us_name]
		if _sum(y.get("lost", {})) > 0.0:
			line += ", %s lost to the creek" % sim.tok("kg", snappedf(_sum(y.get("lost", {})), 10.0))
		if float(y.get("grazed", 0.0)) > 0.0:
			line += ", %s grazed by the herd" % sim.tok("kg", snappedf(float(y["grazed"]), 10.0))
		line += ". Standing for the %s to mow: %s." % [us_name, sim.tok("kg", snappedf(standing_for(sim, us(sim)), 10.0))]
		out.append(line)
	else:
		out.append("Nothing stands there until the grass comes in April.")
	var alone := str(sim.meadows.get("by", "")) == "household"
	var vs := said(sim, alone)
	if vs != "":
		out.append("%s:\n%s" % ["What each family would have said" if alone else "How the households spoke", vs])
	var h: Array = sim.meadows.get("history", [])
	if not h.is_empty():
		var last: Array = h.slice(maxi(h.size() - 4, 0))
		out.append("\n".join(PackedStringArray(last.map(func(e): return "%s: %s." % [str(e["date"]), str(e["event"])]))))
	return out


## One line for the page of the valley so far (how it decides): {"what", "date", "way", "text"}, or {}.
static func matter(sim) -> Dictionary:
	if not held(sim):
		return {}
	var us_name: String = sim.household.plural()
	var hold := str(WORD[holding(sim)])
	var voice := str(sim.meadows.get("voice", ""))
	var count: Dictionary = sim.meadows.get("count", {})
	var total := 0
	for a in count:
		total += int(count[a])
	if str(sim.meadows.get("by", "")) == "household":
		return {"what": "the meadows below", "date": str(sim.meadows.get("decided", "")), "way": "",
			"text": "The meadows below: the %s said how it was to be, and nobody was asked. They are %s." % [us_name, hold]}
	if bool(sim.meadows.get("left_to_families", false)):
		return {"what": "the meadows below", "date": str(sim.meadows.get("decided", "")), "way": "together",
			"text": "The meadows below: the %s had the say, and put it to the families. They are %s, by %d of %d voices." % [us_name, hold, int(count.get(holding(sim), 0)), total]}
	if not voice in ANSWERS:
		return {"what": "the meadows below", "date": str(sim.meadows.get("decided", "")), "way": "apart",
			"text": "The meadows below: the families settled it among themselves, the %s keeping out of it. They are %s." % [us_name, hold]}
	return {"what": "the meadows below", "date": str(sim.meadows.get("decided", "")), "way": "together",
		"text": "The meadows below: the families settled it together, the %s' voice among them. They are %s, by %d of %d voices%s." % [us_name, hold, int(count.get(holding(sim), 0)), total,
			"" if voice == holding(sim) else ("; the %s spoke for %s" % [us_name, str(SPOKE_FOR[voice])])]}


## One line for what the valley holds in common, or {}.
static func common_line(sim) -> Dictionary:
	if holding(sim) != "common":
		return {}
	return {"date": str(sim.meadows.get("decided", "")), "text": "The meadows below the valley, %s: mown by any household, and the herd's when the hay is off." % sim.tok("land", m2(sim))}


## The stakes left where pieces were marked: [{"x", "z"}] (for the view).
static func stake_marks(sim) -> Array:
	var out: Array = []
	for st in sim.meadows.get("stakes", []):
		if (st as Dictionary).has("x"):
			out.append({"x": float(st["x"]), "z": float(st["z"])})
	return out


## After a load: whole numbers made whole again.
static func loaded(sim) -> void:
	for k in ["decided_no", "dealt", "hinted"]:
		if sim.meadows.has(k):
			sim.meadows[k] = int(sim.meadows[k])
	if sim.meadows.has("passed"):
		for k in sim.meadows["passed"]:
			sim.meadows["passed"][k] = int(sim.meadows["passed"][k])
	if sim.meadows.has("year"):
		var y: Dictionary = sim.meadows["year"]
		y["year"] = int(y.get("year", 0))
		if y.has("flood"):
			y["flood"] = int(y["flood"])
	if sim.meadows.has("count"):
		for a in sim.meadows["count"]:
			sim.meadows["count"][a] = int(sim.meadows["count"][a])
	for ys in sim.meadows.get("years", []):
		ys["year"] = int(ys.get("year", 0))
