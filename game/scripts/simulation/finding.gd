extends RefCounted
## The sites in the country round the valley, and how they are found (step 62; plan in
## docs/plan-1828-the-country.md, sections 4 and 5).
##
## A site is a place in the land that is there from the first day, whether or not anyone in the valley has seen it:
## the mill seat, the meadows below, the spring, the ditch head, the ledge, the sugar bush, the pine stand, and
## beyond the nine squares the narrows. What they are is in data/world/region.json ("country": sites, finding).
## Nothing can be done with one yet. This file is what the valley knows of them.
##
## Three levels of knowing: heard of (talk at Reed's, a trapper, a newcomer: a rumour with a direction), seen
## (somebody from the valley has stood there), measured (a surveyor came with chain and compass: only a measured
## site has figures). And three ways of finding:
##   by the way   minding the herd on the high ground, hunting, mowing at the valley's edge: each time the work is
##                done there is a chance of coming on a site within its reach;
##   by report    a traveller who stops may speak of the country he came through;
##   on purpose   a grown member of the household is sent one way for a day, and the work that day doesn't do.
## Nothing is found for the player, and nothing is on the map that no one has seen or heard of.
##
## The chances go by the world's seed and the day (as visitors.gd and sickness.gd do): the simulation's own run of
## chances is never touched, and finding by the way or by report changes nothing else in the game. So the valley
## plays exactly as it did until somebody is sent to look.
##
## Saved: sim.country_known = {"since": date (a game saved before step 62 begins knowing from the day it is loaded),
## "sites": {id: {"level": "heard" | "seen" | "measured", "heard": {date, by, text}, "seen": {date, by, how},
## "measured": {date, by}, "lines": [{date, text}]}}, "looks": [{date, way, by, saw: [ids]}],
## "measuring": {site, by, day} or nothing}.
##
## Static functions on the simulation, like exchange.gd.

const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const LEVELS := ["", "heard", "seen", "measured"]
const HALES := "hales"

## How many times each kind of chance has come up since the program started (for a tool's report: not saved, and
## nothing reads it but the tool).
static var chances_taken: Dictionary = {}


static func R(sim) -> Dictionary:
	return sim.Country.C(sim).get("finding", {})


static func all(sim) -> Array:
	return sim.Country.C(sim).get("sites", [])


static func site(sim, id: String) -> Dictionary:
	for s in all(sim):
		if str(s.get("id", "")) == id:
			return s
	return {}


static func today(sim) -> int:
	return Settlers.today_no(sim)


# --- The record ------------------------------------------------------------------------------

## A new game: nothing is known, but what people have known from the first (the narrows: a place people know).
static func begin(sim) -> void:
	sim.country_known = {"since": sim.clock.date_text(), "sites": {}, "looks": []}
	for s in all(sim):
		if str(s.get("known_from_the_first", "")) == "heard":
			var st := _state(sim, str(s["id"]))
			st["level"] = "heard"
			st["heard"] = {"date": sim.clock.date_text(), "by": "everybody who came up the valley", "text": str(s.get("rumour", ""))}
			(st["lines"] as Array).append({"date": sim.clock.date_text(), "text": "Known of from the first: %s." % str(s.get("rumour", ""))})


## After a load. A game saved before there were sites begins knowing from today (the plan: "in a game already
## running, from the day the step lands"). Whole numbers are made whole again.
static func loaded(sim) -> void:
	if not sim.country_known.has("sites"):
		begin(sim)
		return
	if sim.country_known.has("measuring"):
		sim.country_known["measuring"]["day"] = int(sim.country_known["measuring"].get("day", 0))


static func _state(sim, id: String) -> Dictionary:
	var sites: Dictionary = sim.country_known.get("sites", {})
	if not sites.has(id):
		sites[id] = {"level": "", "lines": []}
		sim.country_known["sites"] = sites
	return sites[id]


## "" (nobody knows of it), "heard", "seen" or "measured".
static func level(sim, id: String) -> String:
	return str((sim.country_known.get("sites", {}) as Dictionary).get(id, {}).get("level", ""))


static func rank(lvl: String) -> int:
	return maxi(LEVELS.find(lvl), 0)


static func at_least(sim, id: String, lvl: String) -> bool:
	return rank(level(sim, id)) >= rank(lvl)


## The sites known at least this well, in the record's order.
static func known(sim, lvl := "heard") -> Array:
	return all(sim).filter(func(s): return at_least(sim, str(s["id"]), lvl))


## Where a site is, in region metres. One beyond the nine squares takes its place from the sketch; one on the
## creek stands on the creek's own line at its z.
static func position(sim, s: Dictionary) -> Vector2:
	if s.has("place"):
		var p: Dictionary = sim.Country.place(sim, str(s["place"]))
		var mid: Vector2 = sim.Country.middle(sim)
		return mid + Vector2(float(p.get("x_km", 0.0)), float(p.get("z_km", 0.0))) * 1000.0
	var z := float(s.get("z", 0.0))
	if bool(s.get("on_creek", false)) and sim.terrain != null:
		return Vector2(sim.terrain.creek_x(z), z)
	return Vector2(float(s.get("x", 0.0)), z)


## A number from 0 to 1 fixed by a name and the world's seed: the same game always gets the same answer, and the
## simulation's own run of chances is not touched.
static func _roll(sim, key: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash("finding-%s-%d" % [key, int(sim.rng.seed)])
	return r.randf()


# --- Hearing and seeing ----------------------------------------------------------------------

## Whether a site can be found at all yet (the ditch head is only an idea until the families have talked of a ditch).
static func _open(sim, s: Dictionary) -> bool:
	if str(s.get("needs", "")) == "ditch_talk":
		return str((sim.township.get("irrigation", {}) as Dictionary).get("choice", "")) in ["shared", "later"]
	return true


## Word of a site reaches the valley. Nothing if it is already known of. by: who spoke ("a freighter, at Reed's").
static func hear(sim, id: String, by: String, quiet := false) -> bool:
	var s := site(sim, id)
	if s.is_empty() or level(sim, id) != "":
		return false
	var st := _state(sim, id)
	st["level"] = "heard"
	st["heard"] = {"date": sim.clock.date_text(), "by": by, "text": str(s.get("rumour", ""))}
	(st["lines"] as Array).append({"date": sim.clock.date_text(), "text": "Heard of from %s: %s." % [by, str(s.get("rumour", ""))]})
	if not quiet:
		sim.log_event("Word of the country, from %s: %s." % [by, str(s.get("rumour", ""))])
	sim.changed.emit()
	return true


## Somebody from the valley stands there. who: their name; how: "minding the herd", "out hunting", "mowing at the
## valley's edge", "sent to look over the country"; m: the household's own member, if it was one of them.
static func see(sim, id: String, who: String, how: String, m: Dictionary = {}, quiet := false) -> bool:
	var s := site(sim, id)
	if s.is_empty() or at_least(sim, id, "seen"):
		return false
	var st := _state(sim, id)
	var heard := level(sim, id) == "heard"
	st["level"] = "seen"
	st["seen"] = {"date": sim.clock.date_text(), "by": who, "how": how}
	(st["lines"] as Array).append({"date": sim.clock.date_text(), "text": "Seen by %s, %s." % [who, how]})
	if not m.is_empty():
		Household.add_history(m, sim.clock.date_text(), "Came on %s, %s" % [str(s["name"]), how])
	if not quiet:
		var text := "%s, %s, came on %s: %s" % [who, how, str(s.get("rumour", s["name"])), _lower(str(s.get("is", "")))]
		if heard:
			text = "%s, %s, came on the place the valley had heard of. %s" % [who, how, str(s.get("is", ""))]
		sim.log_event("%s, %s, came on %s (%s)." % [who, how, str(s["name"]), str(s.get("where", ""))])
		sim.announce(_cap(str(s["name"])), "%s\n\nIt could become: %s\n\nNothing can be done with it yet. It is on the map now (Land, The country)." % [text, _lower(str(s.get("could", "")))])
	sim.changed.emit()
	return true


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


static func _lower(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


# --- By the way --------------------------------------------------------------------------------

## A piece of work done that takes people to the valley's edge or beyond it. what: "herd", "hunt" or "hay";
## who: the worker's name; party: HALES or a family's id; at: where the work was (for mowing); m: the household's
## own member, if it was one of them. Each site within that work's reach has its chance of being come on.
static func by_the_way(sim, what: String, who: String, party: String, at: Vector2, m: Dictionary = {}) -> void:
	if not sim.country_known.has("sites"):
		return
	var how: String = {"herd": "minding the herd on the high ground", "hunt": "out hunting", "hay": "mowing at the valley's edge"}.get(what, what)
	chances_taken[what] = int(chances_taken.get(what, 0)) + 1
	for s in all(sim):
		var id := str(s["id"])
		var chance := float((s.get("by_the_way", {}) as Dictionary).get(what, 0.0)) * _rate(sim)
		if chance <= 0.0 or at_least(sim, id, "seen") or not _open(sim, s):
			continue
		if what == "hay" and at.distance_to(position(sim, s)) > float(s.get("hay_within_m", 0.0)):
			continue
		if _roll(sim, "way-%s-%s-%d-%s" % [what, id, today(sim), who]) < chance:
			see(sim, id, who, how, m if party == HALES else {})
			return  # one thing in a day is enough to come home with


## The chances' rate (1 in the game; a tool may raise it to see a finding in a short run, or make it nothing).
static func _rate(sim) -> float:
	return float(R(sim).get("rate", 1.0))


# --- By report ---------------------------------------------------------------------------------

## A traveller stopped: he may speak of the country he came through. how: "at_the_post", "at_the_door",
## "at_the_table" or "newcomers" (the rules' chance); who: how he is named in the journal ("a freighter, at
## Reed's"); knows: whose knowledge he has ("up": came up the road from below; "hills": a trapper; "drover");
## key: what makes this meeting its own (so the same meeting always goes the same way).
static func told(sim, how: String, who: String, knows: String, key: String) -> bool:
	if not sim.country_known.has("sites"):
		return false
	var chance := float((R(sim).get("report", {}) as Dictionary).get(how, 0.0)) * _rate(sim)
	chances_taken[how] = int(chances_taken.get(how, 0)) + 1
	if chance <= 0.0 or _roll(sim, "told-%s-%d-%s" % [how, today(sim), key]) >= chance:
		return false
	# Which place: among those he knows of that nobody in the valley has heard of, by the weights.
	var picks: Array = []
	var total := 0.0
	for s in all(sim):
		var w := float((s.get("told_by", {}) as Dictionary).get(knows, 0.0))
		if w > 0.0 and level(sim, str(s["id"])) == "" and _open(sim, s):
			picks.append([s, w])
			total += w
	if picks.is_empty():
		return false
	var at := _roll(sim, "which-%s-%d-%s" % [how, today(sim), key]) * total
	for p in picks:
		at -= float(p[1])
		if at <= 0.0:
			return hear(sim, str(p[0]["id"]), who)
	return hear(sim, str(picks[-1][0]["id"]), who)


## Who speaks, for a party on the road ("a freight wagon" does not talk: its driver does).
static func speaker(kind: String) -> String:
	return {"wagon": "a freighter", "rider": "a rider", "drover": "a drover", "walker": "a peddler", "emigrants": "an emigrant family"}.get(kind, "a traveller")


## What a passer on the road knows of: a drover looks at grass; anyone going up the road came past what lies below.
static func passer_knows(p: Dictionary) -> String:
	if str(p.get("kind", "")) == "drover":
		return "drover"
	return "up" if str(p.get("dir", "")) == "up" else ""


## A family come to settle has looked at the land on its way. from: where they say they came from.
static func family_came(sim, n: Dictionary, from: String) -> void:
	var down_from_above := "hill" in from.to_lower() or "north" in from.to_lower()
	if not down_from_above:
		told(sim, "newcomers", "the %s, who came up past it" % Settlers.plural(n), "up", "family-%s" % str(n.get("id", "")))


# --- Each morning ------------------------------------------------------------------------------

static func day_start(sim) -> void:
	if not sim.country_known.has("sites"):
		return
	# The ditch the families talked of: from that day its head is a place somebody ought to find.
	for s in all(sim):
		if str(s.get("needs", "")) == "ditch_talk" and level(sim, str(s["id"])) == "" and _open(sim, s):
			hear(sim, str(s["id"]), "the families' talk of a ditch", true)


# --- On purpose --------------------------------------------------------------------------------

static func ways(sim) -> Dictionary:
	return (R(sim).get("look", {}) as Dictionary).get("ways", {})


## The look waiting or under way (its task), or nothing.
static func look_task(sim) -> Dictionary:
	for t in sim.tasks:
		if str(t.get("action", "")) == "look_country":
			return t
	return {}


## Why nobody can be sent that way just now, or "" if somebody can.
static func why_not_look(sim, way: String) -> String:
	if not ways(sim).has(way):
		return "No such way."
	if not look_task(sim).is_empty():
		return "Somebody is already going."
	var min_age := int((R(sim).get("look", {}) as Dictionary).get("min_age", 16))
	var hours := float((R(sim).get("look", {}) as Dictionary).get("hours", 10))
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) >= min_age and Household.labor_for_age(Household.age_of(m, sim.clock), sim.rules) >= hours:
			return ""
	return "It is a full day on foot: nobody in the household can give one."


## Sends somebody that way for a day: whoever is free first thing, with the whole day before them.
static func send_look(sim, way: String) -> bool:
	if why_not_look(sim, way) != "":
		return false
	var w: Dictionary = ways(sim)[way]
	var to: Dictionary = w.get("to", {})
	sim._queue("look_country", false, {"hours": float((R(sim).get("look", {}) as Dictionary).get("hours", 10)), "way": way,
		"site": {"x": float(to.get("x", 0.0)), "z": float(to.get("z", 0.0))}})
	sim.log_event("Somebody is to go %s for a day, to look over the country." % str(w.get("label", way)))
	sim._assign_tasks()
	sim._update_activities()
	sim.changed.emit()
	return true


## Calls it off, if nobody has set out.
static func cancel_look(sim) -> bool:
	var t := look_task(sim)
	if t.is_empty() or float(t.get("done", 0.0)) > 0.0:
		return false
	sim._drop_task(t)
	sim.changed.emit()
	return true


## The sites a look that way would find: those in its squares, and beyond them on that way.
static func _that_way(sim, way: String) -> Array:
	var zones: Array = (ways(sim).get(way, {}) as Dictionary).get("zones", [])
	return all(sim).filter(func(s): return str(s.get("way", "")) == way and (zones.has(str(s.get("zone", ""))) or s.has("place")))


## The day's looking done (Simulation._complete).
static func look_done(sim, task: Dictionary, m: Dictionary) -> void:
	sim.tasks.erase(task)
	m["task"] = 0
	var way := str(task.get("way", ""))
	var label := str((ways(sim).get(way, {}) as Dictionary).get("label", way))
	var who := Household.first_name(m)
	var saw: Array = []
	var names: Array = []
	for s in _that_way(sim, way):
		if _open(sim, s) and see(sim, str(s["id"]), who, "sent to look over the country", m, true):
			saw.append(str(s["id"]))
			names.append(str(s["name"]))
	(sim.country_known["looks"] as Array).append({"date": sim.clock.date_text(), "way": way, "by": who, "saw": saw})
	if saw.is_empty():
		Household.add_history(m, sim.clock.date_text(), "Went %s for a day to look over the country" % label)
		sim.log_event("%s went %s for the day and came back having seen nothing that was not known already." % [who, label])
		sim.changed.emit()
		return
	sim.log_event("%s went %s for the day and came back having seen %s." % [who, label, _list(names)])
	var parts: Array = []
	for id in saw:
		var s := site(sim, id)
		parts.append("%s, %s. %s" % [_cap(str(s["name"])), str(s.get("where", "")), str(s.get("is", ""))])
	sim.announce("%s is back from %s" % [who, label.trim_prefix("into ")], "%s went %s for the day, and the work of that day was not done. %s saw:\n\n%s\n\nNothing can be done with %s yet. %s on the map now (Land, The country)." % [
		who, label, "He" if str(m.get("sex", "")) == "male" else "She", "\n\n".join(PackedStringArray(parts)), "them" if saw.size() > 1 else "it", "They are" if saw.size() > 1 else "It is"])
	sim.changed.emit()


static func _list(names: Array) -> String:
	if names.size() <= 1:
		return "" if names.is_empty() else str(names[0])
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[-1])


# --- Measured ----------------------------------------------------------------------------------

## The surveyor living in the valley (a family whose trade it is), or nothing.
static func surveyor(sim) -> Dictionary:
	var trade := str((R(sim).get("measure", {}) as Dictionary).get("trade", "surveyor"))
	for n in sim.neighbors:
		if str(n.get("trade", "")) == trade and not n.has("left") and not Settlers.living(n).is_empty():
			return n
	return {}


static func surveyor_name(sim) -> String:
	var n := surveyor(sim)
	if n.is_empty():
		return ""
	for p in Settlers.living(n):
		if Household.age_of(p, sim.clock) >= 16:
			return str(p.get("name", ""))
	return "the %s" % Settlers.plural(n)


## Why a site can't be measured just now, or "" if it can be asked for.
static func why_not_measure(sim, id: String) -> String:
	if site(sim, id).is_empty():
		return "No such place."
	if level(sim, id) == "measured":
		return "Already measured."
	if level(sim, id) != "seen":
		return "Nobody from the valley has stood there yet."
	if surveyor(sim).is_empty():
		return "There is no surveyor in the valley."
	if sim.country_known.has("measuring"):
		return "He is measuring %s." % str(site(sim, str(sim.country_known["measuring"].get("site", ""))).get("name", "another place"))
	return ""


## Asks the surveyor to measure a site: tomorrow, a day of his work, owed back in hours.
static func ask_measure(sim, id: String) -> bool:
	if why_not_measure(sim, id) != "":
		return false
	var n := surveyor(sim)
	sim.country_known["measuring"] = {"site": id, "by": str(n["id"]), "day": today(sim) + 1}
	sim.log_event("%s will go out tomorrow with chain and compass to measure %s." % [surveyor_name(sim), str(site(sim, id)["name"])])
	sim.changed.emit()
	return true


## The hour comes round (Simulation.step_hour): the measuring asked for is done toward evening on its day.
static func hour(sim) -> void:
	if not sim.country_known.has("measuring"):
		return
	var ms: Dictionary = sim.country_known["measuring"]
	var mr: Dictionary = R(sim).get("measure", {})
	if today(sim) < int(ms.get("day", 0)) or (today(sim) == int(ms.get("day", 0)) and sim.clock.hour < int(mr.get("done_at_hour", 17))):
		return
	sim.country_known.erase("measuring")
	var n: Dictionary = Settlers.find(sim, str(ms.get("by", "")))
	var id := str(ms.get("site", ""))
	if n.is_empty() or n.has("left") or level(sim, id) != "seen":
		return  # he has left the valley: it is not done, and nothing is owed
	var who := surveyor_name(sim)
	var st := _state(sim, id)
	st["level"] = "measured"
	st["measured"] = {"date": sim.clock.date_text(), "by": who}
	(st["lines"] as Array).append({"date": sim.clock.date_text(), "text": "Measured by %s with chain and compass." % who})
	var hours := float(mr.get("hours", 8))
	sim.Exchange.add_debt(sim, HALES, str(n["id"]), "hours", hours, int(mr.get("due_days", 120)), "%s measured %s" % [who, str(site(sim, id)["name"])])
	sim.Exchange._record(sim, str(n["id"]), HALES, {"hours": hours}, "%s measured %s for them" % [who, str(site(sim, id)["name"])])
	sim.log_event("%s measured %s. The %s owe the %s %d hours of work for it." % [who, str(site(sim, id)["name"]), sim.household.plural(), Settlers.plural(n), roundi(hours)])
	sim.announce("%s, measured" % _cap(str(site(sim, id)["name"])), "%s went out with chain and compass and measured %s.\n\n%s\n\nThe %s owe the %s %d hours of work for the day." % [
		who, str(site(sim, id)["name"]), "\n".join(PackedStringArray(figures(sim, id))), sim.household.plural(), Settlers.plural(n), roundi(hours)])
	sim.changed.emit()


## A measured site's figures, as lines with quantities in the display's tokens. Worked out from the ground the site
## sits on wherever the ground can say; the rest are the record's.
static func figures(sim, id: String) -> Array:
	var s := site(sim, id)
	var t = sim.terrain
	var f: Dictionary = s.get("figures", {})
	var at := position(sim, s)
	var out: Array = []
	match id:
		"mill_seat":
			var reach := float(s.get("reach_m", 300))
			var top: float = at.y - reach / 2.0
			out.append("The creek falls %s in %s." % [sim.tok("ft", float(t.bed(top)) - float(t.bed(top + reach))), sim.tok("m", reach)])
			out.append("Its banks stand %s above the bed, %s apart, and the floor is only %s wide either side." % [sim.tok("ft", float(t.bank_height)),
				sim.tok("m", 2.0 * (float(t.channel_half_width) + 1.5)), sim.tok("m", float(t.floor_width(at.x, at.y)))])
			var flows: Array = sim.creek_rules.get("baseflow_m3s_by_month", [])
			if flows.size() == 12:
				var lo := 0
				var hi := 0
				for i in 12:
					if float(flows[i]) < float(flows[lo]):
						lo = i
					if float(flows[i]) > float(flows[hi]):
						hi = i
				out.append("Water: most in %s, least in %s, when the creek carries a %s part of that." % [_month(hi + 1), _month(lo + 1), _fraction(float(flows[lo]) / maxf(float(flows[hi]), 0.001))])
		"meadows_below":
			var m2 := meadow_m2(sim, s)
			out.append("%s of flat ground lying within %s of the height of the creek's banks." % [sim.tok("land", m2), sim.tok("ft", float(s.get("low_m", 2.0)))])
			out.append("The floor is %s wide either side of the creek there, against %s in the valley." % [sim.tok("m", float(t.floor_width(at.x, at.y))), sim.tok("m", float(t.terrace_at))])
		"spring":
			var home := _home(sim)
			out.append("It stands %s above the house and %s from it." % [sim.tok("ft", float(t.height(at.x, at.y)) - float(t.height(home.x, home.y))), sim.tok("m", at.distance_to(home))])
			out.append("It gives about %s a minute, the year round." % sim.tok("L", float(f.get("litres_a_minute", 20))))
		"ditch_head":
			var d := ditch_reach(sim, s)
			out.append("It is %s up the creek from the house. A ditch from it, falling one in a thousand, comes into the valley %s above the creek's banks." % [
				sim.tok("m", float(d["from_home_m"])), sim.tok("ft", float(d["above_banks_m"]))])
			out.append("It would reach the ground of: %s." % (_list(d["reaches"]) if not (d["reaches"] as Array).is_empty() else "nobody's house"))
			if not (d["misses"] as Array).is_empty():
				out.append("It would not reach: %s. To water the highest of those it would have to be taken off %s further up the creek." % [_list(d["misses"]), sim.tok("m", float(d["further_m"]))])
		"ledge":
			out.append("A face of sound stone %s long and %s high, in beds that split." % [sim.tok("m", float(f.get("face_m", 40))), sim.tok("ft", float(f.get("height_m", 3)))])
			out.append("It stands %s above the creek, on the far side: the stone comes down hill to the ford." % sim.tok("ft", float(t.height(at.x, at.y)) - float(t.bank_top(at.y))))
		"sugar_bush", "pine_stand":
			out.append("About %d %s over %s." % [int(f.get("trees", 0)), "maples" if id == "sugar_bush" else "pines fit to saw", sim.tok("land", float(f.get("m2", 0)))])
			out.append("It is %s from the house." % sim.tok("m", at.distance_to(_home(sim))))
		"narrows":
			out.append("The rock stands %s apart and %s above the water." % [sim.tok("m", float(f.get("between_m", 20))), sim.tok("ft", float(f.get("rock_height_m", 8)))])
			out.append("The creek's bed there is %s above its bed at the house." % sim.tok("ft", float(t.bed(at.y)) - float(t.bed(_home(sim).y))))
	return out


static func _month(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][clampi(m - 1, 0, 11)]


static func _fraction(x: float) -> String:
	for pair in [[0.12, "tenth"], [0.18, "sixth"], [0.23, "fifth"], [0.29, "quarter"], [0.4, "third"], [0.6, "half"]]:
		if x <= float(pair[0]):
			return str(pair[1])
	return "large"


## The household's house, in region metres.
static func _home(sim) -> Vector2:
	var b: Dictionary = sim.find_building(str(sim.household.home))
	var p: Dictionary = b.get("position", {})
	return Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0)))


## The flat ground of the meadows below: what lies within low_m of the height of the banks, below the quick reach,
## in the site's own square. In square metres.
static func meadow_m2(sim, s: Dictionary) -> float:
	var t = sim.terrain
	var zn: Dictionary = {}
	for z in sim.Country.zones(sim):
		if str(z.get("id", "")) == str(s.get("zone", "")):
			zn = z
	if zn.is_empty() or t == null:
		return 0.0
	var o: Dictionary = zn.get("origin", {})
	var size := float(zn.get("size_m", 768))
	var low := float(s.get("low_m", 2.0))
	var from_z: float = float(t.origin.z) + float(t.size) + float((sim.Country.C(sim).get("shape", {}) as Dictionary).get("floor", {}).get("meadows_over", [300, 520])[0])
	var step := 8.0
	var m2 := 0.0
	var x := float(o.get("x", 0)) + step / 2.0
	while x < float(o.get("x", 0)) + size:
		var z2 := maxf(float(o.get("z", 0)), from_z) + step / 2.0
		while z2 < float(o.get("z", 0)) + size:
			if float(t.height(x, z2)) <= float(t.bank_top(z2)) + low and float(t.distance_to_creek(x, z2)) > float(t.channel_half_width) + 1.5:
				m2 += step * step
			z2 += step
		x += step
	return m2


## What a ditch taken off at a site on the creek would reach: it falls at the rules' grade from the creek's level
## there, and a house is reached if the ditch is still above its ground when it comes abreast of it.
## {"from_home_m", "above_banks_m" (at the house's place down the valley), "reaches": [names], "misses": [names],
## "further_m" (how much further up it must start to reach the highest house)}.
static func ditch_reach(sim, s: Dictionary) -> Dictionary:
	var t = sim.terrain
	var dr: Dictionary = R(sim).get("ditch", {})
	var grade := float(dr.get("grade", 0.001))
	var depth := float(dr.get("water_depth_m", 0.3))
	var head := position(sim, s)
	var head_level: float = float(t.bed(head.y)) + depth
	var home := _home(sim)
	var houses: Array = [[sim.household.plural().insert(0, "the "), home]]
	for n in sim.neighbors:
		if n.has("left") or Settlers.living(n).is_empty():
			continue
		var st: Dictionary = n.get("site", {})
		houses.append(["the %s" % Settlers.plural(n), Vector2(float(st.get("x", 0.0)), float(st.get("z", 0.0)))])
	var reaches: Array = []
	var misses: Array = []
	var highest_need := head.y
	for h in houses:
		var at: Vector2 = h[1]
		var ground: float = t.height(at.x, at.y)
		if head_level - grade * maxf(at.y - head.y, 0.0) >= ground:
			reaches.append(str(h[0]))
		else:
			misses.append(str(h[0]))
			# where on the creek a ditch would have to start to come to this ground: bed(z) + depth - grade (at.y - z) = ground
			var fall: float = float(t.bed_slope)
			var z_need: float = (float(t.bed(0.0)) + depth - ground - grade * at.y) / maxf(fall - grade, 0.0001)
			highest_need = minf(highest_need, z_need)
	return {"from_home_m": absf(home.y - head.y), "above_banks_m": head_level - grade * maxf(home.y - head.y, 0.0) - float(t.bank_top(home.y)),
		"reaches": reaches, "misses": misses, "further_m": maxf(head.y - highest_need, 0.0)}


# --- For the Land section and the map ----------------------------------------------------------

## What is known, one entry a site, best known first: {"id", "level", "name", "where", "text", "by", "lines"}.
static func entries(sim) -> Array:
	var out: Array = []
	for lvl in ["measured", "seen", "heard"]:
		for s in all(sim):
			var id := str(s["id"])
			if level(sim, id) != lvl:
				continue
			var st := _state(sim, id)
			var e := {"id": id, "level": lvl, "name": str(s["name"]), "where": str(s.get("where", "")), "could": str(s.get("could", "")), "lines": st.get("lines", [])}
			if lvl == "heard":
				var h: Dictionary = st.get("heard", {})
				e["text"] = _cap(str(s.get("rumour", "")))
				e["by"] = "%s, %s" % [str(h.get("by", "")), str(h.get("date", ""))]
			else:
				var sn: Dictionary = st.get("seen", {})
				e["text"] = str(s.get("is", ""))
				e["by"] = "%s, %s, %s" % [str(sn.get("by", "")), str(sn.get("how", "")), str(sn.get("date", ""))]
				if lvl == "measured":
					e["figures"] = figures(sim, id)
					e["by"] += "; measured by %s, %s" % [str(st.get("measured", {}).get("by", "")), str(st.get("measured", {}).get("date", ""))]
			out.append(e)
	return out


## A line for the top of the list: how much is known.
static func summary(sim) -> String:
	var seen := known(sim, "seen").size()
	var heard := known(sim, "heard").size() - seen
	if seen == 0 and heard == 0:
		return "Nobody in the valley has seen the country round it or heard anything of it."
	var parts: Array = []
	if seen > 0:
		parts.append("%d place%s seen" % [seen, "" if seen == 1 else "s"])
	if heard > 0:
		parts.append("%d heard of" % heard)
	return "Of the country round the valley: %s. What else is out there nobody in the valley knows." % " and ".join(PackedStringArray(parts))
