## The valley so far (step 54). The owner, 22 Dec: "What I am thinking about is settlement traits that emerge as time
## passes." And of the land's uses: "they serve multiple purposes."
##
## Nobody picks a trait, and a trait gives no bonus. A trait is what the valley's own record adds up to: this module
## only reads records the game already keeps (the founding households and agreements, every request and the answer
## it got, what each family thinks of the household and why, leases, the road, the township, the pasture, the
## school, floods, deaths, what was learned and from whom) and says it plainly, each line with its date. Nothing
## here is saved and nothing here changes the game, so a saved game from before this step reads the same way.
##
## read(sim) gives the seven kinds, in order:
##   [{"id", "title", "lines": [{"date": "10 May 1825" or "", "text": ...}]}]
## (the line that says how the valley decides also carries "reading": true, for the page to set it apart).
## Text carries quantities as tokens (see Simulation.tok), as the rest of the simulation's text does.
##
## rule(sim) is the reading of how the valley decides. It answers the owner's condition of 24 Dec ("The meadows
## below should be a community decision unless the Hales turn out to be authoritarian"): see rule() for the test.
## Nothing acts on it yet; the meadows will.
extends RefCounted

const Clock = preload("res://scripts/simulation/clock.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Settlers = preload("res://scripts/simulation/settlers.gd")

const KINDS := [
	["began", "How it began"],
	["decides", "How it decides"],
	["treats", "How it treats people"],
	["lives", "What it lives on"],
	["common", "What it holds in common"],
	["through", "What it has been through"],
	["knows", "What it knows, and from whom"],
]
## What the household has learned from others (sim.knowledge), in plain words.
const KNOWLEDGE_TEXT := {"curing": "Smoke-curing meat", "improved_stove": "The improved stove"}
const ASKED := ["food_short", "firewood_short", "hay_short"]


static func T(sim) -> Dictionary:
	return (sim.Township.T(sim) as Dictionary).get("valley_so_far", {})


static func read(sim) -> Array:
	var out: Array = []
	if sim.household == null or sim.clock == null:
		return out
	for k in KINDS:
		var lines: Array = []
		match str(k[0]):
			"began":
				lines = _began(sim)
			"decides":
				lines = _decides(sim)
			"treats":
				lines = _treats(sim)
			"lives":
				lines = _lives(sim)
			"common":
				lines = _common(sim)
			"through":
				lines = _through(sim)
			"knows":
				lines = _knows(sim)
		# The marks the household has left on its paths (step 55: director.gd), each under the kind it belongs to.
		var mk: Array = (sim.director.get("marks", []) as Array).filter(func(m): return str(m.get("kind", "")) == str(k[0]))
		if not mk.is_empty():
			for m in mk:
				lines.append(_line(str(m["date"]), str(m["text"])))
			lines = _in_order(lines)
		out.append({"id": str(k[0]), "title": str(k[1]), "lines": lines})
	return out


## A few words for the tile: since when, how many households, and how it decides.
static func summary(sim) -> String:
	if sim.household == null or sim.clock == null:
		return ""
	var n := households(sim).size()
	var t := "since %d · %d household%s" % [_year_of(_first_arrival(sim)), n, "" if n == 1 else "s"]
	var r := rule(sim)
	if str(r["way"]) != "":
		t += " · %s" % str(r["word"])
	return t


# --- The households ---------------------------------------------------------------------------------------------

## The households living in the valley now: the player's (if anyone in it lives) and the neighbours'.
static func households(sim) -> Array:
	var out: Array = []
	if not sim.household.living().is_empty():
		out.append({"id": str(sim.household.id), "plural": sim.household.plural(), "arrived": _first_arrival(sim), "ours": true})
	for n in families(sim):
		out.append({"id": str(n["id"]), "plural": Settlers.plural(n), "arrived": str(n.get("arrived", "")), "ours": false})
	return out


## The neighbour families here now (not the ones who left, nor a household that died out).
static func families(sim) -> Array:
	return sim.neighbors.filter(func(n): return not n.has("left") and str(n.get("kind", "")) != "gone" and not Settlers.living(n).is_empty())


static func _first_arrival(sim) -> String:
	if not sim.founding.is_empty():
		return str(sim.founding[0].get("arrived", ""))
	# A household that died out was the first (step 51): its record says when it came.
	for n in sim.neighbors:
		if str(n.get("kind", "")) == "gone" and str(n.get("arrived", "")) != "":
			return str(n["arrived"])
	return sim.Property._hales_arrived(sim)


static func _first_family(sim) -> String:
	if not sim.founding.is_empty():
		return _plural_of(str(sim.founding[0].get("family_name", "")))
	for n in sim.neighbors:
		if str(n.get("kind", "")) == "gone":
			return Settlers.plural(n)
	return sim.household.plural()


static func _plural_of(family_name: String) -> String:
	if family_name.ends_with("s") or family_name.ends_with("x") or family_name.ends_with("z") or family_name.ends_with("ch") or family_name.ends_with("sh"):
		return family_name + "es"
	return family_name + "s"


static func _who(sim, id_or_name: String) -> String:
	if id_or_name == str(sim.household.id) or id_or_name == "hales":
		return "the %s" % sim.household.plural()
	var n: Dictionary = Settlers.find(sim, id_or_name)
	return ("the %s" % Settlers.plural(n)) if not n.is_empty() else id_or_name


# --- Dates ------------------------------------------------------------------------------------------------------

## "10 May 1825" as a day number, to put lines in order; "August 1826" counts as its first day, and "1827" or
## "1826–27" as the first day of the (first) year. 0 if it isn't a date.
static func day_no(date_text: String) -> int:
	var p := date_text.split(" ")
	if p.size() == 3:
		var m := Clock.MONTH_NAMES.find(p[1]) + 1
		if m > 0 and p[0].is_valid_int() and p[2].is_valid_int():
			return Clock.julian_day_number(int(p[2]), m, int(p[0]))
	elif p.size() == 2:
		var m2 := Clock.MONTH_NAMES.find(p[0]) + 1
		if m2 > 0 and p[1].is_valid_int():
			return Clock.julian_day_number(int(p[1]), m2, 1)
	elif p.size() == 1 and date_text.substr(0, 4).is_valid_int() and date_text.length() >= 4:
		return Clock.julian_day_number(int(date_text.substr(0, 4)), 1, 1)
	return 0


static func _year_of(date_text: String) -> int:
	var p := date_text.split(" ")
	return int(p[p.size() - 1]) if not p.is_empty() and p[p.size() - 1].is_valid_int() else 0


static func _line(date: String, text: String) -> Dictionary:
	return {"date": date, "text": text}


static func _in_order(lines: Array) -> Array:
	var dated: Array = lines.filter(func(l): return day_no(str(l["date"])) > 0)
	var rest: Array = lines.filter(func(l): return day_no(str(l["date"])) <= 0)
	dated.sort_custom(func(a, b): return day_no(str(a["date"])) < day_no(str(b["date"])))
	return dated + rest


## "the Pratts", "the Pratts and the Ashbys", "the Pratts, the Ashbys and the Whitcombs".
static func _and(names: Array) -> String:
	if names.is_empty():
		return ""
	if names.size() == 1:
		return str(names[0])
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[names.size() - 1])


static func _times(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%d times" % n)


# --- How it began -----------------------------------------------------------------------------------------------

static func _began(sim) -> Array:
	var lines: Array = []
	lines.append(_line(_first_arrival(sim), "The %s settled beside the creek: the valley's first household." % _first_family(sim)))
	for ag in sim.agreements:
		var parties := _and(ag.get("parties", []))
		if str((ag.get("rule", {}) as Dictionary).get("kind", "")) == "public_ways_to_water":
			lines.append(_line(str(ag.get("date", "")), "The first agreement, between %s: every claim staked after it leaves a public way to the water, and keeps to one side of the creek." % parties))
		else:
			lines.append(_line(str(ag.get("date", "")), "%s, agreed between %s." % [str(ag.get("title", "An agreement")), parties]))
	if sim.founding.size() > 1:
		var fs: Array = sim.founding.map(func(f): return "the %s (%s)" % [_plural_of(str(f.get("family_name", ""))), str(f.get("arrived", ""))])
		lines.append(_line(str(sim.founding[0].get("recorded", "")), "The founding households, whose claims stand as they staked them: %s." % _and(fs)))
	for n in sim.neighbors:
		if str(n.get("kind", "")) == "gone":
			continue
		if not sim.Property.is_founding(sim, str(n["id"])) and day_no(str(n.get("arrived", ""))) > 0 and _third(sim, n):
			lines.append(_line(str(n["arrived"]), "The %s came: the first family to settle under the first agreement." % Settlers.plural(n)))
	var hs := households(sim)
	if hs.size() > 1:
		var newest: Dictionary = hs[0]
		for h in hs:
			if day_no(str(h["arrived"])) > day_no(str(newest["arrived"])):
				newest = h
		lines.append(_line("", "%d households in the valley now; the newest, the %s, came on %s." % [hs.size(), str(newest["plural"]), str(newest["arrived"])]))
	return _in_order(lines)


## The first family to come after the first agreement was made.
static func _third(sim, n: Dictionary) -> bool:
	if sim.agreements.is_empty():
		return false
	var made := int(sim.agreements[0].get("date_no", 0))
	if int(n.get("arrived_no", 0)) <= made:
		return false
	for o in sim.neighbors:
		if o != n and str(o.get("kind", "")) != "gone" and int(o.get("arrived_no", 0)) > made and int(o.get("arrived_no", 0)) < int(n.get("arrived_no", 0)):
			return false
	return true


# --- How it decides ---------------------------------------------------------------------------------------------

## The valley's common matters so far, and how each was settled: [{"what", "date", "text", "way"}] with way
## "together" (with the other families), "apart" (each to its own, or left to others) or "" (neither).
static func matters(sim) -> Array:
	var out: Array = []
	var us: String = sim.household.plural()
	var r: Dictionary = sim.Roads.trail(sim)
	if not r.is_empty():
		var when := str(r.get("proposed", r.get("built", "")))
		if str(r.get("status", "")) == "deferred":
			out.append({"what": "the trail", "date": when, "way": "apart", "text": "A wagon trail was proposed, and the %s put it off." % us})
		else:
			match str(r.get("share", "")):
				"together":
					out.append({"what": "the trail", "date": when, "way": "together", "text": "The valley trail: the families agreed to cut it together."})
				"ourselves":
					out.append({"what": "the trail", "date": when, "way": "", "text": "The valley trail: the %s cut it themselves." % us})
				"neighbors":
					out.append({"what": "the trail", "date": when, "way": "apart", "text": "The valley trail: the %s left it to the neighbors to cut." % us})
	var irr: Dictionary = sim.township.get("irrigation", {})
	match str(irr.get("choice", "")):
		"shared":
			out.append({"what": "the ditch", "date": str(irr.get("talked", "")), "way": "together", "text": "Water for the gardens: the families agreed to plan one ditch off the creek, shared, along the back of the lots."})
		"each":
			out.append({"what": "the ditch", "date": str(irr.get("talked", "")), "way": "apart", "text": "Water for the gardens: the families agreed each would see to its own."})
	if sim.township.has("planned"):
		var led := str(sim.township.get("led_by", ""))
		var lots: int = (sim.township.get("lots", []) as Array).filter(func(l): return str(l.get("tier", "")) != "school").size()
		out.append({"what": "the township", "date": str(sim.township["planned"]), "way": "together" if led == "families" else "",
			"text": "The township was laid out by %s, every family in the valley there: %d lots and a school site, for the families coming." % [str(sim.township.get("led_by_text", sim.Township.LEAD_TEXT.get(led, led))), lots]})
	if str(sim.pasture.get("status", "")) == "agreed":
		var by := str(sim.pasture.get("proposed_by", ""))
		var hales := str(sim.pasture.get("hales", ""))
		var text := "The high ground was set aside as common summer pasture%s." % ((", on %s's proposal" % by) if by != "" else "")
		if hales == "up":
			text += " The %s put their cattle up with the herd." % us
		elif hales == "home":
			text += " The %s kept their own cattle at home." % us
		out.append({"what": "the summer pasture", "date": str(sim.pasture.get("since", "")), "way": "together" if hales == "up" else ("apart" if hales == "home" else ""), "text": text})
	if not sim.school.is_empty() and str(sim.school.get("completed", "")) != "":
		var hands: int = (sim.school.get("builders", []) as Array).size()
		out.append({"what": "the schoolroom", "date": str(sim.school["completed"]), "way": "together",
			"text": "The schoolroom was raised by the families together%s." % ((": %d pairs of hands" % hands) if hands > 1 else "")})
	var meadows: Dictionary = sim.Meadows.matter(sim)  # whose the meadows below are, and who settled it (step 63)
	if not meadows.is_empty():
		out.append(meadows)
	return out


## How the valley decides, read from its record: {"way", "word", "text", "authoritarian", "together", "apart",
## "open", "hard", "kept"}.
##
## The test for "authoritarian" (the owner's word, 24 Dec), put to him with this step: the household has the say,
## and would take the valley's next decision alone, when of the answers it has given to whoever asked something of
## it (Simulation.dealings: the tally the children have watched since step 20, kept for the valley) the hard ones
## (refused, or hard advantage taken) outnumber the open ones (shared, or traded fairly), and there are at least
## min_hard_turns hard ones (data/rules/town.json, valley_so_far). What it kept for itself counts neither way.
## Otherwise the valley's common matters are settled together or apart, as most of them have been so far.
static func rule(sim) -> Dictionary:
	var ms := matters(sim)
	var together: Array = ms.filter(func(m): return str(m["way"]) == "together").map(func(m): return str(m["what"]))
	var apart: Array = ms.filter(func(m): return str(m["way"]) == "apart").map(func(m): return str(m["what"]))
	var dl: Dictionary = sim.dealings
	var open := int(dl.get("shared", 0)) + int(dl.get("traded", 0))
	var hard := int(dl.get("refused", 0)) + int(dl.get("exploited", 0))
	var us: String = sim.household.plural()
	var out := {"together": together, "apart": apart, "open": open, "hard": hard, "kept": int(dl.get("kept", 0)), "authoritarian": false, "way": "", "word": "", "text": ""}
	if hard >= int(T(sim).get("min_hard_turns", 3)) and hard > open:
		out["authoritarian"] = true
		out["way"] = "alone"
		out["word"] = "the %s' say" % us
		out["text"] = "The %s go their own way, and have the say here. Of what has been asked of them they refused, or set hard terms, %s, and gave or traded fairly %s. Nobody expects to be asked." % [
			us, _times(hard), _times(open) if open > 0 else "never"]
	elif not together.is_empty() and together.size() > apart.size():
		out["way"] = "together"
		out["word"] = "decides together"
		out["text"] = "So far the valley settles its common matters together: %s. The families would expect a say in the next one." % _and(together)
	elif not apart.is_empty():
		out["way"] = "apart"
		out["word"] = "each to its own"
		out["text"] = "So far each family sees to its own: %s. Nothing binds the valley yet but the first agreement." % _and(apart)
	return out


static func _decides(sim) -> Array:
	var lines: Array = []
	for m in matters(sim):
		lines.append(_line(str(m["date"]), str(m["text"])))
	lines = _in_order(lines)
	var r := rule(sim)
	if str(r["text"]) != "":
		lines.append({"date": "", "text": str(r["text"]), "reading": true})
	elif sim.neighbors.is_empty():
		lines.append(_line("", "One household: nothing has had to be settled with anyone yet."))
	else:
		lines.append(_line("", "Nothing has yet been settled between the households but the first agreement."))
	return lines


# --- How it treats people ---------------------------------------------------------------------------------------

static func _treats(sim) -> Array:
	var lines: Array = []
	var us: String = sim.household.plural()
	# Asked for food, firewood or hay: what was answered.
	var given := 0
	var lent := 0
	var refused := 0
	var first := ""
	var last := ""
	for r in sim.requests:
		if not str(r.get("kind", "")) in ASKED:
			continue
		match str(r.get("status", "")):
			"give":
				given += 1
			"lend", "work":
				lent += 1
			"decline":
				refused += 1
			_:
				continue
		if first == "":
			first = str(r.get("date", ""))
		last = str(r.get("date", ""))
	if given + lent + refused > 0:
		var parts: Array = []
		if given > 0:
			parts.append("given %s" % _times(given))
		if lent > 0:
			parts.append("lent or traded for work %s" % _times(lent))
		if refused > 0:
			parts.append("refused %s" % _times(refused))
		lines.append(_line(_span(first, last), "Families short of food, firewood or hay have come to the %s %s: %s." % [us, _times(given + lent + refused), _and(parts)]))
	# Raisings.
	var went := 0
	var paid := 0
	var stayed := 0
	for r in sim.requests:
		if str(r.get("kind", "")) != "raising_help":
			continue
		match str(r.get("status", "")):
			"give":
				went += 1
			"trade":
				paid += 1
			"decline":
				stayed += 1
	if went + paid + stayed > 0:
		var parts2: Array = []
		if went > 0:
			parts2.append("went to %d asking nothing" % went)
		if paid > 0:
			parts2.append("%s %d for work in return" % ["to" if went > 0 else "went to", paid])
		if stayed > 0:
			parts2.append("stayed away from %d" % stayed)
		lines.append(_line("", "Raisings: the %s %s." % [us, _and(parts2)]))
	# The old cabin, and who has had it on what terms.
	for l in sim.leases:
		if str(l.get("tenant", "")) == sim.Drover.ID:
			continue  # (Clark Beddows come back: told below, with the lot he was found)
		lines.append(_line(str(l.get("from", "")), "%s had the %s %s." % [_cap(str(l.get("tenant_name", ""))), str(l.get("building_name", "old cabin")).to_lower(),
			str(sim.Property.terms_text(sim, l.get("terms", {}))).replace("of their work", "of work")]))
	for r in sim.requests:
		if str(r.get("kind", "")) == "lease_lodging" and str(r.get("status", "")) in ["decline", "hard", "elsewhere"]:
			var n: Dictionary = Settlers.find(sim, str(r.get("from", "")))
			var fam := ("The %s" % Settlers.plural(n)) if not n.is_empty() else "A family"
			var how := {"decline": "were turned away from the old cabin with winter coming", "hard": "were offered the old cabin on hard terms, and would not take them",
				"elsewhere": "were sent to another family's empty cabin"}.get(str(r["status"]), "") as String
			lines.append(_line(str(r.get("answered", r.get("date", ""))), "%s %s." % [fam, how]))
	# Strangers at the door.
	var put_up := 0
	var turned := 0
	var traded := 0
	for v in sim.visits:
		match str(v.get("status", "")):
			"stayed the night", "fed", "staying", "gone", "taught":
				put_up += 1
			"turned away", "sent on":
				turned += 1
			"traded":
				traded += 1
	if put_up + turned + traded > 0:
		var parts3: Array = []
		if put_up > 0:
			parts3.append("%d fed or given a bed" % put_up)
		if traded > 0:
			parts3.append("%d traded with" % traded)
		if turned > 0:
			parts3.append("%d sent on" % turned)
		lines.append(_line("", "Strangers at the door: %s." % _and(parts3)))
	# The merchant's spot, and the drover's.
	var t: Dictionary = sim.Trader.trader(sim)
	if not t.is_empty() and str(t.get("terms", "")) != "":
		var with := str(t.get("terms_with", "Hales"))
		var how2 := {"free": "was given his spot on the road freely", "coin": "paid the %s in coin for his spot on the road" % with, "goods": "paid the %s half a barrel of flour for his spot on the road" % with,
			"share": "pays the %s a tenth of his takings for his spot on the road" % with, "refuse": "was refused a spot by the %s, and built farther up the road" % with}.get(str(t["terms"]), "") as String
		if how2 != "":
			lines.append(_line(str(t.get("arrived", "")), "Jonas Reed, the merchant, %s." % how2))
	for r in sim.requests:
		if str(r.get("kind", "")) == "clark_returns" and str(r.get("status", "")) in ["lodge", "lot", "pass"]:
			var how3 := {"lodge": "came back to settle, and was found a lot, and a roof in the old cabin while he builds", "lot": "came back to settle, and was found a lot",
				"pass": "came back to settle, and was told there was no room"}.get(str(r["status"]), "") as String
			lines.append(_line(str(r.get("answered", r.get("date", ""))), "Clark Beddows, the drover, %s." % how3))
	lines = _in_order(lines)
	# What the families think, in the words their regard is given.
	var by_label := {}
	var order: Array = []
	for pair in sim.Exchange.R(sim, "regard_labels", []):
		order.append(str(pair[1]))
	for n in families(sim):
		var label := str(_regard_word(sim, n))
		if not by_label.has(label):
			by_label[label] = []
		(by_label[label] as Array).append("the %s" % Settlers.plural(n))
	var thinks: Array = []
	for label in order:
		var key := str(label).replace("the Hales", "the %s" % us)
		if by_label.has(key):
			thinks.append("%s: %s" % [_cap(key), _and(by_label[key])])
	if not thinks.is_empty():
		lines.append(_line("", "What the families think of the %s. %s." % [us, ". ".join(PackedStringArray(thinks))]))
	# Every answer the household has given, counted (Simulation.dealings): what the reading of how the valley decides
	# goes by. And the eldest child who has watched it, and what they make of it (the tally on each child, step 20).
	var dl: Dictionary = sim.dealings
	var n_all := 0
	for k in ["shared", "traded", "kept", "refused", "exploited"]:
		n_all += int(dl.get(k, 0))
	if n_all > 0:
		lines.append(_line("", "What has been asked of the %s%s, and how they answered: shared %d, traded fairly %d, kept to themselves %d, refused %d, set hard terms %d." % [us,
			(" since %s" % str(dl["since"])) if str(dl.get("since", "")) != "" else "", int(dl.get("shared", 0)), int(dl.get("traded", 0)), int(dl.get("kept", 0)),
			int(dl.get("refused", 0)), int(dl.get("exploited", 0))]))
	var eldest: Dictionary = {}
	for m in sim.household.living():
		if m.has("saw") and (eldest.is_empty() or Household.age_of(m, sim.clock) > Household.age_of(eldest, sim.clock)):
			eldest = m
	if not eldest.is_empty():
		var o: String = sim.Money.outlook(eldest)
		var cut := o.rfind(". ", o.length() - 3)
		if o != "" and cut > 0:
			lines.append(_line("", "%s, %d, has watched all of it. %s" % [Household.first_name(eldest), Household.age_of(eldest, sim.clock), o.substr(cut + 2)]))
	return lines


static func _regard_word(sim, n: Dictionary) -> String:
	return sim.Exchange.regard_label(sim, n)


static func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1) if t.length() > 0 else t


## "1825", "1825–27" or "" for the first and last dates of something that happened more than once.
static func _span(first: String, last: String) -> String:
	var a := _year_of(first)
	var b := _year_of(last)
	if a <= 0:
		return ""
	if b <= a:
		return first if first == last else str(a)
	return "%d–%s" % [a, str(b).substr(2)]


# --- What it lives on -------------------------------------------------------------------------------------------

static func _lives(sim) -> Array:
	var lines: Array = []
	var us: String = sim.household.plural()
	var pu: Dictionary = sim.purse
	if int(pu.get("sales", 0)) > 0:
		var months: Array = (pu.get("month", {}) as Dictionary).keys()
		months.sort()
		var since := ""
		if not months.is_empty():
			var ym := str(months[0]).split("-")
			if ym.size() == 2:
				since = "%s %s" % [Clock.MONTH_NAMES[clampi(int(ym[1]), 1, 12) - 1], ym[0]]
		lines.append(_line(since, "Hay for coin: the %s have sold %s of hay to travellers on the road, in %d sales, for %s." % [us, sim.tok("kg", float(pu.get("sold_kg", 0.0))), int(pu["sales"]), sim.Money.dollars(int(pu.get("earned", 0)))]))
	var tr: Dictionary = sim.Roads.trail(sim)
	if not tr.is_empty() and str(tr.get("status", "")) == "complete":
		var cities: Dictionary = _cities(sim)
		lines.append(_line(str(tr.get("built", "")), "A place on a through road: the trail is one stretch of the road between %s and %s, and %d have passed since it was cut." % [
			str(cities.get("down", "Haldane")), str(cities.get("up", "Carrow")), int(tr.get("passed_total", 0))]))
	var t: Dictionary = sim.Trader.trader(sim)
	if not t.is_empty() and not t.has("left"):
		var where := "store" if sim.Trader.has_store(sim) else "trading post"
		# (Read as it stands: Trader.book() would write an empty book into a record that has none.)
		var owing: Array = sim.neighbors.filter(func(o): return not o.has("left") and int((o.get("book", {}) as Dictionary).get("owed", o.get("store_debt", 0))) > 0)
		var text := "Jonas Reed keeps a %s on the road: flour, salt and tools from %s for coin." % [where, str(_cities(sim).get("down", "Haldane"))]
		if not owing.is_empty():
			text += " %d famil%s owe on his book, to settle at harvest." % [owing.size(), "y" if owing.size() == 1 else "ies"]
		lines.append(_line(str(t.get("arrived", "")), text))
	var head: int = sim.living_animals("cow").size()
	var keepers := 1 if head > 0 else 0
	for n in families(sim):
		var h: int = sim.Cattle.herd(n).size()
		head += h
		if h > 0:
			keepers += 1
	if keepers >= 2:
		lines.append(_line("", "Cattle: %d head in the valley, kept by %d households." % [head, keepers]))
	var made := 0.0
	for h in households(sim):
		made += float(sim.Grass.made(sim, str(h["id"])))
	var below: float = sim.Meadows.cut_kg(sim)  # and in the meadows below it (step 63)
	if made >= 100.0 or below >= 100.0:
		lines.append(_line(str(sim.clock.year), "Wild hay mown in the valley this year: %s%s." % [sim.tok("kg", snappedf(made, 10.0)),
			(", and %s in the meadows below" % sim.tok("kg", snappedf(below, 10.0))) if below >= 100.0 else ""]))
	var trades: Array = []
	for n in families(sim):
		var tw := str(n.get("trade", ""))
		if str(n.get("kind", "")) == "trader":
			tw = "merchant"
		if tw != "" and not trades.has(tw):
			trades.append(tw)
	if not trades.is_empty():
		lines.append(_line("", "Trades among the families: %s." % _and(trades.map(func(x): return _a(str(x))))))
	return _in_order(lines)


## The towns at the road's two ends (placeholder names: data/rules/roads.json).
static func _cities(sim) -> Dictionary:
	return ((sim.Roads.data() as Dictionary).get("traffic", {}) as Dictionary).get("cities", {})


static func _a(word: String) -> String:
	return ("an " if word.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a ") + word


# --- What it holds in common ------------------------------------------------------------------------------------

static func _common(sim) -> Array:
	var lines: Array = []
	for ag in sim.agreements:
		var rule_d: Dictionary = ag.get("rule", {})
		if str(rule_d.get("kind", "")) == "public_ways_to_water":
			var after: int = sim.claims.filter(func(c): return not bool(c.get("held_since_founding", false)) and str(c.get("status", "")) != "abandoned").size()
			lines.append(_line(str(ag.get("date", "")), "The ways to the water: a public way, %s wide, between the claims staked since the first agreement%s." % [
				sim.tok("m", float(rule_d.get("width_m", 10.0))), (" (%d so far)" % after) if after > 0 else ""]))
	var tr: Dictionary = sim.Roads.trail(sim)
	if not tr.is_empty() and str(tr.get("status", "")) == "complete":
		var mended: int = (tr.get("upkeep_log", []) as Array).size()
		var text: String = "The valley trail, %s long" % sim.tok("m", float(tr.get("length_m", 0.0)))
		text += (", mended %s by the families between them." % _times(mended)) if mended > 0 else ", kept up by the families between them."
		lines.append(_line(str(tr.get("built", "")), text))
	if str(sim.pasture.get("status", "")) == "agreed":
		var season: Dictionary = sim.pasture.get("season", {})
		var text2: String = "The summer pasture: %s of %s, common to the households with cattle." % [sim.tok("land", float(sim.pasture.get("m2", 0.0))), str(sim.pasture.get("where", "the high ground"))]
		if bool(season.get("up", false)):
			text2 += " %d head are up this summer." % int(season.get("head", 0))
		lines.append(_line(str(sim.pasture.get("since", "")), text2))
	if sim.township.has("planned"):
		var site: Array = (sim.township.get("lots", []) as Array).filter(func(l): return str(l.get("tier", "")) == "school")
		if not site.is_empty():
			lines.append(_line(str(sim.township["planned"]), "A site kept for a school on the township plan: the valley's, not anyone's."))
	if not sim.school.is_empty() and str(sim.school.get("completed", "")) != "":
		lines.append(_line(str(sim.school["completed"]), "The schoolroom, where school keeps from November to March."))
	if str((sim.township.get("irrigation", {}) as Dictionary).get("choice", "")) == "shared":
		lines.append(_line(str(sim.township["irrigation"].get("talked", "")), "A shared ditch, planned and not yet dug."))
	var common_meadows: Dictionary = sim.Meadows.common_line(sim)  # the meadows below, where they are held in common (step 63)
	if not common_meadows.is_empty():
		lines.append(_line(str(common_meadows["date"]), str(common_meadows["text"])))
	return _in_order(lines)


# --- What it has been through -----------------------------------------------------------------------------------

static func _through(sim) -> Array:
	var lines: Array = []
	if not sim.flood_history.is_empty():
		var top: Dictionary = sim.flood_history[0]
		for f in sim.flood_history:
			if float(f.get("stage", 0.0)) > float(top.get("stage", 0.0)):
				top = f
		var n: int = sim.flood_history.size()
		lines.append(_line(str(top.get("date", "")), "%s on record since %d; the highest on this day, the creek %s deep." % [
			"One flood" if n == 1 else "%d floods" % n, _year_of(str(sim.flood_history[0].get("date", ""))), sim.tok("ft", float(top.get("stage", 0.0)))]))
	# Sickness in the household, from its people's own histories.
	var ill := {}
	var ill_first := ""
	var ill_last := ""
	for m in sim.household.members:
		for h in m.get("history", []):
			var e := str(h.get("event", ""))
			if not e.begins_with("Fell ill"):
				continue
			# "Fell ill with the flux", "Fell ill with the canker rash" (step 60), "Fell ill (hunger)".
			var what := e.trim_prefix("Fell ill with ") if e.begins_with("Fell ill with ") else e.trim_prefix("Fell ill (").trim_suffix(")")
			ill[what] = int(ill.get(what, 0)) + 1
			if ill_first == "":
				ill_first = str(h.get("date", ""))
			ill_last = str(h.get("date", ""))
	if not ill.is_empty():
		var parts: Array = []
		for what in ill:
			parts.append("%s %s" % [str(what), _times(int(ill[what]))])
		lines.append(_line(_span(ill_first, ill_last), "Sickness among the %s: %s." % [sim.household.plural(), _and(parts)]))
	# The dead, wherever they lived.
	var deaths := 0
	for group in [[sim.household.members, sim.household.plural()]] + sim.neighbors.map(func(n): return [n.get("members", []), Settlers.plural(n)]):
		for m in group[0]:
			if Household.is_alive(m) or not m.has("died") or (m["died"] as Dictionary).is_empty():
				continue
			var d: Dictionary = m["died"]
			deaths += 1
			lines.append(_line(Clock.format_date(int(d.get("year", 0)), int(d.get("month", 1)), int(d.get("day", 1))), "%s died %s, aged %d." % [
				str(m.get("name", "")), str(sim.death_text(str(d.get("cause", "")))), Household.age_of(m, sim.clock)]))
	var gone := 0
	for n in sim.neighbors:
		if str(n.get("kind", "")) == "gone":
			lines.append(_line("", "The %s household died out. Its place stands as it was left." % str(n.get("family_name", ""))))
		elif n.has("died_out"):
			gone += 1  # (a neighbour family the last of whom died: step 59)
			lines.append(_line(str(n["left"]), "The last of the %s died. Their place stands as it was left." % Settlers.plural(n)))
		elif n.has("left"):
			gone += 1
			var why := str(n.get("left_why", ""))
			lines.append(_line(str(n["left"]), "The %s left the valley%s." % [Settlers.plural(n), (": " + why.substr(0, 1).to_lower() + why.substr(1)) if why != "" else ""]))
	lines = _in_order(lines)
	if deaths == 0 and gone == 0 and not sim.neighbors.is_empty():
		lines.append(_line("", "Nobody has died here, and no family has left."))
	return lines


# --- What it knows, and from whom -------------------------------------------------------------------------------

static func _knows(sim) -> Array:
	var lines: Array = []
	var us: String = sim.household.plural()
	for k in sim.knowledge:
		var e: Dictionary = sim.knowledge[k]
		lines.append(_line(str(e.get("date", "")), "%s: the %s had it from %s." % [str(KNOWLEDGE_TEXT.get(str(k), str(k).capitalize().replace("_", " "))), us, _who(sim, str(e.get("from", "")))]))
	# What the valley knows of the country round it (step 62): each place, the day it was first heard of, seen or
	# measured. (What everybody knew from the first, coming up the valley, is not news.)
	for s in sim.Finding.all(sim):
		var st: Dictionary = (sim.country_known.get("sites", {}) as Dictionary).get(str(s["id"]), {})
		if st.is_empty() or s.has("known_from_the_first") and not st.has("seen"):
			continue
		if st.has("measured"):
			lines.append(_line(str(st["measured"].get("date", "")), "%s was measured by %s." % [_cap(str(s["name"])), str(st["measured"].get("by", ""))]))
		if st.has("seen"):
			lines.append(_line(str(st["seen"].get("date", "")), "%s, %s: first seen by %s, %s." % [_cap(str(s["name"])), str(s.get("where", "")), str(st["seen"].get("by", "")), str(st["seen"].get("how", ""))]))
		elif st.has("heard"):
			lines.append(_line(str(st["heard"].get("date", "")), "Word of the country, from %s: %s. Nobody from the valley has seen it." % [str(st["heard"].get("by", "")), str(s.get("rumour", ""))]))
	lines = _in_order(lines)
	# What the families have learned here, and how.
	var hard := 0
	var from_us := 0
	var from_each := 0
	var first := ""
	var last := ""
	var total := 0
	for n in families(sim):
		for key in n.get("lessons", {}):
			var l: Dictionary = n["lessons"][key]
			var src := str(l.get("from", ""))
			total += 1
			if src.contains("the %s'" % us) or src.contains("the %s" % us):
				from_us += 1
			elif src.begins_with("shown by") or src.contains("saw at"):
				from_each += 1
			else:
				hard += 1
			if first == "" or day_no(str(l.get("date", ""))) < day_no(first):
				first = str(l.get("date", ""))
			if last == "" or day_no(str(l.get("date", ""))) > day_no(last):
				last = str(l.get("date", ""))
	if total > 0:
		var parts: Array = []
		if from_us > 0:
			parts.append("%d from what they saw at the %s'" % [from_us, us])
		if from_each > 0:
			parts.append("%d from each other" % from_each)
		if hard > 0:
			parts.append("%d the hard way, from going short" % hard)
		lines.append(_line(_span(first, last), "The families have learned %d thing%s here: %s." % [total, "" if total == 1 else "s", _and(parts)]))
	# What newcomers brought with them and others have since picked up.
	var brought := {}
	for n in families(sim):
		for b in n.get("brings", []):
			if not brought.has(str(b)):
				brought[str(b)] = "the %s" % Settlers.plural(n)
	var shown: Array = []
	for b in brought:
		var what := str(sim.Learning.LESSON_TEXT.get(str(b), ""))
		if what != "":
			shown.append("how to %s (%s)" % [what.get_slice(",", 0), str(brought[b])])
	if not shown.is_empty():
		lines.append(_line("", "Brought into the valley by those who came: %s." % _and(shown.slice(0, 4))))
	if not sim.school.is_empty() and str(sim.school.get("completed", "")) != "":
		lines.append(_line(str(sim.school["completed"]), "The valley's children are taught their letters and figures in winter."))
	return _in_order(lines)
