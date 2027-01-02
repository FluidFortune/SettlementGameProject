extends SceneTree
## A long unattended run, to find what a short test can't: slow hours, growing saves, stores that go wrong.
##
##   godot --headless --path game -s res://tools/soak.gd -- [from=<save in user://>] [years=2] [seed=1] [profile] [roundtrip]
##                                                           [ways=hard|open] [save=<name>]
##
## Starts a new world (or loads a save), then plays hour by hour. Every request that comes up is answered with one
## of its options, picked by a seeded random number, so different seeds take the valley different ways. Each game
## day it checks things that must always hold (see _check_day) and counts every engine error. At the end it prints
## how long the hours took, how big the save has grown, and what failed.
##
##   profile     times each part of the hourly step (a copy of Simulation.step_hour with a stopwatch round each call)
##   roundtrip   every 90 days: save, load the save into a second simulation, give both the same answers for three
##               days, and compare them. A loaded game must play on exactly as the one it was saved from.
##   ways=hard   the household answers every request the hardest way it's offered (refuses the hungry, hard terms for
##               the old cabin, leaves the trail to the neighbours); ways=open, the most open-handed way. Step 54: two
##               valleys for The valley so far to read.
##   save=name   writes the game it ended with to user://name.json
##   sick=...    the rule for sickness (step 60), comma-separated: on or off (whatever the game or the way says);
##               rate:5 (the road brings a sickness five times as often, to see one in a short run);
##               give:Daniel@1826-10-12 (that person takes the canker rash that morning, as if from the road);
##               trace (every chance of taking it is printed as it is settled); luck:7 (this game's own luck with
##               sickness, as a new game started by a person has: another number, another history of it);
##               abroad:1826-11-01 (it begins to go about in the towns below that morning, for 120 days).
##               door=shut|open answers the card about keeping to ourselves (else as ways= or the seed has it).
##   finding=... the sites in the country (step 62), comma-separated: off (nobody comes on anything by the way and
##               no traveller speaks of the country: the chances are nothing); rate:20 (twenty times the chances,
##               to see findings in a short run). look=up,down,east,west sends somebody each of those ways for a
##               day, one after another from the first morning (what a player would do on purpose); measure
##               asks the surveyor, once one lives in the valley, to measure each place seen.
##   meadows=off the question of the meadows below (step 63) never comes up. meadow=common|shares|stake|out is the
##               household's answer when it does (else as ways= or the seed has it); stake=3 has the household
##               mark that many pieces, one a morning, where the meadows go to whoever stakes them first.
##   label=name  writes the fingerprint's parts to user://soak_<name>.json; against=name says which parts of this
##               run's end differ from that run's (for two builds, or two ways of playing, side by side).

const Simulation = preload("res://scripts/simulation/simulation.gd")

var main: Node3D
var sim: Simulation
var rng := RandomNumberGenerator.new()
var problems: Array = []
var seen: Dictionary = {}
var answered: Dictionary = {}
var spent: Dictionary = {}
var worst_hour_usec := 0
var worst_hour_when := ""
var twin: Simulation  # the loaded copy, while a round trip is being played out
var twin_hours := 0
var round_trips := 0
var told: Array = []  # tell=...: the journal lines asked for
var play := ""        # play=...: what a player who knew the way to play would do (step 58), see _play_morning
var watch := 0        # watch=N: every N days, what each household has in hand and how it stands (step 59)
var play_state: Dictionary = {}
var sick_give: Array = []  # sick=give:Name@YYYY-MM-DD: who takes the canker rash, and the morning they do (step 60)
var look_ways: Array = []  # look=up,down,...: the ways somebody is still to be sent to look over the country (step 62)


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 3:
		await process_frame
	sim = main.sim
	var from := _arg("from", "")
	if from != "":
		if not sim.load_game("user://" + from):
			push_error("no such save: " + from)
			quit(1)
			return
	else:
		if _arg("startdate", "") != "":
			# For trying a way to play from another day (step 58): startdate=1824-09-08 moves its start, and the day
			# anyone comes with it, without touching the rules file.
			var parts := _arg("startdate", "").split("-")
			for w in sim.Scenarios.ways(sim):
				if str(w.get("id", "")) == _arg("way", ""):
					var st: Dictionary = w.get("start", {})
					st["date"] = {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 6}
					for id in st.get("arrivals", {}):
						st["arrivals"][id] = {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]) + 3}
		if _arg("set", "") != "":
			# set=hunt:0.2,forage:0.4,road:0 tries a way to play with other numbers for the valley's living, the same
			# all through the year, without touching the rules file (step 59).
			for w in sim.Scenarios.ways(sim):
				if str(w.get("id", "")) == _arg("way", ""):
					if not w.has("living"):
						w["living"] = {}
					for pair in _arg("set", "").split(","):
						var kv := pair.split(":")
						var key: String = {"hunt": "hunt_chance_factor_by_month", "forage": "forage_factor_by_month", "road": "road_traffic_factor_by_month"}.get(kv[0], "")
						if key != "":
							var all_year: Array = []
							all_year.resize(12)
							all_year.fill(float(kv[1]))
							w["living"][key] = all_year
		_sick_before()
		sim.new_world(_arg("way", ""))
	_sick_after()
	for a in _arg("finding", "").split(",", false):
		# (the chances' rate is read each time one is taken, so it can be set once the world is made)
		sim.Finding.R(sim)["rate"] = 0.0 if a == "off" else (float(a.substr(5)) if a.begins_with("rate:") else 1.0)
	look_ways = Array(_arg("look", "").split(",", false))
	if _arg("meadows", "") == "off":
		sim.Meadows.R(sim)["off"] = true  # (read each morning, so it can be set once the world is made)
	sim.set_speed(0)
	rng.seed = int(_arg("seed", "1"))
	var years := float(_arg("years", "2"))
	var profile := OS.get_cmdline_user_args().has("profile")
	die_on = _arg("die", "").replace("_", " ")
	ways = _arg("ways", "")
	carry = _arg("carry", "family")
	pasture = _arg("pasture", "up")
	var roundtrip := OS.get_cmdline_user_args().has("roundtrip")
	var tell := _arg("tell", "").replace("_", " ").split(",", false)
	sim.logged.connect(func(l: String):
		for word in tell:
			if word.to_lower() in l.to_lower():
				told.append("%s  %s" % [sim.clock.date_text(), l])
				break
		var k := ""
		if "of hay from the" in l:
			k = "between families, for coin"
		elif "lent the" in l and "of hay, to be paid back" in l:
			k = "lent between families"
		elif "of hay at Reed's" in l:
			k = "bought at Reed's"
		elif "sold Jonas Reed" in l and "of hay" in l:
			k = "sold to Reed"
		if k != "":
			hay_deals[k] = int(hay_deals.get(k, 0)) + 1
		if " have learned to " in l:  # step 50: who learned what from whom
			var how := l.substr(l.rfind(", ") + 2).trim_suffix(".")
			learned_from[how] = int(learned_from.get(how, 0)) + 1)
	player = OS.get_cmdline_user_args().has("player")
	play = _arg("play", "")
	watch = int(_arg("watch", "0"))
	if from == "" and sim.buildings.size() <= 1:  # (a way to play that starts in a valley already lived in has its buildings)
		_first_days()
	var hours := int(years * 365.0 * 24.0)
	var t0 := Time.get_ticks_usec()
	var year_t0 := t0
	var start := sim.clock.date_text()
	print("soak from %s for %.1f years, seed %d%s%s" % [start, years, rng.seed, ", profiled" if profile else "", ", with round trips" if roundtrip else ""])
	var until := _arg("until", "").split("-")
	for h in hours:
		# until=1826-11-01: stops at five that morning, an hour before the day begins (for a valley to start from).
		if until.size() == 3 and sim.clock.year == int(until[0]) and sim.clock.month == int(until[1]) and sim.clock.day == int(until[2]) and sim.clock.hour == 5:
			break
		var a := Time.get_ticks_usec()
		if profile:
			_step_profiled()
		else:
			sim.step_hour()
		var took := Time.get_ticks_usec() - a
		if took > worst_hour_usec:
			worst_hour_usec = took
			worst_hour_when = "%s %02d:00" % [sim.clock.date_text(), sim.clock.hour]
		if twin != null:
			twin.home_door = sim.home_door  # the scene tells the simulation where the door is; the twin has no scene
			twin.sites = sim.sites  # (and where the water, food and wood are: new after carrying on as a family, step 51)
			twin.step_hour()
		_answer_everything()
		if twin != null:
			twin_hours -= 1
			if twin_hours <= 0:
				_compare_twin()
		if sim.clock.hour == 0 and die_on != "" and sim.clock.date_text() == die_on and not sim.household.living().is_empty():
			for s2 in ([sim, twin] if twin != null else [sim]):  # (the twin too, or it plays on with them alive)
				for m in s2.household.living():
					s2._die(m, "flux")  # a flux takes them all: the way the valley's families most often died
		if play != "" and sim.clock.hour == 7 and twin == null:  # (not while a round trip is being played out: the loaded copy has no player)
			_play_morning()
		if sim.clock.hour == 5 and twin == null and (not look_ways.is_empty() or OS.get_cmdline_user_args().has("measure")):
			_finding_morning()
		if sim.clock.hour == 5 and twin == null and int(_arg("stake", "0")) > 0:
			_meadows_morning()
		if sim.clock.hour == 5 and not sick_give.is_empty():
			_sick_give()
		if sim.clock.hour == 0 and watch > 0:
			_watch_day()
			if (h / 24) % watch == 0:
				_watch_line()
		if sim.clock.hour == 0:
			_check_day()
			if player and twin == null:
				_player_day()
			if roundtrip and twin == null and (h / 24) % 90 == 45:
				_round_trip()
			if sim.clock.month == 10 and sim.clock.day == 1:
				# The summer's hay from the wild grass (step 49), and who's short for the winter.
				var fam := 0.0
				var short: Array = []
				for n in sim.neighbors:
					if n.has("left") or sim.Settlers.living(n).is_empty():
						continue
					fam += sim.Grass.made(sim, str(n["id"]))
					if not sim.Cattle.herd(n).is_empty() and float(n["stock"].get("hay", 0.0)) < sim.Cattle.hay_wanted(sim, n) * 0.9:
						short.append("%s %d of %d" % [str(n.get("family_name", "?")), roundi(float(n["stock"].get("hay", 0.0))), roundi(sim.Cattle.hay_wanted(sim, n))])
				print("  %d hay from the grass: the %s %d kg, the families %d kg; the %s have %d kg; short on 1 October: %s" % [sim.clock.year,
					sim.household.plural(), roundi(sim.Grass.made(sim, sim.household.id)), roundi(fam), sim.household.plural(), roundi(float(sim.stock.get("hay", 0.0))), ", ".join(PackedStringArray(short)) if not short.is_empty() else "nobody"])
			if sim.clock.month == 10 and sim.clock.day == 16 and sim.Pasture.agreed(sim) and not (sim.pasture.get("years", []) as Array).is_empty():
				# The summer pasture's year (step 53): the herd, what the high ground gave it, and the turns.
				var y: Dictionary = (sim.pasture["years"] as Array)[-1]
				if int(y["year"]) == sim.clock.year:
					print("  %d summer pasture (%.1f acres): %d head from %d households; it gave %d of the %d kg they ate (%d%%)%s; turns minded %s, missed %s" % [
						sim.clock.year, float(sim.pasture.get("acres", 0.0)), int(y["head"]), int(y["households"]), roundi(float(y["grazed"])), roundi(float(y["wanted"])),
						roundi(100.0 * float(y["grazed"]) / maxf(float(y["wanted"]), 1.0)), (", eaten down from " + str(y["short_from"])) if str(y["short_from"]) != "" else "",
						str(y.get("served", {})), str(y.get("missed", {}))])
			if sim.clock.month == 1 and sim.clock.day == 1:
				var now := Time.get_ticks_usec()
				print("  %d: the year before took %.1f s; save %d KB; %d path cells; %d requests; %d ledger lines; %d households" % [sim.clock.year,
					(now - year_t0) / 1e6, JSON.stringify(sim.to_dict()).length() / 1024, sim.path_wear.size(), sim.requests.size(), sim.ledger.size(), sim.neighbors.size() + 1])
				year_t0 = now
			if (h / 24) % 30 == 0:
				await process_frame
		if sim.household.living().is_empty() and carry != "watch" and not sim.requests.any(func(r): return str(r.get("kind", "")) == "carry_on" and str(r.get("status", "")) == "pending"):
			print("  the %s are all dead on %s; stopping" % [sim.household.plural(), sim.clock.date_text()])
			break
	var total := (Time.get_ticks_usec() - t0) / 1e6
	print("ended %s after %.1f s (%.2f ms an hour); slowest hour %.1f ms at %s" % [sim.clock.date_text(), total, total * 1000.0 / hours, worst_hour_usec / 1000.0, worst_hour_when])
	var s0 := Time.get_ticks_usec()
	var text := JSON.stringify(sim.to_dict())
	print("save: %d KB, %.0f ms to write as text" % [text.length() / 1024, (Time.get_ticks_usec() - s0) / 1000.0])
	if profile:
		var keys := spent.keys()
		keys.sort_custom(func(x, y): return int(spent[x]) > int(spent[y]))
		var sum := 0
		for k in keys:
			sum += int(spent[k])
		print("where the time went:")
		for k in keys:
			print("  %-40s %6.1f s  %4.1f%%" % [k, int(spent[k]) / 1e6, 100.0 * int(spent[k]) / maxf(1.0, float(sum))])
	if watch > 0:
		var short_parts: Array = []
		for name in fell_to:
			short_parts.append("%s %d days short, lowest %d" % [name, int(went_short.get(name, 0)), roundi(float(fell_to[name]))])
		print("the families' winter: %s" % "; ".join(PackedStringArray(short_parts)))
		print("the %s' pigs living: %s" % [sim.household.plural(), ", ".join(PackedStringArray(sim.living_animals("pig").map(func(p): return "%s (%s)" % [str(p.get("name", "")), str(p.get("role", ""))])))])
	var kinds := answered.keys()
	kinds.sort()
	print("requests answered: ", ", ".join(PackedStringArray(kinds.map(func(k): return "%s x%d" % [k, int(answered[k])]))))
	print("alive: %s %d; neighbors %d households, %d gone" % [sim.household.plural(), sim.household.living().size(), sim.neighbors.filter(func(n): return not n.has("left")).size(),
		sim.neighbors.filter(func(n): return n.has("left")).size()])
	# A fingerprint of where the game ended, part by part: two builds that play the same end the same.
	var end: Dictionary = sim.to_dict()
	var parts := {}
	for k in end:
		if k == "sickness" and not sim.Sickness.is_on(sim):
			continue  # (the rule switched off leaves the game as it was before there was one: step 60)
		if k != "saved_at":  # the wall-clock time of the save, not part of the game
			parts[k] = JSON.stringify(end[k]).md5_text()
	var label := _arg("label", "")
	if label != "":
		var f := FileAccess.open("user://soak_%s.json" % label, FileAccess.WRITE)
		f.store_string(JSON.stringify(parts, "  "))
		f.close()
	print("fingerprint: ", JSON.stringify(parts).md5_text())
	# The same but for what the valley knows of the country and what is written of it (step 62): finding by the
	# way and by report add to the journal, the notices and people's histories, and must change nothing else.
	var but := parts.duplicate()
	for k in ["country_known", "log", "announcements"]:
		but.erase(k)
	print("fingerprint but for the country known, the journal and the notices: ", JSON.stringify(but).md5_text())
	_finding_report()
	_meadows_report()
	if _arg("against", "") != "":
		var other: Dictionary = {}
		var of := FileAccess.open("user://soak_%s.json" % _arg("against", ""), FileAccess.READ)
		if of != null:
			other = JSON.parse_string(of.get_as_text())
			of.close()
		var differing: Array = []
		for k in parts:
			if not other.has(k):
				differing.append("%s (new)" % k)
			elif str(other[k]) != str(parts[k]):
				differing.append(k)
		for k in other:
			if not parts.has(k):
				differing.append("%s (gone)" % k)
		differing.sort()
		print("against %s: %s" % [_arg("against", ""), ("the same in every part" if differing.is_empty() else "these parts differ: " + ", ".join(PackedStringArray(differing))) if not other.is_empty() else "no such run kept"])
	if _arg("save", "") != "":
		sim.save_game(true, "user://%s.json" % _arg("save", ""))
		print("saved as user://%s.json" % _arg("save", ""))
	if _arg("record", "") != "":
		# record=<name>: the game as it stands, kept as a valley to start a way to play from (step 59):
		# data/scenarios/<name>.json. Plain text, with the hour of saving left out so that the same run writes the same file.
		var d: Dictionary = (sim.to_dict() as Dictionary).duplicate(true)
		d["saved_at"] = ""
		d["requests"] = (d.get("requests", []) as Array).filter(func(r): return str(r.get("status", "")) != "pending")
		# The rule for sickness is each game's own (step 60): a way says whether it is on, and who had what before they
		# came is settled when the way begins. So the record carries none of it, as the first one (step 59, made
		# before there was a rule) did not. (Step 63: the record made again for what the valley knows of the country
		# must differ from the old one in that and nothing else.)
		if not (sim.sickness.get("outbreaks", []) as Array).is_empty():
			print("NOTE: a sickness went through the valley in this run; the record will carry its dead and not its story")
		d.erase("sickness")
		for m in (d.get("household", {}) as Dictionary).get("members", []):
			(m as Dictionary).erase("had")
		for n in d.get("neighbors", []):
			for m in (n as Dictionary).get("members", []):
				(m as Dictionary).erase("had")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/scenarios"))
		var rf := FileAccess.open("res://data/scenarios/%s.json" % _arg("record", ""), FileAccess.WRITE)
		rf.store_string(JSON.stringify(d, " "))
		rf.close()
		print("record written: data/scenarios/%s.json, %d KB, as of %s %02d:00; %d households beside the %s" % [_arg("record", ""),
			FileAccess.get_file_as_bytes("res://data/scenarios/%s.json" % _arg("record", "")).size() / 1024, sim.clock.date_text(), sim.clock.hour,
			sim.neighbors.filter(func(n): return not n.has("left")).size(), sim.household.plural()])
	if roundtrip:
		print("round trips played out: %d" % round_trips)
	if not hay_deals.is_empty():
		print("hay changing hands: %s" % str(hay_deals))
	var dlog: Array = sim.director.get("log", [])
	print("the director: %d looks, %d came forward, %d fell away; marks: %s; chronicle %d lines" % [dlog.size(), dlog.filter(func(e): return e.has("raised")).size(),
		dlog.filter(func(e): return e.has("fell_away")).size(), str(sim.Director.marks(sim).map(func(m): return "%s %s (%s)" % [str(m["opening"]), str(m["choice"]), str(m["date"])])), sim.chronicle.size()])
	for l in sim.Director.Openings.arrangement_lines(sim):
		print("  bound to: %s" % str(l))
	_sick_report()
	# Step 58: the way this game was played, and how it went (or where it stands).
	if not sim.Scenarios.lines(sim).is_empty():
		print("the way to play: %s (%s)" % [str(sim.scenario.get("id", "")), str(sim.scenario.get("state", ""))])
		for l in sim.Scenarios.lines(sim):
			print("  ", str(l))
	if _arg("tell", "") != "":
		# tell=<words,words>: the journal's lines that have any of the words in them (a way to play's own story)
		for l in told:
			print("  | ", l)
	if not learned_from.is_empty():
		print("learned by looking around: %s" % str(learned_from))
	if player:
		print("the player lent a hand %d times and plotted %d ways (%d cut): %s" % [lent, plotted, sim.ways.filter(func(w): return str(w["status"]) == "complete").size(),
			", ".join(PackedStringArray(sim.ways.map(func(w): return "%s %s m %s" % [w["kind"], str(w["length_m"]), w["status"]])))])
	if problems.is_empty():
		print("no problems")
	else:
		print("%d problems:" % problems.size())
		for p in problems:
			print("  ", p)
	quit(1 if not problems.is_empty() else 0)


var ways := ""  # step 54: "hard" or "open": how the household answers what it's asked
var player := false
var lent := 0
var plotted := 0
var hay_deals := {}  # step 48: hay bought, lent and sold in the valley, by kind
var learned_from := {}  # step 50: practices learned by looking around, by how
var die_on := ""  # step 51: "-- die=23_January_1826": the whole household dies that day, and the run carries on with a family
var pasture := "up"  # step 53: the household's cattle up with the valley's herd, or "home"
var pasture_odd := 0  # days the herd has been up out of its season, or down in it
var carry := "family"  # step 51: "-- carry=watch": nobody carries on; the run watches the valley go on without them; "carry=reed" (step 52): Jonas Reed


## With "player": what a player of steps 46 and 47 does now and then: lends a neighbour a hand with what's going up
## (a morning, a day or two days; sometimes as a gift), and plots a way from the door to somewhere near (any kind).
## Not while a round trip is being played out, so the twin plays the same game.
func _player_day() -> void:
	if rng.randf() < 0.06:
		var going: Array = []
		for n in sim.neighbors:
			for b in n.get("buildings", []):
				if sim.Exchange.why_not_help(sim, b) == "":
					going.append(b)
		if not going.is_empty():
			var b: Dictionary = going[rng.randi_range(0, going.size() - 1)]
			if sim.Exchange.volunteer(sim, str(b["id"]), [4.0, 8.0, 16.0][rng.randi_range(0, 2)], rng.randf() < 0.3):
				lent += 1
	if rng.randf() < 0.04 and sim.ways.filter(func(w): return str(w["status"]) != "complete").size() < 2 and not sim.home_door.is_empty():
		var kinds: Array = sim.Ways.order()
		var k: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var door := Vector2(float(sim.home_door["x"]), float(sim.home_door["z"]))
		for tries in 12:
			var end := door + Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-90.0, 90.0))
			var pts: Array = [door, door.lerp(end, 0.5) + Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-15.0, 15.0)), end]
			if sim.Ways.stake(sim, k, pts) != "":
				plotted += 1
				break


## play=<what,what>: the few things a player who knew the way to play would do, each morning at seven. Not a clever
## player: one thing each, the same every run, so that a way to play can be shown to be come through by doing them.
##   hay       asks for two more loads of hay every morning the grass can be cut
##   cabin     on 20 March stakes a log cabin on the ground nearest the house that stands highest above the banks,
##             and moves in the morning after it is finished
##   hardy     plants every bed with potatoes; on 5 March digs a second garden on the same high ground
##   turnips   from 15 July, puts turnips in any bed standing empty
##   settle    what a household that meant to stay would have built by its third autumn: a root cellar (June 1824),
##             a log cabin on high ground (March 1825) and the move into it, a second garden (May 1825), a barn
##             (April 1826). For a valley to start a way to play from.
func _play_morning() -> void:
	var what := play.split(",", false)
	if what.has("settle"):
		var when := "%d-%02d-%02d" % [sim.clock.year, sim.clock.month, sim.clock.day]
		for job in [["1824-06-01", "root_cellar", 3.0, 4.0], ["1825-05-01", "garden_plot", 8.0, 6.0], ["1826-04-01", "barn", 8.0, 6.0]]:
			if when == str(job[0]) and not play_state.has(str(job[1])):
				var at := _near_home(float(job[2]), float(job[3]), str(job[1]))
				play_state[str(job[1])] = sim.place_structure(str(job[1]), at.x, at.z, 0.0) if at != Vector3.INF else ""
				print("  play: %s staked on %s (%s)" % [str(job[1]), sim.clock.date_text(), str(play_state[str(job[1])])])
		if not play_state.has("cabin") and when >= "1825-03-20":
			var spot0 := _high_ground(6.0, 5.0)
			play_state["cabin"] = sim.place_structure("log_cabin", spot0.x, spot0.z, -20.0)
			print("  play: a cabin staked on %s, floor %.2f m above the banks" % [sim.clock.date_text(), float(play_state.get("margin", 0.0))])
		elif play_state.has("cabin") and not play_state.has("moved"):
			var cab0: Dictionary = sim.find_building(str(play_state["cabin"]))
			if str(cab0.get("status", "")) == "complete" and sim.move_home(str(play_state["cabin"])):
				play_state["moved"] = true
				print("  play: moved into the cabin on %s" % sim.clock.date_text())
	if what.has("feed") or what.has("kill"):
		# What a player would do in the hungry winter (step 59). feed: keep the sow and one boar and mark the other
		# pigs to be killed; kill one whenever the larder runs low or a family is nearly out and there is nothing to
		# send; and send food to any family that is nearly out, from what the household has beyond a fortnight for
		# itself. kill: the same without marking any (the Butcher button takes the pigs in the game's own order).
		var pigs: Array = sim.living_animals("pig")
		if what.has("feed") and not play_state.has("roles"):
			play_state["roles"] = true
			var boars: Array = pigs.filter(func(p): return str(p.get("role", "")) == "breeding" and str(p.get("sex", "")) == "male")
			boars.sort_custom(func(x, y): return float(x.get("weight_kg", 0)) > float(y.get("weight_kg", 0)))
			for i in range(1, boars.size()):
				sim.set_animal_role(str(boars[i]["id"]), "fattening")
			print("  play: %s: the sow and %s kept; %d other pigs to be killed as they are wanted" % [sim.clock.date_text(),
				str(boars[0].get("name", "the boar")) if not boars.is_empty() else "no boar", pigs.filter(func(p): return str(p.get("role", "")) != "breeding").size()])
		var ours: float = sim.Exchange.has(sim, sim.Exchange.HALES, "food")
		var our_use: float = sim.Exchange.use_per_day(sim, sim.Exchange.HALES, "food")
		var hungry: Array = sim.neighbors.filter(func(n): return not n.has("left") and not sim.Settlers.living(n).is_empty() \
			and sim.Exchange.days_of(sim, str(n["id"]), "food") < 10.0)
		var to_kill: Array = pigs.filter(func(p): return str(p.get("role", "")) != "breeding")
		if what.has("kill"):
			to_kill = pigs if sim.clock.month == 12 or sim.clock.month <= 2 else []
		if not to_kill.is_empty() and sim.why_not("butcher") == "" and (ours < our_use * 25.0 or (not hungry.is_empty() and ours < our_use * 14.0 + 20.0)):
			if sim.perform("butcher"):
				play_state["killed"] = int(play_state.get("killed", 0)) + 1
				print("  play: %s: a pig to be killed (%d kg in the larder, %d families nearly out)" % [sim.clock.date_text(), roundi(ours), hungry.size()])
		for n in hungry:
			var nid := str(n["id"])
			var want: float = sim.Exchange.use_per_day(sim, nid, "food") * 20.0
			var can: float = sim.Exchange.has(sim, sim.Exchange.HALES, "food") - our_use * 14.0
			var kg: float = snappedf(minf(minf(want, can), sim.Exchange.room(sim, nid, "food")), 1.0)
			if kg >= 5.0:
				var deal: Dictionary = sim.Exchange.propose(sim, nid, {"food": kg}, {})
				if bool(deal.get("ok", false)):
					play_state["fed_kg"] = float(play_state.get("fed_kg", 0.0)) + kg
					play_state["fed_times"] = int(play_state.get("fed_times", 0)) + 1
					print("  play: %s: %d kg of food sent to the %s" % [sim.clock.date_text(), roundi(kg), sim.Settlers.plural(n)])
	if what.has("hay") and sim.why_not("make_hay") == "":
		for i in 2:
			sim.perform("make_hay")
	if what.has("cabin"):
		if not play_state.has("cabin") and (sim.clock.month > 3 or (sim.clock.month == 3 and sim.clock.day >= 20)):
			var spot := _high_ground(6.0, 5.0)
			play_state["cabin"] = sim.place_structure("log_cabin", spot.x, spot.z, -20.0)
			print("  play: a cabin staked on %s at %s, floor %.2f m above the banks" % [sim.clock.date_text(), str(spot), float(play_state.get("margin", 0.0))])
		elif play_state.has("cabin") and not play_state.has("moved"):
			var cab: Dictionary = sim.find_building(str(play_state["cabin"]))
			if str(cab.get("status", "")) == "complete" and sim.move_home(str(play_state["cabin"])):
				play_state["moved"] = true
				print("  play: moved into the cabin on %s" % sim.clock.date_text())
	if what.has("hardy"):
		if not play_state.has("garden2") and sim.clock.month == 3 and sim.clock.day >= 5:
			var spot2 := _high_ground(8.0, 6.0)
			play_state["garden2"] = sim.place_structure("garden_plot", spot2.x, spot2.z, 0.0)
			print("  play: a second garden staked on %s (%s)" % [sim.clock.date_text(), str(play_state["garden2"])])
		for b in sim.gardens():
			var beds: Array = b["garden"]["beds"]
			for i in beds.size():
				if str(beds[i].get("plan", "")) != "potatoes" and not (what.has("turnips") and str(beds[i].get("plan", "")) == "turnips"):
					sim.set_bed_plan(str(b["id"]), i, "potatoes")
	if what.has("turnips") and (sim.clock.month > 7 or (sim.clock.month == 7 and sim.clock.day >= 15)) and sim.clock.month <= 8:
		for b in sim.gardens():
			var beds: Array = b["garden"]["beds"]
			for i in beds.size():
				if str(beds[i]["state"]) == "empty" and str(beds[i].get("plan", "")) != "turnips":
					sim.set_bed_plan(str(b["id"]), i, "turnips")


## A place for a building of this size within sixty metres of the house, the nearest that will do and stands at least
## two metres above the banks (INF if none).
## watch=N: counted every day: the days each neighbour family went short of food, and the lowest any of them fell.
var went_short := {}
var fell_to := {}

func _watch_day() -> void:
	for n in sim.neighbors:
		if n.has("left") or sim.Settlers.living(n).is_empty():
			continue
		var name := str(n.get("family_name", "?"))
		if (n.get("short", {}) as Dictionary).has("food"):
			went_short[name] = int(went_short.get(name, 0)) + 1
		for m in sim.Settlers.living(n):
			fell_to[name] = minf(float(fell_to.get(name, 100.0)), float(m.get("health", 100.0)))


## watch=N: a line every N days: each household's food (kg and days), its weakest member's health, and for a
## neighbour what it thinks of the household and how near it is to leaving.
func _watch_line() -> void:
	var hl: Array = sim.household.living()
	var low := 100.0
	for m in hl:
		low = minf(low, float(m.get("health", 100.0)))
	var parts: Array = ["%s %d: food %d kg (%d d), weakest %d, pigs %d" % [sim.household.plural(), hl.size(), roundi(float(sim.stock.get("food", 0.0))),
		roundi(sim.Exchange.days_of(sim, sim.Exchange.HALES, "food")), roundi(low), sim.household.animals.filter(func(a): return str(a.get("species", "")) == "pig" and bool(a.get("alive", true))).size()]]
	for n in sim.neighbors:
		if n.has("left"):
			continue
		var nl: Array = sim.Settlers.living(n)
		var nlow := 100.0
		for m in nl:
			nlow = minf(nlow, float(m.get("health", 100.0)))
		parts.append("%s %d: %d kg (%d d), weakest %d, regard %d, leaving %d" % [str(n.get("family_name", "?")), nl.size(), roundi(float(n["stock"].get("food", 0.0))),
			roundi(sim.Exchange.days_of(sim, str(n["id"]), "food")), roundi(nlow), roundi(sim.Exchange.regard(n)), roundi(float(n.get("discontent", 0.0)))])
	print("  watch %s | %s" % [sim.clock.date_text(), " | ".join(PackedStringArray(parts))])


func _near_home(w: float, d: float, type_id: String) -> Vector3:
	var home: Vector3 = main.homestead_position
	for r in range(12, 60, 4):
		for k in 24:
			var a := TAU * k / 24.0
			var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
			if main.placement_problem(p, w, d, 0.0, type_id) != "":
				continue
			if float(sim.floor_above_banks({"type": type_id, "position": {"x": p.x, "y": sim.terrain.height(p.x, p.z), "z": p.z}})) >= 2.0:
				return p
	return Vector3.INF


## The spot nearest the house, of those round it where a building of this size may stand, whose floor would be
## highest above the creek's banks (as the cabin run of the screenshots chooses one).
func _high_ground(w: float, d: float) -> Vector3:
	var home: Vector3 = main.homestead_position
	var spot := home
	var best := -INF
	for r in range(25, 66, 4):
		for k in 36:
			var a := TAU * k / 36.0
			var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
			if main.placement_problem(p, w, d, -20.0) != "":
				continue
			var margin: float = sim.floor_above_banks({"type": "log_cabin", "position": {"x": p.x, "y": sim.terrain.height(p.x, p.z), "z": p.z}})
			if margin > best:
				best = margin
				spot = p
	play_state["margin"] = best
	return spot


## What a player does in the first week, so the run isn't a family that never builds: a garden and a woodshed.
func _first_days() -> void:
	for i in 26:
		sim.step_hour()
	var home: Vector3 = main.homestead_position
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)


func _answer_everything() -> void:
	if ways == "none":
		return  # ways=none: nobody answers anything, as when the family is left to itself (step 59)
	for r in sim.requests.duplicate():
		if str(r["status"]) != "pending":
			continue
		var opts: Array = r.get("options", [])
		if opts.is_empty():
			_problem("a request with no options: %s" % str(r["kind"]))
			continue
		var pick := str(opts[rng.randi() % opts.size()]["id"])
		var kind := str(r["kind"])
		if ways != "":
			pick = _pick_by_ways(opts)
		if kind == "summer_pasture":
			pick = pasture  # step 53: "-- pasture=home" keeps the household's cattle by the house
		if kind == "sickness_door" and _arg("door", "") != "":
			pick = _arg("door", "")  # step 60: "-- door=shut" keeps the household to itself when a sickness comes
		if kind == "meadows_below":
			# Step 63: "-- meadow=shares" is the household's voice over the meadows below; else open-handed ways hold
			# them in common, hard ways let them be staked, and otherwise the seed says.
			pick = _arg("meadow", "common" if ways == "open" else ("stake" if ways == "hard" else pick))
			print("  %s: the meadows below are put to the valley; the %s say: %s" % [sim.clock.date_text(), sim.household.plural(), pick])
		if kind == "carry_on":
			# Step 51: carry on as a family (the first offered), to play the game on with them; or watch.
			pick = str(opts[0]["id"]) if carry == "family" and str(opts[0]["id"]).begins_with("family:") else "watch"
			if carry == "reed" and opts.any(func(o): return str(o["id"]) == "reed"):
				pick = "reed"  # step 52: carry on as Jonas Reed, at his store
			print("  %s: the %s are gone; carrying on with %s" % [sim.clock.date_text(), sim.household.plural(), pick])
		answered[kind] = int(answered.get(kind, 0)) + 1
		if not sim.Exchange.answer(sim, str(r["id"]), pick):
			_problem("%s: answering '%s' with '%s' was refused" % [sim.clock.date_text(), kind, pick])
		elif str(r["status"]) == "pending":
			_problem("%s: '%s' is still pending after answering '%s'" % [sim.clock.date_text(), kind, pick])
		if twin != null:
			twin.Exchange.answer(twin, str(r["id"]), pick)
	sim.set_speed(0)


# --- The sites in the country (step 62) -------------------------------------------------------

## Before the day begins: what a player would do on purpose. Somebody is sent each way asked for, one after another;
## and each place seen is measured, once a surveyor lives in the valley.
func _finding_morning() -> void:
	var F = sim.Finding
	if not look_ways.is_empty() and F.look_task(sim).is_empty():
		var way := str(look_ways[0])
		if F.send_look(sim, way):
			look_ways.pop_front()
			print("  look: on %s somebody is sent %s" % [sim.clock.date_text(), str((F.ways(sim).get(way, {}) as Dictionary).get("label", way))])
		elif not F.ways(sim).has(way):
			look_ways.pop_front()
	if OS.get_cmdline_user_args().has("measure"):
		for s in F.known(sim, "seen"):
			if F.why_not_measure(sim, str(s["id"])) == "":
				F.ask_measure(sim, str(s["id"]))
				print("  measure: on %s the surveyor is asked to measure %s" % [sim.clock.date_text(), str(s["name"])])
				break


## At the end: what the valley knows of the country, and how it came to.
func _finding_report() -> void:
	var F = sim.Finding
	if not sim.country_known.has("sites"):
		return
	print("the country, known since %s: %s" % [str(sim.country_known.get("since", "")), F.summary(sim)])
	print("  chances that came up (work done at the valley's edge or beyond it; travellers who stopped): %s" % str(F.chances_taken))
	for e in F.entries(sim):
		print("  %-9s %-18s %s" % [str(e["level"]), str(e["name"]), str(e["by"])])
		for fl in e.get("figures", []):
			print("            %s" % str(fl))
	for l in sim.country_known.get("looks", []):
		print("  looked %s on %s (%s): %s" % [str(l["way"]), str(l["date"]), str(l["by"]), ", ".join(PackedStringArray(l["saw"])) if not (l["saw"] as Array).is_empty() else "nothing new"])


# --- The meadows below (step 63) ------------------------------------------------------------

## Before the day begins, where the meadows go to whoever stakes them first: the household sends somebody down to
## mark a piece, until it holds as many as asked for (stake=N).
func _meadows_morning() -> void:
	var M = sim.Meadows
	if M.holding(sim) != "stake" or M.pieces_of(sim, M.us(sim)) >= int(_arg("stake", "0")):
		return
	if M.send_stake(sim):
		print("  stake: on %s somebody is sent down to mark a piece of the meadows" % sim.clock.date_text())


## At the end: whose the meadows are, how it was settled, and each year's hay from them.
func _meadows_report() -> void:
	var M = sim.Meadows
	if not M.asked(sim):
		if sim.meadows.has("hinted"):
			print("the meadows below: heard of and not seen; the families' talk of hay said so in %d" % int(sim.meadows["hinted"]))
		return
	if not M.held(sim):
		print("the meadows below: put to the valley on %s, and not answered" % str(sim.meadows.get("asked", "")))
		return
	print("the meadows below (%.1f acres, %.1f t in a full summer): %s since %s, settled by %s; the household said: %s" % [M.m2(sim) / 4046.86, M.full_kg(sim) / 1000.0,
		str(M.WORD[M.holding(sim)]), str(sim.meadows.get("decided", "")), "the household alone" if str(sim.meadows.get("by", "")) == "household" else "the families", str(sim.meadows.get("voice", ""))])
	for e in sim.meadows.get("voices", []):
		print("    %-16s %-7s %s" % [str(e["name"]), str(e["voice"]), str(e["why"])])
	if M.holding(sim) == "stake":
		print("  staked: %s; unstaked %.1f acres" % [M.holders_text(sim), M.unstaked_m2(sim) / 4046.86])
	var years: Array = (sim.meadows.get("years", []) as Array).duplicate()
	var y: Dictionary = M.year(sim)
	if M._sum(y.get("cut", {})) > 0.0 or float(y.get("grazed", 0.0)) > 0.0:
		years.append({"year": int(y["year"]), "cut": y["cut"], "total": M._sum(y["cut"]), "grazed": float(y.get("grazed", 0.0)), "lost": M._sum(y.get("lost", {})), "so_far": true})
	for ys in years:
		var parts: Array = []
		for pid in ys["cut"]:
			parts.append("%s %.1f t" % [M._name(sim, str(pid)), float(ys["cut"][pid]) / 1000.0])
		print("  %d%s: %.1f t of hay cut (%s); the herd grazed %.1f t; lost to the creek %.1f t" % [int(ys["year"]), " so far" if bool(ys.get("so_far", false)) else "", float(ys["total"]) / 1000.0,
			", ".join(PackedStringArray(parts)), float(ys.get("grazed", 0.0)) / 1000.0, float(ys.get("lost", 0.0)) / 1000.0])
	for hl in sim.meadows.get("history", []):
		print("    %s: %s" % [str(hl["date"]), str(hl["event"])])


# --- The rule for sickness (step 60) ---------------------------------------------------------

func _sick_args() -> PackedStringArray:
	return _arg("sick", "").split(",", false)


## Before the world is made: how the rule begins, and how often the road brings a sickness.
func _sick_before() -> void:
	var R: Dictionary = sim.Sickness.R(sim)
	for a in _sick_args():
		if a == "off" or a == "on":
			R["begins"] = a
			for w in sim.Scenarios.ways(sim):
				if str(w.get("id", "")) == _arg("way", "") and w.has("sickness"):
					w["sickness"] = a
		elif a.begins_with("rate:"):
			for sk in R.get("sicknesses", []):
				for k in ["with_a_family", "with_a_traveller"]:
					sk["comes"][k] = float(sk["comes"][k]) * float(a.substr(5))
		elif a == "trace":
			R["trace"] = true  # every chance of taking it is printed as it is settled


## Once there is a world (made, or loaded): the switch, if the run says; and who is to be given what, when.
func _sick_after() -> void:
	for a in _sick_args():
		if a == "off" or a == "on":
			if sim.Sickness.is_on(sim) != (a == "on"):
				sim.Sickness.set_on(sim, a == "on")
		elif a.begins_with("rate:") and _arg("from", "") != "":
			for sk in sim.Sickness.R(sim).get("sicknesses", []):
				for k in ["with_a_family", "with_a_traveller"]:
					sk["comes"][k] = float(sk["comes"][k]) * float(a.substr(5))
		elif a.begins_with("give:"):
			var parts := a.substr(5).split("@")
			sick_give.append({"name": parts[0], "date": parts[1] if parts.size() > 1 else ""})
		elif a.begins_with("abroad:"):
			sick_give.append({"abroad": true, "date": a.substr(7)})
		elif a.begins_with("luck:"):
			sim.Sickness.set_luck(sim, int(a.substr(5)))
	if _arg("sick", "") != "":
		print("sickness: %s" % sim.Sickness.status(sim))


func _sick_give() -> void:
	var today := "%04d-%02d-%02d" % [sim.clock.year, sim.clock.month, sim.clock.day]
	for g in sick_give.duplicate():
		if str(g["date"]) != "" and str(g["date"]) != today:
			continue
		if bool(g.get("abroad", false)):
			for s3 in ([sim, twin] if twin != null else [sim]):
				s3.Sickness.set_abroad(s3, "canker_rash", 120)
			sick_give.erase(g)
			continue
		for s2 in ([sim, twin] if twin != null else [sim]):
			for h in s2.Sickness.houses(s2):
				for m in h["people"]:
					if str(m.get("name", "")).begins_with(str(g["name"])) and not m.has("coming_down"):
						s2.Sickness.give(s2, m, "canker_rash", "the road", "given", "It was given to %s by the run." % str(m.get("name", "")))
						if s2 == sim:
							print("  %s: %s takes the canker rash (given)" % [sim.clock.date_text(), str(m.get("name", ""))])
		sick_give.erase(g)


func _sick_report() -> void:
	if sim.sickness.is_empty():
		return
	print("sickness: %s" % sim.Sickness.status(sim))
	if not sim.Sickness.is_on(sim) and (sim.sickness.get("outbreaks", []) as Array).is_empty():
		return
	print("  the road came in: %s" % str(sim.sickness.get("chances", {})))
	for o in sim.sickness.get("outbreaks", []):
		print("  %s: %s to %s; %d took it in %d houses; %s. %s" % [str(o.get("name", "")), str(o.get("began", "")), str(o.get("ended", "still here")), int(o.get("cases", 0)),
			(o.get("houses", []) as Array).size(), ("%d died" % int(o["deaths"])) if o.has("deaths") else "%d died so far" % sim.Sickness._dead_of(sim, o).size(), str(o.get("came", ""))])
	var had := 0
	var all := 0
	for h in sim.Sickness.houses(sim):
		for m in h["people"]:
			all += 1
			if sim.Sickness.has_had(m, "canker_rash"):
				had += 1
	print("  of %d living in the valley, %d have had the canker rash" % [all, had])


## Step 54: the first of the hard (or open-handed) answers a request offers; else the first that isn't a refusal
## (open) or the first there is (hard).
const HARD_WAYS := ["hard", "share", "pass", "neighbors", "each", "home", "abel", "dear", "decline", "refuse", "cut_all", "shut"]
const OPEN_WAYS := ["give", "free", "together", "shared", "up", "lodge", "abel_thomas", "help", "fair", "lend", "trade", "work", "keep", "cut_all", "open"]


func _pick_by_ways(opts: Array) -> String:
	var ids: Array = opts.map(func(o): return str(o["id"]))
	for w in (HARD_WAYS if ways == "hard" else OPEN_WAYS):
		if ids.has(w):
			return str(w)
	if ways == "open":
		for id in ids:
			if str(id).begins_with("accept"):
				return str(id)
		for id in ids:
			if not str(id) in ["decline", "refuse", "pass", "no"]:
				return str(id)
	return str(ids[0])


func _problem(text: String) -> void:
	var key := text.substr(text.find(": ") + 2) if text.contains(": ") else text
	key = key.left(60)
	if seen.has(key):
		seen[key] = int(seen[key]) + 1
		return
	seen[key] = 1
	problems.append(text)


func _bad(x) -> bool:
	return typeof(x) == TYPE_FLOAT and (is_nan(x) or is_inf(x))


## Things that must hold at every midnight.
func _check_day() -> void:
	var day := sim.clock.date_text()
	for r in sim.RESOURCES:
		var v := float(sim.stock.get(r, 0.0))
		if _bad(v) or v < -0.01:
			_problem("%s: the %s' %s is %s" % [day, sim.household.plural(), r, str(v)])
	var lots := 0.0
	for k in sim.food_lots:
		var kg := float(sim.food_lots[k])
		if _bad(kg) or kg < -0.01:
			_problem("%s: food lot %s is %s" % [day, k, str(kg)])
		lots += kg
	if absf(lots - float(sim.stock["food"])) > 0.5:
		_problem("%s: food lots add to %.1f kg but the store says %.1f" % [day, lots, float(sim.stock["food"])])
	for m in sim.household.members:
		for k in ["health", "hunger", "thirst", "cold"]:
			if m.has(k) and _bad(float(m[k])):
				_problem("%s: %s's %s is not a number" % [day, str(m["name"]), k])
	# One record for each household, and nobody twice (the Pratts met the Pratts: step 51); and the person ids.
	var hids := {}
	var pids := {}
	for m in sim.household.members:
		pids[str(m["id"])] = true
	for n in sim.neighbors:
		var hid := str(n["id"])
		if hids.has(hid):
			_problem("%s: two households share the id %s" % [day, hid])
		hids[hid] = true
		if hid == str(sim.household.id) and not sim.Trader.followed(sim):
			_problem("%s: the household %s is also a neighbour" % [day, hid])
		for m in n["members"]:
			if pids.has(str(m["id"])):
				_problem("%s: %s is in two households" % [day, str(m.get("name", m["id"]))])
			pids[str(m["id"])] = true
	if sim.Trader.followed(sim):
		# Step 52: the player keeps Reed's store; its till is the household's purse, its goods never below nothing.
		var st: Dictionary = sim.Trader.trader(sim)["stock"]
		if int(st.get("coin", 0)) != 0:
			_problem("%s: the store keeps coin of its own (%d) while its till is the purse" % [day, int(st.get("coin", 0))])
		for g in ["flour", "salt", "hay", "food"]:
			if _bad(float(st.get(g, 0.0))) or float(st.get(g, 0.0)) < -0.01:
				_problem("%s: the store's %s is %s" % [day, g, str(st.get(g, 0.0))])
	var ids := {}
	for b in sim.all_buildings():
		var id := str(b["id"])
		if ids.has(id):
			_problem("%s: two buildings share the id %s" % [day, id])
		ids[id] = true
	for t in sim.tasks:
		if t.has("building") and str(t["building"]) != "" and not ids.has(str(t["building"])):
			_problem("%s: a %s task points at a building that is gone (%s)" % [day, str(t.get("action", "?")), str(t["building"])])
		if t.has("help_building") and str(t["help_building"]) != "" and not ids.has(str(t["help_building"])):
			_problem("%s: help lent to a building that is gone (%s)" % [day, str(t["help_building"])])
		if str(t.get("action", "")) == "make_way" and sim.Ways.find(sim, str(t.get("way", ""))).is_empty():
			_problem("%s: work on a way that is gone (%s)" % [day, str(t.get("way", ""))])
	sim.Grass.made(sim, "")  # a new year starts the cutting again before it's looked at
	var cuts: Dictionary = sim.grass.get("cut", {})
	for k in cuts:
		var cv: Array = cuts[k]
		var fk: float = sim.Grass.full_kg(sim, int(k))
		var ck := float(cv[0]) / 100.0
		if _bad(ck) or ck < -0.01 or (fk > 0.0 and ck > fk * 1.31 + 0.5):
			_problem("%s: grass cell %s cut %s of %s" % [day, str(k), str(ck), str(fk)])
	for w in sim.ways:
		var hn := float(w.get("hours_needed", 0.0))
		var hd := float(w.get("hours_done", 0.0))
		if _bad(hn) or _bad(hd) or hd < -0.01 or hd > hn + 0.01 or float(w.get("length_m", 0.0)) <= 0.0:
			_problem("%s: a way with %s of %s hours, %s m (%s)" % [day, str(hd), str(hn), str(w.get("length_m")), str(w.get("id"))])
		if float(w.get("stone_laid", 0.0)) > float(w.get("stone_kg", 0.0)) + 1.0:
			_problem("%s: more stone laid than the way needs (%s)" % [day, str(w.get("id"))])
	for n in sim.neighbors:
		var who := str(n.get("family", n.get("id", "?")))
		var stores: Dictionary = n.get("stores", {})
		for k in stores:
			if typeof(stores[k]) == TYPE_FLOAT or typeof(stores[k]) == TYPE_INT:
				var v2 := float(stores[k])
				if _bad(v2) or v2 < -0.01:
					_problem("%s: the %s household's %s is %s" % [day, who, k, str(v2)])
		if _bad(float(n.get("regard", {}).get("value", 0.0))) if typeof(n.get("regard")) == TYPE_DICTIONARY else false:
			_problem("%s: the %s household's regard is not a number" % [day, who])
		if n.has("coin") and (_bad(float(n["coin"])) or float(n["coin"]) < -0.005):
			_problem("%s: the %s household's coin is %s" % [day, who, str(n["coin"])])
		# Home is a house (step 48's first build moved a family into its hay meadow).
		var home := str(n.get("home", ""))
		if home != "" and str(n.get("kind", "")) != "gone":
			for b in n.get("buildings", []):
				if str(b["id"]) == home and not str(b.get("type", "")) in ["log_cabin", "trading_post"]:
					_problem("%s: the %s household lives in its %s" % [day, who, str(b.get("type", ""))])
	var purse := float(sim.purse.get("cents", sim.purse.get("coin", 0.0))) if not sim.purse.is_empty() else 0.0
	if _bad(purse) or purse < -0.5:
		_problem("%s: the %s' purse is %s" % [day, sim.household.plural(), str(purse)])
	for c in sim.claims:
		if float(c.get("width", 1.0)) <= 0.0 or float(c.get("depth", 1.0)) <= 0.0:
			_problem("%s: a claim with no size (%s)" % [day, str(c.get("id", "?"))])
	for d in sim.debts:
		for k in ["hours", "amount", "kg"]:
			if d.has(k) and (_bad(float(d[k])) or float(d[k]) < -0.01):
				_problem("%s: a debt with %s = %s" % [day, k, str(d[k])])


	# The summer pasture (step 53): the herd up just in its season (it goes up and comes down at dawn, so midnight looks
	# at yesterday), and no claim or lot on it.
	if sim.Pasture.agreed(sim):
		var yd: int = sim.Settlers.today_no(sim) - 1
		var up_md: Array = sim.Pasture.R(sim).get("up", [5, 15])
		var down_md: Array = sim.Pasture.R(sim).get("down", [10, 15])
		var season_y: bool = yd >= sim.Settlers._day_no(sim.clock.year, int(up_md[0]), int(up_md[1])) and yd < sim.Settlers._day_no(sim.clock.year, int(down_md[0]), int(down_md[1]))
		pasture_odd = pasture_odd + 1 if sim.Pasture.up(sim) != season_y else 0
		if pasture_odd >= 2:
			_problem("%s: the herd is %s out of its season" % [day, "up" if sim.Pasture.up(sim) else "down"])
		if sim.clock.day % 7 == 1:
			var cs: Dictionary = sim.Pasture.cell_set(sim)
			var rects: Array = sim.claims.duplicate()
			for l in sim.township.get("lots", []):
				if str(l.get("taken_by", "")) == "":
					rects.append(l)
			for c in rects:
				var hit := false
				for k in 25:
					var px := float(c["x"]) + (float(k % 5) / 4.0 - 0.5) * float(c["width"]) * 0.98
					var pz := float(c["z"]) + (float(k / 5) / 4.0 - 0.5) * float(c["depth"]) * 0.98
					if cs.has(sim.Grass.cell_at(sim, px, pz)):
						hit = true
				if hit:
					_problem("%s: %s lies on the summer pasture" % [day, str(c.get("holder_name", c.get("id", "a lot")))])
	# The director (step 55): what the household is bound to has someone at the other end, runs no longer than it
	# was made for, and pays for no more hours than were worked.
	for a in sim.Director.arrangements(sim):
		if str(a.get("kind", "")) == "table":
			if int(a.get("covers", 0)) < int(a.get("parties", 0)) or float(a.get("kg", 0.0)) < 0.0 or int(a.get("cents", 0)) < 0:
				_problem("%s: the travellers' table has fed %d in %d parties" % [day, int(a.get("covers", 0)), int(a.get("parties", 0))])
			continue
		var with: Dictionary = sim.Settlers.find(sim, str(a.get("with", "")))
		if with.is_empty():
			_problem("%s: an arrangement with nobody (%s)" % [day, str(a.get("with", ""))])
		if int(a.get("week", 0)) > int(a.get("weeks", 0)) or sim.Exchange.today(sim) > int(a.get("since_day", 0)) + 7 * int(a.get("weeks", 0)) + 8:
			_problem("%s: %s's season has outrun its %d weeks" % [day, str(a.get("who", "?")), int(a.get("weeks", 0))])
		if float(a.get("paid_hours", 0.0)) > sim.Director.Openings._hand_worked(sim, a) + 0.05:
			_problem("%s: %s paid for %.1f hours and worked %.1f" % [day, str(a.get("who", "?")), float(a.get("paid_hours", 0.0)), sim.Director.Openings._hand_worked(sim, a)])
	var nx: Dictionary = sim.director.get("next", {})
	if not nx.is_empty() and sim.Exchange.today(sim) > int(nx.get("due", 0)) + 1 and not sim.household.living().is_empty():
		_problem("%s: an opening was due to come forward and hasn't (%s)" % [day, str(nx.get("id", ""))])


## A save, loaded back, must hold everything, and must play on exactly as the game it was saved from.
func _round_trip() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict(), "", true, true))  # as the game saves it: every digit (step 53)
	twin = Simulation.new()
	twin.sites = sim.sites
	twin.trees = sim.trees
	twin.rocks = sim.rocks
	twin.home_door = sim.home_door
	if not twin.from_dict(d):
		_problem("%s: a save would not load back" % sim.clock.date_text())
		twin.free()
		twin = null
		return
	twin.Finding.R(twin)["rate"] = float(sim.Finding.R(sim).get("rate", 1.0))  # (the tool's own setting, finding=...: the copy plays by it too)
	if bool(sim.Meadows.R(sim).get("off", false)):
		twin.Meadows.R(twin)["off"] = true  # (and meadows=off)
	var again: Dictionary = JSON.parse_string(JSON.stringify(twin.to_dict()))
	var diff := _differences(d, again, "")
	if not diff.is_empty():
		_problem("%s: saved, loaded and saved again differs at %s" % [sim.clock.date_text(), ", ".join(PackedStringArray(diff.slice(0, 6)))])
	twin_hours = 72
	round_trips += 1


func _compare_twin() -> void:
	var a: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b: Dictionary = JSON.parse_string(JSON.stringify(twin.to_dict()))
	a.erase("saved_at")
	b.erase("saved_at")
	var diff := _differences(a, b, "")
	if not diff.is_empty():
		_problem("%s: three days after loading, the loaded game differs from the one it was saved from at %s" % [sim.clock.date_text(), ", ".join(PackedStringArray(diff.slice(0, 8)))])
	twin.free()
	twin = null


func _differences(a, b, path: String) -> Array:
	var out: Array = []
	if typeof(a) != typeof(b):
		return [path + " (type)"]
	if typeof(a) == TYPE_DICTIONARY:
		for k in a:
			if not b.has(k):
				out.append("%s.%s (lost)" % [path, k])
			else:
				out.append_array(_differences(a[k], b[k], "%s.%s" % [path, k]))
		for k in b:
			if not a.has(k):
				out.append("%s.%s (new)" % [path, k])
	elif typeof(a) == TYPE_ARRAY:
		if a.size() != b.size():
			out.append("%s (size %d -> %d)" % [path, a.size(), b.size()])
		else:
			for i in a.size():
				out.append_array(_differences(a[i], b[i], "%s[%d]" % [path, i]))
	elif typeof(a) == TYPE_FLOAT:
		# A save is text, and a number read back from text can differ in its last digit. Now and then that tips a
		# rounding the other way (a load of firewood weighed at 51.7 kg, not 51.8). Drift of that size is allowed;
		# anything more is something the save lost.
		if absf(a - b) > maxf(0.25, 0.01 * absf(a)):
			out.append("%s (%s -> %s)" % [path, str(a), str(b)])
	elif typeof(a) == TYPE_STRING:
		# The same sentence with a figure a hair different is the same drift.
		var digits := RegEx.create_from_string("[0-9.]+")
		if digits.sub(a, "#", true) != digits.sub(b, "#", true):
			out.append("%s (%s -> %s)" % [path, str(a).left(90), str(b).left(90)])
	elif a != b:
		out.append("%s (%s -> %s)" % [path, str(a).left(90), str(b).left(90)])
	return out.slice(0, 12)


func _who(o: Object) -> String:
	if o == null:
		return "?"
	var sc: Script = o.get_script()
	return sc.resource_path.get_file().get_basename() if sc != null else o.get_class()


func _t(key: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	spent[key] = int(spent.get(key, 0)) + now - since
	return now


## Simulation.step_hour, part by part, with a stopwatch. Keep it in step with the real one.
func _step_profiled() -> void:
	var s := sim
	var t := Time.get_ticks_usec()
	var crossed: Dictionary = s.clock.advance_hour()
	var is_dawn: bool = s.clock.hour == int(s.schedule().get("wake_hour", 6))
	if is_dawn:
		for m in s.household.members:
			m["labor_used_today"] = 0.0
		s.walked_today = 0.0
		s.walk_saved_today = 0.0
		s.rain_caught_today = 0.0
	if crossed["day"]:
		s._new_weather_day(false)
		s._creek_day(false)
		t = _t("weather, creek (day)", t)
	s._consume_hour()
	s._catch_rain()
	s._update_health()
	t = _t("consume, health", t)
	s._work_hour()
	t = _t("work", t)
	s._plan_work()
	t = _t("plan work", t)
	s._assign_tasks()
	t = _t("assign tasks", t)
	s._update_activities()
	s._garden_hour()
	t = _t("activities, garden", t)
	if is_dawn:
		s.Pasture.day_start(s)
		t = _t("summer pasture (day start)", t)
		s.Settlers.day_start(s)
		t = _t("settlers day start", t)
		s.Exchange.day_start(s)
		t = _t("exchange day start", t)
		s.Visitors.day_start(s)
		s.Roads.day_start(s)
		t = _t("visitors, roads", t)
		s.Money.month_start(s)
		s.Trader.day_start(s)
		s.Township.day_start(s)
		s.School.day_start(s)
		s.Drover.day_start(s)
		s.Property.day_start(s)
		s.Succession.day_start(s)
		t = _t("town (day start)", t)
		s.Director.day_start(s)
		t = _t("the director (day start)", t)
		s._hay_warning_day()
		t = _t("town (day start)", t)
	s.Settlers.hour(s)
	t = _t("settlers hour", t)
	if crossed["day"]:
		s.Pasture.day_end(s)
		t = _t("summer pasture (day end)", t)
		s.Settlers.day_end(s)
		t = _t("settlers day end", t)
		s.School.day_end(s)
		s._check_birthdays()
		s._garden_day()
		s._animals_day()
		s._compost_day()
		s._water_day()
		t = _t("garden, animals (day)", t)
		s._paths_day()
		t = _t("paths (day)", t)
	if crossed["season"]:
		s.log_event("%s has begun." % s.clock.season().capitalize())
	# the listeners one by one, so the stopwatch can tell them apart
	for c in s.changed.get_connections():
		var cb: Callable = c["callable"]
		cb.call()
		t = _t("changed -> %s.%s" % [_who(cb.get_object()), cb.get_method()], t)
	if is_dawn:
		for c in s.day_started.get_connections():
			var cb2: Callable = c["callable"]
			cb2.call()
			t = _t("day started -> %s.%s" % [_who(cb2.get_object()), cb2.get_method()], t)
