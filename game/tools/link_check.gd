extends SceneTree
## Checks the director's link to a language model against a stand-in for Ollama (step 56).
##
## The link speaks HTTP and takes real seconds, so it isn't in run_tests.gd. Start the stand-in, then this:
##
##     python3 tools/ollama_stand_in.py --port 18434 --log /tmp/stand_in.jsonl &
##     godot --headless --path . -s res://tools/link_check.gd -- [from=pasture_1827.json] [port=18434]
##
## It plays a saved game on with the link turned on (settings.cfg is not touched), with two stand-in openings beside
## the real ones so that there is a choice, and checks: the question as Ollama wants it; a pick taken and written
## into the save; the model's words made plain and put with the question; and every way of getting no answer (slow,
## a path that wasn't offered, not JSON, nothing listening), after each of which the rules' choice comes forward.
## It ends "N passed, 0 failed". A stand-in is not a model: how a real one chooses is for the owner to try.

const Simulation = preload("res://scripts/simulation/simulation.gd")
const DirectorLink = preload("res://scripts/link/director_link.gd")

var sim: Simulation
var link: Node
var D
var passed := 0
var failed := 0
var port := 18434


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  ok   ", msg)
	else:
		failed += 1
		print("  FAIL ", msg)


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _stand_in(id: String, need: float) -> Dictionary:
	return {"rules": {"again_after_days": 1, "any_season": true, "fit": {"together": 0.5, "apart": 0.5, "alone": 0.5, "none": 0.5}},
		"open": func(_s): return {"title": "Stand-in %s" % id, "need": need, "why": "the check wants a choice (%s)" % id},
		"ask": func(_s, info): return {"from": "valley", "title": str(info["title"]), "text": "A stand-in.", "options": [{"id": "yes", "label": "Yes"}, {"id": "no", "label": "No"}]},
		"answer": func(_s, _req, _option): return {}}


## Plays hours until the test says stop; a frame between hours, so the link's request can go and come.
func _play(until: Callable, max_hours: int, real_ms_per_hour := 0) -> bool:
	for i in max_hours:
		if until.call():
			return true
		sim.step_hour()
		await process_frame
		if real_ms_per_hour > 0:
			await create_timer(real_ms_per_hour / 1000.0).timeout
	return until.call()


## Waits in real time, the game standing still.
func _wait(until: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		if until.call():
			return true
		await process_frame
	return until.call()


## The director free to look again tomorrow, whatever came before; anything it had put to the household answered.
func _again() -> void:
	for r in sim.requests:
		if str(r.get("kind", "")) == "opening" and str(r.get("status", "")) == "pending":
			sim.Exchange.answer(sim, str(r["id"]), str(r["options"][-1]["id"]))
	sim.director["next"] = {}
	sim.director["seen"] = {}
	sim.director["raised"] = {}
	sim.director["last_raised"] = 0
	sim.director["last_look"] = 0


func _last() -> Dictionary:
	var lg: Array = sim.director.get("log", [])
	return lg[-1] if not lg.is_empty() else {}


## Plays on until the director has looked again and (advised) that look has heard from the link, one way or another.
func _next_look(advised := true, real_ms_per_hour := 40) -> Dictionary:
	var looks := int(sim.director.get("looks", 0))
	await _play(func(): return int(sim.director.get("looks", 0)) > looks and (not advised or _last().has("advice")), 24 * 3, real_ms_per_hour)
	return _last() if int(sim.director.get("looks", 0)) > looks else {}


func _run() -> void:
	port = _arg("port", "18434").to_int()
	var from := _arg("from", "pasture_1827.json")
	sim = Simulation.new()
	root.add_child(sim)
	if not sim.load_game("user://" + from):
		print("no save user://", from)
		quit(1)
		return
	sim.set_speed(0)  # the hours are this check's to play
	D = sim.Director
	D.Openings.extra["alpha"] = _stand_in("alpha", 0.9)
	D.Openings.extra["beta"] = _stand_in("beta", 0.2)
	link = DirectorLink.new()
	link.sim = sim
	root.add_child(link)
	# Set here, not through set_enabled(): the owner's settings.cfg is not this check's to write.
	link.enabled = true
	link.address = "http://127.0.0.1:%d" % port
	link.model = "stand-in:4b"
	print("The director's link, against a stand-in for Ollama at ", link.address, " (", sim.clock.date_text(), ", ", from, ")")

	# The test of the link: which models are there.
	link.find_models()
	await _wait(func(): return not str(link.status).begins_with("Asking"), 6.0)
	check((link.models as Array).size() == 5 and (link.models as Array).has("stand-in:4b"), "Find models: %s" % str(link.status))

	# What is sent.
	var body: Dictionary = link.body_for([{"id": "alpha", "title": "Stand-in alpha", "why": "a reason"}, {"id": "beta", "title": "Stand-in beta", "why": "another"}])
	var brief := str(body["messages"][1]["content"])
	check(body["stream"] == false and body["format"]["properties"]["pick"]["enum"] == ["alpha", "beta"] and str(body["model"]) == "stand-in:4b",
		"the question: not streamed, the model by name, and a form whose pick is one of the paths offered")
	check(brief.contains("THE VALLEY SO FAR") and brief.contains("How it began:") and brief.contains("THE HOUSEHOLD") and brief.contains("Abel Hale, ") and brief.contains("OPEN NOW") and brief.contains("- id: beta | Stand-in beta | another"),
		"the model is told the valley so far, the household, and what is open (%d characters)" % brief.length())
	check(not brief.contains("[[") and not brief.contains("]]"), "in plain figures: no unit tokens left in it")

	# A look, and a pick that differs from the rules'.
	_again()
	var e: Dictionary = await _next_look()
	var ids: Array = (e.get("open", []) as Array).map(func(o): return str(o["id"]))
	check(ids.size() >= 2 and str(e.get("rules_pick", "")) == str(ids[0]), "the director looked: %d paths open, the rules for %s" % [ids.size(), str(e.get("rules_pick", ""))])
	check(str(e.get("advice", {}).get("status", "")) == "taken" and str(e["picked"]) == str(ids[-1]) and str(e["by"]) == "stand-in:4b" and int(e["advice"].get("ms", 0)) > 0,
		"the model's pick is taken and written on the look: %s, by %s, in %d ms" % [str(e.get("picked", "")), str(e.get("by", "")), int(e.get("advice", {}).get("ms", 0))])
	check(not (sim.director["next"] as Dictionary).has("hold_until") and str(sim.director["next"].get("said", "")) == "Abel, a word (b)with(/b) you. There is a matter that will not keep till spring.",
		"its words are kept, made plain: %s" % str(sim.director["next"].get("said", "")))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	check(str(saved["director"]["log"][-1]["picked"]) == str(ids[-1]) and str(saved["director"]["next"]["id"]) == str(ids[-1]), "and it is in the save: a game loaded from it plays on without asking again")
	await _play(func(): return sim.requests.any(func(r): return str(r.get("kind", "")) == "opening" and str(r.get("status", "")) == "pending"), 24 * 5)
	var req: Dictionary = {}
	for r in sim.requests:
		if str(r.get("kind", "")) == "opening" and str(r.get("status", "")) == "pending":
			req = r
	check(str(req.get("opening", "")) == str(ids[-1]) and str(req.get("said_by", "")) == "stand-in:4b" and str(req.get("said", "")).begins_with("Abel, a word"),
		"three days on, the model's path is put to the household, with its words and its name")
	check(str(D.lines(sim, 1)[0]).contains("Chosen by stand-in:4b"), "the panel says who chose: %s" % str(D.lines(sim, 1)[0]).substr(0, 96))

	# Hearing it without turning it loose.
	_again()
	link.try_now()
	await _wait(func(): return not (link.trial as Dictionary).is_empty() or str(link.status).begins_with("No answer"), 8.0)
	check(str((link.trial as Dictionary).get("pick", "")) != "" and (sim.director["next"] as Dictionary).is_empty(), "Try it now: %s" % str(link.status).substr(0, 110))

	# No answer in time: the rules' choice stands, and the look says why.
	link.model = "stand-in:slow"
	link.timeout_s = 1.0
	_again()
	e = await _next_look()
	check(str(e.get("advice", {}).get("status", "")) == "none" and str(e["advice"].get("error", "")) == "nothing in 1 seconds" and str(e["picked"]) == str(e["rules_pick"]) and str(e["by"]) == "rules",
		"a model that takes too long: %s" % str(link.status))
	check(not (sim.director["next"] as Dictionary).has("hold_until"), "and the opening is no longer held for it")
	await _wait(func(): return false, 3.2)  # let the stand-in finish its late answer before the next question

	# A path that wasn't offered; an answer that isn't JSON; a model the server doesn't have.
	link.timeout_s = 8.0
	for c in [["stand-in:wrong", "invalid", ""], ["stand-in:garbled", "none", "an answer that couldn't be read"], ["no-such-model", "none", "it answered 404: is that model on this machine?"]]:
		link.model = str(c[0])
		_again()
		e = await _next_look()
		check(str(e.get("advice", {}).get("status", "")) == str(c[1]) and str(e.get("advice", {}).get("error", "")) == str(c[2]) and str(e["picked"]) == str(e["rules_pick"]) and str(e["by"]) == "rules"
			and not (sim.director["next"] as Dictionary).has("hold_until"), "%s: %s" % [str(c[0]), str(link.status)])

	# Nothing listening at the address.
	link.model = "stand-in:4b"
	link.address = "http://127.0.0.1:%d" % (port + 1)
	_again()
	e = await _next_look()
	check(str(e.get("advice", {}).get("status", "")) == "none" and str(e["by"]) == "rules", "nothing listening at the address: %s" % str(link.status))
	link.find_models()
	await _wait(func(): return not str(link.status).begins_with("Asking"), 6.0)
	check(str(link.status).begins_with("No answer from") and (link.models as Array).is_empty(), "and Find models says so: %s" % str(link.status))
	link.address = "http://127.0.0.1:%d" % port

	# The game never waits on the model: an opening is held four days past its day at most.
	link.model = "stand-in:slow"
	link.timeout_s = 30.0
	_again()
	for i in 24:
		sim.step_hour()  # no frame between: the answer cannot arrive
	e = _last()
	var due := int(e.get("due", 0))
	check(int(sim.director["next"].get("hold_until", 0)) == due + 4, "asked, the opening is held for the answer: four days past its day at most")
	while sim.Exchange.today(sim) < due + 3:
		sim.step_hour()
	check(not e.has("raised"), "three days past its day and still no answer: it waits")
	while sim.Exchange.today(sim) < due + 5 and not e.has("raised"):
		sim.step_hour()
	check(e.has("raised") and sim.Exchange.today(sim) == due + 4 and str(e["picked"]) == str(e["rules_pick"]), "the fourth day it comes forward by the rules, answer or no answer")
	await _wait(func(): return e.has("advice"), 6.0)
	check(str(e.get("advice", {}).get("status", "")) == "late" and str(e["by"]) == "rules", "the answer, when it comes, is too late and changes nothing: %s" % str(link.status))

	# Off: nothing is asked.
	link.enabled = false
	_again()
	var asked_before: int = D.advice_stats(sim)["asked"]
	await _next_look(false, 10)
	await _wait(func(): return false, 0.5)
	check(not _last().has("advice") and int(D.advice_stats(sim)["asked"]) == asked_before and not (sim.director["next"] as Dictionary).has("hold_until"), "turned off, the director looks and nobody is asked")
	var st: Dictionary = D.advice_stats(sim)
	check(int(st["asked"]) == 7 and int(st["taken"]) == 1 and int(st["none"]) == 4 and int(st["invalid"]) == 1 and int(st["late"]) == 1,
		"the save counts how it went: asked %d; taken %d, late %d, not offered %d, no answer %d" % [int(st["asked"]), int(st["taken"]), int(st["late"]), int(st["invalid"]), int(st["none"])])

	D.Openings.extra.clear()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
