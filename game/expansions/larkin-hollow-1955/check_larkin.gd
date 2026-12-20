extends SceneTree
## Headless checks for the Hill Valley Scenario. It builds the town, runs it, drives the Kettle,
## plans and builds roads, a zone, a freeway with ramps (and the monorail), over game-years,
## opens a town saved by the 5 Dec build, and makes sure the 1827 game's save is never touched.
##   godot --headless --path game -s res://expansions/larkin-hollow-1955/check_larkin.gd

const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")
const SCENE := "res://expansions/larkin-hollow-1955/larkin.tscn"
const SAVE := "user://larkin_check.json"
const OLD := "user://larkin_check_5dec.json"
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _open(save_path: String) -> Node3D:
	var s: Node3D = load(SCENE).instantiate()
	s.set("save_path", save_path)
	root.add_child(s)
	await process_frame
	await process_frame
	return s


func _days(s: Node3D, count: int) -> void:
	for d in count:
		s.advance(1440.0)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main_save := "res://saves/settlement_save.json"
	var before := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	var t0 := Time.get_ticks_msec()
	var s: Node3D = await _open(SAVE)
	print("  built in %d ms" % (Time.get_ticks_msec() - t0))
	check(s.built_ok, "the scenario builds")
	var st: Dictionary = s.state
	var by_kind := {}
	for b in st["buildings"]:
		by_kind[str(b["kind"])] = int(by_kind.get(str(b["kind"]), 0)) + 1
	print("  roads %d, buildings %s" % [(st["roads"] as Array).size(), str(by_kind)])
	var placed := {}
	for b in st["buildings"]:
		placed[str(b["type"])] = true
	var missing: Array = []
	for b in s.kit["buildings"]:
		if not placed.has(str(b["id"])):
			missing.append(str(b["id"]))
	check(missing.is_empty(), "every building in the kit is in the town (missing: %s)" % str(missing))
	var zones := {}
	for b in st["buildings"]:
		zones[str(b["zone"])] = true
	check(zones.size() == 9, "buildings in all nine zones")
	check(int(by_kind.get("house", 0)) > 300, "neighbourhoods of houses")
	var cc: Dictionary = s.cedar_counts()
	check(int(cc["lots"]) == 140, "Cedar Heights has 140 lots")
	var stages := {}
	for b in st["buildings"]:
		if str(b["kind"]) == "lot":
			stages[int(b["stage"])] = true
	check(stages.size() == 7, "lots at every stage, surveyed to lived in")
	check(s.landmarks.has("clock_tower") and s.landmarks.has("old_cedar") and s.landmarks.has("hale_cabin"), "the landmarks")
	var spots := {}
	var doubled := 0
	for b in st["buildings"]:
		if str(b["kind"]) == "tree" or str(b["type"]) in ["stadium", "drive_in_lot"]:
			continue
		var key := Vector2i(roundi(float(b["x"])), roundi(float(b["z"])))
		if spots.has(key):
			doubled += 1
		spots[key] = true
	check(doubled == 0, "no two buildings on the same spot")
	# ---- what's on the screen (the key list was once drawn off the top of it)
	var screen := Rect2(Vector2.ZERO, Vector2(root.size))
	var off_screen: Array = []
	for c: Control in [s._hud_top, s._hud_right, s._hud_help, s.hud_stack, s._drive_btn, s.build_btn]:
		if not screen.encloses(c.get_global_rect()) or c.get_global_rect().size.y < 8.0:
			off_screen.append("%s %s" % [c.get_class(), str(c.get_global_rect())])
	check(off_screen.is_empty(), "the keys, buttons and readouts are all on the screen %s" % str(off_screen))
	check(s._hud_help.visible and s._hud_help.text.contains("drive the Kettle"), "the key list shows when the town opens")
	s.build.toggle_bar()
	await process_frame
	check(screen.encloses(s.build._bar.get_global_rect()) and screen.encloses(s._hud_help.get_global_rect()), "the build bar opens on the screen, the keys still above it")
	s.build.toggle_bar()
	# ---- traffic on the streets
	check(s.traffic.junction_count() > 150, "a road network for traffic (%d junctions)" % s.traffic.junction_count())
	var car: Node3D = s.traffic.cars[0]["node"]
	var p0 := car.position
	for k in 30:
		await process_frame
	check(car.position.distance_to(p0) > 0.1, "traffic moves")
	var cuts_main: Array = s.traffic.cuts.get("road_0000", [])
	var at_hale := false
	for cu in cuts_main:
		if absf(float(cu["s"]) - 1144.0) < 2.0:  # Main Street starts at z = -1016; Hale Street is at z = 128
			at_hale = true
	check(at_hale, "Main Street's sidewalks stop where Hale Street meets it (they used to stop 1,296 m away)")
	# ---- the Kettle
	var k0: Vector3 = s.kettle.position
	s._set_mode("drive", false)
	for k in 120:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	check(s.kettle.position.distance_to(k0) > 20.0, "the Kettle drives (%.0f m)" % s.kettle.position.distance_to(k0))
	for k in 120:
		s.drive_step(1.0 / 30.0, -1.0, 0.0)
	s.kettle_speed = 0.0
	s._set_mode("free", false)
	# ---- Cedar Heights builds out over time
	s.state["t_min"] = 2.0 * 1440.0 + 7.0 * 60.0  # Monday 17 Oct, 7 am
	var before_cc: Dictionary = s.cedar_counts()
	_days(s, 84)
	var after_cc: Dictionary = s.cedar_counts()
	print("  Cedar Heights after twelve weeks: ", after_cc)
	check(int(after_cc["lived_in"]) > int(before_cc["lived_in"]), "families move in as houses are finished")
	check(int(after_cc["waiting"]) < int(before_cc["waiting"]), "crews break new ground")
	var snap := {}
	for b in s.state["buildings"]:
		if str(b["kind"]) == "lot":
			snap[str(b["id"])] = int(b["stage"])
	_days(s, 1)
	var jumped := 0
	for b in s.state["buildings"]:
		if str(b["kind"]) == "lot" and int(b["stage"]) - int(snap[str(b["id"])]) > 1:
			jumped += 1
	check(jumped == 0, "no lot skips a stage in a day")
	# ---- building: roads at any angle, with bends
	var bd = s.build
	s.state["t_min"] = 100.0 * 1440.0 + 7.0 * 60.0  # a Monday, 7 am
	check(s.weekday() == 1, "(the clock is at a Monday)")
	bd.toggle_bar()
	var roads_before := (s.state["roads"] as Array).size()
	bd.pick_tool("boulevard")
	bd.click(Vector2(-120, 600))
	bd.click(Vector2(-112, 882))
	bd.finish_route()
	var plan_line: PackedVector2Array = bd.plan.get("path", PackedVector2Array())
	check(plan_line.size() == 2 and is_equal_approx(plan_line[0].x, plan_line[1].x), "a boulevard clicked nearly north-south is squared up")
	check(str(bd._panel_text.text).contains("joins the town's roads"), "the plan says it joins the town's roads")
	bd.approve()
	var blvd: Dictionary = s.state["roads"][-1]
	check(str(blvd["status"]) == "building" and (s.state["roads"] as Array).size() == roads_before + 1, "approved: the boulevard is a job, not a road yet")
	bd.pick_tool("boulevard")
	for p in [Vector2(900, -400), Vector2(940, -400), Vector2(940, -370)]:
		bd.click(p)
	bd.finish_route()
	check(bd.plan.is_empty() and bd.points.size() == 3, "a bend too sharp for a boulevard is refused, the points kept to put right")
	bd.pick_tool("residential")
	bd.click(Vector2(600, 600))
	bd.click(Vector2(840, 830))
	check(str(bd._panel_text.text).contains("don't touch any road"), "a zone out on its own is told so")
	bd.approve()
	var zone_lots: int = bd.zone_lots().size()
	check(zone_lots > 20, "the zone is laid out in lots (%d), none started" % zone_lots)
	var street_names := {}
	for r in s.state["roads"]:
		if r.has("seq") and str(r["name"]) != "":
			street_names[str(r["name"])] = true
	check(street_names.size() == (s.state["roads"] as Array).size() - roads_before, "every new road has a name of its own %s" % str(street_names.keys()))
	# ---- the freeway: a route with a bend, ramps at Main Street, and two ramps placed by hand
	bd.pick_tool("freeway")
	for p in [Vector2(-700, 560), Vector2(500, 560), Vector2(1100, 300)]:
		bd.click(p)
	bd.finish_route()
	check(bd.can_approve(), "a freeway route with a bend can be approved")
	var roles := {}
	for part in bd.plan["parts"]:
		roles[str(part["role"])] = int(roles.get(str(part["role"]), 0)) + 1
	print("  freeway parts: ", roles, "; in the way: ", (bd.plan["hit"] as Array).size())
	check(int(roles.get("ramp", 0)) == 4 and int(roles.get("end", 0)) == 2 and int(roles.get("temporary", 0)) == 1, "four ramps at Main Street, an end piece at each end, a temporary roadway at the loose one")
	check((bd.plan["path"] as PackedVector2Array).size() > 8, "the bend is a curve, not a corner")
	var in_the_way: int = (bd.plan["hit"] as Array).size()
	bd.approve()
	check((s.state["works"] as Array).any(func(w): return str(w["role"]) == "end" and int(w["order"]) == 0), "work starts with the end piece at the end clicked first")
	bd.pick_tool("ramp")
	bd.click(Vector2(0, 560))
	bd.click(Vector2(140, 610))
	check(bd.can_approve() and str(bd._panel_text.text).contains("off the eastbound"), "a ramp placed by hand: a way off the eastbound side")
	bd.approve()
	bd.pick_tool("ramp")
	bd.click(Vector2(-200, 560))
	bd.click(Vector2(-340, 624))
	check(bd.can_approve() and str(bd._panel_text.text).contains("onto the eastbound") and str(bd._panel_text.text).contains("no road yet"), "another: a way onto the eastbound side, coming down where there's no road yet")
	bd.approve()
	var onramp: Dictionary = s.state["works"][-1]
	bd.pick_tool("ramp")
	bd.click(Vector2(0, 560))
	bd.click(Vector2(10, 590))
	check(bd.plan.is_empty(), "a ramp with its foot under the freeway is refused")
	bd.drop_tool()
	var buildings_before := (s.state["buildings"] as Array).size()
	_days(s, 1)
	check(str(blvd["status"]) == "building", "a day later the boulevard isn't open (no plop)")
	check((s.state["works"] as Array).filter(func(w): return int(w["stage"]) >= bd.last_stage(w)).is_empty(), "a day later no piece of the freeway is finished")
	var bad_jump := false
	for d in 150:
		var was := {}
		for w in s.state["works"]:
			was[str(w["id"])] = int(w["stage"])
		s.advance(1440.0)
		for w in s.state["works"]:
			if int(w["stage"]) - int(was[str(w["id"])]) > 1:
				bad_jump = true
	check(not bad_jump, "no piece of the freeway skips a stage in a day")
	check(str(blvd["status"]) == "open", "the boulevard opens in time")
	var gone := buildings_before - (s.state["buildings"] as Array).size()
	print("  after 5 months: %d buildings cleared (%d were in the freeway's way), families waiting %d" % [gone, in_the_way, int(float(s.state["waiting"]))])
	check(gone > 0, "buildings in the way were taken down")
	s.traffic.ensure()
	var lived_island: int = bd.zone_lots().filter(func(l): return int(l["stage"]) >= 0).size()
	check(lived_island == 0 and bd._cut_off == 1 and bd.status_line().contains("cut off"), "nothing is built in the zone while its streets are cut off from the town, and the readout says why")
	# A street at a slant from the old grid to the zone, and a backroad with a bend up from Ashby Road.
	bd.pick_tool("street")
	bd.click(Vector2(504, 608))
	bd.click(Vector2(600, 632))
	bd.finish_route()
	var slant: PackedVector2Array = bd.plan.get("path", PackedVector2Array())
	check(slant.size() == 2 and absf(slant[0].x - slant[1].x) > 50.0 and absf(slant[0].y - slant[1].y) > 10.0, "a street at a slant")
	bd.approve()
	bd.pick_tool("backroad")
	for p in [Vector2(640, 896), Vector2(640, 850), Vector2(720, 830)]:
		bd.click(p)
	bd.finish_route()
	check((bd.plan.get("path", PackedVector2Array()) as PackedVector2Array).size() > 4 and str(bd._panel_text.text).contains("1 bend"), "a backroad with a bend")
	bd.approve()
	var bendy: Dictionary = s.state["roads"][-1]
	bd.pick_tool("backroad")
	bd.click(Vector2(-340, 624))
	bd.click(Vector2(-248, 608))
	bd.finish_route()
	bd.approve()
	_days(s, 300)
	s.traffic.ensure()
	var open_secs: int = (s.state["works"] as Array).filter(func(w): return str(w["role"]) == "section" and int(w["stage"]) >= 6).size()
	var all_secs: int = (s.state["works"] as Array).filter(func(w): return str(w["role"]) == "section").size()
	print("  after 15 months: %s" % bd.status_line().replace("\n", " | "))
	check(open_secs == all_secs and bd.jobs().is_empty(), "the freeway and its ramps are finished in about a year and a quarter")
	check(str(bendy["status"]) == "open" and s.traffic.joined.has(str(bendy["id"])), "the bent backroad is open and joined to the town")
	var lived_zone: int = bd.zone_lots().filter(func(l): return int(l["stage"]) == 6).size()
	check(lived_zone > 0 and bd._cut_off == 0, "with a road to it the zone fills up (%d houses lived in)" % lived_zone)
	# ---- one network: cars go up the ramps, along the freeway and down again
	var kinds := {}
	for e in s.traffic.edges:
		if bool(e["ok"]):
			kinds[str(e["kind"])] = int(kinds.get(str(e["kind"]), 0)) + 1
	print("  the network: ", kinds)
	check(int(kinds.get("fwy", 0)) > 20 and int(kinds.get("exit", 0)) == 3 and int(kinds.get("entry", 0)) == 3 and int(kinds.get("end", 0)) == 4, "both carriageways, three ways off, three ways on, both end pieces")
	check(s.traffic.live.has(str(onramp["id"])), "the ramp that had no road at its foot is in use now a backroad reaches it")
	for k in 4800:
		s.traffic.step(0.25)
	print("  twenty minutes of traffic: ", s.traffic.took, "; on the freeway now: ", s.traffic.cars_on("fwy"))
	check(int(s.traffic.took["exit"]) > 0 and int(s.traffic.took["entry"]) > 0 and int(s.traffic.took["end"]) > 0, "cars take the ramps on and off, and the end pieces")
	var low := 0
	for c in s.traffic.cars:
		var node: Node3D = c["node"]
		var h := node.position.y - float(s.ground(node.position.x, node.position.z))
		if str(s.traffic.edges[int(c["e"])]["kind"]) == "fwy" and h < 6.5:
			low += 1
	check(low == 0, "cars on the freeway are up on its deck")
	# ---- manners: cars keep their distance, wait their turn, and the traffic still flows
	var close := 0
	var close_up := 0  # of those, on the freeway's deck
	var looks := 0
	var pace := 0.0
	for k in 3000:
		s.traffic.step(0.1)
		if k > 400 and k % 5 == 0:
			looks += 1
			var out: Array = s.traffic.cars.filter(func(c): return int(c["e"]) >= 0)
			for i in out.size():
				pace += float(out[i]["v"]) / out.size()
				var a: Vector3 = (out[i]["node"] as Node3D).position
				for j in range(i + 1, out.size()):
					var b: Vector3 = (out[j]["node"] as Node3D).position
					if absf(a.y - b.y) < 2.0 and Vector2(a.x - b.x, a.z - b.z).length() < 2.2:
						close += 1
						if a.y - float(s.ground(a.x, a.z)) > 5.0:
							close_up += 1
	print("  five minutes of traffic: %d cars, %d times two were on top of each other in %d looks, average %.1f m/s, gave way %d times, %d moved on out of a jam" % [
		s.traffic.cars.size(), close, looks, pace / looks, int(s.traffic.stats["waits"]), int(s.traffic.stats["unstuck"])])
	check(float(close) / looks < 0.5 and close_up == 0, "cars keep clear of one another, and nobody touches on the freeway or its merge lanes")
	check(int(s.traffic.stats["waits"]) > 20, "they stop and give way at junctions")
	check(pace / looks > 4.0 and int(s.traffic.stats["unstuck"]) < 8, "and the traffic keeps moving")
	var fast_lane := 0
	var slow_lane := 0
	for c in s.traffic.cars:
		if int(c["e"]) >= 0 and str(s.traffic.edges[int(c["e"])]["kind"]) == "fwy":
			if int(c["lane"]) == 1:
				fast_lane += 1
			else:
				slow_lane += 1
	check(fast_lane > 0 and slow_lane > 0, "the freeway has a fast lane and a slow one (%d and %d cars)" % [fast_lane, slow_lane])
	# The Kettle parked in a car's way: the car stops behind it and waits, rather than driving through it.
	var victim := {}
	for c in s.traffic.cars:
		if int(c["e"]) < 0:
			continue
		var on_edge: Dictionary = s.traffic.edges[int(c["e"])]
		if str(on_edge["kind"]) == "street" and str(on_edge["road"]) in ["street", "arterial"] and (on_edge["path"] as PackedVector2Array).size() == 2 \
				and float(c["v"]) > 5.0 and float(c["d"]) > 12.0 and float(on_edge["len"]) - float(c["d"]) > 70.0:
			victim = c
			break
	check(not victim.is_empty(), "there's a car on a straight street to park the Kettle in front of")
	if not victim.is_empty():
		var stuck_car: Node3D = victim["node"]
		var stuck_dir := Vector2(-sin(stuck_car.rotation.y), -cos(stuck_car.rotation.y))
		var park_at := Vector2(stuck_car.position.x, stuck_car.position.z) + stuck_dir * 32.0
		s.kettle.position = Vector3(park_at.x, s.ground(park_at.x, park_at.y) + 0.15, park_at.y)
		s.kettle.rotation = Vector3(0.0, stuck_car.rotation.y, 0.0)
		var held := false
		var closest := INF
		for k in 250:
			s.traffic.step(0.1)
			for c in s.traffic.cars:
				var at: Vector3 = (c["node"] as Node3D).position
				closest = minf(closest, Vector2(at.x - park_at.x, at.z - park_at.y).length())
			if float(victim["v"]) < 0.05 and Vector2(stuck_car.position.x - park_at.x, stuck_car.position.z - park_at.y).length() < 12.0:
				held = true
		check(held and closest > 3.4, "a car stops behind the Kettle parked in its lane, and none drives through it (nearest came %.1f m)" % closest)
		# And driven at the car it stopped, the Kettle stops against it rather than through it.
		var park_yaw: float = s.kettle.rotation.y
		var park_pos: Vector3 = s.kettle.position
		s.kettle.rotation.y = stuck_car.rotation.y + PI
		var least := INF
		for k in 90:
			s.drive_step(0.1, 1.0, 0.0)
			s.traffic.step(0.1)
			least = minf(least, s.traffic.room_at(Vector2(s.kettle.position.x, s.kettle.position.z), Vector2(-sin(s.kettle.rotation.y), -cos(s.kettle.rotation.y)), s.kettle.position.y))
		s.kettle_speed = 0.0
		s.kettle.rotation.y = park_yaw
		s.kettle.position = park_pos
		check(least > -0.3 and least < 3.0, "driven at a car, the Kettle stops against it, never in it (least room %.2f m)" % least)
		# Driven towards a junction, the Kettle is something cars on the side roads wait for; parked, it isn't.
		var stuck_on: Dictionary = s.traffic.edges[int(victim["e"])]
		var junction: Vector2 = s.traffic.pos[int(stuck_on["to"])]
		var short_of := junction - stuck_dir * 30.0
		s.kettle.position = Vector3(short_of.x, s.ground(short_of.x, short_of.y) + 0.15, short_of.y)
		s.kettle_speed = 10.0
		var coming: bool = s.traffic._kettle_coming(int(stuck_on["to"]), 3.2)
		s.kettle.rotation.y += PI
		var going: bool = s.traffic._kettle_coming(int(stuck_on["to"]), 3.2)
		s.kettle_speed = 0.0
		check(coming and not going and not s.traffic._kettle_coming(int(stuck_on["to"]), 3.2), "cars on a side road wait for the Kettle coming along the main one")
	# ---- merge lanes: a ramp's top opens onto a lane on the deck
	var joins_ok := true
	var gaps_found := 0
	for w in s.state["works"]:
		if str(w["role"]) != "ramp":
			continue
		var j: Dictionary = bd.ramp_join(w)
		joins_ok = joins_ok and absf(float(j["len"]) - bd.MERGE) < 1.0
		for sp in bd.route(str(w["fwy"]))["spans"]:
			gaps_found += (bd.lane_gaps(str(w["fwy"]), float(j["side"]), float(sp[0]), float(sp[1]), 4) as Array).size()
	check(joins_ok and gaps_found >= 6, "every ramp has an %d m merge lane on the deck, and the deck's wall is open beside it" % int(bd.MERGE))
	# A car's line on and off the freeway has deck under it all the way, a car's width each side.
	var off_deck := 0
	var ramp_edges := 0
	for e in s.traffic.edges:
		if str(e["kind"]) not in ["exit", "entry"]:
			continue
		ramp_edges += 1
		var line: PackedVector2Array = e["path"]
		var hs: PackedFloat32Array = e["h"]
		for i in line.size() - 1:
			if hs[i] < 0.999:
				continue
			var dir := (line[i + 1] - line[i]).normalized() if hs[i + 1] >= 0.999 else (line[i] - line[i - 1]).normalized()
			for side: float in [-1.0, 0.0, 1.0]:
				var q := line[i] + Vector2(-dir.y, dir.x) * side
				if float(bd.surface(q, float(s.ground(q.x, q.y)) + 7.5)) < float(s.ground(q.x, q.y)) + 6.5:
					off_deck += 1
	check(ramp_edges == 6 and off_deck == 0, "cars' lines through the merge lanes stay on the deck (%d ways on and off; %d points off it)" % [ramp_edges, off_deck])
	# ---- the monorail option: off until it's switched on; one line from a boulevard up onto the freeway; four kinds of station
	check(not (s.mono._buttons[0] as Button).visible and s.mono.status_line() == "", "the monorail's tools are out of sight until its option is switched on")
	s.mono.toggle()
	check((s.mono._buttons[0] as Button).visible and bool(s.state["monorail"]), "switched on, they're in the build bar")
	bd.pick_tool("monorail")
	bd.click(Vector2(300, -300))
	check(bd.plan.is_empty() and bd.points.is_empty(), "a line can't start on an ordinary street")
	bd.click(Vector2(-118, 760))
	bd.click(Vector2(-120, 612))
	bd.click(Vector2(-150, 560))
	bd.finish_route()
	check(bd.plan.is_empty() and bd.points.size() == 3, "a line with too little room to climb from the boulevard onto the freeway is refused")
	bd.drop()
	bd.click(Vector2(-112, 878))
	bd.click(Vector2(-118, 700))
	check(bd.plan.is_empty() and bd.points.size() == 2 and bd._finish_btn.visible, "two clicks along the boulevard start a line; it isn't a plan until it's finished")
	bd.click(Vector2(-300, 560))
	bd.click(Vector2(-640, 560))
	bd.finish_route()
	var line_text := str(bd._panel_text.text)
	check(bd.can_approve() and str(bd.plan["type"]) == "mono" and line_text.contains("Maple Boulevard") and line_text.contains("the freeway") and line_text.contains("climbing 7 m"),
		"one line: along the boulevard, across and up, and along the freeway")
	var segs: Array = bd.plan["segs"]
	check(segs.size() == 3 and str(segs[0]["host"]) == "road" and str(segs[1]["host"]) == "link" and str(segs[2]["host"]) == "fwy"
		and float(segs[1]["d1"]) - float(segs[1]["d0"]) >= 140.0, "it is made of three stretches, the middle one %d m across open ground" % int(float(segs[1]["d1"]) - float(segs[1]["d0"])))
	var in_its_way: int = (bd.plan["hit"] as Array).size()
	bd.approve()
	var hollow: Dictionary = s.state["mono_lines"][0]
	var hollow_len := Path.length(s.path(hollow))
	var climbs := true
	var h_before := 0.0
	for k in 101:
		var h_here: float = s.mono.h_at(hollow, hollow_len * k / 100.0)
		climbs = climbs and h_here >= h_before - 0.001
		h_before = h_here
	check(climbs and s.mono.h_at(hollow, 20.0) == 0.0 and s.mono.h_at(hollow, hollow_len - 20.0) == 1.0, "it runs at street height along the boulevard, climbs steadily, and is at the deck's height along the freeway")
	var link_beams: Array = (s.state["works"] as Array).filter(func(w): return str(w["role"]) == "beam" and w.has("py"))
	var pylons := 0
	var badly_stood := 0
	var too_low := 0
	var fwy_line: PackedVector2Array = bd.route(str(s.state["freeways"][0]["id"]))["path"]
	for w in link_beams:
		for q in w["py"]:
			pylons += 1
			if float(s.mono._stand(Vector2(float(q[0]), float(q[1])))) < 0.0:
				badly_stood += 1
		var piece: PackedVector2Array = s.path(w)
		for k in 9:
			var at_pt := Path.at(piece, Path.length(piece) * k / 8.0)
			if Path.nearest(fwy_line, at_pt).y < 23.0 and lerpf(float(w["h0"]), float(w["h1"]), k / 8.0) < 0.75:
				too_low += 1
	check(link_beams.size() >= 4 and pylons >= link_beams.size() and badly_stood == 0, "the stretch across is %d pieces on %d pylons of their own, none standing on a road, a ramp or a carriageway" % [link_beams.size(), pylons])
	check(too_low == 0, "and it is up at the deck's level before it comes over the freeway")
	print("  the line: %d m, %d pieces of beam; %d buildings in the way of the stretch across" % [int(hollow_len), s.mono._beams(str(hollow["id"])).size(), in_its_way])
	bd.pick_tool("monorail")
	bd.click(Vector2(-116, 800))
	bd.click(Vector2(-118, 640))
	bd.finish_route()
	check(bd.plan.is_empty(), "a second line where there's one already is refused")
	bd.pick_tool("st_stop")
	bd.click(Vector2(-113, 850))
	check(bd.can_approve() and str(bd._panel_text.text).contains("each side of the street"), "a street stop: a way up at each side of the street")
	var stop_sides := {}
	for band in bd.plan["bands"]:
		stop_sides[signf(Path.at(band[0], 3.0).x + 113.0)] = true
	check(stop_sides.size() == 2, "its two ways up stand on opposite sides, not in the middle")
	bd.approve()
	bd.pick_tool("st_main")
	bd.click(Vector2(-98, 745))
	check(bd.can_approve() and str(bd._panel_text.text).contains("station hall"), "a main station, its hall on the side clicked")
	bd.approve()
	bd.pick_tool("st_stop")
	bd.click(Vector2(-115, 790))
	check(bd.plan.is_empty(), "a station too close to another is refused")
	bd.pick_tool("st_frontage")
	bd.click(Vector2(-117, 790))
	check(bd.plan.is_empty(), "a freeway station is refused where the line runs along a boulevard")
	var across_at := Path.at(s.path(hollow), (float(segs[1]["d0"]) + float(segs[1]["d1"])) / 2.0)
	bd.pick_tool("st_stop")
	bd.click(across_at)
	check(bd.plan.is_empty(), "and no station goes on the stretch between the two roads")
	bd.pick_tool("st_parkride")
	bd.click(Vector2(-400, 530))
	check(bd.can_approve() and str(bd._panel_text.text).contains("parking lot") and str(bd._panel_text.text).contains("footbridge over the carriageway"), "a park-and-ride: a lot beside the freeway and a footbridge over the road")
	bd.approve()
	bd.pick_tool("st_frontage")
	bd.click(Vector2(-540, 560))
	check(bd.can_approve() and (bd.plan["roads"] as Array).size() == 2, "a frontage-road station: a road each side of the freeway")
	bd.approve()
	bd.pick_tool("st_frontage")
	bd.click(Vector2(-160, 560))
	check(bd.plan.is_empty(), "a station is refused where the line doesn't run")
	bd.drop_tool()
	_days(s, 1)
	s.mono.frame(0.1, true)
	check(s.mono._trains.is_empty() and not (s.state["works"] as Array).any(func(w): return str(w["role"]) in ["beam", "station"] and int(w["stage"]) >= 4), "a day later nothing of the monorail is finished, and no train runs")
	# With six crews at work and a long line of words to show, the readout still fits on the screen.
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + 10.0 * 60.0
	while not s.working_hours():
		s.state["t_min"] = float(s.state["t_min"]) + 1440.0
	s.advance(30.0)
	s._hud_t = 0.0
	s._update_hud(0.1)
	await process_frame
	await process_frame
	var readout: Rect2 = s._hud_right.get_global_rect()
	check(str(s._hud_right.text).contains("Road work: ") and readout.position.x >= 0.0 and readout.end.x <= 1280.0 and readout.size.x <= 640.0,
		"the readout stays on the screen while six crews are at work (%d to %d px across)" % [int(readout.position.x), int(readout.end.x)])
	_days(s, 110)
	var st_open: Array = s.mono._stations("", true)
	print("  ", s.mono.status_line())
	var monday := int(float(s.state["t_min"]) / 1440.0) + 1
	while (6 + monday) % 7 != 1:
		monday += 1
	s.state["t_min"] = monday * 1440.0 + 10.0 * 60.0
	s.mono.frame(0.1, true)
	check(bd.jobs().is_empty() and st_open.size() == 4 and s.mono._trains.size() == 1, "four months on: the line and all four stations are open, and a train runs")
	check((s.state["roads"] as Array).filter(func(r): return str(r["kind"]) == "frontage" and s.is_open(r)).size() == 2, "the two frontage roads are built")
	var names := {}
	for w in st_open:
		names[s.mono.station_name(w)] = true
	check(names.size() == 4, "each station has a name of its own: %s" % ", ".join(names.keys()))
	var train: Dictionary = s.mono._trains.values()[0]
	var car0: Node3D = train["cars"][0]
	var stopped := 0
	var lowest := INF
	var highest := 0.0
	var steepest := 0.0
	for k in 1000:
		s.mono.frame(0.25, true)
		if float(train["wait"]) > 0.0:
			stopped += 1
		var up: float = car0.position.y - float(s.ground(car0.position.x, car0.position.z))
		lowest = minf(lowest, up)
		highest = maxf(highest, up)
		steepest = maxf(steepest, absf(car0.rotation.x))
	check(lowest < 8.0 and highest > 14.0 and steepest > 0.02 and stopped > 60, "the train runs from the boulevard up onto the freeway and back (%.1f to %.1f m up), nose up on the climb, and waits at its stations" % [lowest, highest])
	# ---- people ride it
	s.state["t_min"] = monday * 1440.0
	var stop_rec: Dictionary = st_open.filter(func(w): return str(w["kind"]) == "st_stop")[0]
	var lot_rec: Dictionary = st_open.filter(func(w): return str(w["kind"]) == "st_parkride")[0]
	var near_stop: Vector2 = s.mono.catchment(stop_rec)
	_days(s, 1)
	var monday_rides := 0.0
	var quiet := 0
	for w in st_open:
		monday_rides += float(w.get("yday", 0.0))
		if float(w.get("yday", 0.0)) < 5.0:
			quiet += 1
	print("  a Monday on the line: %d rides; %d homes and %d jobs' worth within a walk of the street stop; %s" % [int(monday_rides), int(near_stop.x), int(near_stop.y), s.mono.status_line()])
	check(monday_rides > 150.0 and quiet == 0 and s.mono.status_line().contains("yesterday %d" % int(monday_rides)), "on a weekday people ride from every station, and the readout says how many")
	s.state["t_min"] = monday * 1440.0 + 1440.0 + 7.75 * 60.0
	var rush: float = s.mono.rate(stop_rec, 7.75)
	check(rush > s.mono.rate(stop_rec, 12.0) * 3.0 and s.mono.rate(stop_rec, 3.0) == 0.0 and s.mono.rate(lot_rec, 7.75) > s.mono.rate(lot_rec, 17.25),
		"most ride to work in the morning; nobody at three in the night; the park-and-ride's riders leave in the morning")
	_days(s, 5)
	check((6 + int(float(s.state["t_min"]) / 1440.0)) % 7 == 0, "(it is now Sunday)")
	var saturday_rides := 0.0
	for w in st_open:
		saturday_rides += float(w.get("yday", 0.0))
	check(saturday_rides > 20.0 and saturday_rides < monday_rides * 0.6, "fewer ride on a Saturday (%d against %d)" % [int(saturday_rides), int(monday_rides)])
	# What's seen of it: on a weekday morning people come up, wait, and board; those getting off walk away.
	s.state["t_min"] = (monday + 7) * 1440.0 + 7.6 * 60.0
	var most_waiting := 0
	var most_aboard := 0.0
	var walked_off := false
	for k in 1500:
		s.mono.frame(0.1, true)
		var waiting_now := 0
		for pl in s.mono._plats.values():
			for fg in pl["figs"]:
				if str(fg["mode"]) == "wait":
					waiting_now += 1
				elif str(fg["mode"]) == "out":
					walked_off = true
		most_waiting = maxi(most_waiting, waiting_now)
		most_aboard = maxf(most_aboard, float(train["load"]))
	check(most_waiting >= 4 and most_aboard >= 4.0 and walked_off, "in the morning people wait on the platforms (%d at most), the train takes them (%d aboard at most), and those getting off walk away" % [most_waiting, int(most_aboard)])
	s.state["t_min"] = (monday + 7) * 1440.0 + 11.0 * 60.0
	s.mono.frame(1.1, false)
	var lot_midday := int(s.mono._plats[str(lot_rec["id"])]["lot_n"])
	s.state["t_min"] = (monday + 7) * 1440.0 + 2.0 * 60.0
	s.mono.frame(1.1, false)
	var lot_night := int(s.mono._plats[str(lot_rec["id"])]["lot_n"])
	check(lot_midday > 25 and lot_night < 8, "the park-and-ride's lot is full at midday (%d cars) and all but empty at night (%d)" % [lot_midday, lot_night])
	for k in 800:
		s.mono.frame(0.25, true)
	var parked_at := car0.position
	var left_waiting := 0
	for k in 80:
		s.mono.frame(0.25, true)
	for pl in s.mono._plats.values():
		left_waiting += (pl["figs"] as Array).size()
	check(car0.position.distance_to(parked_at) < 0.01 and left_waiting == 0, "in the small hours the train stands at the end of the line and the platforms are empty")
	s.state["t_min"] = (monday + 7) * 1440.0 + 10.0 * 60.0
	s.mono.toggle()
	check(not (s.mono._buttons[0] as Button).visible and s.mono._trains.size() == 1, "switched off again, the tools go; what's built stays")
	# ---- the Kettle goes up the end piece, along the deck, and can't drive off the side (the cars kept off the road
	# meanwhile: these are about the road, and the Kettle now stops for a car in its way)
	var traffic_cars: Array = s.traffic.cars
	s.traffic.cars = []
	s.kettle.position = Vector3(-845.0, s.ground(-845.0, 560.0) + 0.15, 560.0)
	s.kettle.rotation = Vector3(0.0, -PI / 2.0, 0.0)  # heading east
	s._set_mode("drive", false)
	for k in 400:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	var up_h: float = s.kettle.position.y - float(s.ground(s.kettle.position.x, s.kettle.position.z))
	check(s.kettle.position.x > -600.0 and absf(up_h - 7.15) < 0.3 and s.kettle_up(), "the Kettle drives up the end piece onto the deck (%.1f m up)" % up_h)
	s.kettle.rotation.y = 0.0  # north, toward the edge
	s.kettle_speed = 0.0
	for k in 200:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	check(s.kettle_up() and absf(s.kettle.position.z - 560.0) < 15.5, "and stops at the edge of the deck")
	s.toggle_walk()
	check(s.mode == "drive", "nobody gets out up there")
	# From the slow lane, across the merge lane, down the eastbound exit to Main Street.
	var drift := deg_to_rad(6.2)
	s.kettle.position = Vector3(60.0, float(s.ground(60.0, 560.0)) + 7.15, 568.1)
	s.kettle.rotation = Vector3(0.0, atan2(-cos(drift), -sin(drift)), 0.0)
	s.kettle_speed = 0.0
	var top_h := 0.0
	for k in 900:
		if s.kettle.position.x >= 154.0:
			s.kettle.rotation.y = -PI / 2.0
			if top_h == 0.0:
				top_h = s.kettle.position.y - float(s.ground(s.kettle.position.x, s.kettle.position.z))
		s.drive_step(1.0 / 30.0, 0.5 if s.kettle_speed < 12.0 else 0.0, 0.0)
		if s.kettle.position.x > 276.0:
			break
	check(top_h > 6.8 and s.kettle.position.x > 276.0 and not s.kettle_up(), "the Kettle leaves the deck by the merge lane and drives down the ramp to Main Street (%.1f m up at the ramp's top)" % top_h)
	s.kettle.position = Vector3(280.0, s.ground(280.0, 650.0) + 0.15, 650.0)
	s.kettle.rotation.y = 0.0
	s.kettle_speed = 0.0
	for k in 300:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	check(s.kettle.position.z < 540.0 and not s.kettle_up(), "on Main Street it passes under the freeway")
	s.traffic.cars = traffic_cars
	s.kettle_speed = 0.0
	s._set_mode("free", false)
	# ---- taking down, renovating, rebuilding, putting up (19 Dec)
	_works(s)
	# ---- weekends, the dial, saving
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 10080.0) * 10080.0 + 1440.0 + 600.0  # the Sunday after, 10 am
	check(s.weekday() == 0 and not s.working_hours(), "no work on a Sunday")
	s.try_dial()
	check(s._firing > 0.0 or str(s.state.get("goal", "")) != "", "the dial answers")
	s.state["speed"] = 0
	check(s.save() and FileAccess.file_exists(SAVE) and not FileAccess.file_exists(SAVE + ".tmp"), "saves to its own file")
	var after := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	check(after == before, "the 1827 save is untouched")
	var saved_t := float(s.state["t_min"])
	var lived := int(s.cedar_counts()["lived_in"])
	var saved_roads := (s.state["roads"] as Array).size()
	var rides_saved := 0.0
	for w in s.mono._stations("", true):
		rides_saved += float(w.get("yday", 0.0))
	s.queue_free()
	await process_frame
	var s2: Node3D = await _open(SAVE)
	s2.traffic.ensure()
	check(absf(float(s2.state["t_min"]) - saved_t) < 0.01 and int(s2.cedar_counts()["lived_in"]) == lived and (s2.state["roads"] as Array).size() == saved_roads, "loads where it left off")
	check(s2.traffic.live.size() == 8 and Path.length(s2.path(s2.rec(str(bendy["id"])))) > 100.0, "with its ramps in use and its bent road still bent")
	await process_frame
	var rides_kept := 0.0
	for w in s2.mono._stations("", true):
		rides_kept += float(w.get("yday", 0.0))
	check(s2.mono._trains.size() == 1 and not bool(s2.state["monorail"]) and (s2.mono.segs_of(s2.state["mono_lines"][0]) as Array).size() == 3
		and absf(rides_kept - rides_saved) < 0.5 and s2.mono._plats.size() == 4, "and its monorail running over all three stretches, its stations' counts kept, the option as it was left")
	s2.queue_free()
	await process_frame
	# ---- a file that isn't a town is kept, not written over
	var junk := FileAccess.open(SAVE, FileAccess.WRITE)
	junk.store_string("{ not a town")
	junk.close()
	var s3: Node3D = await _open(SAVE)
	var kept := false
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("larkin_check.unreadable-"):
			kept = true
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	check(s3.built_ok and kept, "a save it can't read is set aside under another name, and a new town started")
	s3.queue_free()
	await process_frame
	# ---- a town saved by the 5 Dec build (a freeway half built, two zones) opens and carries on
	var packed := FileAccess.get_file_as_bytes("res://expansions/larkin-hollow-1955/fixtures/town_5dec_build.json.gz")
	var old := FileAccess.open(OLD, FileAccess.WRITE)
	old.store_buffer(packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	old.close()
	var s4: Node3D = await _open(OLD)
	check(s4.built_ok and (s4.state["freeways"] as Array).size() == 1 and (s4.state["works"] as Array).size() == 27, "a town saved by the 5 Dec build opens, its freeway part built")
	var feet_on_main := 0
	for w in s4.state["works"]:
		if str(w["role"]) == "ramp" and absf(float(w["b"][0]) - 280.0) < 0.5:
			feet_on_main += 1
	check(feet_on_main == 4, "its ramps, which stopped short of Main Street, now reach it")
	_days(s4, 330)
	s4.traffic.ensure()
	check(s4.build.jobs().is_empty() and s4.traffic.live.size() == 6, "and its freeway is finished, all four ramps and both end pieces in use")
	check(s4.build.status_line().contains("cut off"), "its zones, laid out with no road to them, say so")
	s4.state["speed"] = 0
	check(s4.save(), "and it saves again")
	s4.queue_free()
	await process_frame
	# ---- a town saved by the 8 Dec build (a line on a boulevard and one on a freeway, part built, before lines
	# could change roads and before ramps had merge lanes) opens and carries on
	packed = FileAccess.get_file_as_bytes("res://expansions/larkin-hollow-1955/fixtures/town_8dec_build.json.gz")
	old = FileAccess.open(OLD, FileAccess.WRITE)
	old.store_buffer(packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	old.close()
	var s5: Node3D = await _open(OLD)
	var old_lines: Array = s5.state["mono_lines"]
	var old_ramps: Array = (s5.state["works"] as Array).filter(func(w): return str(w["role"]) == "ramp")
	check(s5.built_ok and old_lines.size() == 2 and not old_lines[0].has("segs") and (s5.mono.segs_of(old_lines[0]) as Array).size() == 1
		and (s5.mono.segs_of(old_lines[1]) as Array)[0]["host"] == "fwy", "a town saved by the 8 Dec build opens: its two lines are each one stretch along one road")
	check(old_ramps.size() == 4 and old_ramps.all(func(w): return w.has("bands")) and float(s5.build.ramp_join(old_ramps[0])["len"]) > 80.0,
		"its %d ramps, built before merge lanes, have them now, and the ground for them (%s)" % [old_ramps.size(), ", ".join(old_ramps.map(func(w): return "%d m" % int(float(s5.build.ramp_join(w)["len"]))))])
	var under_lanes := 0
	for w in old_ramps:
		under_lanes += (s5.build.doomed([[Path.of({"pts": w["bands"][0][0]}), float(w["bands"][0][1])]])["hit"] as Array).size()
	check(under_lanes == 0, "nothing is left standing under a merge lane")
	_days(s5, 120)
	var old_monday := int(float(s5.state["t_min"]) / 1440.0) + 1
	while (6 + old_monday) % 7 != 1:
		old_monday += 1
	s5.state["t_min"] = old_monday * 1440.0
	_days(s5, 1)
	s5.state["t_min"] = float(s5.state["t_min"]) + 600.0
	s5.mono.frame(0.1, true)
	var old_rides := 0.0
	for w in s5.mono._stations("", true):
		old_rides += float(w.get("yday", 0.0))
	var old_train: Dictionary = s5.mono._trains.values()[0]
	var old_car: Node3D = old_train["cars"][0]
	var old_from := old_car.position
	for k in 200:
		s5.mono.frame(0.25, true)
	check(s5.build.jobs().is_empty() and s5.mono._trains.size() == 2 and s5.mono._stations("", true).size() == 4 and old_car.position.distance_to(old_from) > 20.0,
		"its lines and stations are finished by today's crews, and a train runs on each")
	check(old_rides > 40.0, "and people ride them (%d rides on a Monday)" % int(old_rides))
	s5.state["speed"] = 0
	check(s5.save(), "and it saves again")
	s5.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD))
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)



## The tools for single buildings: take one down, renovate one, rebuild one, put up a shop beside a road.
func _works(s: Node3D) -> void:
	var w = s.works
	var house: Dictionary = {}
	var other: Dictionary = {}
	var shop: Dictionary = {}
	var court: Dictionary = {}
	for b in s.state["buildings"]:
		if str(b["type"]) == "courthouse":
			court = b
		elif str(b["kind"]) == "house" and int(b.get("stage", 6)) == 6 and not b.has("doomed"):
			if house.is_empty():
				house = b
			elif other.is_empty() and Vector2(float(b["x"]), float(b["z"])).distance_to(Vector2(float(house["x"]), float(house["z"]))) > 60.0:
				other = b
		elif str(b["kind"]) == "shop" and shop.is_empty() and not b.has("doomed"):
			shop = b
	if not s.build.bar_open():
		s.build.toggle_bar()
	s.build.pick_tool("take_down")
	s.build.click(Vector2(float(court["x"]), float(court["z"])))
	check(s.build.plan.is_empty(), "the courthouse can't be taken down")
	var hid := str(house["id"])
	s.build.click(Vector2(float(house["x"]), float(house["z"])))
	check(str(s.build.plan.get("type", "")) == "works_take_down" and s.build.can_approve() and str(s.build._panel_text.text).contains("family moves out"),
		"a house can be taken down: %s" % str(s.build._panel_text.text).get_slice("town.", 0))
	s.build.approve()
	check(not (s.state["wrecking"] as Array).is_empty() and bool(s.state["wrecking"][0]["crew"]), "a wrecking crew has it")
	_days(s, 10)
	check(s.rec(hid).is_empty() and (s.state["wrecking"] as Array).is_empty(), "in a few working days it's gone")
	# Renovating a shop: new paint, another storey.
	var sid := str(shop["id"])
	var h0 := float(shop["h"])
	var c0 := str(shop["col"])
	s.build.pick_tool("renovate")
	s.build.click(Vector2(float(shop["x"]), float(shop["z"])))
	w.spec["col"] = 2
	w.spec["storey"] = true
	w._plan_renovate()
	check(str(s.build.plan.get("type", "")) == "works_renovate" and s.build.can_approve(), "a shop can be renovated")
	s.build.approve()
	_days(s, 30)
	check(float(s.rec(sid)["h"]) > h0 + 3.0 and str(s.rec(sid)["col"]) != c0 and (s.state["renovations"] as Array).is_empty(), "renovated: new paint, another storey (%.1f m)" % float(s.rec(sid)["h"]))
	# Rebuilding a house as a split-level.
	var oid := str(other["id"])
	s.build.pick_tool("rebuild")
	s.build.click(Vector2(float(other["x"]), float(other["z"])))
	w.spec["type"] = 1
	w._plan_rebuild()
	var ok_rebuild: bool = s.build.can_approve()
	if not ok_rebuild:
		w.spec["type"] = 2
		w._plan_rebuild()
		ok_rebuild = s.build.can_approve()
	check(ok_rebuild, "a house can be rebuilt as something newer: %s" % str(s.build._panel_text.text).get_slice(".", 0))
	s.build.approve()
	_days(s, 14)
	var new_lot: Dictionary = {}
	for b in s.state["buildings"]:
		if str(b.get("estate", "")).begins_with("rebuilt_"):
			new_lot = b
	check(s.rec(oid).is_empty() and not new_lot.is_empty(), "the old house comes down and a new lot is there for the builders")
	# Putting up a shop beside a road.
	var placed := false
	for r in s.state["roads"]:
		if placed or not s.is_open(r) or str(r["kind"]) not in ["street", "arterial"]:
			continue
		var line: PackedVector2Array = s.path(r)
		if line.size() < 2 or Path.length(line) < 80.0:
			continue
		var mid := Path.at(line, Path.length(line) / 2.0)
		var dir := (line[1] - line[0]).normalized()
		for side: float in [-1.0, 1.0]:
			var p := mid + Vector2(-dir.y, dir.x) * side * 26.0
			s.build.pick_tool("place_shop")
			s.build.click(p)
			if s.build.can_approve():
				s.build.approve()
				placed = true
				break
			s.build.drop()
	check(placed, "a shop can be put up beside a road")
	var shop_lot: Dictionary = {}
	for b in s.state["buildings"]:
		if str(b.get("estate", "")).begins_with("placed_"):
			shop_lot = b
	_days(s, 45)
	check(not shop_lot.is_empty() and int(shop_lot["stage"]) >= 5, "and the builders put it up (stage %d)" % int(shop_lot.get("stage", -1)))
	check(int(new_lot.get("stage", -1)) >= 1 or float(s.state["waiting"]) < 1.0, "the rebuilt lot is started once there's a family for it (stage %d)" % int(new_lot.get("stage", -1)))
	s.build.toggle_bar()
