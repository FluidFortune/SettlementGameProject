extends RefCounted
## A household: the people who share a home.
## Each person is a plain Dictionary (easy to save and inspect); the static
## helpers below read them. The simulation core updates them each hour.

const Clock = preload("res://scripts/simulation/clock.gd")

var id := ""
## The zone the household lives in (see data/world/region.json).
var zone := ""
var family_name := ""
## How the family is named in the plural when it isn't just the name and an s ("the Beddows household"): set when the
## player carries on as a family that has one (step 51).
var plural_name := ""
var home := ""
var members: Array = []
## The household's animals: a cow, pigs (individual records) and the
## chickens (one record for the flock: hens, roosters, chicks).
var animals: Array = []
var wellbeing := 100.0


## Fills in any fields a person record is missing (new people, old saves).
static func ensure_defaults(m: Dictionary) -> void:
	var defaults := {
		"alive": true,
		"health": 100.0,
		"hydration": 100.0,
		"nourishment": 100.0,
		"condition": "well",
		"activity": "",
		"place": "home",
		"task": 0,
		"labor_used_today": 0.0,
		"skills": {},
		"history": [],
		"died": {},
		"last_harm": "",
	}
	for k in defaults:
		if not m.has(k) or m[k] == null:
			var v = defaults[k]
			if v is Dictionary or v is Array:
				v = v.duplicate()
			m[k] = v


static func age_of(member: Dictionary, clock: Clock) -> int:
	var born: Dictionary = member.get("born", {})
	var by := int(born.get("year", clock.year))
	var bm := int(born.get("month", 1))
	var bd := int(born.get("day", 1))
	var y := clock.year
	var mo := clock.month
	var d := clock.day
	if not is_alive(member):
		var died: Dictionary = member.get("died", {})
		y = int(died.get("year", y))
		mo = int(died.get("month", mo))
		d = int(died.get("day", d))
	var age := y - by
	if mo < bm or (mo == bm and d < bd):
		age -= 1
	return age


static func is_alive(member: Dictionary) -> bool:
	return bool(member.get("alive", true))


static func labor_for_age(age: int, rules: Dictionary) -> float:
	var hours := 0.0
	for band in rules.get("labor_hours_by_age", []):
		if age >= int(band["min_age"]):
			hours = float(band["hours"])
	return hours


## "the Hales" — the family as a plural (for sentences like "the Hales have moved").
func plural() -> String:
	if plural_name != "":
		return plural_name
	var n := family_name
	if n.ends_with("s") or n.ends_with("x") or n.ends_with("z") or n.ends_with("ch") or n.ends_with("sh"):
		return n + "es"
	return n + "s"


static func first_name(member: Dictionary) -> String:
	return str(member.get("name", "?")).get_slice(" ", 0)


static func skill(member: Dictionary, action_id: String) -> float:
	var skills: Dictionary = member.get("skills", {})
	return float(skills.get(action_id, 0.0))


static func add_history(member: Dictionary, date_text: String, event: String) -> void:
	var h: Array = member.get("history", [])
	h.append({"date": date_text, "event": event})
	member["history"] = h


func living() -> Array:
	return members.filter(func(m): return is_alive(m))


func find(person_id: String) -> Dictionary:
	for m in members:
		if str(m.get("id", "")) == person_id:
			return m
	return {}


func person_labor_left(m: Dictionary, clock: Clock, rules: Dictionary) -> float:
	if not is_alive(m):
		return 0.0
	return maxf(labor_for_age(age_of(m, clock), rules) - float(m.get("labor_used_today", 0.0)), 0.0)


func labor_capacity(clock: Clock, rules: Dictionary) -> float:
	var total := 0.0
	for m in living():
		total += labor_for_age(age_of(m, clock), rules)
	return total


func labor_left(clock: Clock, rules: Dictionary) -> float:
	var total := 0.0
	for m in living():
		total += person_labor_left(m, clock, rules)
	return total


## Adults count 1, children count less. The dead count 0.
func consumption_weight(clock: Clock, rules: Dictionary) -> float:
	var child_under := int(rules.get("child_age_under", 14))
	var child_factor := float(rules.get("child_consumption_factor", 0.6))
	var total := 0.0
	for m in living():
		total += child_factor if age_of(m, clock) < child_under else 1.0
	return total


func to_dict() -> Dictionary:
	return {
		"id": id,
		"zone": zone,
		"family_name": family_name,
		"plural_name": plural_name,
		"home": home,
		"members": members.duplicate(true),
		"animals": animals.duplicate(true),
		"wellbeing": wellbeing,
	}


func from_dict(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	zone = str(d.get("zone", ""))
	family_name = str(d.get("family_name", ""))
	plural_name = str(d.get("plural_name", ""))
	home = str(d.get("home", ""))
	members = (d.get("members", []) as Array).duplicate(true)
	for m in members:
		ensure_defaults(m)
		m["task"] = int(m.get("task", 0))
	animals = (d.get("animals", []) as Array).duplicate(true)
	wellbeing = float(d.get("wellbeing", 100.0))
