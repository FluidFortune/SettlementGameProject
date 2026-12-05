extends SceneTree
## Headless checks for the Hill Valley Scenario prototype: it builds, runs, drives, builds out
## Cedar Heights over time, saves to its own file and never touches the 1827 game's save.
##   godot --headless --path game -s res://expansions/larkin-hollow-1955/check_larkin.gd

const SAVE := "user://larkin_check.json"
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main_save := "res://saves/settlement_save.json"
	var before := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	var t0 := Time.get_ticks_msec()
	var s: Node3D = load("res://expansions/larkin-hollow-1955/larkin.tscn").instantiate()
	s.set("save_path", SAVE)
	root.add_child(s)
	await process_frame
	await process_frame
	print("  built in %d ms" % (Time.get_ticks_msec() - t0))
	check(s.built_ok, "the scenario builds")
	var st: Dictionary = s.state
	var kits := 0
	for b in st["buildings"]:
		if str(b["kind"]) == "kit":
			kits += 1
	var houses := (st["buildings"] as Array).filter(func(b): return str(b["kind"]) == "house").size()
	var shops := (st["buildings"] as Array).filter(func(b): return str(b["kind"]) == "shop").size()
	print("  roads %d, kit buildings %d, shops %d, houses %d" % [(st["roads"] as Array).size(), kits, shops, houses])
	var spec_ids := {}
	for b in s.kit["buildings"]:
		spec_ids[str(b["id"])] = true
	var placed := {}
	for b in st["buildings"]:
		placed[str(b["type"])] = true
	var missing: Array = spec_ids.keys().filter(func(k): return not placed.has(k))
	check(missing.is_empty(), "every building in the kit is in the town (missing: %s)" % str(missing))
	var zones := {}
	for b in st["buildings"]:
		zones[str(b["zone"])] = true
	check(zones.size() == 9, "buildings in all nine zones (%d)" % zones.size())
	check(houses > 300, "neighbourhoods of houses")
	var cc: Dictionary = s.cedar_counts()
	print("  Cedar Heights: ", cc)
	check(int(cc["lots"]) == 140, "Cedar Heights has 140 lots")
	var stages := {}
	for b in st["buildings"]:
		if str(b["kind"]) == "lot":
			stages[int(b["stage"])] = true
	check(stages.size() == 7, "lots at every stage, surveyed to lived in")
	check(s.landmarks.has("clock_tower") and s.landmarks.has("old_cedar") and s.landmarks.has("hale_cabin"), "the landmarks")
	check(s.graph.size() > 50, "a road network for traffic (%d junctions)" % s.graph.size())
	# Overlaps: no two buildings share ground.
	var overlap := 0
	var cells := {}
	for b in st["buildings"]:
		if str(b["kind"]) in ["tree"] or str(b["type"]) in ["stadium", "drive_in_lot"]:
			continue
		var key := Vector2i(roundi(float(b["x"])), roundi(float(b["z"])))
		if cells.has(key):
			overlap += 1
		cells[key] = true
	check(overlap == 0, "no two buildings on the same spot")
	# Cars move.
	var car: Node3D = s._cars[0]["node"]
	var p0 := car.position
	for k in 30:
		await process_frame
	check(car.position.distance_to(p0) > 0.1, "traffic moves")
	# Driving.
	var k0: Vector3 = s.kettle.position
	s._set_mode("drive", false)
	for k in 120:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	check(s.kettle.position.distance_to(k0) > 20.0, "the Kettle drives (%.0f m)" % s.kettle.position.distance_to(k0))
	for k in 120:
		s.drive_step(1.0 / 30.0, -1.0, 0.0)
	# Building out over time: twelve weeks.
	s.state["t_min"] = 2.0 * 1440.0 + 7.0 * 60.0  # Monday 17 Oct, 7 am
	var before_cc: Dictionary = s.cedar_counts()
	var steps := 0
	for k in 84 * 48:
		s.advance(30.0)
	var after_cc: Dictionary = s.cedar_counts()
	print("  after twelve weeks: ", after_cc)
	check(int(after_cc["lived_in"]) > int(before_cc["lived_in"]), "families move in as houses are finished")
	check(int(after_cc["waiting"]) < int(before_cc["waiting"]), "crews break new ground")
	# Nothing jumps: one working day moves a lot by at most one stage.
	var snap := {}
	for b in s.state["buildings"]:
		if str(b["kind"]) == "lot":
			snap[str(b["id"])] = int(b["stage"])
	for k in 48:
		s.advance(30.0)
	var jumped := 0
	for b in s.state["buildings"]:
		if str(b["kind"]) == "lot" and int(b["stage"]) - int(snap[str(b["id"])]) > 1:
			jumped += 1
	check(jumped == 0, "no lot skips a stage in a day")
	# Weekends: nobody works on Sunday.
	s.state["t_min"] = 8.0 * 1440.0 + 10.0 * 60.0  # Sunday 23 Oct, 10 am
	check(not s.working_hours(), "no work on a Sunday")
	s.kettle_speed = 0.0
	s._set_mode("free", false)
	s.try_dial()
	check(s._firing > 0.0 or str(s.state.get("goal", "")) != "", "the dial answers")
	s.state["speed"] = 0
	s.save()
	check(FileAccess.file_exists(SAVE), "saves to its own file")
	var after := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	check(after == before, "the 1827 save is untouched")
	var saved_t := float(s.state["t_min"])
	var lived := int(s.cedar_counts()["lived_in"])
	s.queue_free()
	await process_frame
	var s2: Node3D = load("res://expansions/larkin-hollow-1955/larkin.tscn").instantiate()
	s2.set("save_path", SAVE)
	root.add_child(s2)
	await process_frame
	check(absf(float(s2.state["t_min"]) - saved_t) < 0.01 and int(s2.cedar_counts()["lived_in"]) == lived, "loads where it left off")
	s2.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)
