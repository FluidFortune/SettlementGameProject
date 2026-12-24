extends RefCounted
## The director (step 55). Owner, 24 Dec 2026: "Something that actually handles how the game progresses."
##
## Which opening comes forward next, and when. An opening is a path offered to the household (openings.gd): it has a
## rule for when it can open, a question with a few answers, and what each answer leaves. Once a game week the
## director gathers the openings whose rules are met, weighs them (need, how the valley reads, what hasn't been seen
## lately) and sets the first to come forward a few days on. It paces them: one at a time, weeks apart, a handful in
## a year, nothing new in the dead of winter or just after a death.
##
## It is rules, so a game plays the same every time and the checks can say what happens. A language model may advise
## it from outside the simulation (advise()): only among the openings of that look, and only before the opening has
## come forward. The advice is written into the log like a player's answer, so a saved game replays from the save and
## never asks the model again.
##
## Kept with the save (sim.director): the log of its looks; the household's marks (each choice on a path: the road
## the family took); the arrangements the household is bound to. The valley's chronicle (sim.chronicle) keeps the few
## lines a year that should never fall off the end of the journal.

const Settlers = preload("res://scripts/simulation/settlers.gd")
const Household = preload("res://scripts/simulation/household.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const Openings = preload("res://scripts/simulation/openings.gd")

const LOG_KEEP := 80
const CHRONICLE_KEEP := 400
const WORDS_MAX := 420
const WHY_MAX := 200


static func R(sim) -> Dictionary:
	return (sim.Township.T(sim) as Dictionary).get("director", {})


static func P(sim) -> Dictionary:
	return R(sim).get("pacing", {})


## An opening's numbers (town.json, director.openings).
static func O(sim, id: String) -> Dictionary:
	return (R(sim).get("openings", {}) as Dictionary).get(id, {})


static func today(sim) -> int:
	return sim.Exchange.today(sim)


## The saved record, made the first time the director looks; whatever a record lacks (an older save's) is filled in.
static func rec(sim) -> Dictionary:
	var d: Dictionary = sim.director
	if not d.has("since"):
		d["since"] = sim.clock.date_text()
		d["since_day"] = today(sim)
	for k in ["looks", "last_look", "last_raised"]:
		if not d.has(k):
			d[k] = 0
	for k in ["raised", "seen", "next"]:
		if not d.has(k):
			d[k] = {}
	for k in ["log", "marks", "arrangements"]:
		if not d.has(k):
			d[k] = []
	return d


static func marks(sim) -> Array:
	return sim.director.get("marks", [])


static func arrangements(sim) -> Array:
	return sim.director.get("arrangements", [])


static func has_mark(sim, opening: String, choice := "") -> bool:
	return marks(sim).any(func(m): return str(m["opening"]) == opening and (choice == "" or str(m["choice"]) == choice))


## After a load: JSON gives every number back as a float, and a saved game has to play on exactly as the one that
## was never saved (the long run's round trips compare them), so the whole numbers are made whole again.
const WHOLE := ["since_day", "looks", "last_look", "last_raised", "day", "due", "weeks", "week", "next_day", "arranged",
	"covers", "parties", "turned", "cents", "month_covers", "month_cents", "hold_until", "ms"]


static func loaded(sim) -> void:
	_whole(sim.director)
	for k in ["raised", "seen"]:
		var d: Dictionary = sim.director.get(k, {})
		for id in d:
			d[id] = int(d[id])
	for c in sim.chronicle:
		_whole(c)


static func _whole(v) -> void:
	if v is Dictionary:
		for k in v:
			if v[k] is float and WHOLE.has(str(k)):
				v[k] = int(v[k])
			elif v[k] is Dictionary or v[k] is Array:
				_whole(v[k])
	elif v is Array:
		for x in v:
			_whole(x)


# --- Each dawn ------------------------------------------------------------------------------

static func day_start(sim) -> void:
	if sim.household.living().is_empty() or not bool(R(sim).get("on", true)):
		return
	var d := rec(sim)
	var t := today(sim)
	_arrangements_day(sim, t)
	var nx: Dictionary = d["next"]
	if not nx.is_empty():
		# Due, and not held for an answer from outside (hold(): a few days at most).
		if t >= int(nx["due"]) and t >= int(nx.get("hold_until", 0)):
			_raise(sim, nx)
		return
	if _pending(sim) or t - int(d["last_look"]) < int(P(sim).get("look_every_days", 7)):
		return
	d["last_look"] = t
	if not may_raise(sim):
		return
	var open := candidates(sim)
	if open.is_empty():
		return
	d["looks"] = int(d["looks"]) + 1
	var first: Dictionary = open[0]
	var entry := {"id": "look_%03d" % int(d["looks"]), "date": sim.clock.date_text(), "day": t, "open": open, "rules_pick": str(first["id"]),
		"picked": str(first["id"]), "by": "rules", "why": str(first["why"]), "due": t + int(P(sim).get("lead_days", 3))}
	var lg: Array = d["log"]
	lg.append(entry)
	while lg.size() > LOG_KEEP:
		lg.pop_front()
	d["next"] = {"look": str(entry["id"]), "id": str(first["id"]), "due": int(entry["due"])}
	sim.director_looked.emit(entry)


static func _pending(sim) -> bool:
	return sim.requests.any(func(r): return str(r.get("kind", "")) == "opening" and str(r.get("status", "")) == "pending")


## The pacing: whether anything new may be set to come forward today.
static func may_raise(sim) -> bool:
	var p := P(sim)
	var d := rec(sim)
	var t := today(sim)
	if int(d["last_raised"]) > 0 and t - int(d["last_raised"]) < int(p.get("min_days_between", 28)):
		return false
	if int((d["raised"] as Dictionary).get(str(sim.clock.year), 0)) >= int(p.get("max_a_year", 5)):
		return false
	if sim.Traits.families(sim).size() < int(p.get("needs_families", 1)):
		return false
	var quiet := int(p.get("quiet_days_after_a_death", 30))
	for m in sim.household.members:
		var dd: Dictionary = m.get("died", {})
		if not dd.is_empty() and t - Clock.julian_day_number(int(dd.get("year", 0)), int(dd.get("month", 1)), int(dd.get("day", 1))) < quiet:
			return false
	return true


## The openings whose rules are met today, weighed, the first the one the rules would bring forward.
static func candidates(sim) -> Array:
	var d := rec(sim)
	var t := today(sim)
	var W: Dictionary = R(sim).get("weights", {})
	var way := str(sim.Traits.rule(sim).get("way", ""))
	var quiet_months: Array = P(sim).get("quiet_months", [12, 1, 2])
	var out: Array = []
	for id in Openings.ids():
		var q := O(sim, id) if not Openings.extra.has(id) else (Openings.extra[id].get("rules", {}) as Dictionary)
		var seen := int((d["seen"] as Dictionary).get(id, 0))
		if seen > 0 and t - seen < int(q.get("again_after_days", 365)):
			continue
		if quiet_months.has(float(sim.clock.month)) or quiet_months.has(sim.clock.month):
			if not bool(q.get("any_season", false)):
				continue
		if (q.get("closed_by", []) as Array).any(func(o): return has_mark(sim, str(o))):
			continue
		if not (q.get("needs_marks", []) as Array).all(func(o): return has_mark(sim, str(o))):
			continue
		var info: Dictionary = Openings.open(sim, id)
		if info.is_empty():
			continue
		var need := clampf(float(info.get("need", 0.5)), 0.0, 1.0)
		var fit := float((q.get("fit", {}) as Dictionary).get(way if way != "" else "none", 0.5))
		var fresh := 1.0 if seen == 0 else clampf(float(t - seen) / 730.0, 0.0, 1.0)
		var score := float(W.get("need", 3.0)) * need + float(W.get("fit", 1.5)) * fit + float(W.get("fresh", 1.0)) * fresh
		# Two that weigh the same: settled by the world's seed and the day, never by chance drawn from the game's own run.
		score += float(absi(hash("%s:%d:%s" % [str(sim.rng.seed), t, id])) % 1000) / 100000.0
		out.append({"id": id, "title": str(info.get("title", id)), "score": snappedf(score, 0.001), "why": str(info.get("why", ""))})
	out.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]) or (float(a["score"]) == float(b["score"]) and str(a["id"]) < str(b["id"])))
	return out


# --- Advice from outside (a language model, through the link) -----------------------------------

## The look that is waiting to come forward, for whoever would advise on it; {} when there is none.
static func waiting(sim) -> Dictionary:
	var nx: Dictionary = sim.director.get("next", {})
	if nx.is_empty():
		return {}
	for e in sim.director.get("log", []):
		if str(e["id"]) == str(nx["look"]):
			return e
	return {}


## Advice on a look: which of its openings should come forward, why, and how it might be put to the family. Taken only
## if the look is still waiting and the pick is one of the openings it found. Returns "taken", "same" (it agreed with
## the rules), "late" or "invalid"; whatever it was is written on the look, so the save says what the model did.
static func advise(sim, look_id: String, pick: String, by: String, why := "", words := "") -> String:
	var nx: Dictionary = sim.director.get("next", {})
	var entry: Dictionary = {}
	for e in sim.director.get("log", []):
		if str(e["id"]) == look_id:
			entry = e
	if entry.is_empty():
		return "late"
	var status := "taken"
	if nx.is_empty() or str(nx.get("look", "")) != look_id:
		status = "late"
	elif not (entry["open"] as Array).any(func(o): return str(o["id"]) == pick):
		status = "invalid"
	elif pick == str(entry["rules_pick"]):
		status = "same"
	if status == "late" and str((entry.get("advice", {}) as Dictionary).get("status", "")) in ["taken", "same"]:
		return status  # said again after it was taken: what was taken stays on the look
	entry["advice"] = {"by": plain(by, 60), "pick": plain(pick, 60), "status": status, "date": sim.clock.date_text()}
	if status in ["taken", "same"]:
		nx.erase("hold_until")
		nx["id"] = pick
		entry["picked"] = pick
		entry["by"] = plain(by, 60)
		if plain(why, WHY_MAX) != "":
			entry["why"] = plain(why, WHY_MAX)
		if plain(words, WORDS_MAX) != "":
			nx["said"] = plain(words, WORDS_MAX)
			nx["said_by"] = plain(by, 60)
	return status


## Whoever advises is asking about a look: the opening waits for the answer, max_hold_days past its day at most.
## Never longer: the game doesn't depend on the answer coming.
static func hold(sim, look_id: String) -> void:
	var nx: Dictionary = sim.director.get("next", {})
	if not nx.is_empty() and str(nx.get("look", "")) == look_id:
		nx["hold_until"] = int(nx["due"]) + int(P(sim).get("max_hold_days", 4))


static func release(sim, look_id: String) -> void:
	var nx: Dictionary = sim.director.get("next", {})
	if not nx.is_empty() and str(nx.get("look", "")) == look_id:
		nx.erase("hold_until")


## What there is to say about a look's advice besides the advice: how long it took, or why none came.
static func note(sim, look_id: String, by: String, ms: int, error := "") -> void:
	for e in sim.director.get("log", []):
		if str(e["id"]) == look_id:
			var adv: Dictionary = e.get("advice", {})
			if adv.is_empty():
				adv = {"by": plain(by, 60), "pick": "", "status": "none", "date": sim.clock.date_text()}
			adv["ms"] = ms
			if error != "":
				adv["error"] = plain(error, 120)
			e["advice"] = adv


## How the advice has gone, over the looks still in the log: for judging whether it helps.
static func advice_stats(sim) -> Dictionary:
	var out := {"asked": 0, "taken": 0, "same": 0, "late": 0, "invalid": 0, "none": 0, "ms": 0}
	var timed := 0
	for e in sim.director.get("log", []):
		var adv: Dictionary = e.get("advice", {})
		if adv.is_empty():
			continue
		out["asked"] = int(out["asked"]) + 1
		var st := str(adv.get("status", "none"))
		out[st] = int(out.get(st, 0)) + 1
		if int(adv.get("ms", 0)) > 0:
			out["ms"] = int(out["ms"]) + int(adv["ms"])
			timed += 1
	out["ms"] = int(out["ms"]) / maxi(timed, 1)
	return out


## Words from outside, made safe to keep and to show: one line, no markup, no longer than asked.
static func plain(text: String, limit: int) -> String:
	var t := ""
	for i in text.length():
		var c := text.unicode_at(i)
		t += " " if c < 32 or c == 127 else text[i]
	t = t.replace("[", "(").replace("]", ")").replace("{", "(").replace("}", ")").replace("<", "(").replace(">", ")")
	while t.contains("  "):
		t = t.replace("  ", " ")
	t = t.strip_edges()
	if t.length() > limit:
		t = t.substr(0, limit).strip_edges()
		var cut := maxi(t.rfind(". "), t.rfind("! "))
		t = t.substr(0, cut + 1) if cut > limit / 2 else t + "…"
	return t


# --- Coming forward, and the answer ---------------------------------------------------------

static func _raise(sim, nx: Dictionary) -> void:
	var d := rec(sim)
	var t := today(sim)
	var id := str(nx["id"])
	var entry := waiting(sim)
	d["next"] = {}
	var info: Dictionary = Openings.open(sim, id)
	if info.is_empty():
		if not entry.is_empty():
			entry["fell_away"] = sim.clock.date_text()  # what stood behind it changed in the days between
		return
	var req: Dictionary = Openings.ask(sim, id, info)
	if req.is_empty():
		return
	req["id"] = "request_%03d" % (sim.requests.size() + 1)
	req["kind"] = "opening"
	req["opening"] = id
	req["date"] = sim.clock.date_text()
	req["day"] = t
	req["status"] = "pending"
	req["look"] = str(nx.get("look", ""))
	if str(nx.get("said", "")) != "":
		req["said"] = str(nx["said"])
		req["said_by"] = str(nx.get("said_by", ""))
	d["last_raised"] = t
	var ry: Dictionary = d["raised"]
	ry[str(sim.clock.year)] = int(ry.get(str(sim.clock.year), 0)) + 1
	(d["seen"] as Dictionary)[id] = t
	if not entry.is_empty():
		entry["raised"] = sim.clock.date_text()
	sim.Exchange._ask(sim, req)


## The household's answer to an opening (Exchange.answer sends it here).
static func answer(sim, req: Dictionary, option_id: String) -> void:
	req["status"] = option_id
	req["answered"] = sim.clock.date_text()
	var res: Dictionary = Openings.answer(sim, req, option_id)
	if str(res.get("way", "")) != "":
		sim.Exchange.witness_label(sim, str(res.get("label", "the valley")), str(res["way"]), str(res.get("what", "")))
	if str(res.get("mark", "")) != "":
		mark(sim, str(req.get("opening", "")), option_id, str(res.get("kind", "treats")), str(res["mark"]))
	for e in sim.director.get("log", []):
		if str(e["id"]) == str(req.get("look", "")):
			e["answer"] = option_id
	sim.changed.emit()


# --- Marks and the chronicle ----------------------------------------------------------------

## A choice on a path, kept: the road the family took. kind is one of the valley's seven (traits.gd), which is where
## The valley so far shows it.
static func mark(sim, opening: String, choice: String, kind: String, text: String) -> void:
	(rec(sim)["marks"] as Array).append({"date": sim.clock.date_text(), "day": today(sim), "opening": opening, "choice": choice, "kind": kind, "text": text})
	chronicle(sim, "mark", text)


## A line that should never fall off the end of the journal.
static func chronicle(sim, kind: String, text: String) -> void:
	var c: Array = sim.chronicle
	c.append({"date": sim.clock.date_text(), "day": today(sim), "kind": kind, "text": text})
	while c.size() > CHRONICLE_KEEP:
		c.pop_front()


# --- Arrangements: what the household is bound to ------------------------------------------------

static func _arrangements_day(sim, t: int) -> void:
	var arr: Array = rec(sim)["arrangements"]
	var keep: Array = []
	for a in arr:
		if not Openings.arrangement_day(sim, a, t):
			keep.append(a)
	if keep.size() != arr.size():
		sim.director["arrangements"] = keep
		sim.changed.emit()


## Another household carries on (succession.gd): the marks and arrangements were the old household's.
static func household_ended(sim, estate: Dictionary) -> void:
	if sim.director.is_empty():
		return
	for a in arrangements(sim):
		Openings.end_arrangement(sim, a, "the household ended")
	if not marks(sim).is_empty():
		estate["marks"] = marks(sim).duplicate(true)
	sim.director["marks"] = []
	sim.director["arrangements"] = []
	sim.director["next"] = {}
	sim.director["seen"] = {}


# --- For the panel, and for whoever advises -------------------------------------------------------

## The director's hand, newest first: what was open, what came forward, who chose.
static func lines(sim, limit := 6) -> Array:
	var out: Array = []
	var lg: Array = sim.director.get("log", [])
	for i in range(lg.size() - 1, maxi(lg.size() - 1 - limit, -1), -1):
		var e: Dictionary = lg[i]
		var titles: Array = (e["open"] as Array).map(func(o): return str(o["title"]))
		var picked := str(e["picked"])
		var title := picked
		for o in e["open"]:
			if str(o["id"]) == picked:
				title = str(o["title"])
		var s := "%s: %s" % [str(e["date"]), title]
		if titles.size() > 1:
			s += ", of %d open (%s)" % [titles.size(), ", ".join(PackedStringArray(titles))]
		s += ". Chosen by %s" % ("the rules" if str(e["by"]) == "rules" else str(e["by"]))
		var adv: Dictionary = e.get("advice", {})
		if not adv.is_empty() and str(adv.get("status", "")) in ["late", "invalid"]:
			s += " (%s answered %s)" % [str(adv.get("by", "the model")), "too late" if str(adv["status"]) == "late" else "with something that wasn't open"]
		elif not adv.is_empty() and str(adv.get("status", "")) == "none":
			s += " (no answer from %s%s)" % [str(adv.get("by", "the model")), (": %s" % str(adv["error"])) if str(adv.get("error", "")) != "" else ""]
		s += ": %s" % str(e["why"]) if str(e.get("why", "")) != "" else ""
		if e.has("fell_away"):
			s += " It fell away before it came forward."
		elif e.has("answer"):
			s += " Answered."
		elif not e.has("raised"):
			var ymd: Array = sim.Exchange.ymd_of(int(e["due"]))
			s += " Coming forward on or after %s." % Clock.format_date(int(ymd[0]), int(ymd[1]), int(ymd[2]))
		out.append(s)
	return out
