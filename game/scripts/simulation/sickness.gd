extends RefCounted
## Sickness that passes from person to person (step 60; owner, 24 Dec 2026: "a rule for sickness should be
## written", and "We should probably make sickness a rule that can be turned on and off").
##
## Until this step the valley's only sickness was the flux, which comes from the water (water.json). A sickness here
## is caught from somebody. It never starts in the valley by itself. Some seasons it is abroad in the country below
## (word of it comes up the road), and then it may come with people who stop (a family come to settle, travellers
## at the household's table or under its roof, a passer a family trades with, a party at the trading post, whose
## children the children near the post are among). It shows some days after it is caught, passes in a house and wherever people of
## different houses are together (the schoolroom, children at play, a day's work at another house, a night
## watching by a sickbed, the store), runs its days, and leaves those who come through it safe from it for good.
## What can be done about it is what could be done then: tend the sick (somebody well of the house, whose hours
## it takes), watch with a neighbour's sick at night, and keep to yourself until it has passed.
##
## The rule can be switched on and off (the Game section); the switch is saved with each game. A game saved before
## this step, and a way to play that says so, starts with it off.
##
## Static functions on the simulation, like exchange.gd. What is known lives in sim.sickness (the switch, the door,
## what is abroad, the outbreaks, who is watching where, the game's luck) and on the people themselves ("had",
## "coming_down", "illness"), and is saved with the game. Nothing here draws on the simulation's run of chances, so
## the rule moves nothing else in the game. Who has had a sickness before they came is settled by the world's seed:
## they are the same people in every game. What happens (when it is abroad, who carries it, who takes it, how hard)
## is settled by the day, the people and the game's luck: a number kept in the save, so a saved game plays on the
## same; the world's seed unless the game was given its own (a new game started by a person is: hud.gd).
## The sicknesses and all their numbers are in data/rules/sickness.json.

const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const PATH := "res://data/rules/sickness.json"
const HALES := "hales"
## The requests this rule makes of the household (exchange.gd sends their answers here).
const ASKS := ["sickness_door", "watch_sick"]


# --- The rules and the switch --------------------------------------------------------------

static func R(sim) -> Dictionary:
	if sim.sickness_rules.is_empty():
		sim.sickness_rules = WorldData.load_json(PATH)
	return sim.sickness_rules


static func is_on(sim) -> bool:
	return bool(sim.sickness.get("on", false))


static func today(sim) -> int:
	return Settlers.today_no(sim)


static func sicknesses(sim) -> Array:
	return R(sim).get("sicknesses", [])


## The sickness of this id (its rules), or nothing.
static func kind(sim, id: String) -> Dictionary:
	for s in sicknesses(sim):
		if str(s.get("id", "")) == id:
			return s
	return {}


static func _fresh(on: bool) -> Dictionary:
	return {"on": on, "door": "open", "abroad": {}, "outbreaks": [], "watches": [], "chances": {}}


## A new game: is the rule on in it? A way to play may say (scenarios.json, "sickness": "off"); otherwise as the
## rules begin. Then who has had what already, before the valley, is settled for everybody in it.
static func begin(sim, way: Dictionary) -> void:
	sim.sickness = _fresh(str(way.get("sickness", R(sim).get("begins", "on"))) == "on")
	sim.sickness["luck"] = int(sim.rng.seed)
	if is_on(sim):
		_settle_everyone(sim)


## This game's own luck with sickness (see the top of the file). Given once, before anything has come of it: by a
## person starting a new game, or switching the rule on in a game saved before there was one.
static func set_luck(sim, luck: int) -> void:
	sim.sickness["luck"] = absi(luck) % 2147483647


## The switch (the Game section). Off: nobody new takes a sickness, and those down with one are well again.
static func set_on(sim, on: bool) -> void:
	var s: Dictionary = sim.sickness
	var blank := _fresh(false)
	for k in blank:  # (a game saved before the rule has none of it)
		if not s.has(k):
			s[k] = blank[k]
	if not s.has("luck"):
		s["luck"] = int(sim.rng.seed)
	if bool(s["on"]) == on:
		return
	s["on"] = on
	if on:
		_settle_everyone(sim)
		sim.log_event("Sickness that passes from one person to another: on.")
	else:
		_put_away(sim)
		sim.log_event("Sickness that passes from one person to another: off. Nobody takes one now, and those who were down with one are well.")
	sim.changed.emit()


## The rule switched off: what it had in hand is put away. The dead stay dead.
static func _put_away(sim) -> void:
	for h in houses(sim):
		for m in h["people"]:
			m.erase("coming_down")
			m.erase("tending_hours")
			m.erase("tending")
			if ill_with(m) != "":
				m.erase("illness")
				if float(m.get("health", 100.0)) >= 40.0 and str(m.get("condition", "")) == "sick":
					m["condition"] = "well"
	sim.sickness["watches"] = []
	sim.sickness["door"] = "open"
	sim.sickness["abroad"] = {}
	for o in sim.sickness.get("outbreaks", []):
		if not o.has("ended"):
			o["ended"] = sim.clock.date_text()
			o["ended_no"] = today(sim)
			o["switched_off"] = true
			o["deaths"] = _dead_of(sim, o).size()
	_lapse(sim, "")


## A save's whole numbers come back as fractions: made whole again where they are counted with, on the rule's own
## record and on the people (so that a loaded game, saved again, is the same text).
static func loaded(sim) -> void:
	var s: Dictionary = sim.sickness
	if s.has("luck"):
		s["luck"] = int(s["luck"])
	var chances: Dictionary = s.get("chances", {})
	for k in chances:
		chances[k] = int(chances[k])
	var ab: Dictionary = s.get("abroad", {})
	for sid in ab:
		for k in ["since_no", "until_no"]:
			if (ab[sid] as Dictionary).has(k):
				ab[sid][k] = int(ab[sid][k])
	for o in s.get("outbreaks", []):
		for k in ["began_no", "cases", "last_no", "ended_no", "deaths"]:
			if o.has(k):
				o[k] = int(o[k])
	for w in s.get("watches", []):
		for k in ["nights_left", "nights", "night_no"]:
			if w.has(k):
				w[k] = int(w[k])
	var everyone: Array = sim.household.members.duplicate() if sim.household != null else []
	for n in sim.neighbors:
		everyone.append_array(n["members"])
	for m in everyone:
		if m.has("tending"):
			m["tending"] = int(m["tending"])
		if m.has("coming_down"):
			for k in ["caught", "shows"]:
				m["coming_down"][k] = int(m["coming_down"][k])
		if ill_with(m) != "":
			m["illness"]["days_left"] = int(m["illness"]["days_left"])


# --- Chances -------------------------------------------------------------------------------

## A number from 0 to 1 fixed by a name and the game's luck (visitors.gd does the same for who comes to the door):
## the same game always gets the same answer, and the simulation's own run of chances is not touched.
static func _roll(sim, key: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash("sickness-%s-%d" % [key, int(sim.sickness.get("luck", sim.rng.seed))])
	return r.randf()


## The same, fixed by the world's seed alone: for what people are, whatever the game's luck.
static func _roll_world(sim, key: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash("sickness-%s-%d" % [key, int(sim.rng.seed)])
	return r.randf()


## [[from this age, value], ...]: the value for an age.
static func _by_age(table, age: int) -> float:
	var v := 0.0
	for row in table:
		if age >= int(row[0]):
			v = float(row[1])
	return v


## Counted, so a long run can say how often the road came into the valley (and how seldom a sickness with it).
static func _tally(sim, what: String) -> void:
	var c: Dictionary = sim.sickness.get("chances", {})
	c[what] = int(c.get(what, 0)) + 1
	sim.sickness["chances"] = c


# --- The people ----------------------------------------------------------------------------

## Every house in the valley with somebody living in it: {id, n (the family's record; empty for the household's
## own), people, x, z}.
static func houses(sim) -> Array:
	var out: Array = []
	if sim.household != null and not sim.household.living().is_empty():
		var door: Vector2 = sim.hay_home()
		out.append({"id": HALES, "n": {}, "people": sim.household.living(), "x": door.x, "z": door.y})
	for n in sim.neighbors:
		var live: Array = Settlers.living(n)  # (nobody, of a family that has left)
		if live.is_empty():
			continue
		var site: Dictionary = n.get("site", {})
		out.append({"id": str(n["id"]), "n": n, "people": live, "x": float(site.get("x", 0.0)), "z": float(site.get("z", 0.0))})
	return out


static func _house(hs: Array, id: String) -> Dictionary:
	for h in hs:
		if str(h["id"]) == id:
			return h
	return {}


static func _house_of(hs: Array, m: Dictionary) -> Dictionary:
	var id := str(m.get("id", ""))
	for h in hs:
		for p in h["people"]:
			if str(p.get("id", "")) == id:
				return h
	return {}


static func _person(sim, id: String) -> Dictionary:
	if sim.household != null:
		for m in sim.household.members:
			if str(m.get("id", "")) == id:
				return m
	for n in sim.neighbors:
		for m in n["members"]:
			if str(m.get("id", "")) == id:
				return m
	return {}


static func _is_hale(sim, m: Dictionary) -> bool:
	if sim.household == null:
		return false
	var id := str(m.get("id", ""))
	for p in sim.household.members:
		if str(p.get("id", "")) == id:
			return true
	return false


## "Ruth" of the household's own, "Daniel Ashby" of anybody else.
static func _name(sim, m: Dictionary) -> String:
	return Household.first_name(m) if _is_hale(sim, m) else str(m.get("name", "somebody"))


## "the Ashbys'", "the Hales'", "Jonas Reed's": whose house.
static func _at(sim, h: Dictionary) -> String:
	if str(h["id"]) == HALES:
		return sim.our("the Hales'")
	var n: Dictionary = h["n"]
	if str(n.get("kind", "")) == "trader" and not (h["people"] as Array).is_empty():
		return "%s's" % str(h["people"][0].get("name", "the trader"))
	return sim.owns("the %s' " % Settlers.plural(n)).strip_edges()


static func _head(people: Array, sim) -> Dictionary:
	for m in people:
		if Household.age_of(m, sim.clock) >= 16:
			return m
	return people[0] if not people.is_empty() else {}


static func has_had(m: Dictionary, sid: String) -> bool:
	return (m.get("had", []) as Array).has(sid)


## The sickness of this rule a person is down with ("" if well, or if it is the flux, which is the water's).
static func ill_with(m: Dictionary) -> String:
	if not m.has("illness"):
		return ""
	return str((m["illness"] as Dictionary).get("id", ""))


## The sickness this person can pass on today ("" if none): down with it, or about to show it.
static func catching(sim, m: Dictionary) -> String:
	var sid := ill_with(m)
	if sid != "":
		return sid
	var c: Dictionary = m.get("coming_down", {})
	if c.is_empty():
		return ""
	if int(c.get("shows", 0)) - today(sim) <= int(kind(sim, str(c["id"])).get("catching_days_before_it_shows", 1)):
		return str(c["id"])
	return ""


static func can_take(m: Dictionary, sid: String) -> bool:
	return Household.is_alive(m) and not has_had(m, sid) and not m.has("coming_down") and ill_with(m) == ""


## Who of these can pass something on today: {sickness id: [people]}.
static func _carriers(sim, people: Array) -> Dictionary:
	var by := {}
	for m in people:
		var sid := catching(sim, m)
		if sid == "":
			continue
		if not by.has(sid):
			by[sid] = []
		(by[sid] as Array).append(m)
	return by


static func _ids(people: Array) -> Array:
	return people.map(func(m): return str(m.get("id", "")))


# --- Who has had it before -----------------------------------------------------------------

## The day the household came to the valley.
static func _came_no(sim) -> int:
	var d: Dictionary = sim.rules.get("start_date", {})
	return Settlers._day_no(int(d.get("year", 1824)), int(d.get("month", 3)), int(d.get("day", 1)))


static func _settle_everyone(sim) -> void:
	for h in houses(sim):
		var came := _came_no(sim) if str(h["id"]) == HALES else int((h["n"] as Dictionary).get("arrived_no", 0))
		for m in h["people"]:
			_settle(sim, m, came)


## Who has had a sickness already, where they lived before: settled once for each person, by the age they were when
## they came (nobody has had one in the valley that the valley did not see).
static func _settle(sim, m: Dictionary, came_no: int) -> void:
	if m.has("had"):
		return
	var age := Household.age_of(m, sim.clock)
	if came_no > 0:
		age = maxi(age - int(float(today(sim) - came_no) / 365.25), 0)
	var had: Array = []
	for s in sicknesses(sim):
		if _roll_world(sim, "had-%s-%s" % [str(s["id"]), str(m.get("id", m.get("name", "")))]) < _by_age(s.get("had_it_before_by_age", []), age):
			had.append(str(s["id"]))
	m["had"] = had


# --- Taking it -----------------------------------------------------------------------------

## Somebody who has it was near this person: do they take it? chance: that of the time together; their age counts.
## key: what makes this meeting its own (so two meetings in a day are two chances).
static func _expose(sim, m: Dictionary, sid: String, chance: float, from: String, how: String, key := "", came := "") -> bool:
	if not is_on(sim) or not can_take(m, sid):
		return false
	var p := chance * _by_age(kind(sim, sid).get("catches_by_age", []), Household.age_of(m, sim.clock))
	var roll := _roll(sim, "takes-%d-%s-%s-%s-%s" % [today(sim), sid, str(m.get("id", "")), how, key])
	if bool(R(sim).get("trace", false)):  # (a long run asked to be told of every chance: soak.gd, sick=trace)
		print("    %s: %s near %s (%s): chance %.3f, roll %.3f%s" % [sim.clock.date_text(), str(m.get("name", "")), from, how, p, roll, "  TAKES IT" if roll < p else ""])
	if roll >= p:
		return false
	give(sim, m, sid, from, how, came)
	return true


## This person has taken it (a test or a long run may say so outright). They show it some days on. came: how it
## came into the valley, when it came with them from outside.
static func give(sim, m: Dictionary, sid: String, from := "", how := "", came := "") -> void:
	var s := kind(sim, sid)
	if s.is_empty():
		return
	var r: Array = s.get("shows_after_days", [2, 5])
	var span := int(r[1]) - int(r[0]) + 1
	var days := int(r[0]) + mini(int(_roll(sim, "shows-%d-%s-%s" % [today(sim), sid, str(m.get("id", ""))]) * float(span)), span - 1)
	m["coming_down"] = {"id": sid, "caught": today(sim), "shows": today(sim) + days, "from": from, "how": how}
	if came != "":
		m["coming_down"]["came"] = came


## Two people of different houses were together some hours (a day's work at the other's house, the store).
static func meet(sim, a: Dictionary, b: Dictionary, hours: float, how: String) -> void:
	if not is_on(sim) or a.is_empty() or b.is_empty():
		return
	for pair in [[a, b], [b, a]]:
		var sid := catching(sim, pair[0])
		if sid == "":
			continue
		var per := float(kind(sim, sid).get("together_per_hour", 0.04))
		_expose(sim, pair[1], sid, 1.0 - pow(1.0 - per, hours), str(pair[0].get("name", "")), how, str(pair[0].get("id", "")))


## Somebody of one family was with somebody of another (across the store's counter): their grown people meet.
static func families_met(sim, a: Dictionary, b: Dictionary, hours: float, how: String) -> void:
	if not is_on(sim):
		return
	meet(sim, _head(Settlers.living(a), sim), _head(Settlers.living(b), sim), hours, how)


## Somebody worked some hours at another house: they were among its people, and its people among them.
static func worked_at(sim, m: Dictionary, house_id: String, hours: float) -> void:
	if not is_on(sim):
		return
	var h := _house(houses(sim), house_id)
	if h.is_empty():
		return
	var f := float(R(sim).get("work_together_factor", 0.25))
	for p in h["people"]:
		meet(sim, m, p, hours * f, "work")


## One group gives it to another (children of two houses at play): those of `to` who can take it, from those of
## `from` who have it.
static func _pass(sim, from: Array, to: Array, hours: float, how: String, key: String) -> void:
	var by := _carriers(sim, from)
	for sid in by:
		var c: Array = by[sid]
		var per := float(kind(sim, sid).get("together_per_hour", 0.04))
		var chance := 1.0 - pow(1.0 - per, hours * float(mini(c.size(), 3)))
		for m in to:
			_expose(sim, m, sid, chance, str(c[0].get("name", "")), how, key)


## Everybody here was together (the schoolroom): each who can take it, from those who have it.
static func _together(sim, people: Array, hours: float, how: String) -> void:
	var by := _carriers(sim, people)
	for sid in by:
		var c: Array = by[sid]
		var have := _ids(c)
		var per := float(kind(sim, sid).get("together_per_hour", 0.04))
		var chance := 1.0 - pow(1.0 - per, hours * float(mini(c.size(), 3)))
		for m in people:
			if not have.has(str(m.get("id", ""))):
				_expose(sim, m, sid, chance, str(c[0].get("name", "")), how)


# --- How it comes: up the road -------------------------------------------------------------

## Is this sickness about in the country below just now? Only then may people on the road be carrying it.
static func abroad(sim, sid: String) -> bool:
	var a: Dictionary = (sim.sickness.get("abroad", {}) as Dictionary).get(sid, {})
	return not a.is_empty() and today(sim) <= int(a.get("until_no", 0))


## The country below, each morning. On the first of a month a sickness may begin to go about there (likelier in the
## cold months), for some weeks or months; word of it comes up the road, and word again when it has burned out.
static func _abroad_day(sim, t: int) -> void:
	if not sim.sickness.has("abroad"):
		sim.sickness["abroad"] = {}
	var ab: Dictionary = sim.sickness["abroad"]
	for s in sicknesses(sim):
		var sid := str(s["id"])
		var A: Dictionary = s.get("abroad", {})
		var name := str(s.get("name", "a sickness"))
		if ab.has(sid):
			if t > int((ab[sid] as Dictionary).get("until_no", 0)):
				ab.erase(sid)
				sim.log_event("Travellers say %s has burned itself out in the towns below." % name)
			continue
		if sim.clock.day != 1 or A.is_empty():
			continue
		var by_month: Array = A.get("starts_by_month", [])
		var chance := float(by_month[sim.clock.month - 1]) if by_month.size() == 12 else 0.0
		if _roll(sim, "abroad-%04d-%02d-%s" % [sim.clock.year, sim.clock.month, sid]) >= chance:
			continue
		var dr: Array = A.get("lasts_days", [60, 150])
		var days := int(dr[0]) + int(_roll(sim, "abroad-days-%04d-%02d-%s" % [sim.clock.year, sim.clock.month, sid]) * float(int(dr[1]) - int(dr[0]) + 1))
		set_abroad(sim, sid, days)


## " Of the Hales, Abel and Thomas have had it and can't take it again; Martha and Ruth have not." (Those down with it
## now are left out: the valley can see them.) Begins with a space; "" if nobody of the household is living.
static func _who_has_had(sim, sid: String) -> String:
	if sim.household == null or sim.household.living().is_empty():
		return ""
	var had: Array = []
	var not_had: Array = []
	for m in sim.household.living():
		if ill_with(m) == sid:
			continue
		(had if has_had(m, sid) else not_had).append(Household.first_name(m))
	if had.is_empty() and not_had.is_empty():
		return ""
	if had.is_empty():
		return " None of the Hales has had it." if not_had.size() > 1 else " %s has not had it." % str(not_had[0])
	if not_had.is_empty():
		return " %s had it, and can't take it again." % ("The Hales have all" if had.size() > 1 else "%s has" % str(had[0]))
	return " Of the Hales, %s %s had it and can't take it again; %s %s not." % [_and(had), "has" if had.size() == 1 else "have", _and(not_had), "has" if not_had.size() == 1 else "have"]


## The sickness begins to go about in the country below, for so many days (a way to play, a test or a long run may
## say so outright). The valley hears of it.
static func set_abroad(sim, sid: String, days: int) -> void:
	var s := kind(sim, sid)
	if s.is_empty() or not is_on(sim):
		return
	if not sim.sickness.has("abroad"):
		sim.sickness["abroad"] = {}
	(sim.sickness["abroad"] as Dictionary)[sid] = {"since": sim.clock.date_text(), "since_no": today(sim), "until_no": today(sim) + days}
	var name := str(s.get("name", "a sickness"))
	var cap := name.substr(0, 1).to_upper() + name.substr(1)
	var also := " (%s)" % str(s["also"]) if s.has("also") else ""
	var who := _who_has_had(sim, sid)
	sim.log_event("Word comes up the road: %s is about in the towns below." % name)
	sim.announce("%s is abroad" % cap, sim.our("Word comes up the road: %s%s is about in the towns below, and people on the road may be carrying it. It passes from one to another, to children most of all, and shows some days after it is taken; nobody takes it twice.%s The household can keep to itself while it lasts (the Game section), at the cost of school, work with the neighbours and the travellers' table.") % [name, also, who])
	sim.Director.chronicle(sim, "sickness", "%s was about in the towns below; word of it came up the road." % cap)

## A party from the road was among people of the valley (fed at the table, lodged, traded with, stopped at the
## post). It may be carrying a sickness; then those it was among may take it. what: "table", "lodged", "door",
## "barter", "post" (for the count, and the telling); came: how the telling goes, if it comes of this. also: others
## who were among the party for other hours (the children by the post, with a family's wagon stopped there).
static func stranger(sim, traveller: String, people: Array, hours: float, what: String, key: String, came: String, also: Array = [], also_hours := 0.0) -> void:
	if not is_on(sim) or (people.is_empty() and also.is_empty()):
		return
	_tally(sim, what)
	for s in sicknesses(sim):
		var sid := str(s["id"])
		var comes: Dictionary = s.get("comes", {})
		var p := float(comes.get("with_a_traveller", 0.0)) * float((comes.get("traveller_kinds", {}) as Dictionary).get(traveller, 1.0))
		if not abroad(sim, sid) or _roll(sim, "carries-%d-%s-%s-%s" % [today(sim), sid, what, key]) >= p:
			continue
		_tally(sim, "carried")
		if bool(R(sim).get("trace", false)):
			print("  %s: a party carrying %s (%s, %s); among %d and %d" % [sim.clock.date_text(), str(s.get("name", "")), traveller, what, people.size(), also.size()])
		var per := float(s.get("together_per_hour", 0.04))
		for m in people:
			_expose(sim, m, sid, 1.0 - pow(1.0 - per, hours), "the road", what, key, came)
		for m in also:
			_expose(sim, m, sid, 1.0 - pow(1.0 - per, also_hours), "the road", what, key, came)


## A party stopped at the trading post. Whoever keeps it was with them a while; and when it is a family's wagon, the
## children of the houses near the post are among its children as long as they would be among each other's.
static func at_the_post(sim, p: Dictionary, n: Dictionary) -> void:
	if not is_on(sim):
		return
	var traveller := str(p.get("kind", "wagon"))
	var kids: Array = []
	var P: Dictionary = R(sim).get("play", {})
	if traveller == "emigrants":
		var site: Dictionary = n.get("site", {})
		for h in houses(sim):
			if Vector2(float(h["x"]) - float(site.get("x", 0.0)), float(h["z"]) - float(site.get("z", 0.0))).length() <= float(P.get("within_m", 300)):
				kids.append_array(_children_out(sim, h))
	stranger(sim, traveller, Settlers.living(n), 0.5, "post", "%d-%s" % [int(p.get("start", 0)), str(p.get("label", ""))],
		"It came with %s, stopped at the trading post." % str(p.get("label", "a traveller")), kids, float(P.get("hours", 1.5)))


## The children of a house who are out of doors today: of an age to be, not sick; and none of the household's own
## when it is keeping to itself.
static func _children_out(sim, h: Dictionary) -> Array:
	if str(h["id"]) == HALES and shut(sim):
		return []
	var ages: Array = (R(sim).get("play", {}) as Dictionary).get("ages", [3, 14])
	return (h["people"] as Array).filter(func(m):
		var a := Household.age_of(m, sim.clock)
		return a >= int(ages[0]) and a <= int(ages[1]) and not m.has("illness") and str(m.get("condition", "")) != "sick")


## A family has come to settle. Who of them has had what is settled; and one of them may have taken a sickness on
## the road, to show it some days after they camp.
static func family_came(sim, n: Dictionary) -> void:
	if not is_on(sim):
		return
	var live: Array = Settlers.living(n)
	for m in live:
		_settle(sim, m, 0)
	_tally(sim, "family")
	for s in sicknesses(sim):
		var sid := str(s["id"])
		if not abroad(sim, sid) or _roll(sim, "family-%s-%s" % [sid, str(n.get("id", ""))]) >= float((s.get("comes", {}) as Dictionary).get("with_a_family", 0.0)):
			continue
		_tally(sim, "carried")
		# The one of them likeliest to take it who can: a child, most often.
		var pick: Dictionary = {}
		var best := 0.0
		for m in live:
			if not can_take(m, sid):
				continue
			var w := _by_age(s.get("catches_by_age", []), Household.age_of(m, sim.clock))
			if w > best:
				best = w
				pick = m
		if not pick.is_empty():
			give(sim, pick, sid, "the road", "family", "It came up the road with the %s." % Settlers.plural(n))


# --- Each morning --------------------------------------------------------------------------

static func day_start(sim) -> void:
	if not is_on(sim) or sim.household == null:
		return
	var t := today(sim)
	_abroad_day(sim, t)
	var hs := houses(sim)
	var any := false
	for h in hs:
		for m in h["people"]:
			m.erase("tending_hours")
			if m.has("coming_down") or ill_with(m) != "":
				any = true
	if not any and (sim.sickness.get("watches", []) as Array).is_empty() and not _open_outbreak(sim):
		_door_day(sim)
		return  # nothing in the valley, and nothing of one to wind up
	# Those who were coming down with something show it this morning (after the flux, if they have that).
	for h in hs:
		for m in h["people"]:
			var c: Dictionary = m.get("coming_down", {})
			if c.is_empty() or int(c.get("shows", 0)) > t or m.has("illness"):
				continue
			_falls_ill(sim, m, h)
	# It passes: in the house, in the schoolroom, among the children out of doors.
	for h in hs:
		var people: Array = h["people"]
		var by := _carriers(sim, people)
		for sid in by:
			var have := _ids(by[sid])
			for m in people:
				if not have.has(str(m.get("id", ""))):
					_expose(sim, m, sid, float(kind(sim, sid).get("in_the_house_per_day", 0.12)), str(by[sid][0].get("name", "")), "house")
	_school_day(sim, hs)
	_play_day(sim, hs)
	# Who sits with the sick: the watchers who were by a bed last night, then each house's own.
	_watch_day(sim, hs, t)
	for h in hs:
		_tend(sim, h, t)
	_ask_day(sim, hs)
	_outbreaks_day(sim, hs, t)


static func _open_outbreak(sim) -> bool:
	return (sim.sickness.get("outbreaks", []) as Array).any(func(o): return not o.has("ended"))


static func _school_day(sim, hs: Array) -> void:
	if not sim.School.in_term(sim):
		return
	# With so many of the children down, the school is broken up until the sickness has passed.
	var share := float((R(sim).get("school", {}) as Dictionary).get("breaks_up_at_share", 0.25))
	for o in sim.sickness.get("outbreaks", []):
		if o.has("ended") or bool(o.get("school_shut", false)):
			continue
		var tch: Dictionary = sim.School.teacher(sim)
		var pupils := 0
		var down := 0
		for h in hs:
			for m in h["people"]:
				if sim.School.school_age(sim, m) and str(m.get("id", "")) != str(tch.get("id", "-")):
					pupils += 1
					if ill_with(m) == str(o["sickness"]):
						down += 1
		if pupils > 0 and float(down) / float(pupils) >= share:
			o["school_shut"] = true
			sim.log_event("With %d of the %d scholars down with %s, the school is broken up until it has passed." % [down, pupils, str(o.get("name", "the sickness"))])
	var room: Array = []
	for h in hs:
		for m in h["people"]:
			if sim.School.goes(sim, m):
				room.append(m)
	var hrs: Array = sim.School.R(sim).get("school_hours", [9, 13])
	_together(sim, room, float(int(hrs[1]) - int(hrs[0])), "school")


## The children of houses near each other are together some hours out of school. Not the sick; not the household's
## own, when it is keeping to itself.
static func _play_day(sim, hs: Array) -> void:
	var P: Dictionary = R(sim).get("play", {})
	var kids := {}
	for h in hs:
		var k := _children_out(sim, h)
		if not k.is_empty():
			kids[str(h["id"])] = k
	var within := float(P.get("within_m", 300))
	var hours := float(P.get("hours", 1.5))
	for i in hs.size():
		for j in range(i + 1, hs.size()):
			var a: Dictionary = hs[i]
			var b: Dictionary = hs[j]
			if not kids.has(str(a["id"])) or not kids.has(str(b["id"])):
				continue
			if Vector2(float(a["x"]) - float(b["x"]), float(a["z"]) - float(b["z"])).length() > within:
				continue
			_pass(sim, kids[str(a["id"])], kids[str(b["id"])], hours, "play", str(a["id"]))
			_pass(sim, kids[str(b["id"])], kids[str(a["id"])], hours, "play", str(b["id"]))


## The morning it shows: how hard it takes them, and for how many days.
static func _falls_ill(sim, m: Dictionary, h: Dictionary) -> void:
	var c: Dictionary = m["coming_down"]
	var sid := str(c["id"])
	var s := kind(sim, sid)
	m.erase("coming_down")
	if s.is_empty():
		return
	var id := str(m.get("id", ""))
	var dr: Array = s.get("sick_days", [7, 11])
	var span := int(dr[1]) - int(dr[0]) + 1
	var days := int(dr[0]) + mini(int(_roll(sim, "days-%s-%s" % [sid, id]) * float(span)), span - 1)
	var word := ""
	var takes := 0.0
	var at := _roll(sim, "hard-%s-%s" % [sid, id])
	var sum := 0.0
	for row in s.get("takes", []):
		sum += float(row[1])
		word = str(row[0])
		takes = float(row[2])
		if at < sum:
			break
	takes *= _by_age(s.get("hardness_by_age", []), Household.age_of(m, sim.clock))
	m["illness"] = {"name": str(s["name"]), "id": sid, "days_left": days, "since": sim.clock.date_text(), "word": word,
		"per_day": snappedf(takes / float(days), 0.01), "tended": true, "from": str(c.get("from", "")), "how": str(c.get("how", ""))}
	m["condition"] = "sick"
	Household.add_history(m, sim.clock.date_text(), "Fell ill with %s" % str(s["name"]))
	var first := _case(sim, m, h, c)
	var line := "%s has %s%s." % [_name(sim, m), str(s["name"]), ", %s" % word if word != "" else ""]
	if first != "":
		line += " " + first
	sim.log_event(line)


## Over it: and safe from it for good.
static func over(sim, m: Dictionary) -> void:
	var ill: Dictionary = m.get("illness", {})
	var sid := str(ill.get("id", ""))
	var what := str(ill.get("name", "the sickness"))
	m.erase("illness")
	if sid != "" and not has_had(m, sid):
		var had: Array = m.get("had", [])
		had.append(sid)
		m["had"] = had
	if float(m.get("health", 100.0)) >= 40.0:
		m["condition"] = "well"  # (weak from it, they stay abed until they have mended)
	Household.add_history(m, sim.clock.date_text(), "Recovered from %s" % what)
	sim.log_event("%s is over %s." % [_name(sim, m), what])


## What a day of it takes from somebody's health (the more if nobody is tending them).
static func harm_today(sim, m: Dictionary) -> float:
	var ill: Dictionary = m.get("illness", {})
	var f := 1.0
	if not bool(ill.get("tended", true)):
		f = float(kind(sim, str(ill.get("id", ""))).get("untended_factor", 1.35))
	return float(ill.get("per_day", 0.0)) * f


## What a death of this cause is called ("" if it is not one of this rule's).
static func death_text(sim, cause: String) -> String:
	var s := kind(sim, cause)
	if s.is_empty():
		return ""
	return str(s.get("death_text", "of %s" % str(s.get("name", "sickness"))))


# --- Tending and watching ------------------------------------------------------------------

## Somebody gives hours to the sick: their own work is the less for it today.
static func _tired(sim, m: Dictionary, hours: float) -> void:
	if _is_hale(sim, m):
		m["labor_used_today"] = float(m.get("labor_used_today", 0.0)) + hours
	else:
		m["tending_hours"] = float(m.get("tending_hours", 0.0)) + hours


## Hours a neighbour gives to the sick today (settlers.gd takes them from the day's work).
static func tending_hours(m: Dictionary) -> float:
	return float(m.get("tending_hours", 0.0))


## Is this one of the household nursing today? (For what the card says they are doing.)
static func is_tending(sim, m: Dictionary) -> bool:
	return m.has("tending") and is_on(sim) and int(m["tending"]) == today(sim)


## Each house sees to its own sick: somebody well, fourteen or older (the women of the house first, as it was; the
## eldest first), so many hours for each of the sick, the worst off first. A watcher from another house last night
## counts toward it. Who is left over goes untended, and it takes them harder.
static func _tend(sim, h: Dictionary, t: int) -> void:
	var people: Array = h["people"]
	var sick: Array = people.filter(func(m): return ill_with(m) != "")
	if sick.is_empty():
		return
	var T: Dictionary = R(sim).get("tending", {})
	var per := float(T.get("hours_per_sick", 3))
	var most := float(T.get("most_hours_a_day", 8))
	var min_age := int(T.get("min_age", 14))
	var able: Array = people.filter(func(m):
		return not m.has("illness") and str(m.get("condition", "")) != "sick" and Household.age_of(m, sim.clock) >= min_age)
	able.sort_custom(func(a, b):
		var fa := str(a.get("sex", "")) == "female"
		var fb := str(b.get("sex", "")) == "female"
		if fa != fb:
			return fa
		return Household.age_of(a, sim.clock) > Household.age_of(b, sim.clock))
	sick.sort_custom(func(a, b): return float(a["illness"].get("per_day", 0.0)) > float(b["illness"].get("per_day", 0.0)))
	var need := float(sick.size()) * per
	var given := 0.0
	var by: Array = []
	for w in sim.sickness.get("watches", []):
		if str(w.get("house", "")) == str(h["id"]) and int(w.get("night_no", 0)) == t:
			given += float((R(sim).get("watching", {}) as Dictionary).get("hours_a_night", 3))
			by.append(str(w.get("name", "a neighbour")))
	given = minf(given, need)
	for m in able:
		if need - given <= 0.01:
			break
		var hrs := minf(most, need - given)
		_tired(sim, m, hrs)
		m["tending"] = t
		by.append(Household.first_name(m))
		given += hrs
	var tended := int(floor(given / per + 0.001))
	for i in sick.size():
		var ill: Dictionary = sick[i]["illness"]
		ill["tended"] = i < tended
		ill["by"] = by.duplicate() if i < tended else []
		# Said once of each of the household's own: who is nursing them, or that nobody can.
		var now := "tended" if i < tended else "untended"
		if str(h["id"]) == HALES and str(ill.get("told", "")) != now:
			ill["told"] = now
			if now == "tended":
				sim.log_event("%s is nursing %s." % [_and(by), Household.first_name(sick[i])])
			else:
				sim.log_event("Nobody in the house is well enough to nurse %s." % Household.first_name(sick[i]))


static func _and(names: Array) -> String:
	if names.is_empty():
		return "Nobody"
	if names.size() == 1:
		return str(names[0])
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), str(names[-1])]


## Is somebody from another house watching at this one?
static func _watched(sim, house_id: String) -> bool:
	return (sim.sickness.get("watches", []) as Array).any(func(w): return str(w.get("house", "")) == house_id)


## Somebody goes to watch at another house, so many nights.
static func _start_watch(sim, house_id: String, m: Dictionary, from_house: String) -> void:
	var W: Dictionary = R(sim).get("watching", {})
	(sim.sickness["watches"] as Array).append({"house": house_id, "who": str(m.get("id", "")), "name": str(m.get("name", "")), "from": from_house,
		"nights_left": int(W.get("nights", 4)), "nights": 0, "since": sim.clock.date_text(), "night_no": 0})


## Each morning: the watchers were by a bed last night. They may have taken it there; they are the worse at their
## own work today; and when the nights are done, or the house is well, they go home.
static func _watch_day(sim, hs: Array, t: int) -> void:
	var W: Dictionary = R(sim).get("watching", {})
	var hours := float(W.get("hours_a_night", 3))
	var keep: Array = []
	for w in sim.sickness.get("watches", []):
		var h := _house(hs, str(w.get("house", "")))
		var who := _person(sim, str(w.get("who", "")))
		var sick: Array = [] if h.is_empty() else (h["people"] as Array).filter(func(m): return ill_with(m) != "")
		var fit: bool = not who.is_empty() and Household.is_alive(who) and not who.has("illness") and str(who.get("condition", "")) != "sick"
		if sick.is_empty() or not fit or int(w.get("nights_left", 0)) <= 0 or (str(w.get("from", "")) == HALES and shut(sim)):
			_watch_over(sim, w, who, h)
			continue
		w["nights_left"] = int(w["nights_left"]) - 1
		w["nights"] = int(w.get("nights", 0)) + 1
		w["night_no"] = t
		var sid := ill_with(sick[0])
		var per := float(kind(sim, sid).get("together_per_hour", 0.04))
		_expose(sim, who, sid, 1.0 - pow(1.0 - per, hours), str(sick[0].get("name", "")), "watching", str(w.get("house", "")))
		_tired(sim, who, hours)
		keep.append(w)
	sim.sickness["watches"] = keep


static func _watch_over(sim, w: Dictionary, who: Dictionary, h: Dictionary) -> void:
	var nights := int(w.get("nights", 0))
	if who.is_empty() or nights <= 0:
		return
	var at := _at(sim, h) if not h.is_empty() else "the neighbours'"
	Household.add_history(who, sim.clock.date_text(), "Watched with the sick at %s, %d night%s" % [at, nights, "" if nights == 1 else "s"])
	if str(w.get("from", "")) == HALES or str(w.get("house", "")) == HALES:
		sim.log_event("%s's nights of watching at %s are done (%d)." % [_name(sim, who), at, nights])


## A grown person of the household who could go and watch: well, sixteen or older, and not watching somewhere already.
static func hale_watchers(sim) -> Array:
	var out_already: Array = (sim.sickness.get("watches", []) as Array).map(func(w): return str(w.get("who", "")))
	return sim.household.living().filter(func(m):
		return Household.age_of(m, sim.clock) >= 16 and not m.has("illness") and str(m.get("condition", "")) != "sick" and not out_already.has(str(m.get("id", ""))))


## A family that thinks well enough of the household sends somebody to watch with its sick, unasked: one with nobody
## down in its own house; the one who thinks best of the household; of theirs, one who has had it if there is one.
static func _neighbour_watcher(sim, hs: Array, sid: String) -> Dictionary:
	var W: Dictionary = R(sim).get("watching", {})
	var best: Dictionary = {}
	var best_regard := float(W.get("comes_unasked_at_regard", 5)) - 0.001
	for h in hs:
		if str(h["id"]) == HALES:
			continue
		var regard := float(((h["n"] as Dictionary).get("regard", {}) as Dictionary).get("value", 0.0))
		if regard <= best_regard or (h["people"] as Array).any(func(m): return m.has("illness")):
			continue
		var pick: Dictionary = {}
		for m in h["people"]:
			if Household.age_of(m, sim.clock) < 16 or str(m.get("condition", "")) == "sick":
				continue
			if pick.is_empty() or (has_had(m, sid) and not has_had(pick, sid)):
				pick = m
		if not pick.is_empty():
			best = {"who": pick, "house": h}
			best_regard = regard
	return best


# --- What is asked of the household: the door, a watcher -----------------------------------

static func shut(sim) -> bool:
	return str(sim.sickness.get("door", "open")) == "shut" and is_on(sim)


## Is this person kept from the schoolroom today: down with a sickness; or the teacher is; or the school is broken
## up, with so many down; or of the household, and the household is keeping to itself (and if the teacher is of the
## household, there is no school at all).
static func no_school(sim, m: Dictionary) -> bool:
	if not is_on(sim):
		return false
	if ill_with(m) != "":
		return true
	var t: Dictionary = sim.School.teacher(sim)
	if not t.is_empty() and ill_with(t) != "":
		return true
	if (sim.sickness.get("outbreaks", []) as Array).any(func(o): return bool(o.get("school_shut", false)) and not o.has("ended")):
		return true  # the school is broken up: too many of the scholars are down
	if not shut(sim):
		return false
	return _is_hale(sim, m) or (not t.is_empty() and _is_hale(sim, t))


static func _ask_day(sim, hs: Array) -> void:
	var W: Dictionary = R(sim).get("watching", {})
	var D: Dictionary = R(sim).get("door", {})
	var outbreaks: Array = sim.sickness.get("outbreaks", [])
	for i in outbreaks.size():
		var o: Dictionary = outbreaks[i]
		if o.has("ended"):
			continue
		var sid := str(o["sickness"])
		var name := str(kind(sim, sid).get("name", "the sickness"))
		# The door: asked once, when it is known in the valley and somebody of the household could still take it.
		if not bool(o.get("door_asked", false)):
			o["door_asked"] = true
			if not shut(sim) and sim.household.living().any(func(m): return not has_had(m, sid) and ill_with(m) == ""):
				_ask_door(sim, i, o)
		for h in hs:
			var sick: Array = (h["people"] as Array).filter(func(m): return ill_with(m) == sid)
			if sick.is_empty() or _watched(sim, str(h["id"])):
				continue
			var bad: bool = sick.any(func(m): return str(m["illness"].get("word", "")) in ["badly", "very badly"])
			if sick.size() < int(W.get("ask_when_sick", 2)) and not bad:
				continue
			var asked: Array = o.get("asked", [])
			if asked.has(str(h["id"])):
				continue
			if str(h["id"]) == HALES:
				# A family that thinks well of the household comes unasked. (None may, today; tomorrow one might.)
				var w := _neighbour_watcher(sim, hs, sid)
				if w.is_empty():
					continue
				asked.append(HALES)
				o["asked"] = asked
				var who: Dictionary = w["who"]
				_start_watch(sim, HALES, who, str(w["house"]["id"]))
				sim.log_event(sim.our("%s has come to watch with the Hales' sick at night.") % str(who.get("name", "A neighbour")))
				Household.add_history(who, sim.clock.date_text(), sim.our("Went to watch with the Hales' sick"))
				continue
			var n: Dictionary = h["n"]
			if float((n.get("regard", {}) as Dictionary).get("value", 0.0)) < float(W.get("asks_at_regard", -15)):
				continue  # they would not ask the household for anything
			if shut(sim):
				asked.append(str(h["id"]))
				o["asked"] = asked
				sim.Exchange._regard(sim, n, float(D.get("regard_shut", -2)), sim.our("The Hales kept their door shut when we had %s in the house") % name)
				continue
			if hale_watchers(sim).is_empty() or sim.requests.any(func(r): return str(r.get("kind", "")) == "watch_sick" and str(r.get("status", "")) == "pending"):
				continue  # nobody they could send just now, or one family is already waiting on an answer
			asked.append(str(h["id"]))
			o["asked"] = asked
			_ask_watch(sim, i, sid, h, sick)


static func _ask_door(sim, index: int, o: Dictionary) -> void:
	var sid := str(o["sickness"])
	var s := kind(sim, sid)
	var name := str(s.get("name", "the sickness"))
	var who := _who_has_had(sim, sid).strip_edges()
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "sickness_door", "from": HALES, "outbreak": index,
		"date": sim.clock.date_text(), "day": today(sim), "status": "pending",
		"title": "%s is in the valley" % (name.substr(0, 1).to_upper() + name.substr(1)),
		"text": sim.our("%s has it, at %s. It passes from one to another, to children most of all, and it shows some days after it is taken. Nobody takes it twice. %s") % [
			str(o.get("first", "Somebody")), str(o.get("first_at", "a neighbour's")), who],
		"options": [
			{"id": "shut", "label": "Keep to ourselves until it has passed", "detail": sim.our("The children stay from school and from the other houses' children. No travellers are fed at the table. Work owed either way waits. Nobody is sent to watch with the sick; the families who ask will think the less of the Hales.")},
			{"id": "open", "label": "Carry on as we are", "detail": "School, work and the table go on as they were. Those of us who have not had it may take it."}]}
	sim.Exchange._ask(sim, req)


static func _ask_watch(sim, index: int, sid: String, h: Dictionary, sick: Array) -> void:
	var W: Dictionary = R(sim).get("watching", {})
	var n: Dictionary = h["n"]
	var name := str(kind(sim, sid).get("name", "the sickness"))
	var nights := int(W.get("nights", 4))
	var options: Array = []
	for m in hale_watchers(sim):
		var first := Household.first_name(m)
		var pron := "He" if str(m.get("sex", "")) == "male" else "She"
		options.append({"id": "send:%s" % str(m["id"]), "label": "Send %s" % first,
			"detail": "%s. %d nights by the bed; the less work from %s by day." % [
				("%s has had it, and can't take it again" % pron) if has_had(m, sid) else ("%s has not had it, and may take it there" % pron), nights, first]})
	options.append({"id": "decline", "label": "We can't spare anyone", "detail": "They will remember it."})
	var names: Array = sick.map(func(m): return Household.first_name(m))
	var head := _head(h["people"], sim)
	var req := {"id": "request_%03d" % (sim.requests.size() + 1), "kind": "watch_sick", "from": str(n["id"]), "outbreak": index, "sickness": sid,
		"date": sim.clock.date_text(), "day": today(sim), "status": "pending",
		"title": sim.owns("The %s ask for a watcher" % Settlers.plural(n)) if (h["people"] as Array).size() > 1 else "%s asks for a watcher" % str(head.get("name", "A neighbour")),
		"text": sim.our("%s %s down with %s at %s. %s asks whether one of the Hales would come and watch at night, to give the house some rest.") % [
			_and(names), "is" if names.size() == 1 else "are", name, _at(sim, h), str(head.get("name", "The family")) if ill_with(head) == "" else "The family"],
		"options": options}
	sim.Exchange._ask(sim, req)


## The household's answer (exchange.gd).
static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var W: Dictionary = R(sim).get("watching", {})
	match str(req["kind"]):
		"sickness_door":
			if option_id == "shut":
				set_door(sim, true)
			else:
				sim.log_event(sim.our("The Hales carry on as they were."))
		"watch_sick":
			var n: Dictionary = Settlers.find(sim, str(req.get("from", "")))
			if n.is_empty():
				return
			var who := Settlers.plural(n)
			var name := str(kind(sim, str(req.get("sickness", ""))).get("name", "sickness"))
			if option_id.begins_with("send:"):
				var m := _person(sim, option_id.trim_prefix("send:"))
				if m.is_empty():
					return
				_start_watch(sim, str(n["id"]), m, HALES)
				sim.Exchange._regard(sim, n, float(W.get("regard_sent", 4)), "%s watched with our sick when we had %s in the house" % [str(m.get("name", "")), name])
				sim.Exchange.witness(sim, n, "shared", "sent %s to watch with their sick" % Household.first_name(m))
				Household.add_history(m, sim.clock.date_text(), sim.owns("Went to watch with the %s' sick" % who))
				sim.log_event(sim.owns("%s goes to the %s' at night to watch with their sick." % [Household.first_name(m), who]))
			else:
				sim.Exchange._regard(sim, n, float(W.get("regard_declined", -3)), sim.our("The Hales would not watch with our sick when we had %s in the house") % name)
				sim.Exchange.witness(sim, n, "refused", "would not send anyone to watch with their sick")
				sim.log_event(sim.our("The Hales sent nobody to watch with the %s' sick.") % who)
	sim.changed.emit()


## The household keeps to itself, or opens its door again (the card; the Game section; and by itself when the
## sickness has left the valley).
static func set_door(sim, to_shut: bool) -> void:
	if not is_on(sim) or shut(sim) == to_shut:
		return
	sim.sickness["door"] = "shut" if to_shut else "open"
	sim.sickness["door_since"] = sim.clock.date_text()
	if to_shut:
		sim.log_event(sim.our("The Hales keep to themselves until the sickness has passed: no school, no travellers at the table, no work sent out or taken in, nobody sent to watch."))
		# Parties waiting on the table go on, and a family waiting on an answer about a watcher has it.
		for task in sim.tasks.duplicate():
			if str(task.get("action", "")) == "keep_table":
				for m in sim.household.members:
					if int(m.get("task", 0)) == int(task["id"]):
						m["task"] = 0
				sim.tasks.erase(task)
		for r in sim.requests:
			if str(r.get("kind", "")) == "watch_sick" and str(r.get("status", "")) == "pending":
				r["status"] = "shut"
				r["answered"] = sim.clock.date_text()
				var n: Dictionary = Settlers.find(sim, str(r.get("from", "")))
				if not n.is_empty():
					sim.Exchange._regard(sim, n, float((R(sim).get("door", {}) as Dictionary).get("regard_shut", -2)), sim.our("The Hales kept their door shut when we had sickness in the house"))
	else:
		sim.log_event(sim.our("The Hales' door is open again."))
	sim.changed.emit()


## While the door is shut, hours of work owed between the household and the others wait: nobody is made late by it.
## And when the sickness is neither in the valley nor abroad below, the door opens again by itself.
static func _door_day(sim) -> void:
	if not shut(sim):
		return
	if not _open_outbreak(sim) and (sim.sickness.get("abroad", {}) as Dictionary).is_empty():
		set_door(sim, false)
		return
	for d in sim.debts:
		if str(d.get("status", "")) != "open" or str(d.get("good", "")) != "hours":
			continue
		if str(d.get("debtor", "")) != HALES and str(d.get("creditor", "")) != HALES:
			continue
		d["due_no"] = int(d.get("due_no", today(sim))) + 1
		var ymd: Array = sim.Exchange.ymd_of(int(d["due_no"]))
		d["due"] = sim.Clock.format_date(ymd[0], ymd[1], ymd[2])


static func _lapse(sim, house_id: String) -> void:
	for r in sim.requests:
		if not str(r.get("kind", "")) in ASKS or str(r.get("status", "")) != "pending":
			continue
		if house_id == "" or str(r.get("from", "")) == house_id:
			r["status"] = "lapsed"
			r["answered"] = sim.clock.date_text()


# --- An outbreak: from the first case to the valley being clear of it ----------------------

## A case shows. The first of a sickness opens its outbreak: the valley is told, and how it came. Returns what to add
## to the journal's line when it is the first.
static func _case(sim, m: Dictionary, h: Dictionary, c: Dictionary) -> String:
	var sid := str(c["id"])
	var outbreaks: Array = sim.sickness["outbreaks"]
	var o: Dictionary = {}
	for x in outbreaks:
		if str(x.get("sickness", "")) == sid and not x.has("ended"):
			o = x
	var first := ""
	if o.is_empty():
		var s := kind(sim, sid)
		var name := str(s.get("name", "the sickness"))
		var came := str(c.get("came", ""))
		var who := "%s (%d)" % [str(m.get("name", "Somebody")), Household.age_of(m, sim.clock)]
		o = {"sickness": sid, "name": name, "began": sim.clock.date_text(), "began_no": today(sim), "first": who, "first_at": _at(sim, h),
			"came": came, "cases": 0, "houses": [], "last_no": today(sim), "asked": [], "door_asked": false}
		outbreaks.append(o)
		first = came
		var also := " (%s)" % str(s["also"]) if s.has("also") else ""
		var text := "%s has %s%s, at %s.%s It passes from one to another, to children most of all; nobody takes it twice." % [who, name, also, _at(sim, h), " " + came if came != "" else ""]
		sim.announce(name.substr(0, 1).to_upper() + name.substr(1), text)
		sim.Director.chronicle(sim, "sickness", "%s came to the valley: %s, at %s.%s" % [name.substr(0, 1).to_upper() + name.substr(1), who, _at(sim, h), " " + came if came != "" else ""])
	o["cases"] = int(o.get("cases", 0)) + 1
	o["last_no"] = today(sim)
	var houses_hit: Array = o.get("houses", [])
	if not houses_hit.has(str(h["id"])):
		houses_hit.append(str(h["id"]))
	o["houses"] = houses_hit
	return first


## Who died while down with it, since it came: "Abigail Ashby (3)".
static func _dead_of(sim, o: Dictionary) -> Array:
	var out: Array = []
	var everyone: Array = sim.household.members.duplicate() if sim.household != null else []
	for n in sim.neighbors:
		everyone.append_array(n["members"])
	for m in everyone:
		if Household.is_alive(m) or ill_with(m) != str(o.get("sickness", "")):
			continue
		var d: Dictionary = m.get("died", {})
		if d.is_empty() or Settlers._day_no(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1))) < int(o.get("began_no", 0)):
			continue
		out.append("%s (%d)" % [str(m.get("name", "")), Household.age_of(m, sim.clock)])
	return out


static func _outbreaks_day(sim, hs: Array, t: int) -> void:
	for o in sim.sickness.get("outbreaks", []):
		if o.has("ended"):
			continue
		var sid := str(o["sickness"])
		var down := false
		for h in hs:
			for m in h["people"]:
				if ill_with(m) == sid or str((m.get("coming_down", {}) as Dictionary).get("id", "")) == sid:
					down = true
		if down:
			o["last_no"] = t
			continue
		if t - int(o.get("last_no", t)) < int(R(sim).get("over_after_clear_days", 10)):
			continue
		var dead := _dead_of(sim, o)
		o["ended"] = sim.clock.date_text()
		o["ended_no"] = t
		o["deaths"] = dead.size()
		var name := str(o.get("name", "the sickness"))
		var cap := name.substr(0, 1).to_upper() + name.substr(1)
		var cases := int(o.get("cases", 0))
		var n_houses := (o.get("houses", []) as Array).size()
		var text := "%s has gone from the valley. %s took it, in %s; %s." % [cap, "One" if cases == 1 else "%d" % cases,
			"one house" if n_houses == 1 else "%d houses" % n_houses,
			"nobody died of it" if dead.is_empty() else "%s died: %s" % ["one" if dead.size() == 1 else "%d" % dead.size(), _and(dead)]]
		sim.log_event(text)
		sim.Director.chronicle(sim, "sickness", text)
		sim.announce(cap, text)
		_lapse(sim, "")
	_door_day(sim)


# --- For the cards and the panel -----------------------------------------------------------

## How the rule stands, in a line (the Game section).
static func status(sim) -> String:
	if not is_on(sim):
		return "Off. Nobody takes a sickness from another; the flux still comes of bad water."
	var now := now_lines(sim)
	if now.is_empty():
		return "On. No sickness in the valley, and no word of any in the towns below."
	return "On. " + " ".join(PackedStringArray(now))


## What is in the valley now: "The canker rash since 9 October 1826: 5 have taken it, 3 are down with it (2 at the
## Ashbys', 1 at the Hales')." And the door, if it is shut.
static func now_lines(sim) -> Array:
	var out: Array = []
	if not is_on(sim):
		return out
	var hs := houses(sim)
	var ab: Dictionary = sim.sickness.get("abroad", {})
	for sid in ab:
		var nm := str(kind(sim, str(sid)).get("name", "a sickness"))
		out.append("%s is about in the towns below since %s; people on the road may be carrying it." % [nm.substr(0, 1).to_upper() + nm.substr(1), str((ab[sid] as Dictionary).get("since", ""))])
	for o in sim.sickness.get("outbreaks", []):
		if o.has("ended"):
			continue
		var sid := str(o["sickness"])
		var where: Array = []
		var down := 0
		for h in hs:
			var k: int = (h["people"] as Array).filter(func(m): return ill_with(m) == sid).size()
			if k > 0:
				down += k
				where.append("%d at %s" % [k, _at(sim, h)])
		var name := str(o.get("name", "the sickness"))
		var cases := int(o.get("cases", 0))
		out.append("In the valley since %s: %s taken it, %s." % [str(o.get("began", "")),
			"1 has" if cases == 1 else "%d have" % cases,
			"nobody is down with it now" if down == 0 else "%d %s down with it (%s)" % [down, "is" if down == 1 else "are", ", ".join(PackedStringArray(where))]])
	if shut(sim):
		out.append(sim.our("The Hales are keeping to themselves."))
	return out


## The outbreaks that are over, newest first: "The canker rash, 9 October 1826 to 2 December 1826: 9 took it, 2 died.
## It came up the road with the Ashbys."
static func past_lines(sim) -> Array:
	var out: Array = []
	var all: Array = sim.sickness.get("outbreaks", [])
	for i in range(all.size() - 1, -1, -1):
		var o: Dictionary = all[i]
		if not o.has("ended"):
			continue
		var name := str(o.get("name", "the sickness"))
		var cases := int(o.get("cases", 0))
		var deaths := int(o.get("deaths", 0))
		out.append("%s, %s to %s: %s took it, %s.%s" % [name.substr(0, 1).to_upper() + name.substr(1), str(o.get("began", "")), str(o.get("ended", "")),
			"1" if cases == 1 else "%d" % cases, "nobody died" if deaths == 0 else "%d died" % deaths,
			" " + str(o["came"]) if str(o.get("came", "")) != "" else ""])
	return out


## What a person's card says of this rule: down with it (how hard, who is nursing), and what they have had.
static func person_lines(sim, m: Dictionary) -> Array:
	var out: Array = []
	if not is_on(sim) or not Household.is_alive(m):
		return out
	var sid := ill_with(m)
	if sid != "":
		var ill: Dictionary = m["illness"]
		var word := str(ill.get("word", ""))
		var by: Array = ill.get("by", [])
		out.append("Down with %s since %s%s. %s" % [str(ill.get("name", "")), str(ill.get("since", "")), ", %s" % word if word != "" else "",
			("%s is nursing %s." % [_and(by), "him" if str(m.get("sex", "")) == "male" else "her"]) if bool(ill.get("tended", true)) and not by.is_empty() else "Nobody is well enough to nurse %s." % ("him" if str(m.get("sex", "")) == "male" else "her")])
	for s in sicknesses(sim):
		if has_had(m, str(s["id"])):
			out.append("Has had %s, and can't take it again." % str(s.get("name", "")))
	return out


## The name of what somebody is down with, for a short label ("the flux", "the canker rash").
static func illness_name(m: Dictionary) -> String:
	return str((m.get("illness", {}) as Dictionary).get("name", "the flux"))
