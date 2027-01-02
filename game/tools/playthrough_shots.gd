extends SceneTree
## Renders screenshots for the build log from a real playthrough: a new world
## is started and the simulation runs hour by hour on its own priorities (the
## only player actions are the ones listed below, as a player would click them).
## Nothing is posed: figures stand where the simulation put them at that hour.
##
## Run (needs a display; on a server use Xvfb):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --path game -s res://tools/playthrough_shots.gd [-- cabin | -- land | -- valley | -- water | -- neighbors]
## With no argument: the livestock year (build-log step 13). With "cabin": the
## log cabin and moonlit nights (step 14). Shots are written to user://shots/.

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Units = preload("res://scripts/ui/units.gd")
const Household = preload("res://scripts/simulation/household.gd")

var main: Node3D
var sim: Simulation
var rig: Node3D
var out_dir := "user://shots"
var journal: Array[String] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	if main.get("sim") == null:
		push_error("The main scene failed to start.")
		quit(1)
		return
	sim = main.sim
	rig = main.get_node("CameraRig")
	sim.logged.connect(func(line: String): journal.append(line))
	sim.new_world()  # the default world and weather, as a new player gets them
	sim.set_speed(0)
	await _frames(2)
	if OS.get_cmdline_user_args().has("sofar"):
		await _run_sofar()
		return
	if OS.get_cmdline_user_args().has("director"):
		await _run_director()
		return
	if OS.get_cmdline_user_args().has("title"):
		await _run_title()
		return
	if OS.get_cmdline_user_args().has("ways"):
		await _run_ways()
		return
	if OS.get_cmdline_user_args().has("hungry"):
		await _run_hungry()
		return
	if OS.get_cmdline_user_args().has("sickness"):
		await _run_sickness()
		return
	if OS.get_cmdline_user_args().has("country"):
		await _run_country()
		return
	if OS.get_cmdline_user_args().has("sites"):
		await _run_sites()
		return
	if OS.get_cmdline_user_args().has("meadows"):
		await _run_meadows()
		return
	if OS.get_cmdline_user_args().has("cabin"):
		await _run_cabin()
		return
	if OS.get_cmdline_user_args().has("land"):
		await _run_land()
		return
	if OS.get_cmdline_user_args().has("valley"):
		await _run_valley()
		return
	if OS.get_cmdline_user_args().has("water"):
		await _run_water()
		return
	if OS.get_cmdline_user_args().has("neighbors"):
		await _run_neighbors()
		return
	if OS.get_cmdline_user_args().has("exchange"):
		await _run_exchange()
		return
	if OS.get_cmdline_user_args().has("step33"):
		await _run_step33()
		return
	if OS.get_cmdline_user_args().has("town"):
		await _run_town()
		return
	if OS.get_cmdline_user_args().has("look"):
		await _run_look()
		return
	if OS.get_cmdline_user_args().has("review"):
		await _run_review()
		return
	if OS.get_cmdline_user_args().has("panel"):
		await _run_panel()
		return
	if OS.get_cmdline_user_args().has("lend"):
		await _run_lend()
		return
	if OS.get_cmdline_user_args().has("paths"):
		await _run_paths()
		return
	if OS.get_cmdline_user_args().has("hay"):
		await _run_hay()
		return
	if OS.get_cmdline_user_args().has("grass"):
		await _run_grass()
		return
	if OS.get_cmdline_user_args().has("looking"):
		await _run_looking()
		return
	if OS.get_cmdline_user_args().has("carry"):
		await _run_carry()
		return
	if OS.get_cmdline_user_args().has("reed"):
		await _run_reed()
		return
	if OS.get_cmdline_user_args().has("pasture"):
		await _run_pasture()
		return
	if OS.get_cmdline_user_args().has("barnyard"):
		await _run_barnyard()
		return
	if OS.get_cmdline_user_args().has("winter"):
		await _run_winter()
		return
	if OS.get_cmdline_user_args().has("learning"):
		await _run_learning()
		return
	if OS.get_cmdline_user_args().has("saves"):
		await _run_saves()
		return
	if OS.get_cmdline_user_args().has("step30"):
		await _run_step30()
		return
	if OS.get_cmdline_user_args().has("step29"):
		await _run_step29()
		return
	if OS.get_cmdline_user_args().has("step28"):
		await _run_step28()
		return
	if OS.get_cmdline_user_args().has("step27"):
		await _run_step27()
		return
	if OS.get_cmdline_user_args().has("step26"):
		await _run_step26()
		return
	if OS.get_cmdline_user_args().has("step25"):
		await _run_step25()
		return
	if OS.get_cmdline_user_args().has("step24"):
		await _run_step24()
		return
	if OS.get_cmdline_user_args().has("visitors"):
		await _run_visitors()
		return
	if OS.get_cmdline_user_args().has("bridge"):
		await _run_bridge()
		return
	if OS.get_cmdline_user_args().has("step21"):
		await _run_step21()
		return
	if OS.get_cmdline_user_args().has("cold"):
		await _run_cold()
		return
	if OS.get_cmdline_user_args().has("curing"):
		await _run_curing("decline" if OS.get_cmdline_user_args().has("decline") else "accept")
		return
	if OS.get_cmdline_user_args().has("garden"):
		await _run_pratt_garden()
		return
	var home: Vector3 = main.homestead_position

	# The player's only actions: a barn and a chicken coop in the first spring.
	var barn_at := _find_spot("barn", home, 14.0, 30.0)
	var coop_at := _find_spot("chicken_coop", home, 8.0, 14.0)
	_advance_to(4, 10, 9)
	sim.place_structure("barn", barn_at.x, barn_at.z, 0.0)
	sim.place_structure("chicken_coop", coop_at.x, coop_at.z, 0.0)
	print("barn at ", barn_at, " coop at ", coop_at)

	# Early summer, mid-morning: haying, the cow at pasture, pigs in the woods.
	_advance_to(7, 2, 10)
	await _settle()
	_look(home + Vector3(14, 0, 8), 62.0, -32.0, 200.0)
	await _shot("16_summer_animals")
	var cow: Node3D = main._animal_views.values()[0]
	_look(cow.position, 13.0, -20.0, 215.0)
	await _shot("17_bessie_at_pasture")
	_look(home + Vector3(-6, 0, 6), 16.0, -28.0, 160.0)
	await _shot("18_hens_in_the_yard")
	# The animal card, from clicking Bessie.
	main._hud.show_animal(str(sim.living_animals("cow")[0]["id"]))
	_look(cow.position, 20.0, -25.0, 215.0)
	await _shot("19_bessie_card")
	main._hud._card.visible = false

	# Butchering when the cold comes.
	var day := _advance_until_butchering()
	await _settle()
	print("butchering day: ", sim.clock.date_text())
	_look(home + Vector3(5, 0, 6), 24.0, -26.0, 200.0)
	await _shot("20_butchering")

	# Deep winter: the cow and pigs in by the barn, hay in the loft, snow.
	_advance_to(1, 20, 11)
	await _settle()
	_look((barn_at + home) / 2.0 + Vector3(0, 0, 4), 34.0, -28.0, 20.0)
	await _shot("21_winter_barn")
	print("winter: hay %d kg, food %s" % [roundi(float(sim.stock["hay"])), sim.food_breakdown()])

	# Spring: Rose's litter.
	_advance_to(4, 28, 10)
	await _settle()
	var piglets: Array = sim.living_animals("pig")
	var near: Vector3 = main._animal_views[str(piglets[0]["id"])].position
	_look(near, 14.0, -24.0, 200.0)
	await _shot("22_piglets")
	print("pigs now: ", piglets.size())
	var f := FileAccess.open(out_dir + "/journal.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


func _find_spot(type_id: String, home: Vector3, rmin: float, rmax: float) -> Vector3:
	var t: Dictionary = sim.structure_types[type_id]
	var fp: Dictionary = t.get("footprint", {})
	for r in range(int(rmin), int(rmax) + 1, 2):
		for k in 24:
			var a := TAU * k / 24.0
			var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
			if main.placement_problem(p, float(fp.get("width", 4)), float(fp.get("depth", 4)), 0.0) == "":
				return p
	return home + Vector3(rmin, 0, 0)


## Runs the simulation hour by hour until the given date and hour (this year or next).
func _advance_to(month: int, d: int, hour: int) -> void:
	var guard := 0
	while not (sim.clock.month == month and sim.clock.day == d and sim.clock.hour == hour) and guard < 24 * 400:
		sim.step_hour()
		guard += 1


func _advance_until_butchering() -> int:
	var guard := 0
	while guard < 24 * 200:
		sim.step_hour()
		guard += 1
		for m in sim.household.members:
			if str(sim.task_of(m).get("action", "")) == "butcher" and str(m.get("place", "")) == "site":
				return guard
	return guard


## Lets figures reach their places (as if the player had been watching).
func _settle() -> void:
	main._sync_people()
	main._sync_animals()
	for v in main._views.values():
		v.position = v.target
		if v.ground.is_valid():
			v.position.y = v.ground.call(v.position.x, v.position.z)  # (a grave stays on the ground, not at sea level)
	for v in main._animal_views.values():
		v.position = v.target
	await _frames(4)


func _look(at: Vector3, dist: float, pitch: float, yaw: float) -> void:
	rig.follow_target = null
	rig.position = at
	rig.distance = dist
	rig.pitch_deg = pitch
	rig.yaw_deg = yaw
	rig._apply()


func _shot(name: String) -> void:
	if OS.get_cmdline_user_args().has("dry"):
		print("shot (dry) ", name)
		return
	await _frames(6)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("shot ", name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


# --- Step 14: the log cabin and the moon ------------------------------------------

## The player's only action: stake out a cabin on the highest open ground nearby
## (away from the floodplain), then move in when it's done.
func _run_cabin() -> void:
	var home: Vector3 = main.homestead_position
	var spot := home
	var best := -INF
	for r in range(25, 66, 4):
		for k in 36:
			var a := TAU * k / 36.0
			var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
			if main.placement_problem(p, 6.0, 5.0, -20.0) != "":
				continue
			var margin := sim.floor_above_banks({"type": "log_cabin", "position": {"x": p.x, "y": sim.terrain.height(p.x, p.z), "z": p.z}})
			if margin > best:
				best = margin
				spot = p
	print("cabin spot ", spot, " floor above banks ", best)
	_advance_to(4, 3, 9)
	var id := sim.place_structure("log_cabin", spot.x, spot.z, -20.0)
	var cab := sim.find_building(id)
	var wanted := [["walls", 0.3], ["raising", 0.6], ["roof", 0.8]]
	var guard := 0
	while str(cab["status"]) != "complete" and guard < 24 * 300:
		sim.step_hour()
		guard += 1
		if wanted.is_empty() or sim.clock.hour != 11:
			continue
		var c: Dictionary = cab["construction"]
		var done := float(c["labor_done"]) / float(c["labor_needed"])
		if float(c["timber_delivered"]) >= float(c["timber_needed"]) and done >= float(wanted[0][1]):
			await _settle()
			_look(spot + Vector3(0, 1, 0), 18.0, -24.0, 160.0)
			await _shot("23_cabin_%s" % wanted[0][0])
			print(wanted[0][0], ": ", sim.clock.date_text(), " · ", sim.construction_phase(cab))
			wanted.pop_front()
	print("cabin finished: ", cab.get("completed", "?"))
	# Move in on the next working morning.
	while sim.clock.hour != 10:
		sim.step_hour()
	sim.move_home(id)
	sim.step_hour()
	await _settle()
	_look(spot + Vector3(-3, 0, 4), 26.0, -24.0, 175.0)
	await _shot("24_moved_in")
	main._hud.show_building(id)
	_look(spot, 20.0, -26.0, 160.0)
	await _shot("25_cabin_card")
	main._hud._card.visible = false
	# Nights: the first clear full moon and the first clear new moon after moving in.
	var need := {"full": true, "new": true}
	guard = 0
	while not need.is_empty() and guard < 24 * 400:
		sim.step_hour()
		guard += 1
		if sim.clock.hour != 23 or float(sim.weather.get("precip_mm", 0.0)) > 0.0 or str(sim.weather.get("type", "clear")) != "clear":
			continue
		var ill := Clock.moon_illumination(sim.clock.moon_phase())
		var which := "full" if ill > 0.97 else ("new" if ill < 0.03 else "")
		if which == "" or not need.has(which):
			continue
		need.erase(which)
		await _settle()
		_look(spot, 38.0, -28.0, 160.0)
		await _shot("26_night_%s_moon" % which)
		print(which, " moon: ", sim.clock.date_text())
	var f := FileAccess.open(out_dir + "/journal_cabin.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


# --- Step 15: land claims ----------------------------------------------------------

## The player's actions: ask for the bounds to be marked on the third morning, and
## (for the pictures) open the redraw tool and a build preview. Nothing is redrawn.
func _run_land() -> void:
	var home: Vector3 = main.homestead_position
	var c: Dictionary = sim.my_claim()
	var centre := Vector3(float(c["x"]), 0, float(c["z"]))
	print("claim: ", sim.claim_area_m2(c), " m2 at ", centre, " stone on hand ", sim.stock["stone"])
	_advance_to(4, 2, 11)
	await _settle()
	_look(centre, 115.0, -48.0, 200.0)
	await _shot("27_claim_from_above")
	_advance_to(4, 3, 7)
	sim.request_marking()
	var guard := 0
	var walker: Dictionary = {}
	while walker.is_empty() and guard < 30:
		sim.step_hour()
		guard += 1
		for m in sim.household.members:
			if str(sim.task_of(m).get("action", "")) == "mark_bounds" and str(m.get("place", "")) == "site":
				walker = m
	await _settle()
	var wv: Node3D = main._views.get(str(walker.get("id", "")))
	if wv:
		_look(wv.position, 14.0, -20.0, 230.0)
	await _shot("28_walking_the_bounds")
	print("walking: ", walker.get("name", "?"), " ", sim.clock.date_text(), " ", sim.clock.hour)
	while str(sim.my_claim()["status"]) != "marked" and guard < 72:
		sim.step_hour()
		guard += 1
	print("marked: ", sim.my_claim().get("marked", "?"), " corners ", sim.my_claim().get("corners", "?"))
	_advance_to(4, 6, 11)
	await _settle()
	var k: Vector3 = Simulation.claim_corners(sim.my_claim())[2]
	_look(k, 14.0, -20.0, 200.0)
	await _shot("29_corner_marked")
	_look(centre, 115.0, -48.0, 200.0)
	await _shot("30_claim_marked")
	# The redraw tool: a corner set, the mouse at the opposite corner.
	_look(centre, 115.0, -48.0, 200.0)
	await _frames(3)
	main._start_claim_edit()
	main._claim_anchor = Vector3(centre.x - 70.0, 0, centre.z - 55.0)
	var cam := root.get_viewport().get_camera_3d()
	var target := Vector3(centre.x + 60.0, sim.terrain.height(centre.x + 60.0, centre.z + 70.0), centre.z + 70.0)
	Input.warp_mouse(cam.unproject_position(target))
	await _frames(6)
	await _shot("31_redraw_claim")
	main._end_claim_edit()
	# A build preview just outside the claim.
	var pts: Array = Simulation.claim_corners(sim.my_claim())
	var mid: Vector3 = (pts[1] + pts[2]) / 2.0
	var outward: Vector3 = (mid - centre).normalized()
	var out: Vector3 = mid + outward * 9.0
	_look(out, 40.0, -35.0, 200.0)
	await _frames(3)
	main._start_placing("woodshed")
	Input.warp_mouse(root.get_viewport().get_camera_3d().unproject_position(Vector3(out.x, sim.terrain.height(out.x, out.z), out.z)))
	await _frames(6)
	await _shot("32_build_outside_claim")
	main._cancel_placing()
	var f := FileAccess.open(out_dir + "/journal_land.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


# --- Step 16: the bigger valley -----------------------------------------------------

## No player actions: a new world on its second morning, seen from far up and close in.
func _run_valley() -> void:
	var t0 := Time.get_ticks_msec()
	var home: Vector3 = main.homestead_position
	_advance_to(4, 2, 11)
	await _settle()
	var mid: Vector3 = main.origin + Vector3(main.zone_size / 2.0, 0, main.zone_size / 2.0)
	_look(mid, 470.0, -42.0, 200.0)
	await _shot("33_valley_768")
	_look(home + Vector3(0, 0, 40), 260.0, -36.0, 160.0)
	await _shot("34_valley_claim")
	_look(Vector3(home.x - 180.0, 0, home.z - 120.0), 60.0, -18.0, 230.0)
	await _shot("35_new_woods")
	print("valley run took ", Time.get_ticks_msec() - t0, " ms; claim ", sim.claim_area_m2(sim.my_claim()), " m2; frames/s ", Engine.get_frames_per_second())
	quit()


# --- Step 17: shared water ------------------------------------------------------------

## The player's actions, on purpose the less sensible ones first: a privy on the
## creek bank just upstream of the usual water spot (2 April); then, after the
## consequences, a well by the house (1 September). Everything else is routine.
func _run_water() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Land", true)
	var cam: Camera3D
	_advance_to(4, 2, 10)
	var spot: Dictionary = sim.habit_sites.get("water", {})
	var sz := float(spot.get("z", home.z)) - 12.0
	var privy_at := Vector3(sim.terrain.creek_x(sz) + 5.5, 0, sz)
	await _settle()
	_look(privy_at, 26.0, -32.0, 200.0)
	await _frames(3)
	main._start_placing("privy")
	cam = root.get_viewport().get_camera_3d()
	Input.warp_mouse(cam.unproject_position(Vector3(privy_at.x, sim.terrain.height(privy_at.x, privy_at.z), privy_at.z)))
	await _frames(6)
	await _shot("36_privy_by_the_creek")
	main._cancel_placing()
	sim.place_structure("privy", privy_at.x, privy_at.z, 0.0)
	print("privy at ", privy_at, " usual water spot z ", spot.get("z", "?"))
	# High summer, low water: the family drinks from upstream of their privy;
	# the creek leaving their land carries it on downstream.
	_advance_to(8, 14, 11)
	await _settle()
	var r := sim.water_report()
	print("14 Aug: drinking %s, spot %s, leaving %s, flow %.2f" % [sim.water_level_label(r["drinking"]), sim.water_level_label(r["spot"]), sim.water_level_label(r["leaving"]), r["flow"]])
	_look(privy_at + Vector3(0, 0, 20), 46.0, -34.0, 200.0)
	await _shot("37_downstream_of_the_privy")
	# Spring 1825: a flood washes out the privy pit.
	var g2 := 0
	while sim.water_pulses.is_empty() and g2 < 24 * 260:
		sim.step_hour()
		g2 += 1
	if not sim.water_pulses.is_empty():
		while sim.clock.hour < 9 or sim.clock.hour > 16:
			sim.step_hour()
		await _settle()
		print("privy flooded: ", sim.clock.date_text(), " stage ", sim.creek.get("stage"))
		_look(privy_at, 40.0, -30.0, 200.0)
		await _shot("37b_privy_flooded")
	# The answer: a well by the house, away from the privy and the barn.
	_advance_to(9, 1, 10)
	var well_at := home + Vector3(10.0, 0, 14.0)
	_look(well_at, 22.0, -30.0, 160.0)
	await _frames(3)
	main._start_placing("well")
	cam = root.get_viewport().get_camera_3d()
	Input.warp_mouse(cam.unproject_position(Vector3(well_at.x, sim.terrain.height(well_at.x, well_at.z), well_at.z)))
	await _frames(6)
	await _shot("38_well_preview")
	main._cancel_placing()
	var wid := sim.place_structure("well", well_at.x, well_at.z, 0.0)
	var w := sim.find_building(wid)
	var guard := 0
	while str(w.get("status", "")) != "complete" and guard < 24 * 60:
		sim.step_hour()
		guard += 1
	print("well done: ", w.get("completed", "?"))
	# The next fetch from the well.
	guard = 0
	var fetcher: Dictionary = {}
	while fetcher.is_empty() and guard < 24 * 20:
		sim.step_hour()
		guard += 1
		if sim.clock.hour < 7 or sim.clock.hour > 18:
			continue
		for m in sim.household.members:
			if str(sim.task_of(m).get("action", "")) == "fetch_water" and bool(sim.task_of(m).get("site", {}).get("well", false)) and str(m.get("place", "")) == "site":
				fetcher = m
	await _settle()
	var fv: Node3D = main._views.get(str(fetcher.get("id", "")))
	_look(fv.position if fv else well_at, 12.0, -20.0, 330.0)
	await _shot("39_fetching_from_the_well")
	main._hud.fold_section("Animals", false)
	main._hud.fold_section("Land", false)
	print("fetching from well: ", fetcher.get("name", "?"), " ", sim.clock.date_text(), " water ", sim.water_level_label(sim.water_conc))
	var f := FileAccess.open(out_dir + "/journal_water.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


# --- Step 18: the first neighbors -------------------------------------------------------

## The player's only actions: a garden and a woodshed near the house in the first
## April (sensible things, so the Hales are settled). Then a year of routine until
## the Pratts come up the valley.
func _run_neighbors() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	# A year of routine, until the wagon comes.
	var guard := 0
	while sim.neighbors.is_empty() and guard < 24 * 400:
		sim.step_hour()
		guard += 1
	var n: Dictionary = sim.neighbors[0]
	var camp := Vector3(float(n["camp"]["x"]), 0, float(n["camp"]["z"]))
	print("arrived ", n["arrived"], " camp ", camp, " claim ", sim.Settlers.claim_of(sim, n)["id"])
	await _settle()
	_look((camp + home) / 2.0 + Vector3(0, 0, 30), 230.0, -40.0, 200.0)
	await _frames(4)
	await _shot("40_the_pratts_arrive")
	main._hud._close_announce()
	sim.set_speed(0)
	# Their camp, the next morning.
	_advance_to(4, 27, 10)
	await _settle()
	_look(camp, 16.0, -20.0, 160.0)
	await _shot("41_the_pratts_camp")
	# The first agreement.
	while sim.agreements.is_empty() and guard < 24 * 500:
		sim.step_hour()
		guard += 1
	print("agreement ", sim.agreements[0]["date"])
	await _settle()
	_look((camp + home) / 2.0, 260.0, -48.0, 200.0)
	await _frames(4)
	await _shot("42_the_first_agreement")
	main._hud._close_announce()
	sim.set_speed(0)
	# Raising their cabin.
	var cab: Dictionary = sim.Settlers.cabin(n)
	var shot_build := false
	while str(cab.get("status", "")) != "complete" and guard < 24 * 600:
		sim.step_hour()
		guard += 1
		cab = sim.Settlers.cabin(n)
		var c: Dictionary = cab.get("construction", {})
		if not shot_build and float(c.get("labor_done", 0)) > 220.0 and sim.clock.hour == 10:
			shot_build = true
			await _settle()
			var cp := Vector3(float(cab["position"]["x"]), 0, float(cab["position"]["z"]))
			_look(cp, 20.0, -22.0, 150.0)
			await _shot("43_raising_the_pratts_cabin")
			print("raising: ", sim.clock.date_text(), " ", sim.construction_phase(cab))
	print("cabin done ", cab.get("completed", "?"))
	# Summer: Ezra's card, and the two homesteads.
	_advance_to(7, 12, 10)
	await _settle()
	main._hud.fold_section("Land", true)
	main._hud.show_person("person_000101")
	var ev: Node3D = main._views.get("person_000101")
	_look(ev.position if ev else camp, 22.0, -24.0, 160.0)
	await _shot("44_ezra_pratt")
	main._hud._card.visible = false
	main._hud.fold_section("Land", false)
	_look((camp + home) / 2.0 + Vector3(0, 0, 10), 150.0, -38.0, 230.0)
	await _shot("45_two_homesteads")
	var f := FileAccess.open(out_dir + "/journal_neighbors.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


# --- Exchange between households (0.0.3) ---------------------------------------
## The same start as the neighbours run; the player's choices are answering the
## Pratts' requests and proposing one deal. Whatever the game does with them is shown.
func _pending_request(kind: String) -> Dictionary:
	for r in sim.requests:
		if str(r["kind"]) == kind and str(r["status"]) == "pending":
			return r
	return {}


func _run_exchange() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var guard := 0
	while sim.neighbors.is_empty() and guard < 24 * 400:
		sim.step_hour()
		guard += 1
	main._hud._close_announce()
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	var camp := Vector3(float(n["camp"]["x"]), 0, float(n["camp"]["z"]))
	while sim.agreements.is_empty() and guard < 24 * 500:
		sim.step_hour()
		guard += 1
	main._hud._close_announce()
	# The raising: they ask for a hand.
	while _pending_request("raising_help").is_empty() and guard < 24 * 600:
		sim.step_hour()
		guard += 1
	var rr := _pending_request("raising_help")
	print("raising request ", sim.clock.date_text(), " ", rr.get("title", "none"))
	main._hud.fold_section("Land", true)
	await _settle()
	var cab: Dictionary = sim.Settlers.cabin(n)
	var cp := Vector3(float(cab["position"]["x"]), 0, float(cab["position"]["z"]))
	_look(cp, 40.0, -30.0, 160.0)
	await _frames(4)
	await _shot("46_a_raising_request")
	main._hud._answer_request(str(rr["id"]), "trade")
	sim.set_speed(0)
	# A Hale at the Pratts' raising.
	var shot_help := false
	for i in 24 * 6:
		sim.step_hour()
		if shot_help or sim.clock.hour != 10:
			continue
		for m in sim.household.living():
			var t: Dictionary = sim.task_of(m)
			if not t.is_empty() and str(t["action"]) == "help_neighbor":
				shot_help = true
				await _settle()
				main._hud.show_person(str(m["id"]))
				var v: Node3D = main._views.get(str(m["id"]))
				_look(v.position if v else cp, 18.0, -22.0, 150.0)
				await _shot("47_helping_at_the_raising")
				main._hud._card.visible = false
				print("helping: ", m["name"], " ", sim.clock.date_text())
				break
	# Summer: short of food, Ezra asks.
	while _pending_request("food_short").is_empty() and guard < 24 * 800:
		sim.step_hour()
		guard += 1
	var fr := _pending_request("food_short")
	print("food request ", sim.clock.date_text(), " ", fr.get("text", "none"))
	await _settle()
	_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
	await _frames(4)
	await _shot("48_ezra_asks_for_food")
	var ids: Array = (fr.get("options", []) as Array).map(func(o): return str(o["id"]))
	var choice := "lend" if ids.has("lend") else "decline"
	main._hud._answer_request(str(fr["id"]), choice)
	print("answered ", choice)
	sim.set_speed(0)
	# A deal: a little firewood for some hours of their work at haying time.
	for i in 24 * 2:
		sim.step_hour()
	main._hud._open_deal(nid)
	main._hud._deal_step("give", "firewood", 1.0)
	main._hud._deal_step("give", "firewood", 1.0)
	main._hud._deal_step("give", "food", 1.0)
	main._hud._deal_step("get", "hours", 1.0)
	main._hud._deal_step("get", "hours", 1.0)
	await _frames(6)
	await _shot("49_a_deal_with_the_pratts")
	main._hud._deal_propose()
	await _frames(4)
	print("deal: ", main._hud._deal_result.text)
	main._hud._deal_close()
	sim.set_speed(0)
	# They come and work for the Hales.
	var shot_work := false
	for i in 24 * 14:
		sim.step_hour()
		if shot_work or sim.clock.hour != 10:
			continue
		for j in n["plan"]:
			if str(j["kind"]) == "help_hales" and int(j["start"]) <= 10 and int(j["start"]) + ceili(float(j["hours"])) > 10:
				shot_work = true
				await _settle()
				main._hud.show_person(str(j["person"]))
				var pv: Node3D = main._views.get(str(j["person"]))
				_look(pv.position if pv else home, 20.0, -24.0, 200.0)
				await _shot("50_working_for_the_hales")
				main._hud._card.visible = false
				print("working: ", j["person"], " ", sim.clock.date_text())
				break
	# The panel: what's owed and what they think of the Hales, on a clear morning.
	for i in 24 * 10:
		sim.step_hour()
		if sim.clock.hour == 10 and not sim.weather_text().to_lower().contains("rain") and not sim.weather_text().to_lower().contains("fog"):
			break
	main._hud.fold_section("Household", true)
	await _settle()
	_look((camp + home) / 2.0, 120.0, -40.0, 210.0)
	await _shot("51_owed_and_regard")
	main._hud.fold_section("Household", false)
	# After the harvest: the loan comes back.
	_advance_to(10, 20, 10)
	print("debts: ", sim.debts.map(func(d): return [d["good"], d["amount"], d["status"], d.get("paid_on", "")]))
	print("regard: ", sim.Exchange.regard(n), " ", sim.Exchange.regard_label(sim, n))
	var f := FileAccess.open(out_dir + "/journal_exchange.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	var lf := FileAccess.open(out_dir + "/ledger_exchange.txt", FileAccess.WRITE)
	for e in sim.ledger:
		lf.store_line("%s  %s -> %s  %s  %s" % [e["date"], e["from"], e["to"], str(e["goods"]), e["why"]])
	lf.close()
	quit()


# --- The Pratts' garden: real beds (after the owner played it) -------------------
## Same start as the neighbours run. Requests are answered as in the exchange
## run (help at the raising in return for theirs; lend food if the Hales can).
func _answer_pending() -> void:
	if main._hud._announce.visible:
		main._hud._close_announce()
	if not sim.requests.any(func(r): return str(r["status"]) == "pending" and not (str(r["kind"]) in ["curing_offer", "curing_work"])):
		return
	for r in sim.requests:
		if str(r["status"]) != "pending" or str(r["kind"]) in ["curing_offer", "curing_work"]:
			continue  # these are the shots' own choices
		var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
		var pick := "trade" if ids.has("trade") else ("lend" if ids.has("lend") else ("cut_all" if ids.has("cut_all") else "decline"))
		main._hud._answer_request(str(r["id"]), pick)
		print("answered ", r["title"], " -> ", pick, " on ", sim.clock.date_text())
	sim.set_speed(0)


func _garden_shot(name: String) -> void:
	var n: Dictionary = sim.neighbors[0]
	var g: Dictionary = sim.Settlers.garden_record(n)
	main._hud.fold_section("Household", true)
	main._hud.fold_section("Neighbors", true)
	await _settle()
	main._hud.show_building(str(g["id"]))
	_look(Vector3(float(g["position"]["x"]), 0.0, float(g["position"]["z"])), 34.0, -36.0, 205.0)
	await _frames(6)
	await _shot(name)
	print(name, ": ", main._hud._card_info.text.replace("\n", " | "))
	main._hud._card.visible = false
	main._hud.fold_section("Household", false)
	main._hud.fold_section("Neighbors", false)


func _clear_morning() -> void:
	for i in 24 * 10:
		sim.step_hour()
		_answer_pending()
		if sim.clock.hour == 0:
			await process_frame
		if sim.clock.hour == 10 and not sim.weather_text().to_lower().contains("rain") and not sim.weather_text().to_lower().contains("fog") and not sim.weather_text().to_lower().contains("snow"):
			return


func _run_pratt_garden() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	main._hud.fold_section("Land", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	while not (sim.clock.year == 1825 and sim.clock.month == 7 and sim.clock.day == 24):
		sim.step_hour()
		_answer_pending()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go; a year without frames runs out of memory
	await _clear_morning()
	await _garden_shot("52_the_pratts_garden")
	while not (sim.clock.month == 8 and sim.clock.day == 24):
		sim.step_hour()
		_answer_pending()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go; a year without frames runs out of memory
	await _clear_morning()
	await _garden_shot("53_potatoes_lifted")
	quit()


## Step 20: 1 August 1825, Ezra Pratt's offer to teach curing. Played both ways.
func _run_curing(way: String) -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	main._hud.fold_section("Land", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	while _pending_request("curing_offer").is_empty() and sim.clock.year < 1826:
		sim.step_hour()
		_answer_pending()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go
	var req := _pending_request("curing_offer")
	print("curing offer ", sim.clock.date_text(), ": ", req.get("text", "none"))
	for o in req.get("options", []):
		print("   ", o["id"], ": ", o["label"])
	await _settle()
	_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
	await _frames(4)
	await _shot("54_ezras_offer" if way == "accept" else "58_ezras_offer_declined")
	var pick := "decline"
	if way == "accept":
		var ids: Array = (req["options"] as Array).map(func(o): return str(o["id"]))
		pick = "accept" if ids.has("accept") else ("accept_boar" if ids.has("accept_boar") else str(ids[0]))
	main._hud._answer_request(str(req["id"]), pick)
	sim.set_speed(0)
	print("answered ", pick, " on ", sim.clock.date_text())
	var n: Dictionary = sim.neighbors[0]
	if way == "decline":
		main._hud.fold_section("Household", true)
		main._hud.fold_section("Neighbors", false)
		await _clear_morning()
		await _settle()
		var cab: Dictionary = sim.Settlers.cabin(n)
		_look(WorldData.vec3(cab.get("position", {})), 40.0, -30.0, 160.0)
		await _shot("59_after_declining")
		print("regard after declining: ", sim.Exchange.regard(n), " ", sim.Exchange.regard_label(sim, n))
		quit()
		return
	# The smokehouse goes up by the line.
	var sh: Dictionary = {}
	for b in sim.buildings:
		if str(b["type"]) == "smokehouse":
			sh = b
	while str(sh.get("status", "")) != "complete" and sim.clock.month < 11:
		sim.step_hour()
		_answer_pending()
		if sim.clock.hour == 0:
			await process_frame
	print("smokehouse ", sh.get("status"), " on ", sh.get("completed", sim.clock.date_text()), " at ", sh.get("position"))
	await _clear_morning()
	await _settle()
	main._hud.fold_section("Household", true)
	main._hud.fold_section("Neighbors", true)
	main._hud.show_building(str(sh["id"]))
	var sp: Vector3 = WorldData.vec3(sh["position"])
	_look(sp + Vector3(0, 0, 4), 26.0, -30.0, 205.0)
	await _frames(6)
	await _shot("55_smokehouse_by_the_line")
	main._hud._card.visible = false
	# The Pratts' pigs at home.
	var cab2: Dictionary = sim.Settlers.cabin(n)
	main._hud.fold_section("Neighbors", false)
	await _settle()
	for i in 30:
		await process_frame
	# Let the pigs walk to their spot, then look at them.
	for i in 24:
		sim.step_hour()
		main._sync_animals()
		await _frames(3)
	await _settle()
	var pig_at := WorldData.vec3(cab2.get("position", {}))
	var pv: Node3D = main._animal_views.get(str((n["animals"] as Array)[0]["id"]))
	if pv:
		pig_at = pv.position
	# From above, at three headings, so the cabin can't hide them; the clearest is used.
	var k := 0
	for yaw in [150.0, 330.0, 240.0]:
		_look(pig_at, 22.0, -55.0, yaw)
		await _frames(20)
		await _shot("56_the_pratts_pigs" + ("" if k == 0 else "_%d" % k))
		k += 1
	main._hud.fold_section("Neighbors", true)
	# Going into winter: Ezra offers to smoke the Hales' meat for food.
	while _pending_request("curing_work").is_empty() and sim.clock.year == 1825:
		sim.step_hour()
		for r in sim.requests:
			if str(r["status"]) == "pending" and str(r["kind"]) != "curing_work":
				var ids2: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
				main._hud._answer_request(str(r["id"]), "trade" if ids2.has("trade") else ("work" if ids2.has("work") else ("lend" if ids2.has("lend") else "decline")))
		if main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	var cw := _pending_request("curing_work")
	print("curing work ", sim.clock.date_text(), ": ", cw.get("text", "none"))
	if not cw.is_empty():
		await _settle()
		_look(sp + Vector3(0, 0, 4), 30.0, -28.0, 205.0)
		await _shot("57_ezra_offers_to_smoke")
		main._hud._answer_request(str(cw["id"]), "accept")
		sim.set_speed(0)
		for i in 24 * 3:
			sim.step_hour()
			if sim.clock.hour == 0:
				await process_frame
	print("journal:")
	for l in journal:
		var low := l.to_lower()
		if low.contains("smok") or low.contains("salt") or low.contains("pig") or low.contains("sow") or low.contains("curing") or low.contains("butcher"):
			print("  ", l)
	quit()


func _days_until(cond: Callable, limit_year: int) -> void:
	while not cond.call() and sim.clock.year <= limit_year:
		sim.step_hour()
		if main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go


## Step 21: the young boars at six weeks, scraps and compost, asking the Pratts for food.
func _run_step21() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	main._hud.fold_section("Land", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	await _days_until(func(): return not _pending_request("young_boars").is_empty(), 1824)
	var yb := _pending_request("young_boars")
	print("young boars ", sim.clock.date_text(), ": ", yb.get("text", "none"))
	await _settle()
	_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
	await _frames(4)
	await _shot("60_the_young_boars")
	var keep := ""
	for o in yb.get("options", []):
		if str(o["id"]).begins_with("keep_") and keep == "":
			keep = str(o["id"])
	main._hud._answer_request(str(yb["id"]), keep)
	sim.set_speed(0)
	print("kept: ", keep)
	if OS.get_cmdline_user_args().has("boars"):
		quit()
		return
	# Midwinter: the pigs housed, eating scraps; the heap building.
	await _days_until(func(): return sim.clock.year == 1825 and sim.clock.month == 1 and sim.clock.day == 20, 1825)
	await _clear_morning()
	main._hud.fold_section("Household", true)
	main._hud.fold_section("Neighbors", true)
	await _settle()
	_look(home + Vector3(0, 0, 6), 30.0, -26.0, 200.0)
	await _shot("61_scraps_and_compost")
	print("stores: scraps ", sim.scraps_kg, " compost ", sim.compost)
	# After the Pratts' harvest: the Hales ask them for food.
	while not (sim.clock.year == 1825 and sim.clock.month == 9 and sim.clock.day == 20):
		sim.step_hour()
		_answer_pending()
		var co := _pending_request("curing_offer")
		if not co.is_empty():
			main._hud._answer_request(str(co["id"]), str((co["options"] as Array)[0]["id"]))
			print("curing offer answered ", (co["options"] as Array)[0]["label"])
		if sim.clock.hour == 0:
			await process_frame
	await _clear_morning()
	main._hud.fold_section("Neighbors", false)
	await _settle()
	var n: Dictionary = sim.neighbors[0]
	main._hud._ask_for_food(str(n["id"]))
	await _frames(6)
	await _shot("62_asking_the_pratts_for_food")
	print("ask: ", sim.Exchange.food_ask(sim, str(n["id"])), " judge: ", main._hud._deal_judgement.text if main._hud._deal_judgement else "")
	main._hud._deal_propose()
	await _frames(4)
	print("result: ", main._hud._deal_result.text)
	main._hud._deal_close()
	print("compost now ", sim.compost, " scraps ", sim.scraps_kg)
	quit()


## A cold valley: every request from the Pratts is turned down, the curing offer too.
func _run_cold() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Water", true)
	main._hud.fold_section("Land", true)
	_advance_to(4, 3, 9)
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var warned_shot := false
	while sim.clock.year <= 1826 and (sim.neighbors.is_empty() or not sim.neighbors[0].has("left")):
		sim.step_hour()
		for r in sim.requests:
			if str(r["status"]) == "pending":
				var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
				var pick := "cut_all" if ids.has("cut_all") else "decline"
				main._hud._answer_request(str(r["id"]), pick)
				print("answered ", r["title"], " -> ", pick, " on ", sim.clock.date_text())
		if not sim.neighbors.is_empty() and bool(sim.neighbors[0].get("warned", false)) and not warned_shot:
			warned_shot = true
			await _settle()
			main._hud.fold_section("Household", true)
			main._hud.fold_section("Neighbors", false)
			_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
			await _frames(6)
			await _shot("63_thinking_of_leaving")
			print("warned ", sim.clock.date_text(), " regard ", sim.Exchange.regard(sim.neighbors[0]))
			main._hud._close_announce()
			sim.set_speed(0)
		elif main._hud._announce.visible and not (not sim.neighbors.is_empty() and sim.neighbors[0].has("left")):
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
		if sim.clock.hour == 6 and sim.clock.day == 1 and not sim.neighbors.is_empty():
			print(sim.clock.date_text(), " regard ", sim.Exchange.regard(sim.neighbors[0]), " discontent ", sim.neighbors[0].get("discontent", 0), " food ", sim.neighbors[0]["stock"]["food"])
	if sim.neighbors.is_empty() or not sim.neighbors[0].has("left"):
		print("they stayed")
		quit()
		return
	var n: Dictionary = sim.neighbors[0]
	print("left ", n["left"], " ", n.get("left_why", ""))
	await _settle()
	var cab: Dictionary = sim.Settlers.cabin(n)
	_look(WorldData.vec3(cab.get("position", {})), 30.0, -30.0, 160.0)
	await _frames(6)
	await _shot("64_the_pratts_have_left")
	main._hud._close_announce()
	await _clear_morning()
	await _settle()
	_look(WorldData.vec3(cab.get("position", {})), 30.0, -30.0, 160.0)
	await _shot("65_the_empty_cabin")
	print("journal:")
	for l in journal:
		if l.contains("Pratt"):
			print("  ", l)
	quit()



## Step 22 (0.0.4 begins): a 1 March start, the creek as a barrier, the footbridge.
func _run_bridge() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Neighbors", true)
	main._hud.fold_section("Land", true)
	print("start ", sim.clock.date_text(), " creek ", sim.creek_text().replace("\n", " | "))
	for i in 24 * 2 + 4:
		sim.step_hour()
		if main._hud._announce.visible:
			main._hud._close_announce()
	await _settle()
	_look(home + Vector3(0, 0, 6), 40.0, -28.0, 200.0)
	await _frames(6)
	await _shot("66_a_march_start")
	print("66 ", sim.clock.date_text(), " ", sim.weather_type().get("label", ""), " ", sim.creek_text().replace("\n", " | "))
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	# Choose a spot on the creek near the house and show the footbridge snapping to it.
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	var bz := home.z + 14.0
	var spot := Vector3(sim.terrain.creek_x(bz) + side * 1.0, 0.0, bz)
	_look(spot, 22.0, -40.0, 200.0)
	await _frames(4)
	main._start_placing("footbridge")
	var cam := root.get_viewport().get_camera_3d()
	var sp := cam.unproject_position(Vector3(spot.x, sim.terrain.height(spot.x, spot.z), spot.z))
	Input.warp_mouse(sp)
	for i in 10:
		main._update_ghost()
		await process_frame
	await _shot("67_placing_the_footbridge")
	print("ghost visible ", main._ghost.visible if main._ghost else false, " reason '", main._ghost_reason, "' at ", main._ghost.position if main._ghost else "")
	main._cancel_placing()
	var bid: String = sim.place_structure("footbridge", spot.x, spot.z, 0.0)
	print("bridge ", bid, " ", sim.find_building(bid).get("position"), " rot ", sim.find_building(bid).get("rotation_y_degrees"))
	sim.set_speed(0)
	# Spring: watch the creek, and the bridge going up.
	var too_deep_shot := false
	var bd: Dictionary = sim.find_building(bid)
	var built_on := ""
	while sim.clock.month < 6:
		sim.step_hour()
		_answer_pending()
		if built_on == "" and str(bd.get("status", "")) == "complete":
			built_on = sim.clock.date_text()
			print("bridge complete ", built_on)
		if not too_deep_shot and sim.clock.hour == 10 and sim.why_cannot_ford({"born": {"year": sim.clock.year - 9, "month": 1, "day": 1}}) != "":
			too_deep_shot = true
			await _settle()
			_look(spot, 30.0, -30.0, 200.0)
			await _frames(6)
			await _shot("68_too_deep_to_wade")
			print("68 ", sim.clock.date_text(), " ", sim.creek_text().replace("\n", " | "))
		if sim.clock.hour == 0:
			await process_frame
	await _clear_morning()
	await _settle()
	main._hud.show_building(bid)
	var k := 0
	for yaw in [150.0, 110.0, 200.0]:
		_look(spot, 20.0, -50.0, yaw)
		await _frames(8)
		await _shot("69_the_footbridge" + ("" if k == 0 else "_%d" % k))
		k += 1
	print("69 ", sim.clock.date_text(), " ", main._hud._card_info.text.replace("\n", " | "))
	main._hud._card.visible = false
	var ends: Array = sim.bridge_ends(bd)
	var wear := 0.0
	for e in ends:
		for cell in sim._route_cells(e, e + Vector2(1, 0)):
			wear += float(sim.path_wear.get(cell[0], 0.0))
	print("path wear at the bridge ends ", wear, " walk saved ", sim.walk_saved_today)
	print("journal:")
	for l in journal:
		if l.contains("creek") or l.contains("Creek") or l.contains("bridge") or l.contains("flood") or l.contains("waits"):
			print("  ", l)
	quit()


## Visitors and Clark Beddows: a fresh game from 1 March 1824 to his leaving in March 1825.
func _run_visitors() -> void:
	var home: Vector3 = main.homestead_position
	main._hud.fold_section("Animals", true)
	main._hud.fold_section("Land", true)
	main._hud.fold_section("Water", true)
	for i in 30:
		sim.step_hour()
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	var cab_pos := home + Vector3(side * 26.0, 0.0, -14.0)
	var cid: String = sim.place_structure("log_cabin", cab_pos.x, cab_pos.z, 0.0)
	print("log cabin ", cid, " at ", cab_pos)
	var shots_done := {}
	var moved := false
	var stove_placed := false
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while not (sim.clock.year == 1825 and sim.clock.month == 3 and sim.clock.day == 12):
		sim.step_hour()
		if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
			moved = sim.move_home(cid)
			print("moved in ", sim.clock.date_text())
		if main._hud._announce.visible:
			var title: String = main._hud._announce_title.text
			if title.contains("has gone") and not shots_done.has("gone"):
				shots_done["gone"] = true
				await _settle()
				_look(home + Vector3(0, 0, 8), 36.0, -28.0, 200.0)
				await _frames(6)
				await _shot("75_clark_rides_on")
			main._hud._close_announce()
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var kind := str(r["kind"])
			if kind.begins_with("visit_"):
				var k := kind.substr(6)
				if not shots_done.has(k):
					shots_done[k] = true
					await _settle()
					_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
					await _frames(6)
					var nm: String = {"merchant": "70_the_merchant", "trapper": "71_the_trapper", "traveler": "72_a_traveler", "clark": "73_clark_beddows"}.get(k, "7x_" + k)
					await _shot(nm)
					print("visitor ", k, " ", sim.clock.date_text(), ": ", r["text"])
				var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
				var pick := str(picks.get(kind.substr(6), "decline"))
				if not ids.has(pick):
					pick = str(ids[0]) if kind == "visit_merchant" and ids.size() > 1 else "decline"
				main._hud._answer_request(str(r["id"]), pick)
				sim.set_speed(0)
				print("  -> ", pick)
			else:
				var ids2: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
				main._hud._answer_request(str(r["id"]), "cut_all" if ids2.has("cut_all") else ("trade" if ids2.has("trade") else "decline"))
		if sim.knowledge.has("improved_stove") and not stove_placed:
			stove_placed = true
			var house: Node3D = main._building_views.get(sim.household.home)
			var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
			print("stove staked ", sim.place_structure("improved_stove", spot.x, spot.z, 0.0), " ", sim.clock.date_text())
		if sim.clock.year == 1824 and sim.clock.month == 12 and sim.clock.day == 15 and sim.clock.hour == 11 and not shots_done.has("winter"):
			shots_done["winter"] = true
			var oc: Dictionary = sim.Visitors.old_cabin(sim)
			await _settle()
			for f in 30:
				await process_frame
			main._hud.fold_section("Neighbors", false)
			_look(WorldData.vec3(oc.get("position", {})) + Vector3(-2, 0, 2), 22.0, -32.0, 200.0)
			await _frames(10)
			await _shot("74_wintering_in_the_old_cabin")
			print("74 ", sim.clock.date_text(), " ", main._hud._staying_text())
			for a in sim.living_animals("cow"):
				print("   ", sim.animal_summary(a))
			main._hud.fold_section("Neighbors", true)
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text(), " visits:")
	for v in sim.visits:
		print("   ", v["date"], " ", v["kind"], " ", v["name"], " ", v["status"], " ", v.get("hours", ""), " ", v.get("deal", ""))
	print("stove ", sim.building_effect("firewood_saving"), " hay ", sim.stock["hay"], " salt ", sim.stock["salt"])
	for a in sim.living_animals("cow"):
		print("   ", sim.animal_summary(a))
	print("journal:")
	for l in journal:
		if l.contains("Clark") or l.contains("Jonas") or l.contains("Eli") or l.contains("stove") or l.contains("traveler") or l.contains("bull") or l.contains("hay") or l.contains("Bessie"):
			print("  ", l)
	quit()


# --- Step 24: the project queue, a folding panel, the Pratts ready for winter ------------

func _run_step24() -> void:
	var home: Vector3 = main.homestead_position
	for sec in ["Animals", "Land", "Water", "Stores", "Household priorities", "Work", "Build", "Journal", "Neighbors"]:
		main._hud.fold_section(sec, true)
	main._hud.set_panel_collapsed(false, false)
	for i in 26:
		sim.step_hour()
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	var shed: String = sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	var cab_pos := home + Vector3(side * 26.0, 0.0, -14.0)
	var cid: String = sim.place_structure("log_cabin", cab_pos.x, cab_pos.z, 0.0)
	var coop: String = sim.place_structure("chicken_coop", home.x + side * 10.0, home.z + 10.0, 0.0)
	# The player's queue: the cabin first, the woodshed next; the coop set aside for now.
	sim.move_project(cid, -2)
	sim.set_project_suspended(coop, true)
	print("queue ", sim.projects().map(func(b): return "%s (%s)" % [b["name"], sim.project_status(b)]))
	var shots_done := {}
	var moved := false
	var stove_placed := false
	var coop_back := false
	var clark_id := ""
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while not (sim.clock.year == 1826 and sim.clock.month == 3 and sim.clock.day == 1):
		sim.step_hour()
		if not shots_done.has("queue") and sim.clock.day == 3 and sim.clock.hour == 11:
			shots_done["queue"] = true
			await _settle()
			_look(home + Vector3(side * 8.0, 0, -4), 46.0, -30.0, 200.0)
			await _frames(10)
			await _shot("76_the_project_queue")
			print("76 ", sim.clock.date_text(), " ", sim.projects().map(func(b): return "%s %d%% %s" % [b["name"], roundi(100.0 * sim.construction_progress(b)), sim.project_status(b)]))
			main._hud.set_panel_collapsed(true, false)
			await _frames(10)
			await _shot("77_the_panel_folded")
			main._hud.set_panel_collapsed(false, false)
		if not coop_back and sim.clock.month == 5:
			coop_back = true
			sim.set_project_suspended(coop, false)
		if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
			moved = sim.move_home(cid)
			print("moved in ", sim.clock.date_text())
		if main._hud._announce.visible:
			main._hud._close_announce()
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var kind := str(r["kind"])
			var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
			if kind.begins_with("visit_"):
				var pick := str(picks.get(kind.substr(6), "decline"))
				if not ids.has(pick):
					pick = "decline"
				main._hud._answer_request(str(r["id"]), pick)
				if kind == "visit_clark" and pick == "accept":
					clark_id = str(sim.visits[-1]["id"])
				print("visitor ", kind, " ", sim.clock.date_text(), " -> ", pick)
			elif kind == "firewood_short":
				if not shots_done.has("firewood"):
					shots_done["firewood"] = true
					await _settle()
					_look(home + Vector3(0, 0, 8), 34.0, -26.0, 200.0)
					await _frames(6)
					await _shot("80_ezra_asks_for_firewood")
					print("80 ", sim.clock.date_text(), ": ", r["text"])
				main._hud._answer_request(str(r["id"]), "lend" if ids.has("lend") else "decline")
			else:
				var pick2 := "decline"
				for o in ["accept", "cut_all", "lend", "trade", "work"]:
					if ids.has(o):
						pick2 = o
						break
				main._hud._answer_request(str(r["id"]), pick2)
				print("request ", kind, " ", sim.clock.date_text(), " -> ", pick2)
			sim.set_speed(0)
		if sim.knowledge.has("improved_stove") and not stove_placed:
			stove_placed = true
			var house: Node3D = main._building_views.get(sim.household.home)
			var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
			sim.place_structure("improved_stove", spot.x, spot.z, 0.0)
		if clark_id != "" and not shots_done.has("clark") and sim.clock.hour == 11:
			var cv: Dictionary = sim.Visitors.find_visit(sim, clark_id)
			if str(cv.get("status", "")) == "staying" and float(cv.get("hours", 0)) >= 60.0:
				shots_done["clark"] = true
				await _settle()
				var pv: Node3D = main._visitor_views.get(clark_id)
				var at: Vector3 = pv.global_position if pv else home
				main._hud.show_visitor(clark_id)
				_look(at, 18.0, -30.0, 200.0)
				await _frames(12)
				await _shot("78_clarks_card")
				print("78 ", sim.clock.date_text(), " ", sim.Visitors.card_lines(sim, cv))
				main._hud._card.visible = false
		for n in sim.neighbors:
			var ws: Dictionary = sim.Settlers.woodshed(n)
			if not ws.is_empty() and str(ws.get("status", "")) == "complete" and not shots_done.has("pratt_shed") and sim.clock.hour == 11:
				shots_done["pratt_shed"] = true
				await _settle()
				_look(WorldData.vec3(ws.get("position", {})) + Vector3(0, 0, 4), 30.0, -28.0, 160.0)
				await _frames(10)
				await _shot("79_the_pratts_woodshed")
				print("79 ", sim.clock.date_text(), " ", ws.get("completed", ""), " firewood ", n["stock"]["firewood"], " / ", n["capacity"]["firewood"])
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for n in sim.neighbors:
		print(n["family_name"], " firewood ", n["stock"]["firewood"], " food ", n["stock"]["food"], " alive ", sim.Settlers.living(n).size(), "/", (n["members"] as Array).size(), " left ", n.get("left", "-"))
		for m in n["members"]:
			print("   ", m["name"], " ", m.get("died", {}), " health ", m.get("health", "?"))
	print("journal:")
	for l in journal:
		if l.contains("woodshed") or (l.contains("firewood") and not l.contains("brought back")) or l.contains("set aside") or l.contains("taken up") or l.contains("died") or l.contains("Clark") or l.contains("Pratt") and not l.contains("helped"):
			print("  ", l)
	quit()


# --- Step 25: traffic, and the wagon trail behind the Hales (summer 1826) ----------------
# One game from 1 March 1824. Run with "dry" (headless) it plays to 25 May 1826 and saves;
# run again with "from_save" (under Xvfb) it loads that same game and plays on to take the
# shots, so the screenshots come from the one real playthrough.

const STEP25_SAVE := "user://step25_game.json"


func _day_of(date_text: String) -> int:
	var p := date_text.split(" ")
	if p.size() < 3:
		return 0
	var months := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return sim.Settlers._day_no(int(p[2]), months.find(p[1]) + 1, int(p[0]))


var _town_mode := false


func _answer_all_step25(picks: Dictionary) -> void:
	for r in sim.requests.duplicate():
		if str(r["status"]) != "pending":
			continue
		var kind := str(r["kind"])
		if _town_mode and TOWN_PICKS.has(kind):
			continue  # the town run answers these itself (with a shot of the card)
		var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
		var pick := "decline"
		if kind.begins_with("visit_"):
			pick = str(picks.get(kind.substr(6), "decline"))
			if not ids.has(pick):
				pick = "decline"
		elif kind == "road_trail":
			pick = "together" if ids.has("together") else "ourselves"
		else:
			for o in ids:
				if str(o).begins_with("accept") or o in ["cut_all", "lend", "trade", "work", "give"]:
					pick = str(o)
					break
		if not ids.has(pick) and not ids.is_empty():
			# Not every request can be declined (the township's plan, the talk of irrigation): the usual pick, or the first.
			pick = str(TOWN_PICKS.get(kind, ids[0])) if ids.has(str(TOWN_PICKS.get(kind, ""))) else str(ids[0])
		main._hud._answer_request(str(r["id"]), pick)
		print("answer ", kind, " ", sim.clock.date_text(), " -> ", pick)
		sim.set_speed(0)


func _run_step25() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	if OS.get_cmdline_user_args().has("from_save"):
		if not sim.load_game(STEP25_SAVE):
			push_error("no step 25 save")
			quit(1)
			return
		await _frames(10)
		print("loaded ", sim.clock.date_text(), " traffic ", sim.Roads.traffic_count(sim))
	else:
		for i in 26:
			sim.step_hour()
		sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
		sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
		var side := signf(home.x - sim.terrain.creek_x(home.z))
		var cid: String = sim.place_structure("log_cabin", home.x + side * 26.0, home.z - 14.0, 0.0)
		sim.move_project(cid, -2)
		var moved := false
		var stove := false
		while not (sim.clock.year == 1826 and sim.clock.month == 5 and sim.clock.day == 25):
			sim.step_hour()
			if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
				moved = sim.move_home(cid)
			if main._hud._announce.visible:
				main._hud._close_announce()
			_answer_all_step25(picks)
			if sim.knowledge.has("improved_stove") and not stove:
				stove = true
				var house: Node3D = main._building_views.get(sim.household.home)
				var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
				sim.place_structure("improved_stove", spot.x, spot.z, 0.0)
			if sim.clock.hour == 0:
				await process_frame
		sim.save_game(true, STEP25_SAVE)
		print("saved ", sim.clock.date_text(), " traffic ", sim.Roads.traffic_count(sim), " neighbors ", sim.neighbors.map(func(n): return "%s left %s" % [n["family_name"], n.get("left", "-")]))
		if OS.get_cmdline_user_args().has("dry"):
			quit()
			return
	for sec in ["Household", "Neighbors", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Land", false)
	var shots := {}
	while not (sim.clock.year == 1826 and sim.clock.month == 10 and sim.clock.day == 1):
		sim.step_hour()
		var r: Dictionary = sim.Roads.trail(sim)
		for q in sim.requests:
			if str(q["kind"]) == "road_trail" and str(q["status"]) == "pending" and not shots.has("proposal"):
				shots["proposal"] = true
				await _settle()
				_look(main.homestead_position + Vector3(0, 0, 8), 40.0, -28.0, 200.0)
				await _frames(8)
				await _shot("81_a_wagon_trail_proposed")
				print("81 ", sim.clock.date_text(), ": ", q["text"])
		if main._hud._announce.visible:
			if main._hud._announce_title.text.contains("is cut") and not shots.has("done_pop"):
				shots["done_pop"] = true
				await _settle()
				await _frames(6)
				await _shot("83_the_trail_is_cut")
				print("83 ", sim.clock.date_text(), " ", r.get("builders", {}))
			main._hud._close_announce()
		_answer_all_step25(picks)
		if not r.is_empty() and str(r.get("status", "")) == "cutting" and not shots.has("cutting") and sim.clock.hour == 11 \
				and float(r["hours_done"]) > 0.35 * float(r["hours_needed"]):
			shots["cutting"] = true
			await _settle()
			var site: Dictionary = sim.Roads.work_site(sim, r)
			main._hud.set_panel_collapsed(true, false)
			_look(Vector3(float(site["x"]), 0, float(site["z"])), 34.0, -30.0, 200.0)
			await _frames(10)
			await _shot("82_cutting_the_trail")
			main._hud.set_panel_collapsed(false, false)
			print("82 ", sim.clock.date_text(), " ", int(r["hours_done"]), "/", int(r["hours_needed"]), " ", r["builders"])
		if not r.is_empty() and str(r.get("status", "")) == "complete" and not shots.has("trail") and sim.clock.hour == 11 \
				and (sim.weather_text().contains("Clear") or sim.Settlers.today_no(sim) - _day_of(str(r.get("built", ""))) > 10):
			shots["trail"] = true
			await _settle()
			var pts: Array = r["points"]
			var mid: Array = pts[int(r.get("start", pts.size() / 2))]
			main._hud.set_panel_collapsed(true, false)
			_look(Vector3(float(mid[0]) - float(r.get("side", 1)) * 40.0, 0, float(mid[1]) + 20.0), 115.0, -40.0, 200.0)
			await _frames(12)
			await _shot("84_the_valley_trail")
			print("84 ", sim.clock.date_text(), " ", sim.Roads.land_lines(sim))
			break
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	var rr: Dictionary = sim.Roads.trail(sim)
	print("trail ", rr.get("status", "-"), " ", rr.get("length_m", 0), " m, hours ", rr.get("hours_needed", 0), " built ", rr.get("built", "-"), " by ", rr.get("builders", {}), " trees ", rr.get("trees_felled", 0), " share ", rr.get("share", "-"))
	print("traffic ", sim.Roads.traffic(sim))
	quit()


# --- Step 26: claims as property (the step 25 game, loaded: its records are upgraded) -----

func _run_step26() -> void:
	if not sim.load_game(STEP25_SAVE):
		push_error("no step 25 save")
		quit(1)
		return
	await _frames(10)
	print("loaded ", sim.clock.date_text(), " founding ", sim.founding, " leases ", sim.leases)
	for sec in ["Household", "Neighbors", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Land", false)
	while sim.clock.hour != 11:
		sim.step_hour()
		for q in sim.requests:
			if str(q["status"]) == "pending":
				main._hud._answer_request(str(q["id"]), "decline" if (q["options"] as Array).any(func(o): return str(o["id"]) == "decline") else str(q["options"][0]["id"]))
	if main._hud._announce.visible:
		main._hud._close_announce()
	await _settle()
	var oc: Dictionary = sim.find_building("building_000001")
	_look(WorldData.vec3(oc.get("position", {})) + Vector3(-3, 0, 6), 30.0, -30.0, 200.0)
	await _frames(12)
	await _shot("85_founding_households")
	print("85 ", sim.Property.land_lines(sim))
	main._hud.show_building("building_000001")
	await _frames(12)
	await _shot("86_the_old_cabins_lease")
	print("86 ", sim.Property.building_lines(sim, oc))
	quit()


# --- Step 27: the third family (one game from 1 March 1824; played headless to 12 April
# 1826 with "dry", then loaded and played on with screenshots with "from_save") -------------

const STEP27_SAVE := "user://step27_game.json"


func _run_step27() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	if OS.get_cmdline_user_args().has("from_save"):
		if not sim.load_game(STEP27_SAVE):
			push_error("no step 27 save")
			quit(1)
			return
		await _frames(10)
		print("loaded ", sim.clock.date_text())
	else:
		sim.priorities["hay"]["days"] = 365.0
		for i in 26:
			sim.step_hour()
		sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
		sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
		var side := signf(home.x - sim.terrain.creek_x(home.z))
		var cid: String = sim.place_structure("log_cabin", home.x + side * 26.0, home.z - 14.0, 0.0)
		sim.move_project(cid, -2)
		var barn_placed := false
		var moved := false
		var stove := false
		while not (sim.clock.year == 1826 and sim.clock.month == 4 and sim.clock.day == 12):
			sim.step_hour()
			if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
				moved = sim.move_home(cid)
			if moved and not barn_placed:
				barn_placed = true
				var bx: Vector3 = home + Vector3(side * 12.0, 0, 16.0)
				print("barn ", sim.place_structure("barn", bx.x, bx.z, 0.0), " ", sim.clock.date_text())
			if main._hud._announce.visible:
				main._hud._close_announce()
			_answer_all_step25(picks)
			if sim.knowledge.has("improved_stove") and not stove:
				stove = true
				var house: Node3D = main._building_views.get(sim.household.home)
				var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
				sim.place_structure("improved_stove", spot.x, spot.z, 0.0)
			if sim.clock.hour == 0:
				await process_frame
		sim.save_game(true, STEP27_SAVE)
		print("saved ", sim.clock.date_text(), " cows ", sim.living_animals("cow").map(func(a): return sim.animal_summary(a)), " hay ", sim.stock.get("hay", 0), " neighbors ", sim.neighbors.map(func(n): return "%s left %s" % [n["family_name"], n.get("left", "-")]))
		if OS.get_cmdline_user_args().has("dry"):
			quit()
			return
	for sec in ["Household", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal", "Land"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Neighbors", false)
	var shots := {}
	while not (sim.clock.year == 1826 and sim.clock.month == 6 and sim.clock.day == 10):
		sim.step_hour()
		if main._hud._announce.visible:
			if main._hud._announce_title.text.begins_with("Neighbors") and not shots.has("arrive"):
				shots["arrive"] = true
				await _settle()
				_look(home + Vector3(0, 0, 8), 40.0, -28.0, 200.0)
				await _frames(8)
				await _shot("87_the_whitcombs_arrive")
				print("87 ", sim.clock.date_text(), ": ", main._hud._announce_title.text)
			main._hud._close_announce()
		for q in sim.requests:
			if str(q["status"]) == "pending" and str(q["kind"]) == "bull_service" and not shots.has("bull"):
				shots["bull"] = true
				await _settle()
				await _frames(6)
				await _shot("88_caleb_offers_the_bull")
				print("88 ", sim.clock.date_text(), ": ", q["text"])
		_answer_all_step25(picks)
		if not shots.has("claim") and sim.neighbors.size() >= 2 and sim.clock.hour == 11 and sim.Settlers.today_no(sim) - int(sim.neighbors[1].get("arrived_no", 0)) >= 2:
			shots["claim"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			var w: Dictionary = sim.neighbors[1]
			var camp: Dictionary = w.get("camp", {})
			_look(Vector3(float(camp.get("x", 0)), 0, float(camp.get("z", 0))), 45.0, -32.0, 200.0)
			await _frames(12)
			await _shot("89_the_whitcombs_camp_and_cattle")
			main._hud.set_panel_collapsed(false, false)
			print("89 ", sim.clock.date_text(), " claim ", sim.Settlers.claim_of(sim, w))
		if not shots.has("cabin") and sim.neighbors.size() >= 2 and sim.clock.hour == 11:
			var cab: Dictionary = sim.Settlers.cabin(sim.neighbors[1])
			if not cab.is_empty() and sim.construction_progress(cab) >= 0.5:
				shots["cabin"] = true
				await _settle()
				main._hud.set_panel_collapsed(true, false)
				_look(WorldData.vec3(cab.get("position", {})) + Vector3(0, 0, 4), 32.0, -28.0, 160.0)
				await _frames(12)
				await _shot("90_the_whitcombs_cabin_going_up")
				main._hud.set_panel_collapsed(false, false)
				print("90 ", sim.clock.date_text(), " ", roundi(100.0 * sim.construction_progress(cab)), "%")
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for n in sim.neighbors:
		print(n["family_name"], " arrived ", n.get("arrived", ""), " left ", n.get("left", "-"), " claim ", sim.acres(sim.claim_area_m2(sim.Settlers.claim_of(sim, n))), " animals ", (n.get("animals", []) as Array).map(func(a): return a.get("name", "")))
	print("cows ", sim.living_animals("cow").map(func(a): return sim.animal_summary(a)))
	print("trail ", sim.Roads.trail(sim).get("status", "-"), " traffic ", sim.Roads.traffic_count(sim))
	quit()


# --- Step 28: hay (one game from 1 March 1824; played headless to 12 April 1826 with "dry",
# then loaded and played on to February 1827 with screenshots with "from_save") -------------

const STEP28_SAVE := "user://step28_game.json"


func _run_step28() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	if OS.get_cmdline_user_args().has("from_save"):
		if not sim.load_game(STEP28_SAVE):
			push_error("no step 28 save")
			quit(1)
			return
		await _frames(10)
		print("loaded ", sim.clock.date_text())
	else:
		sim.priorities["hay"]["days"] = 365.0
		for i in 26:
			sim.step_hour()
		sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
		sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
		var cid: String = sim.place_structure("log_cabin", home.x + side * 26.0, home.z - 14.0, 0.0)
		sim.move_project(cid, -2)
		var barn_placed := false
		var moved := false
		var stove := false
		var rick_placed := false
		while not (sim.clock.year == 1826 and sim.clock.month == 4 and sim.clock.day == 12):
			sim.step_hour()
			if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
				moved = sim.move_home(cid)
			if moved and not barn_placed:
				barn_placed = true
				var bx: Vector3 = home + Vector3(side * 12.0, 0, 16.0)
				print("barn ", sim.place_structure("barn", bx.x, bx.z, 0.0), " ", sim.clock.date_text())
			if not rick_placed and sim.clock.year == 1825 and sim.clock.month == 5:
				# A hay rick, so the stack can be bigger than the house stack holds.
				rick_placed = true
				var rx: Vector3 = home + Vector3(side * 24.0, 0, 18.0)
				print("rick ", sim.place_structure("hay_rick", rx.x, rx.z, 0.0), " ", sim.clock.date_text())
			if main._hud._announce.visible:
				main._hud._close_announce()
			_answer_all_step25(picks)
			if sim.knowledge.has("improved_stove") and not stove:
				stove = true
				var house: Node3D = main._building_views.get(sim.household.home)
				var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
				sim.place_structure("improved_stove", spot.x, spot.z, 0.0)
			if sim.clock.hour == 0:
				await process_frame
		sim.save_game(true, STEP28_SAVE)
		print("saved ", sim.clock.date_text(), " cows ", sim.living_animals("cow").map(func(a): return sim.animal_summary(a)), " hay ", sim.stock.get("hay", 0), " split ", sim.hay_split(), " ricks ", sim.count_structures("hay_rick"))
		if OS.get_cmdline_user_args().has("dry"):
			quit()
			return
	for sec in ["Household", "Neighbors", "Animals", "Water", "Household priorities", "Work", "Build", "Projects", "Journal", "Land"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Stores", false)
	var shots := {}
	var peak := 0.0
	while not (sim.clock.year == 1827 and sim.clock.month == 2 and sim.clock.day == 15):
		sim.step_hour()
		if main._hud._announce.visible:
			print("announce ", sim.clock.date_text(), ": ", main._hud._announce_title.text)
			main._hud._close_announce()
		var w: Dictionary = sim.neighbors[1] if sim.neighbors.size() >= 2 else {}
		if not w.is_empty():
			peak = maxf(peak, float(w["stock"].get("hay", 0.0)))
		if not shots.has("april") and sim.clock.hour == 10:
			shots["april"] = true
			await _settle()
			await _frames(6)
			await _shot("91_april_hay_enough_to_the_grass")
			print("91 ", sim.clock.date_text(), " outlook ", sim.hay_outlook(), " hay ", sim.stock["hay"], " days to grass ", sim.Visitors.days_to_grass(sim))
		for q in sim.requests:
			if str(q["status"]) == "pending" and str(q["kind"]) == "hay_short" and not shots.has("ask"):
				shots["ask"] = true
				await _settle()
				await _frames(6)
				await _shot("95_caleb_asks_for_hay")
				print("95 ", sim.clock.date_text(), ": ", q["text"], " options ", (q["options"] as Array).map(func(o): return o["label"]))
		_answer_all_step25(picks)
		if not shots.has("rick") and sim.clock.month == 9 and sim.clock.day >= 10 and sim.clock.hour == 11:
			shots["rick"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			var rk := {}
			for b in sim.buildings:
				if str(b.get("type", "")) == "hay_rick":
					rk = b
			if not rk.is_empty():
				_look(WorldData.vec3(rk.get("position", {})) + Vector3(-side * 6.0, 0, 4), 34.0, -26.0, 150.0)
				await _frames(12)
				await _shot("92_the_hales_hay_rick")
			main._hud.set_panel_collapsed(false, false)
			print("92 ", sim.clock.date_text(), " hay ", sim.stock["hay"], " split ", sim.hay_split(), " cap ", sim.capacity("hay"))
		if not shots.has("haying") and not w.is_empty() and sim.clock.hour == 10 and sim.clock.month >= 7:
			var hayer := {}
			for m in sim.Settlers.living(w):
				if str(m.get("activity", "")).contains("hay"):
					hayer = m
			var cab: Dictionary = sim.Settlers.cabin(w)
			if not hayer.is_empty() and not cab.is_empty() and float(w["stock"].get("hay", 0.0)) > 1500.0:
				shots["haying"] = true
				await _settle()
				main._hud.set_panel_collapsed(true, false)
				var sp: Dictionary = hayer.get("site_pos", {})
				var mid := (WorldData.vec3(cab.get("position", {})) + Vector3(float(sp.get("x", 0)), 0, float(sp.get("z", 0)))) * 0.5
				_look(mid + Vector3(0, 0, 6), 42.0, -30.0, 200.0)
				await _frames(12)
				await _shot("93_the_whitcombs_haying")
				main._hud.set_panel_collapsed(false, false)
				print("93 ", sim.clock.date_text(), " ", hayer["name"], " ", hayer["activity"], " stack ", w["stock"]["hay"], " wanted ", sim.Cattle.hay_wanted(sim, w))
		if not shots.has("card") and not w.is_empty() and sim.clock.month == 10 and sim.clock.day >= 2 and sim.clock.hour == 11:
			shots["card"] = true
			main._hud.fold_section("Stores", true)
			main._hud.fold_section("Neighbors", false)
			await _settle()
			await _frames(4)
			var tl: Control = main._hud._neighbor_trade.get(str(w["id"]))
			if tl:
				main._hud._panel_scroll.ensure_control_visible(tl)
			await _frames(8)
			await _shot("94_the_whitcombs_cattle_and_hay")
			print("94 ", sim.clock.date_text(), " ", sim.Cattle.card_lines(sim, w))
			main._hud._open_deal(str(w["id"]))
			main._hud._deal_amounts["give"]["hay"] = 300.0
			main._hud._deal_amounts["get"]["hours"] = 8.0
			main._hud._deal_refresh()
			await _frames(8)
			await _shot("96_hay_in_a_deal")
			print("96 ", main._hud._deal_judgement.text)
			main._hud._deal_close()
		if not shots.has("winter") and not w.is_empty() and sim.clock.year == 1827 and sim.clock.month == 1 and sim.clock.day >= 15 and sim.clock.hour == 11:
			shots["winter"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			var cab2: Dictionary = sim.Settlers.cabin(w)
			_look(WorldData.vec3(cab2.get("position", {})) + Vector3(0, 0, 5), 36.0, -28.0, 200.0)
			await _frames(12)
			await _shot("97_january_the_whitcombs_stack")
			main._hud.set_panel_collapsed(false, false)
			print("97 ", sim.clock.date_text(), " ", sim.Cattle.card_lines(sim, w), " health ", sim.Cattle.herd(w).map(func(a): return roundi(float(a["health"]))))
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for n in sim.neighbors:
		print(n["family_name"], " left ", n.get("left", "-"), " hay ", n["stock"].get("hay", "-"), " made ", n.get("hay_made", 0), " cattle ", sim.Cattle.herd(n).map(func(a): return "%s %d" % [a["name"], roundi(float(a["health"]))]), " cabin ", sim.Settlers.cabin(n).get("completed", "-"))
	print("whitcomb peak hay ", peak)
	print("hales hay ", sim.stock["hay"], " cows ", sim.living_animals("cow").map(func(a): return sim.animal_summary(a)))
	print("debts ", sim.debts.filter(func(d): return str(d["good"]) == "hay"))
	quit()


# --- Step 29: the fourth family (the step 28 game, loaded at 12 April 1826 and played on
# with screenshots to June 1827; the Hales set a fair rent) ------------------------------

func _run_step29() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	if not sim.load_game(STEP28_SAVE):
		push_error("no step 28 save")
		quit(1)
		return
	await _frames(10)
	print("loaded ", sim.clock.date_text())
	for sec in ["Household", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal", "Land"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Neighbors", false)
	var shots := {}
	var oc: Dictionary = sim.find_building("building_000001")
	var ash := {}
	while not (sim.clock.year == 1827 and sim.clock.month == 6 and sim.clock.day == 20):
		sim.step_hour()
		if main._hud._announce.visible:
			print("announce ", sim.clock.date_text(), ": ", main._hud._announce_title.text)
			if main._hud._announce_title.text.begins_with("Neighbors") and sim.clock.year == 1826 and sim.clock.month == 10 and not shots.has("arrive"):
				shots["arrive"] = true
				await _settle()
				await _frames(6)
				await _shot("98_the_ashbys_arrive")
				print("98 ", main._hud._announce_title.text)
			main._hud._close_announce()
		for q in sim.requests:
			if str(q["status"]) == "pending" and str(q["kind"]) == "lease_lodging" and not shots.has("ask"):
				shots["ask"] = true
				await _settle()
				await _frames(6)
				await _shot("99_josiah_asks_for_the_old_cabin")
				print("99 ", sim.clock.date_text(), ": ", q["text"], " ", (q["options"] as Array).map(func(o): return o["label"]))
				main._hud._answer_request(str(q["id"]), "fair")
				sim.set_speed(0)
		_answer_all_step25(picks)
		for n in sim.neighbors:
			if str(n["family_name"]) == "Ashby":
				ash = n
		if not ash.is_empty() and not shots.has("lodging") and str(ash.get("lodging", "")) != "" and sim.clock.hour == 11 and sim.Settlers.today_no(sim) - int(ash.get("arrived_no", 0)) >= 3:
			shots["lodging"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			_look(WorldData.vec3(oc.get("position", {})) + Vector3(0, 0, 5), 30.0, -28.0, 200.0)
			await _frames(12)
			await _shot("100_the_ashbys_at_the_old_cabin")
			main._hud.set_panel_collapsed(false, false)
			main._hud.show_building("building_000001")
			await _frames(12)
			await _shot("101_the_old_cabins_lease")
			print("101 ", sim.Property.building_lines(sim, oc))
			main._hud._card.visible = false
		if not ash.is_empty() and not shots.has("panel") and sim.clock.year == 1826 and sim.clock.month == 12 and sim.clock.day >= 10 and sim.clock.hour == 11:
			shots["panel"] = true
			await _settle()
			await _frames(4)
			var hl: Control = main._hud._neighbor_lines.get(str(ash["id"]))
			if hl:
				main._hud._panel_scroll.ensure_control_visible(hl)
			await _frames(8)
			await _shot("102_december_the_ashbys_in_the_neighbors_panel")
			print("102 ", sim.clock.date_text(), " rent paid ", sim.Property.active_lease(sim, "building_000001").get("paid", {}), " regard ", sim.Exchange.regard(ash))
		if not ash.is_empty() and not shots.has("cabin") and sim.clock.year == 1827 and sim.clock.hour == 11:
			var cab: Dictionary = sim.Settlers.cabin(ash)
			if not cab.is_empty() and sim.construction_progress(cab) >= 0.5:
				shots["cabin"] = true
				await _settle()
				main._hud.set_panel_collapsed(true, false)
				_look(WorldData.vec3(cab.get("position", {})) + Vector3(0, 0, 4), 34.0, -28.0, 160.0)
				await _frames(12)
				await _shot("103_the_ashbys_build_in_the_spring")
				main._hud.set_panel_collapsed(false, false)
				print("103 ", sim.clock.date_text(), " ", roundi(100.0 * sim.construction_progress(cab)), "%")
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for n in sim.neighbors:
		print(n["family_name"], " arrived ", n.get("arrived", ""), " left ", n.get("left", "-"), " lodging ", n.get("lodging", "-"), " cabin ", sim.Settlers.cabin(n).get("completed", sim.Settlers.cabin(n).get("status", "-")), " regard ", sim.Exchange.regard(n), " food ", n["stock"].get("food", 0), " health ", sim.Settlers.living(n).map(func(m): return roundi(float(m["health"]))))
	print("leases ", sim.leases.map(func(l): return "%s %s %s %s paid %s" % [l["tenant_name"], l["status"], l["from"], l.get("ended", "-"), l["paid"]]))
	print("requests ", sim.requests.filter(func(r): return str(r["from"]) == str(ash.get("id", ""))).map(func(r): return "%s %s %s" % [r["kind"], r["date"], r["status"]]))
	quit()


# --- Step 30: land changing hands (the step 28 game, loaded at 12 April 1826 and played on
# with screenshots to November 1826) -------------------------------------------------------

func _run_step30() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	if not sim.load_game(STEP28_SAVE):
		push_error("no step 28 save")
		quit(1)
		return
	await _frames(10)
	print("loaded ", sim.clock.date_text())
	for sec in ["Household", "Neighbors", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Land", false)
	var shots := {}
	while not (sim.clock.year == 1827 and sim.clock.month == 5 and sim.clock.day == 20):
		sim.step_hour()
		if main._hud._announce.visible:
			print("announce ", sim.clock.date_text(), ": ", main._hud._announce_title.text)
			if main._hud._announce_title.text.begins_with("Mending the trail") and not shots.has("mend_pop"):
				shots["mend_pop"] = true
				await _settle()
				await _frames(6)
				await _shot("112_mending_the_trail")
			main._hud._close_announce()
		await _step31_shots(shots)
		for q in sim.requests:
			if str(q["status"]) != "pending":
				continue
			if str(q["kind"]) == "land_leaving_sale" and not shots.has("sale"):
				shots["sale"] = true
				await _settle()
				await _frames(6)
				await _shot("104_the_pratts_offer_their_claim")
				var ids: Array = (q["options"] as Array).map(func(o): return str(o["id"]))
				print("104 ", sim.clock.date_text(), ": ", q["text"], " ", ids)
				main._hud._answer_request(str(q["id"]), "buy" if ids.has("buy") else "decline")
				sim.set_speed(0)
			elif str(q["kind"]) == "lease_lodging" and not shots.has("ask"):
				shots["ask"] = true
				await _settle()
				await _frames(6)
				await _shot("105_the_ashbys_could_rent_the_pratts_cabin")
				var ids2: Array = (q["options"] as Array).map(func(o): return str(o["id"]))
				print("105 ", sim.clock.date_text(), ": ", q["text"], " ", ids2)
				main._hud._answer_request(str(q["id"]), "elsewhere" if ids2.has("elsewhere") else "fair")
				sim.set_speed(0)
		_answer_all_step25(picks)
		# Late July: a right of way across the Whitcombs' claim, from the creek to the back.
		if not shots.has("deal") and sim.clock.month == 7 and sim.clock.day >= 20 and sim.clock.hour == 11 and sim.neighbors.size() >= 2:
			var w: Dictionary = sim.neighbors[1]
			if not w.has("left"):
				shots["deal"] = true
				await _settle()
				main._hud.set_panel_collapsed(true, false)
				main._hud._open_land_deal()
				for i in main._hud._ld_who.item_count:
					if str(main._hud._ld_who.get_item_metadata(i)) == str(w["id"]):
						main._hud._ld_who.select(i)
						main._hud._ld["nid"] = str(w["id"])
				main._hud._ld["kind"] = "way_get"
				main._hud._ld_kind.select(2)
				main._hud._ld["edge"] = "north"
				main._hud._ld_edge.select(1)
				main._hud._ld["m"] = 8.0
				var hours := 0.0
				for k in 30:
					hours += 4.0
					if bool(sim.Land.judge(sim, str(w["id"]), "way_get", "north", 8.0, {"hours": hours})["ok"]):
						break
				main._hud._ld["pay"]["hours"] = hours
				main._hud._land_refresh()
				var c: Dictionary = sim.Settlers.claim_of(sim, w)
				var st: Dictionary = sim.Land.split(sim, c, "north", 8.0).get("strip", c)
				_look(Vector3(float(st["x"]) + 30.0, 0, float(st["z"]) + 50.0), 120.0, -50.0, 200.0)
				await _frames(14)
				await _shot("106_a_right_of_way_across_the_whitcombs_claim")
				print("106 ", sim.clock.date_text(), " ", main._hud._ld_info.text, " / ", main._hud._ld_judge.text)
				main._hud._land_propose()
				print("deal ", main._hud._ld_result.text)
				main._hud._land_close()
				main._hud.set_panel_collapsed(false, false)
				await _frames(10)
				await _shot("107_the_right_of_way_on_the_land_panel")
				print("107 ", sim.Land.land_lines(sim))
		var ash := {}
		for n in sim.neighbors:
			if str(n["family_name"]) == "Ashby":
				ash = n
		if not ash.is_empty() and not shots.has("lodged") and str(ash.get("lodging", "")) != "" and sim.clock.hour == 11 and sim.Settlers.today_no(sim) - int(ash.get("arrived_no", 0)) >= 2:
			shots["lodged"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			var lb: Dictionary = sim.find_any_building(str(ash["lodging"]))
			_look(WorldData.vec3(lb.get("position", {})) + Vector3(0, 0, 5), 32.0, -28.0, 200.0)
			await _frames(12)
			await _shot("108_the_ashbys_in_the_pratts_cabin")
			main._hud.set_panel_collapsed(false, false)
			print("108 ", sim.clock.date_text(), " ", lb.get("name", ""), " ", lb.get("history", []).back() if not (lb.get("history", []) as Array).is_empty() else "", " regard ", sim.Exchange.regard(ash))
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for n in sim.neighbors:
		print(n["family_name"], " left ", n.get("left", "-"), " lodging ", n.get("lodging", "-"), " regard ", sim.Exchange.regard(n), " claim ", sim.acres(sim.claim_area_m2(sim.Settlers.claim_of(sim, n))))
	print("easements ", sim.easements)
	var rr: Dictionary = sim.Roads.trail(sim)
	print("trail ", rr.get("status", "-"), " condition ", rr.get("condition", "-"), " passed ", rr.get("passed_by_year", {}), " ford ", rr.get("ford", {}), " upkeep log ", rr.get("upkeep_log", []), " history ", rr.get("history", []))
	print("leases ", sim.leases.map(func(l): return "%s %s %s" % [l["tenant_name"], l["status"], sim.Property.terms_text(sim, l["terms"])]))
	quit()



## Step 31's shots, taken in the same game as step 30's.
func _step31_shots(shots: Dictionary) -> void:
	var X = sim.Roads.Traffic
	var r: Dictionary = X.open_trail(sim)
	if r.is_empty() or sim.clock.hour < 8 or sim.clock.hour > 16:
		return
	var on: Array = X.on_road(sim)
	var wagons: Array = on.filter(func(t): return bool(t["wagon"]) and str(t["id"]).begins_with("pass_") and not str(t["label"]).contains("waiting"))
	if not shots.has("wagon") and not wagons.is_empty() and sim.Settlers.today_no(sim) - sim.Settlers.today_no(sim) == 0:
		var t: Dictionary = wagons[0]
		var p: Vector2 = t["pos"]
		var route: Array = X.through_route(sim, r)
		var a0 := Vector2(float(route[0][0]), float(route[0][1]))
		var a1 := Vector2(float(route[-1][0]), float(route[-1][1]))
		if p.distance_to(a0) > 120.0 and p.distance_to(a1) > 120.0:
			shots["wagon"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			_look(Vector3(p.x, 0, p.y) + Vector3(-10, 0, 10), 36.0, -26.0, 200.0)
			await _frames(30)
			await _shot("109_a_wagon_on_the_valley_trail")
			main._hud.set_panel_collapsed(false, false)
			print("109 ", sim.clock.date_text(), " ", t["label"], " ", p)
	if not shots.has("ford") and sim.clock.hour == 11 and r.has("ford") and sim.clock.month == 8:
		shots["ford"] = true
		var f2: Dictionary = r["ford"]
		await _settle()
		main._hud.set_panel_collapsed(true, false)
		_look(Vector3(float(f2["x"]), 0, float(f2["z"])) + Vector3(0, 0, 12), 34.0, -30.0, 200.0)
		await _frames(20)
		await _shot("110_the_ford")
		main._hud.set_panel_collapsed(false, false)
		print("110 ", sim.clock.date_text(), " ford ", f2, " open ", X.ford_open(sim), " on road ", on.map(func(x): return x["label"]))
	if not shots.has("panel") and sim.clock.hour == 11 and sim.clock.month == 9 and sim.clock.day >= 15:
		shots["panel"] = true
		main._hud.set_panel_collapsed(false, false)
		for sec in ["Household", "Neighbors", "Animals", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal"]:
			main._hud.fold_section(sec, true)
		main._hud.fold_section("Land", false)
		await _settle()
		await _frames(8)
		await _shot("111_the_road_on_the_land_panel")
		print("111 ", sim.clock.date_text(), " ", sim.Roads.land_lines(sim))
	var u: Dictionary = X.upkeep(r)
	if not shots.has("menders") and not u.is_empty() and sim.clock.hour == 10:
		var site: Dictionary = X.upkeep_site(sim, r)
		var anyone := false
		for m in sim.household.living():
			if str(m.get("activity", "")).to_lower().contains("trail"):
				anyone = true
		for n in sim.neighbors:
			for m in sim.Settlers.living(n):
				if str(m.get("activity", "")).to_lower().contains("trail"):
					anyone = true
		if anyone:
			shots["menders"] = true
			await _settle()
			main._hud.set_panel_collapsed(true, false)
			_look(Vector3(float(site["x"]), 0, float(site["z"])) + Vector3(-6, 0, 8), 30.0, -28.0, 200.0)
			await _frames(30)
			await _shot("113_the_families_mend_the_trail")
			main._hud.set_panel_collapsed(false, false)
			print("113 ", sim.clock.date_text(), " ", u)
	var waiting: Array = on.filter(func(t): return str(t["label"]).contains("waiting"))
	if not shots.has("wait") and not waiting.is_empty() and sim.clock.hour == 11:
		shots["wait"] = true
		var f3: Dictionary = r["ford"]
		await _settle()
		main._hud.set_panel_collapsed(true, false)
		_look(Vector3(float(f3["x"]), 0, float(f3["z"])) + Vector3(0, 0, 14), 40.0, -30.0, 200.0)
		await _frames(30)
		await _shot("114_waiting_at_the_ford")
		main._hud.set_panel_collapsed(false, false)
		print("114 ", sim.clock.date_text(), " ", waiting.map(func(x): return x["label"]), " stage ", sim.creek.get("stage", 0))


# --- Saved states: the Saves window ----------------------------------------------------

## A real game from the step 28 save: name two moments, open the Saves window, load the earlier one.
func _run_saves() -> void:
	sim.states_path = "user://shot_states"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(sim.states_path))
	for f in DirAccess.get_files_at(sim.states_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sim.states_path.path_join(f)))
	if not sim.load_game(STEP28_SAVE):
		push_error("no step 28 save")
		quit(1)
		return
	await _frames(10)
	for sec in ["Household", "Animals", "Water", "Household priorities", "Work", "Build", "Projects", "Journal", "Land", "Neighbors"]:
		main._hud.fold_section(sec, true)
	main._hud.fold_section("Stores", false)
	await _settle()
	await _shot("118_the_ricks_wait_for_the_loft")
	main._hud.fold_section("Stores", true)
	main._hud.fold_section("Household priorities", false)
	var was_hay: Dictionary = (sim.priorities["hay"] as Dictionary).duplicate()
	sim.set_priority("hay", true, 365.0)
	for i in 3:
		sim.step_priority_days("hay", 1)  # the owner's clicks past a year: 545, 730, all there's room for
	await _frames(4)
	await _shot("119_hay_all_theres_room_for")
	sim.set_priority("hay", bool(was_hay["enabled"]), float(was_hay["days"]))
	main._hud.fold_section("Household priorities", true)
	main._hud.fold_section("Land", false)
	sim.save_state("Spring 1826, before the hay is cut")
	for i in 24 * 40:
		sim.step_hour()  # the game keeps the 1st of the month itself (main.gd, at dawn)
	for c in [main._hud._announce, main._hud._request, main._hud._deal]:
		c.visible = false
	sim.save_state("Toward the end of May 1826")
	await _settle()
	main._hud._open_states()
	main._hud._st_name.text = "After the Whitcombs' first haying"
	main._hud._st_show_auto.button_pressed = true
	await _frames(4)
	await _shot("115_the_saves_window")
	var first: Dictionary = sim.list_states().filter(func(e): return str(e["label"]).begins_with("Spring 1826"))[0]
	main._hud._states_click("load", str(first["file"]))
	await _frames(4)
	await _shot("116_sure_load")
	main._hud._states_click("load", str(first["file"]))
	await _frames(10)
	print("after load: ", sim.clock.date_text())
	main._hud._open_states()
	main._hud._st_show_auto.button_pressed = true
	await _frames(4)
	await _shot("117_after_loading")
	quit(0)


# --- Step 33: families learn -------------------------------------------------------------

## A new world played hands-off (the step 25 answers; work offers taken) to autumn 1827,
## printing what the families learn and do.
func _run_learning() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	sim.priorities["hay"]["days"] = 365.0
	for i in 26:
		sim.step_hour()
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	sim.place_structure("root_cellar", home.x - 8.0, home.z + 6.0, 0.0)
	var keys := ["lesson", "offers", "work for food", "root cellar", "rain barrel", "asks for", "left the valley", "leaving", "bigger garden", "Laying in", "turned down", "lent the", "gave the", "settled down"]
	sim.logged.connect(func(line: String):
		for k in keys:
			if line.contains(k):
				print("  ", sim.clock.date_text(), " | ", line)
				break)
	while not (sim.clock.year == 1827 and sim.clock.month == 11 and sim.clock.day == 1):
		sim.step_hour()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
	for n in sim.neighbors:
		print("== ", n["family_name"], " lessons ", (n.get("lessons", {}) as Dictionary).keys(), " buildings ", (n["buildings"] as Array).map(func(b): return "%s:%s" % [b["type"], b.get("status", "complete")]),
			" food ", roundi(float(n["stock"].get("food", 0))), " wood ", roundi(float(n["stock"].get("firewood", 0))), " left ", n.get("left", "-"), " ", n.get("left_why", ""),
			" regard ", roundi(sim.Exchange.regard(n)), " garden_grown ", n.get("garden_grown", false))
		print("   history: ", (n["history"] as Array).slice(-8).map(func(h): return "%s %s" % [h["date"], h["event"]]))
	quit(0)


# --- Steps 33 to 35: the ricks and the lot; families learn; hay for coin ---------------------

func _fold_all_but(open_sec: String) -> void:
	for sec in ["Household", "Neighbors", "Animals", "Land", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal"]:
		main._hud.fold_section(sec, sec != open_sec)


func _run_step33() -> void:
	# The square starting lot, on a new world (as a new player gets it).
	var c0: Dictionary = sim.my_claim()
	print("new lot ", c0["width"], " x ", c0["depth"], " = ", snappedf(sim.claim_area_m2(c0) / 4046.86, 0.01), " acres")
	_fold_all_but("Land")
	await _settle()
	_look(Vector3(float(c0["x"]), 0, float(c0["z"])), 150.0, -55.0, 200.0)
	await _shot("120_the_starting_lot_a_square")
	# The rest from the step 28 game, at 12 April 1826.
	if not sim.load_game(STEP28_SAVE):
		push_error("no step 28 save")
		quit(1)
		return
	await _frames(10)
	print("loaded ", sim.clock.date_text())
	var picks := {"merchant": "decline", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var rick: Dictionary = {}
	for b in sim.buildings:
		if str(b.get("type", "")) == "hay_rick" and str(b.get("status", "")) == "complete":
			rick = b
	_fold_all_but("Stores")
	if not rick.is_empty():
		var rp := WorldData.vec3(rick["position"])
		for i in 11:
			sim.step_hour()  # to the middle of the morning, for the light
		_look(rp + Vector3(-6, 0, 0), 18.0, -24.0, 200.0)
		main._hud.show_building(str(rick["id"]))
		await _settle()
		await _shot("121_a_rick_not_thatched")
		print("thatch ", sim.request_thatch(str(rick["id"])))
		var g := 0
		while not sim.rick_thatched(rick) and g < 24 * 5:
			sim.step_hour()
			g += 1
		print("thatched ", sim.clock.date_text(), " after ", g, " h")
		while sim.clock.hour != 11:
			sim.step_hour()  # the next morning, for the light
		_look(rp, 12.0, -22.0, 110.0)
		main._hud.show_building(str(rick["id"]))
		await _settle()
		await _shot("122_the_thatched_rick")
		main._hud._card.visible = false
	if OS.get_cmdline_user_args().has("rick_only"):
		quit(0)
		return
	var shots := {}
	var thomas_id := ""
	for m in sim.household.living():
		if str(m["name"]).begins_with("Thomas"):
			thomas_id = str(m["id"])
	var barrack := ""
	while not (sim.clock.year == 1828 and sim.clock.month == 8 and sim.clock.day == 1) and not shots.has("barrack"):
		sim.step_hour()
		if sim.clock.hour == 0:
			await process_frame  # let freed nodes go; a year without frames runs out of memory
		if sim.clock.hour == 0 and sim.clock.year == 1827 and sim.clock.month == 4 and sim.clock.day == 16 and not shots.has("learned27"):
			shots["learned27"] = true
			for n in sim.neighbors:
				print("1827 lessons ", n["family_name"], " ", (n.get("lessons", {}) as Dictionary).keys(), " left ", n.get("left", "-"))
		if barrack == "" and sim.clock.year == 1828 and sim.clock.month == 5 and sim.clock.hour == 8:
			# The first spring it can be built: a hay barrack beside the barn.
			# Beside the rick, on open ground (clear of every other building by 8 m).
			var near: Vector3 = WorldData.vec3(rick["position"]) if not rick.is_empty() else WorldData.vec3(sim.find_building(sim.household.home)["position"])
			for off in [Vector3(9, 0, 0), Vector3(-9, 0, 0), Vector3(0, 0, 9), Vector3(0, 0, -9), Vector3(9, 0, 9), Vector3(-9, 0, -9), Vector3(14, 0, 0), Vector3(0, 0, 14)]:
				var at: Vector3 = near + off
				var clear := true
				for b in sim.buildings:
					if WorldData.vec3(b["position"]).distance_to(at) < 8.0:
						clear = false
				for n in sim.neighbors:
					for b in n.get("buildings", []):
						if WorldData.vec3(b["position"]).distance_to(at) < 8.0:
							clear = false
				if not clear:
					continue
				barrack = sim.place_structure("hay_barrack", at.x, at.z, 0.0)
				if barrack != "":
					sim.move_project(barrack, -5)
					break
			print("barrack ", barrack, " ", sim.clock.date_text())
		if barrack != "" and str(sim.find_building(barrack).get("status", "")) == "complete" and sim.clock.hour == 12:
			shots["barrack"] = true
			var bp := WorldData.vec3(sim.find_building(barrack)["position"])
			_look(bp, 20.0, -20.0, 200.0)
			main._hud.show_building(barrack)
			await _settle()
			await _shot("130_the_hay_barrack")
			print("barrack done ", sim.clock.date_text())
		if main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 12 and sim.clock.month == 4 and sim.clock.day == 15 and sim.clock.year == 1826 and not shots.has("learned"):
			shots["learned"] = true
			_fold_all_but("Neighbors")
			await _settle()
			await _shot("123_the_pratts_learned")
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var kind := str(r["kind"])
			if kind == "work_offer":
				if not shots.has("offer"):
					shots["offer"] = true
					main._hud._show_pending_requests()
					await _settle()
					await _shot("124_an_offer_of_work_for_food")
				main._hud._answer_request(str(r["id"]), "work")
				print("work offer taken ", sim.clock.date_text(), " ", r["title"])
			elif kind == "hay_sale_first":
				main._hud._show_pending_requests()
				await _settle()
				await _shot("125_a_traveller_asks_to_buy_hay")
				main._hud._answer_request(str(r["id"]), "fair")
				print("first sale ", sim.clock.date_text())
			elif kind == "visit_merchant" and int(sim.Money.purse(sim).get("cents", 0)) > 0:
				var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
				var pick := "decline"
				for o in ids:
					if str(o).begins_with("coin_flour_for:"):
						pick = str(o)
				if pick == "decline" and ids.has("coin_flour"):
					pick = "coin_flour"
				if pick == "decline" and ids.has("coin_salt"):
					pick = "coin_salt"
				if not shots.has("merchant") and pick != "decline":
					shots["merchant"] = true
					main._hud._show_pending_requests()
					await _settle()
					await _shot("127_the_merchant_takes_coin")
				main._hud._answer_request(str(r["id"]), pick)
				print("merchant ", sim.clock.date_text(), " -> ", pick)
		_answer_all_step25(picks)
		if not shots.has("money") and int(sim.Money.purse(sim).get("sales", 0)) >= 6 and sim.clock.hour == 12:
			shots["money"] = true
			_fold_all_but("Stores")
			main._hud._panel_scroll.scroll_vertical = 100000
			await _settle()
			await _shot("126_the_hay_money")
			main._hud._panel_scroll.scroll_vertical = 0
		if shots.has("merchant") and not shots.has("thomas") and sim.clock.hour == 12:
			shots["thomas"] = true
			main._hud.show_person(thomas_id)
			await _settle()
			await _shot("128_what_thomas_has_seen")
			main._hud._card.visible = false
		for n in sim.neighbors:
			for b in n.get("buildings", []):
				if str(b.get("type", "")) == "root_cellar" and str(b.get("status", "")) == "complete" and not shots.has("cellar_" + str(n["id"])) and sim.clock.hour == 12:
					shots["cellar_" + str(n["id"])] = true
					if not shots.has("cellar_shot"):
						shots["cellar_shot"] = true
						var bp := WorldData.vec3(b["position"])
						# From the far side, away from their cabin and haystack.
						var away := (bp - Vector3(float(n["site"]["x"]), 0, float(n["site"]["z"]))).normalized()
						_look(bp + away * 4.0, 16.0, -28.0, rad_to_deg(atan2(away.x, away.z)))
						main._hud.show_building(str(b["id"]))
						await _settle()
						await _shot("129_the_whitcombs_root_cellar")
						main._hud._card.visible = false
					print("cellar ", n["family_name"], " ", sim.clock.date_text())
	for n in sim.neighbors:
		print("== ", n["family_name"], " lessons ", (n.get("lessons", {}) as Dictionary).keys(), " buildings ", (n["buildings"] as Array).map(func(b): return "%s:%s" % [b["type"], b.get("status", "complete")]),
			" left ", n.get("left", "-"), " ", n.get("left_why", ""), " regard ", roundi(sim.Exchange.regard(n)))
	print("purse ", sim.Money.purse(sim))
	for m in sim.household.living():
		if str(m["name"]).begins_with("Thomas"):
			print("thomas ", sim.Money.outlook(m))
	quit(0)


# --- Steps 36 to 40: Jonas Reed's post, the township, 1827, the schoolhouse, the store -----------
# One game from 1 March 1824 (played headless to 12 April 1826 as in step 28, then on with screenshots to
# January 1828). The player's choices are listed in TOWN_PICKS; everything else the simulation does itself.

var TOWN_PICKS := {"trader_spot": "share", "township_plan": "abel_thomas", "irrigation_talk": "shared", "school_raising": "barn",
	"store_raising": "help", "lease_lodging": "fair", "clark_returns": "lodge", "clark_heifer": "coin"}


func _play_to_spring_1826() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	sim.priorities["hay"]["days"] = 365.0
	for i in 26:
		sim.step_hour()
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var cid: String = sim.place_structure("log_cabin", home.x + side * 26.0, home.z - 14.0, 0.0)
	sim.move_project(cid, -2)
	var barn_placed := false
	var moved := false
	var stove := false
	var rick_placed := false
	while not (sim.clock.year == 1826 and sim.clock.month == 4 and sim.clock.day == 12):
		sim.step_hour()
		if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
			moved = sim.move_home(cid)
		if moved and not barn_placed:
			barn_placed = true
			var bx: Vector3 = home + Vector3(side * 12.0, 0, 16.0)
			sim.place_structure("barn", bx.x, bx.z, 0.0)
		if not rick_placed and sim.clock.year == 1825 and sim.clock.month == 5:
			rick_placed = true
			var rx: Vector3 = home + Vector3(side * 24.0, 0, 18.0)
			sim.place_structure("hay_rick", rx.x, rx.z, 0.0)
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
		if sim.knowledge.has("improved_stove") and not stove:
			stove = true
			var house: Node3D = main._building_views.get(sim.household.home)
			var spot := house.to_global(Vector3(3.6, 0.0, 1.9)) if house else home
			sim.place_structure("improved_stove", spot.x, spot.z, 0.0)
		if sim.clock.hour == 0:
			await process_frame
	sim.save_game(true, STEP28_SAVE)
	print("saved ", sim.clock.date_text())


func _answer_town() -> Array:
	var asked: Array = []
	for r in sim.requests.duplicate():
		if str(r["status"]) != "pending" or not TOWN_PICKS.has(str(r["kind"])):
			continue
		asked.append(r)
	return asked


func _town_card(name: String, r: Dictionary) -> void:
	var k := 0
	while main._hud._announce.visible and k < 6:
		main._hud._close_announce()
		k += 1
	await _settle()
	await _frames(8)
	await _shot(name)
	print(name, " ", sim.clock.date_text(), ": ", r["title"], " | ", (r["options"] as Array).map(func(o): return o["label"]))
	main._hud._answer_request(str(r["id"]), str(TOWN_PICKS[str(r["kind"])]))
	print("  -> ", TOWN_PICKS[str(r["kind"])])
	sim.set_speed(0)


func _aerial(name: String, at: Vector3, dist: float, pitch: float, yaw: float) -> void:
	await _settle()
	main._hud.set_panel_collapsed(true, false)
	_look(at, dist, pitch, yaw)
	await _frames(14)
	await _shot(name)
	main._hud.set_panel_collapsed(false, false)


func _run_town() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	if OS.get_cmdline_user_args().has("from_save") and sim.load_game(STEP28_SAVE):
		await _frames(10)
		print("loaded ", sim.clock.date_text())
	else:
		await _play_to_spring_1826()
	_town_mode = true
	var keys := ["Jonas", "Reed", "township", "irrigation", "ditch", "schoolhouse", "school", "have arrived", "bred", "lot", "store", "woodshed", "garden", "Clark", "shared", "traded", "account", "field", "raise"]
	sim.logged.connect(func(line: String):
		for k in keys:
			if line.contains(k):
				print("  ", sim.clock.date_text(), " | ", line)
				break)
	var shots := {}
	var cards := {"trader_spot": "130_jonas_reed_asks_for_a_spot", "irrigation_talk": "135_talk_of_irrigation", "township_plan": "136_laying_out_the_township",
		"school_raising": "140_mrs_ashby_asks_for_a_schoolroom", "store_raising": "144_reed_asks_for_hands_at_his_store", "lease_lodging": "_",
		"clark_returns": "150_clark_beddows_is_back", "clark_heifer": "151_clark_offers_a_heifer"}
	var home: Vector3 = WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	_fold_all_but("Neighbors")
	while not (sim.clock.year == 1828 and sim.clock.month == 1 and sim.clock.day == 20):
		sim.step_hour()
		if main._hud._announce.visible:
			print("announce ", sim.clock.date_text(), ": ", main._hud._announce_title.text)
			main._hud._close_announce()
		for r in _answer_town():
			var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
			if not ids.has(str(TOWN_PICKS[str(r["kind"])])):
				TOWN_PICKS[str(r["kind"])] = {"school_raising": "share", "clark_returns": "lot", "clark_heifer": "work"}.get(str(r["kind"]), ids[0])
			var nm := str(cards.get(str(r["kind"]), "_"))
			if nm == "_" or shots.has(nm):
				main._hud._answer_request(str(r["id"]), str(TOWN_PICKS[str(r["kind"])]))
				sim.set_speed(0)
				print("answer ", r["kind"], " -> ", TOWN_PICKS[str(r["kind"])])
				continue
			shots[nm] = true
			await _town_card(nm, r)
		_answer_all_step25(picks)
		var n: Dictionary = sim.Trader.trader(sim)
		if sim.clock.hour == 11:
			if not n.is_empty():
				var cab: Dictionary = sim.Settlers.cabin(n)
				var cp := WorldData.vec3(cab.get("position", n.get("site", {}))) if not cab.is_empty() else Vector3(float(n["site"]["x"]), 0, float(n["site"]["z"]))
				if not shots.has("131") and not cab.is_empty() and sim.construction_progress(cab) >= 0.45 and str(cab.get("status", "")) != "complete":
					shots["131"] = true
					await _aerial("131_the_trading_post_going_up", cp, 26.0, -26.0, 200.0)
					print("131 ", sim.clock.date_text(), " ", roundi(100.0 * sim.construction_progress(cab)), "%")
				if not shots.has("132") and not sim.Trader.post(sim).is_empty():
					shots["132"] = true
					await _aerial("132_reeds_trading_post_across_the_road", (cp + home) / 2.0, 70.0, -38.0, 200.0)
					await _aerial("132b_reeds_trading_post", cp, 20.0, -18.0, 90.0)
					await _aerial("132c_reeds_trading_post", cp, 20.0, -18.0, 270.0)
					_fold_all_but("Stores")
					main._hud._open_trade()
					await _frames(10)
					await _shot("133_trading_at_reeds")
					for o in sim.Trader.offers(sim):
						if str(o["id"]) == "sell_hay" and bool(o["ok"]):
							print("133 ", sim.Trader.trade(sim, "sell_hay"))
							main._hud._trade_refresh()
							await _frames(6)
							await _shot("133b_sold_hay_at_reeds")
					main._hud._trade_close()
					sim.set_speed(0)
					_fold_all_but("Neighbors")
				if not shots.has("145") and sim.Trader.has_store(sim):
					shots["145"] = true
					var sp := cp
					for b in n["buildings"]:
						if str(b["type"]) == "store":
							sp = WorldData.vec3(b["position"])
					await _aerial("145_reeds_store", sp + Vector3(0, 0, -4), 28.0, -18.0, 90.0)
					await _aerial("145b_reeds_store", sp + Vector3(0, 0, -4), 28.0, -18.0, 270.0)
			var ash: Dictionary = sim.Settlers.find(sim, "household_000004")
			if not shots.has("134") and not ash.is_empty() and sim.clock.year == 1826 and sim.clock.month == 11 and sim.clock.day >= 20:
				shots["134"] = true
				var ws: Dictionary = sim.Settlers.woodshed(ash)
				var at := WorldData.vec3(ws.get("position", {})) if not ws.is_empty() else Vector3(float(ash["site"]["x"]), 0, float(ash["site"]["z"]))
				await _aerial("134_the_ashbys_winter_work_on_their_claim", at, 30.0, -30.0, 200.0)
				print("134 ", sim.clock.date_text(), " woodshed ", ws.get("status", "-"), " cabin timber ", sim.Settlers.cabin(ash).get("construction", {}).get("timber_delivered", 0), " garden broken ", ash["garden"].get("broken", 0))
			if not shots.has("137") and sim.Township.planned(sim):
				shots["137"] = true
				var lots: Array = sim.township["lots"]
				var cen := Vector3.ZERO
				for l in lots:
					cen += Vector3(float(l["x"]), 0, float(l["z"]))
				cen /= maxf(float(lots.size()), 1.0)
				await _aerial("137_the_township_staked_out", cen, 190.0, -58.0, 200.0)
				_fold_all_but("Land")
				await _frames(8)
				await _shot("138_the_township_in_the_land_panel")
				_fold_all_but("Neighbors")
				print("137 ", sim.Township.land_lines(sim))
			var tf := sim.neighbors.filter(func(x): return bool(x.get("township_family", false)))
			if not shots.has("139") and tf.size() >= 3:
				shots["139"] = true
				var f0: Dictionary = tf[0]
				await _aerial("139_the_first_newcomers_on_their_lots", Vector3(float(f0["site"]["x"]), 0, float(f0["site"]["z"])), 60.0, -34.0, 200.0)
				print("139 ", sim.clock.date_text(), " ", tf.map(func(x): return "%s %s" % [x["family_name"], sim.Settlers.claim_of(sim, x).get("lot", "")]))
			var pr: Dictionary = sim.Settlers.find(sim, "household_000002")
			if not shots.has("152") and not pr.is_empty() and bool(pr.get("field_grown", false)) and sim.clock.month == 8:
				shots["152"] = true
				var grec: Dictionary = sim.Settlers.garden_record(pr)
				await _aerial("152_the_pratts_field", WorldData.vec3(grec.get("position", pr["site"])), 40.0, -40.0, 200.0)
				print("152 ", sim.clock.date_text(), " beds ", (grec.get("garden", {}).get("beds", []) as Array).size(), " food ", pr["stock"].get("food", 0), " cap ", pr["capacity"].get("food", 0))
			var mer: Dictionary = {}
			var pel: Dictionary = {}
			for x in sim.neighbors:
				if str(x["family_name"]) == "Merrow":
					mer = x
				if str(x["family_name"]) == "Pell":
					pel = x
			if not shots.has("153") and not mer.is_empty() and not pel.is_empty() and sim.Settlers.today_no(sim) - int(mer.get("arrived_no", 0)) >= 30:
				shots["153"] = true
				var mid := (Vector3(float(mer["site"]["x"]), 0, float(mer["site"]["z"])) + Vector3(float(pel["site"]["x"]), 0, float(pel["site"]["z"]))) / 2.0
				await _aerial("153_the_pells_and_merrows_share_a_lot", mid, 75.0, -40.0, 200.0)
				print("153 ", sim.clock.date_text())
			if not shots.has("154") and sim.clock.year == 1827 and sim.clock.month == 7 and sim.clock.day >= 20:
				shots["154"] = true
				_fold_all_but("Neighbors")
				var fo: Dictionary = {}
				for x in sim.neighbors:
					if str(x["family_name"]) == "Foss":
						fo = x
				await _settle()
				var hl2: Control = main._hud._neighbor_lines.get(str(fo.get("id", "")))
				if hl2:
					main._hud._panel_scroll.ensure_control_visible(hl2)
				await _frames(8)
				await _shot("154_the_fosses_in_the_neighbors_panel")
			if not shots.has("155") and sim.clock.year == 1827 and sim.clock.month == 10 and sim.clock.day >= 2 and sim.Trader.open(sim):
				shots["155"] = true
				_fold_all_but("Stores")
				main._hud._open_trade()
				await _frames(10)
				await _shot("155_reeds_book_after_harvest")
				main._hud._trade_close()
				sim.set_speed(0)
				_fold_all_but("Neighbors")
				print("155 ", sim.Trader.lines(sim))
			if sim.school.has("building"):
				var sb: Dictionary = sim.school["building"]
				var spos := WorldData.vec3(sb["position"])
				if not shots.has("141") and sim.construction_progress(sb) >= 0.4 and not sim.School.built(sim):
					shots["141"] = true
					await _aerial("141_raising_the_schoolroom", spos, 26.0, -24.0, 200.0)
					print("141 ", sim.clock.date_text(), " ", sim.School.land_lines(sim))
				if not shots.has("142") and sim.School.built(sim):
					shots["142"] = true
					await _aerial("142_the_schoolroom_on_the_barn", spos, 24.0, -16.0, 160.0)
					await _aerial("142b_the_schoolroom_on_the_barn", spos, 24.0, -16.0, 340.0)
					print("142 ", sim.clock.date_text(), " ", sim.school.get("by", {}))
			if not shots.has("146") and sim.clock.year == 1827 and sim.clock.month == 10 and sim.clock.day >= 15:
				shots["146"] = true
				var c2 := Vector3.ZERO
				for l in sim.township.get("lots", []):
					c2 += Vector3(float(l["x"]), 0, float(l["z"]))
				c2 /= maxf(float((sim.township.get("lots", []) as Array).size()), 1.0)
				await _aerial("146_the_valley_in_october_1827", c2, 230.0, -50.0, 200.0)
				_fold_all_but("Land")
				await _frames(8)
				await _shot("147_the_land_panel_october_1827")
				_fold_all_but("Neighbors")
				sim.save_game(true, "user://town_1827.json")
			if not shots.has("148") and sim.School.in_term(sim) and sim.clock.month == 11 and sim.clock.day >= 12:
				shots["148"] = true
				var kid: Dictionary = {}
				for m in sim.household.living():
					if str(m["name"]).begins_with("Thomas"):
						kid = m
				main._hud.show_person(str(kid.get("id", "")))
				await _frames(10)
				await _shot("148_thomas_at_winter_school")
				main._hud._card.visible = false
				print("148 ", (kid.get("history", []) as Array).slice(-6).map(func(h): return "%s %s" % [h["date"], h["event"]]))
		if sim.clock.hour == 0:
			await process_frame
	print("end ", sim.clock.date_text())
	for nb in sim.neighbors:
		print(nb["family_name"], " arrived ", nb.get("arrived", ""), " left ", nb.get("left", "-"), " lot ", sim.Settlers.claim_of(sim, nb).get("lot", "-"), " home ", sim.Settlers.cabin(nb).get("status", "-"),
			" regard ", roundi(sim.Exchange.regard(nb)), " food ", roundi(float(nb["stock"].get("food", 0))), " coin ", nb["stock"].get("coin", 0), " debt ", nb.get("store_debt", 0))
	print("purse ", sim.Money.purse(sim))
	print("trader ", sim.Trader.lines(sim))
	print("school ", sim.school.get("by", {}), " ", sim.School.land_lines(sim))
	print("township ", sim.Township.land_lines(sim))
	print("cows ", sim.living_animals("cow").map(func(a): return sim.animal_summary(a)))
	for nb in sim.neighbors:
		print(nb["family_name"], " party ", nb.get("party", "-"), " party_hours ", nb.get("party_hours", 0), " party_food ", nb.get("party_food_kg", 0), " book ", nb.get("book", {}).get("owed", "-"), " ", nb.get("book", {}).get("standing", "-"), " bartered ", nb.get("bartered_kg", 0), " lessons ", (nb.get("lessons", {}) as Dictionary).keys(), " cows ", (nb.get("animals", []) as Array).filter(func(a): return str(a.get("species", "")) == "cow").size())
	sim.save_game(true, "user://town_1828.json")
	quit(0)


# --- A finer look (owner, 30 Nov): the same moments, as the game draws them now and with scripts/world/fine_look.gd ---

const FineLook = preload("res://scripts/world/fine_look.gd")


func _run_look() -> void:
	var save := "user://town_1827.json"
	if not sim.load_game(save):
		push_error("no town save")
		quit(1)
		return
	await _frames(10)
	print("loaded ", sim.clock.date_text(), " ", sim.clock.time_text())
	# A clear morning (the save is a clear 11 o'clock; the next mornings may not be).
	var tries := 0
	while not (sim.clock.hour == 10 and str(sim.weather.get("type", "")) == "clear") and tries < 24 * 20:
		sim.step_hour()
		tries += 1
		if sim.clock.hour == 0:
			await process_frame
	print("look at ", sim.clock.date_text(), " ", sim.clock.time_text(), " ", sim.weather.get("type", ""))
	main._hud.set_panel_collapsed(true, false)
	main._hud.visible = false  # the picture only: the panels are the same either way
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var scenes: Array = [["a_homestead", home + Vector3(0, 0, 4), 34.0, -22.0, 205.0]]
	var n: Dictionary = sim.Trader.trader(sim)
	for b in n.get("buildings", []):
		if str(b["type"]) == "store":
			scenes.append(["b_reeds_store", WorldData.vec3(b["position"]) + Vector3(0, 0, -5), 30.0, -16.0, 160.0])
	if sim.school.has("building"):
		scenes.append(["c_schoolhouse", WorldData.vec3(sim.school["building"]["position"]), 24.0, -14.0, 150.0])
	var tf := sim.neighbors.filter(func(x): return bool(x.get("township_family", false)))
	if not tf.is_empty():
		var f0: Dictionary = tf[0]
		scenes.append(["d_farm_lots", Vector3(float(f0["site"]["x"]), 0, float(f0["site"]["z"])), 90.0, -30.0, 215.0])
	scenes.append(["e_the_valley", home + Vector3(0, 0, 60), 330.0, -24.0, 200.0])
	var tag := "forward" if RenderingServer.get_rendering_device() != null else "fine"
	if not OS.get_cmdline_user_args().has("fine_only"):
		for sc in scenes:
			_look(sc[1], sc[2], sc[3], sc[4])
			await _settle()
			await _frames(10)
			await _shot("look_%s_plain" % sc[0])
	FineLook.apply(main)
	await _frames(10)
	for sc in scenes:
		_look(sc[1], sc[2], sc[3], sc[4])
		await _settle()
		await _frames(10)
		await _shot("look_%s_%s" % [sc[0], tag])
	quit(0)


## Step 43 (the code review): a school morning in the valley of 1827. Loads the game the town run saved on
## 15 October 1827 (user://town_1827.json) and plays on to 6 November.
func _run_review() -> void:
	if not sim.load_game("user://town_1827.json"):
		push_error("no town_1827.json: run the town mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var t0 := Time.get_ticks_msec()
	var hours := 0
	while not (sim.clock.month == 11 and sim.clock.day == 6 and sim.clock.hour == 10):
		sim.step_hour()
		hours += 1
		_answer_all_step25(picks)
		if sim.clock.hour == 0:
			await process_frame
	print("played %d hours to %s %d:00 in %.1f s, with %d households" % [hours, sim.clock.date_text(), sim.clock.hour, (Time.get_ticks_msec() - t0) / 1000.0, sim.neighbors.size() + 1])
	var k := 0
	while main._hud._announce.visible and k < 8:
		main._hud._close_announce()
		k += 1
	print("school: ", sim.School.land_lines(sim), " in term ", sim.School.in_term(sim))
	for m in sim.household.living():
		print("  ", sim.person_summary(m), " | ", m.get("place", ""))
	for n in sim.neighbors:
		for m in sim.Settlers.living(n):
			if str(m.get("place", "")) == "school":
				print("  ", m.get("name", ""), ": ", m.get("activity", ""))
	var thomas := ""
	for m in sim.household.living():
		if str(m.get("name", "")) == "Thomas Hale":
			thomas = str(m["id"])
	var sw: Dictionary = sim.School.where(sim)
	var at := Vector3(float(sw.get("x", main.homestead_position.x)), 0.0, float(sw.get("z", main.homestead_position.z)))
	_look(at, 46.0, -30.0, 205.0)
	main._hud.show_person(thomas)
	await _settle()
	await _frames(12)
	await _shot("156_a_school_morning")
	main._hud._card.visible = false
	await _aerial("157_the_schoolroom_at_ten", at, 30.0, -24.0, 205.0)
	for i in 4:
		sim.step_hour()
	_answer_all_step25(picks)
	await _aerial("158_after_school_at_two", at, 30.0, -24.0, 205.0)
	_look(main.homestead_position + Vector3(60, 0, 40), 330.0, -52.0, 180.0)
	main._hud.set_panel_collapsed(false, false)
	await _settle()
	await _frames(12)
	await _shot("159_the_valley_november_1827")
	quit()


## Step 44 (the side panel): the same moments shown in the panel, to compare one version of it with another.
## `-- panel prefix=<name>` names the shots; the valley of 6 November 1827 (from user://town_1827.json, which
## the town mode saves), then the spring of 1826 (user://step28_game.json).
const PANEL_TITLES := ["Household", "Neighbors", "Animals", "Land", "Water", "Stores", "Household priorities", "Work", "Build", "Projects", "Journal", "Game"]


func _arg_value(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


## Only one section of the panel open (in the old panel: every other section folded).
func _only_section(title: String) -> void:
	for t in PANEL_TITLES:
		if t != title:
			main._hud.fold_section(t, true)
	if title != "":
		main._hud.fold_section(title, false)


func _run_panel() -> void:
	var prefix := _arg_value("prefix", "panel")
	if not sim.load_game("user://town_1827.json"):
		push_error("no town_1827.json: run the town mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	var request_shot := false
	while not (sim.clock.month == 11 and sim.clock.day == 6 and sim.clock.hour == 10):
		sim.step_hour()
		# The first real request of the run is shown as it comes, before it's answered.
		if not request_shot and prefix != "before" and sim.requests.any(func(r): return str(r["status"]) == "pending"):
			request_shot = true
			main._hud._show_pending_requests()
			_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
			await _settle()
			await _frames(12)
			await _shot("%s_7_a_request" % prefix)
		_answer_all_step25(picks)
		if sim.clock.hour == 0:
			await process_frame
	var k := 0
	while main._hud._announce.visible and k < 8:
		main._hud._close_announce()
		k += 1
	main._hud.set_panel_collapsed(false, false)
	_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
	await _settle()
	# As it opens: every section in its default state (the old panel: all of them unfolded).
	if prefix == "before":
		for t in PANEL_TITLES:
			main._hud.fold_section(t, false)
	else:
		_only_section("")
	await _frames(12)
	await _shot("%s_1_as_it_opens" % prefix)
	_only_section("Neighbors")
	await _frames(12)
	await _shot("%s_2_neighbors" % prefix)
	if prefix != "before":
		for n in sim.neighbors:
			if str(n.get("family_name", n.get("family", ""))).contains("Pratt") or str(n["id"]) == "household_000002":
				main._hud._family_open = str(n["id"])
				break
		main._hud._refresh_family_folds()
		main._hud._fit_pane()
		await _frames(12)
		await _shot("%s_2b_a_family" % prefix)
		main._hud._family_open = ""
		main._hud._refresh_family_folds()
	_only_section("Stores")
	await _frames(12)
	await _shot("%s_3_stores" % prefix)
	var thomas := ""
	for m in sim.household.living():
		if str(m.get("name", "")) == "Thomas Hale":
			thomas = str(m["id"])
	_only_section("Household")
	main._hud.show_person(thomas)
	await _frames(12)
	await _shot("%s_4_household_and_a_card" % prefix)
	main._hud._card.visible = false
	_only_section("Build")
	await _frames(12)
	await _shot("%s_5_build" % prefix)
	_only_section("Journal")
	await _frames(12)
	await _shot("%s_6_journal" % prefix)
	if prefix != "before":
		for t in PANEL_TITLES:
			_only_section(t)
			await _frames(8)
			await _shot("%s_all_%s" % [prefix, t.to_lower().replace(" ", "_")])
		_only_section("")
		main._hud.set_panel_collapsed(true, false)
		await _frames(10)
		await _shot("%s_8_folded" % prefix)
		main._hud.set_panel_collapsed(false, false)
	quit()


## Step 45: the owner's winter of 1825–26, from his own saves (copied into user://owner/; not in the repo). First his
## state of 1 February 1826, as his game saved it, a week after the Hales died: its journal and household; then his state
## of 1 January 1826 played on with this build: 10 January (stores, journal, animals) and 15 January, with foraging asked
## for until the queue is full, as he did (work).
##   -- winter [dir=user://owner/] [final=<the 1 February 1826 state>] [from=<the 1 January 1826 state>]
func _run_winter() -> void:
	var dir := _arg_value("dir", "user://owner/")
	var home: Vector3 = main.homestead_position
	if sim.load_game(dir + _arg_value("final", "1826-02-01_06h_monthly_20261201-200258.json")):
		await _frames(10)
		main._hud.set_panel_collapsed(false, false)
		home = main.homestead_position
		_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
		await _settle()
		_only_section("Journal")
		await _frames(12)
		await _shot("winter_1_his_journal")
		_only_section("Household")
		await _frames(12)
		await _shot("winter_1b_his_household")
	if not sim.load_game(dir + _arg_value("from", "1826-01-01_06h_monthly_20261201-195834.json")):
		push_error("no 1 January 1826 state in " + dir)
		quit(1)
		return
	await _frames(10)
	home = main.homestead_position
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while not (sim.clock.month == 1 and sim.clock.day == 10 and sim.clock.hour == 10):
		sim.step_hour()
		_answer_all_step25(picks)
		if sim.clock.hour == 0:
			await process_frame
	var k := 0
	while main._hud._announce.visible and k < 8:
		main._hud._close_announce()
		k += 1
	main._hud.set_panel_collapsed(false, false)
	_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
	await _settle()
	for t in ["Stores", "Journal", "Animals"]:
		_only_section(t)
		await _frames(12)
		await _shot("winter_%s_%s" % [{"Stores": "2", "Journal": "3", "Animals": "4"}[t], t.to_lower()])
	while not (sim.clock.month == 1 and sim.clock.day == 15 and sim.clock.hour == 7):
		sim.step_hour()
		_answer_all_step25(picks)
		if sim.clock.hour == 0:
			await process_frame
	var n := 0
	while sim.perform("forage") and n < 12:
		n += 1
	print("asked for %d forage trips" % n)
	sim.step_hour()
	_only_section("Work")
	await _frames(12)
	main._hud._pane_scroll.scroll_vertical = 100000  # down to what's waiting, and the button to take it back
	await _frames(12)
	await _shot("winter_5_work")
	quit()



# --- Step 46: lending the neighbours a hand ----------------------------------------
## A new world, the player's usual first moves; when the Pratts have their first logs down for their cabin, the
## player clicks it and lends two days. Whatever the game does with that is shown, through to the hours coming back.
func _run_lend() -> void:
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var home: Vector3 = main.homestead_position
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	sim.priorities["hay"]["days"] = 365.0
	for i in 26:
		sim.step_hour()
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	var cid: String = sim.place_structure("log_cabin", home.x + side * 26.0, home.z - 14.0, 0.0)
	sim.move_project(cid, -2)
	var moved := false
	var rick_placed := false
	var guard := 0
	while guard < 24 * 700:
		sim.step_hour()
		guard += 1
		if not moved and str(sim.find_building(cid).get("status", "")) == "complete":
			moved = sim.move_home(cid)
		if not rick_placed and sim.clock.year == 1825 and sim.clock.month == 5:
			rick_placed = true
			var rx: Vector3 = home + Vector3(side * 24.0, 0, 18.0)
			sim.place_structure("hay_rick", rx.x, rx.z, 0.0)
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
		if not sim.neighbors.is_empty() and sim.clock.hour == 9:
			var cb: Dictionary = sim.Settlers.cabin(sim.neighbors[0])
			if not cb.is_empty() and float(cb["construction"].get("timber_delivered", 0.0)) >= 6.0:
				break
		if sim.clock.hour == 0:
			await process_frame
	var n: Dictionary = sim.neighbors[0]
	var cab: Dictionary = sim.Settlers.cabin(n)
	var bid := str(cab["id"])
	var cp := Vector3(float(cab["position"]["x"]), 0, float(cab["position"]["z"]))
	print("the Pratts' cabin: ", sim.clock.date_text(), " ", cab["construction"])
	main._hud.set_panel_collapsed(true, false)
	main._hud.show_building(bid)
	await _settle()
	_look(cp, 34.0, -30.0, 160.0)
	await _frames(12)
	await _shot("lend_1_the_card")
	# The player's click: two days.
	main._hud._card_help_buttons[2].pressed.emit()
	await _frames(6)
	await _shot("lend_2_promised")
	print("promised: ", sim.Exchange.help_on_the_way(sim, bid), " h")
	var at := ""
	while at == "" and guard < 24 * 800:
		sim.step_hour()
		guard += 1
		for m in sim.household.living():
			var t: Dictionary = sim.task_of(m)
			if str(t.get("help_building", "")) == bid and str(m.get("place", "")) == "site" and float(t.get("done", 0.0)) >= 1.0:
				at = str(m["id"])
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
	await _settle()
	var v: Node3D = main._views.get(at)
	print("at work: ", sim.clock.date_text(), " ", sim.find_person(at).get("name", at))
	main._hud._card.visible = false
	_look(v.position if v else cp, 15.0, -20.0, 140.0)
	await _frames(8)
	await _shot("lend_3_at_work")
	while sim.Exchange.help_on_the_way(sim, bid) > 0.0 and guard < 24 * 900:
		sim.step_hour()
		guard += 1
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
	if sim.clock.hour < 18:
		_advance_to(sim.clock.month, sim.clock.day, 18)
	main._hud.show_building(bid)
	await _settle()
	_look(cp, 34.0, -30.0, 160.0)
	await _frames(12)
	await _shot("lend_4_after")
	main._hud._card.visible = false
	main._hud.set_panel_collapsed(false, false)
	_only_section("Neighbors")
	main._hud._family_open = str(n["id"])
	main._hud._refresh_family_folds()
	main._hud._fit_pane()
	await _frames(12)
	# Scrolled down to what they owe and the latest dealings.
	var tl: Control = main._hud._neighbor_trade.get(str(n["id"]))
	var sc: Node = tl.get_parent() if tl else null
	while sc and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc:
		(sc as ScrollContainer).ensure_control_visible(tl)
	await _frames(8)
	await _shot("lend_5_the_reckoning")
	main._hud._family_open = ""
	main._hud._refresh_family_folds()
	main._hud.set_panel_collapsed(true, false)
	# The hours come back: one of the Pratts at work for the Hales.
	var back := false
	while not back and guard < 24 * 1100:
		sim.step_hour()
		guard += 1
		if main._hud._announce.visible:
			main._hud._close_announce()
		_answer_all_step25(picks)
		if sim.clock.hour == 0:
			await process_frame
		for j in n.get("plan", []):
			if str(j.get("kind", "")) == "help_hales" and sim.clock.hour == int(j["start"]) + 2:
				var pm: Dictionary = {}
				for m in sim.Settlers.living(n):
					if str(m["id"]) == str(j["person"]):
						pm = m
				if not pm.is_empty():
					back = true
					await _settle()
					var pv: Node3D = main._views.get(str(pm["id"]))
					main._hud.show_person(str(pm["id"]))
					_look(pv.position if pv else home, 15.0, -20.0, 150.0)
					await _frames(10)
					await _shot("lend_6_worked_back")
					print("worked back: ", sim.clock.date_text(), " ", pm["name"], ": ", j["label"])
					break
	var f := FileAccess.open(out_dir + "/journal_lend.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	sim.save_game(true, "user://lend_1825.json")
	quit()


# --- Step 47: paths, lanes and trails --------------------------------------------------
## From the 1827 town game: the player plots a lane up to the house from the valley trail, a stone walk to the
## garden, a footpath to the creek, a trail into the woods and a wagon trail out to the woodlot, by the Build
## buttons and clicks on the ground; then the household cuts them, around the day's needs.
func _run_paths() -> void:
	if not sim.load_game("user://town_1827.json"):
		push_error("no town_1827.json: run the town mode first")
		quit(1)
		return
	await _frames(10)
	var k0 := 0
	while main._hud._announce.visible and k0 < 8:
		main._hud._close_announce()
		k0 += 1
	var W = sim.Ways
	var house: Dictionary = sim.find_building(sim.household.home)
	var hp := Vector3(float(house["position"]["x"]), 0, float(house["position"]["z"]))
	var door := Vector2(float(sim.home_door["x"]), float(sim.home_door["z"]))
	var out_dir2 := (door - Vector2(hp.x, hp.z)).normalized()
	var side := signf(hp.x - sim.terrain.creek_x(hp.z))
	print("house ", hp, " door ", door, " side ", side, " ", sim.clock.date_text())
	main._hud.set_panel_collapsed(true, false)
	# 1. A lane up to the house from the valley trail: down the hillside on a slant, as a cart can manage it.
	var tr: Dictionary = sim.Roads.trail(sim)
	var starts: Array = []
	for p in tr["points"]:
		var q := Vector2(float(p[0]), float(p[1]))
		if q.distance_to(door) < 150.0:
			starts.append(q)
	starts.sort_custom(func(a, b): return a.distance_to(door) < b.distance_to(door))
	var lane_pts: Array = _search_line(W, "lane", starts.slice(0, 14), door + out_dir2 * 3.0)
	if lane_pts.is_empty():
		lane_pts = _slanting_lane(W, tr, door + out_dir2 * 3.0, out_dir2)
	# 2. A stone walk from the door to the garden.
	var garden := {}
	for b in sim.buildings:
		if str(b.get("type", "")) == "garden_plot" and str(b.get("status", "")) == "complete":
			if garden.is_empty() or Vector2(float(b["position"]["x"]), float(b["position"]["z"])).distance_to(door) < Vector2(float(garden["position"]["x"]), float(garden["position"]["z"])).distance_to(door):
				garden = b
	var gp := Vector2(float(garden["position"]["x"]), float(garden["position"]["z"])) if not garden.is_empty() else door + Vector2(side * 10.0, 6.0)
	var walk_pts: Array = _search_line(W, "stone_walk", [door + out_dir2 * 1.2], gp + (door - gp).normalized() * (float(garden.get("footprint", {}).get("depth", 6)) / 2.0 + 1.0))
	# 3. A footpath to the creek, round the garden.
	var wz := door.y + 10.0
	var wx: float = sim.terrain.creek_x(wz) - side * (sim.terrain.channel_half_width + 2.0) * signf(hp.x - sim.terrain.creek_x(hp.z))
	wx = sim.terrain.creek_x(wz) + signf(hp.x - sim.terrain.creek_x(hp.z)) * (sim.terrain.channel_half_width + 2.0)
	var foot_pts: Array = _search_line(W, "footpath", [door + out_dir2 * 1.2], Vector2(wx, wz))
	# 4. A trail into the woods: the thickest stand of trees within reach on this side of the creek.
	var woods := _thickest_trees(Vector2(hp.x, hp.z), 170.0)
	var trail_pts: Array = _search_line(W, "woods_trail", [door + out_dir2 * 1.5 + Vector2(-out_dir2.y, out_dir2.x) * 4.0], woods)
	# 5. A wagon trail from the valley trail out to a stand of timber on open ground.
	var wagon_pts: Array = []
	var stands: Array = []
	for t in sim.trees:
		if sim.is_felled(int(t["i"])):
			continue
		var q := Vector2(float(t["x"]), float(t["z"]))
		var on_trail: Array = W.project(tr["points"], q)
		if float(on_trail[2]) < 30.0 or float(on_trail[2]) > 90.0 or q.distance_to(door) > 260.0 or sim.on_others_land(q.x, q.y):
			continue
		var dense := 0
		for u in sim.trees:
			if not sim.is_felled(int(u["i"])) and Vector2(float(u["x"]), float(u["z"])).distance_squared_to(q) < 144.0:
				dense += 1
		stands.append([dense, q, on_trail[1]])
	stands.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for st in stands.slice(0, 40):
		var pts2: Array = [st[2], st[1]]
		if bool(W.plan(sim, "wagon_trail", pts2)["ok"]):
			wagon_pts = pts2
			break
	var plots := [["lane", lane_pts], ["stone_walk", walk_pts], ["footpath", foot_pts], ["woods_trail", trail_pts], ["wagon_trail", wagon_pts]]
	for pl in plots:
		print(pl[0], ": ", (pl[1] as Array).size(), " points ", W.plan(sim, pl[0], pl[1]) if (pl[1] as Array).size() >= 2 else "none")
	# The player plots them, by the Build buttons and clicks on the ground.
	var centre := Vector3(hp.x + side * 25.0, 0, hp.z)
	_look(centre, 120.0, -62.0, 180.0)
	await _frames(8)
	var shot_plotting := false
	for pl in plots:
		var pts: Array = pl[1]
		if pts.size() < 2:
			continue
		# The camera over this one, so every point is on the screen to click.
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in pts:
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
		var cen := (lo + hi) / 2.0
		_look(Vector3(cen.x, 0, cen.y), clampf((hi - lo).length() * 1.25, 30.0, 200.0), -60.0, 180.0)
		await _frames(6)
		main._hud._way_buttons[pl[0]].pressed.emit()
		await _frames(2)
		for i in pts.size():
			await _click_ground(pts[i])
			if not shot_plotting and pl[0] == "lane" and i == pts.size() - 2:
				# Mid-plot: the line so far, out to the mouse.
				var cam := root.get_viewport().get_camera_3d()
				var last: Vector2 = pts[-1]
				root.get_viewport().warp_mouse(cam.unproject_position(Vector3(last.x, main.terrain.height(last.x, last.y), last.y)))
				await _frames(10)
				await _shot("paths_1_plotting")
				shot_plotting = true
		print(pl[0], " clicked: ", main._plot_points.size(), " of ", pts.size())
		if main._plot_points.size() < pts.size():
			# A click that didn't reach the ground: the points as planned.
			main._plot_points = pts.map(func(q): return Vector3(q.x, main.terrain.height(q.x, q.y), q.y))
		(main._hud._plot_bar.get_child(0) as Button).pressed.emit()
		await _frames(2)
	print("staked: ", sim.ways.map(func(w): return "%s (%s m, %s h)" % [w["name"], w["length_m"], w["hours_needed"]]))
	await _settle()
	var bend: Vector2 = lane_pts[1] if lane_pts.size() > 2 else (lane_pts[0] if not lane_pts.is_empty() else Vector2(centre.x, centre.z))
	_look(Vector3(bend.x, 0, bend.y), 38.0, -34.0, 150.0)
	await _frames(10)
	await _shot("paths_2_staked")
	main._hud.set_panel_collapsed(false, false)
	_only_section("Projects")
	await _frames(10)
	await _shot("paths_3_projects")
	main._hud.set_panel_collapsed(true, false)
	# The household cuts them, around the day's needs.
	var shots := {}
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	var guard := 0
	while guard < 24 * 70 and sim.ways.any(func(w): return str(w["status"]) != "complete"):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
		if sim.clock.hour == 10 and not shots.has("cutting"):
			for m in sim.household.living():
				var t: Dictionary = sim.task_of(m)
				var wy: Dictionary = W.find(sim, str(t.get("way", "")))
				if not wy.is_empty() and str(wy["kind"]) in ["lane", "wagon_trail"] and str(m.get("place", "")) == "site":
					shots["cutting"] = true
					await _settle()
					main._hud.show_person(str(m["id"]))
					var v: Node3D = main._views.get(str(m["id"]))
					_look(v.position if v else centre, 18.0, -24.0, 150.0)
					await _frames(10)
					await _shot("paths_4_cutting")
					main._hud._card.visible = false
					print("cutting: ", sim.clock.date_text(), " ", m["name"], " on ", wy["name"])
					break
		for w in sim.ways:
			if str(w["status"]) == "complete" and not shots.has(str(w["id"])):
				shots[str(w["id"])] = true
				print("done: ", w["name"], " ", w.get("built", ""), " by ", w["builders"])
	print("all cut by ", sim.clock.date_text(), " (", guard, " hours)")
	await _settle()
	# The lane, and its card.
	var lane: Dictionary = {}
	var walk: Dictionary = {}
	for w in sim.ways:
		if str(w["kind"]) == "lane":
			lane = w
		if str(w["kind"]) == "stone_walk":
			walk = w
	if not lane.is_empty():
		var mid: Vector2 = W.point_at(lane["points"], float(lane["length_m"]) * 0.4)
		_look(Vector3(mid.x, 0, mid.y), 30.0, -30.0, 120.0)
		await _frames(6)
		await _click_ground(mid)
		await _frames(10)
		await _shot("paths_5_the_lane")
		main._hud._card.visible = false
	if not walk.is_empty():
		var wm: Vector2 = W.point_at(walk["points"], float(walk["length_m"]) * 0.5)
		_look(Vector3(wm.x, 0, wm.y), 11.0, -32.0, 200.0)
		await _frames(10)
		await _shot("paths_6_stone_walk")
	_look(centre, 140.0, -58.0, 200.0)
	await _frames(10)
	await _shot("paths_7_aerial")
	# Out to work along them, in real time: the first figure seen walking on one of them.
	sim.step_hour()
	while sim.clock.hour != 8:
		sim.step_hour()
	await _settle()
	sim.set_speed(2)
	var caught := false
	for f in 900:
		await process_frame
		if f % 6 != 0:
			continue
		for v in main._views.values():
			var via = v.get("via")
			if via == null or (via as Array).is_empty():
				continue
			var p := Vector2(v.position.x, v.position.z)
			var on: Dictionary = W.nearest(sim, p, 1.5)
			if on.is_empty():
				continue
			var s_on: float = W.project(on["points"], p)[0]
			if s_on < 6.0 or s_on > float(on["length_m"]) - 6.0:
				continue
			sim.set_speed(0)
			_look(v.position, 16.0, -26.0, 160.0)
			await _frames(4)
			await _shot("paths_8_out_along_them")
			print("walking on ", on["name"], ": ", v.name, " at ", sim.clock.date_text(), " ", sim.clock.hour, ":00")
			caught = true
			break
		if caught:
			break
	sim.set_speed(0)
	var f2 := FileAccess.open(out_dir + "/journal_paths.txt", FileAccess.WRITE)
	f2.store_string("\n".join(PackedStringArray(journal)))
	f2.close()
	sim.save_game(true, "user://paths_1827.json")
	quit()


## The shortest line from one of the starts to the end that can be cut: straight if it can be, else bent once
## (the bend tried on a grid either side of the straight line).
func _search_line(W, kind_id: String, starts: Array, end: Vector2) -> Array:
	var best: Array = []
	var best_len := INF
	for st in starts:
		var a: Vector2 = st
		if a.distance_to(end) >= best_len:
			continue
		if bool(W.plan(sim, kind_id, [a, end])["ok"]):
			best = [a, end]
			best_len = a.distance_to(end)
			continue
		var dir := (end - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var mid := a.lerp(end, 0.5)
		for o1 in [-45.0, -35.0, -25.0, -15.0, 15.0, 25.0, 35.0, 45.0]:
			for o2 in [-0.3, 0.0, 0.3]:
				var m: Vector2 = mid + perp * o1 + dir * o2 * a.distance_to(end)
				var l := a.distance_to(m) + m.distance_to(end)
				if l >= best_len:
					continue
				if bool(W.plan(sim, kind_id, [a, m, end])["ok"]):
					best = [a, m, end]
					best_len = l
	if best.is_empty():
		print("no line for ", kind_id, ": ", W.plan(sim, kind_id, [starts[0], end])["why"])
	return best


## A lane down to the house the way a cart could manage it: across the hillside from the trail, down the steep bank
## below the trail on a long slant, and along its foot to the door, round the buildings. The bends are tried at
## random (seeded) and the shortest line that can be cut is kept, as a player would try a few.
func _slanting_lane(W, tr: Dictionary, end: Vector2, _out_dir: Vector2) -> Array:
	var side := signf(end.x - sim.terrain.creek_x(end.y))
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var best: Array = []
	var best_len := INF
	for i in 800:
		var b := end + Vector2(r.randf_range(-6.0, 14.0) * side, r.randf_range(-25.0, 25.0))
		var a := end + Vector2(r.randf_range(12.0, 45.0) * side, r.randf_range(-70.0, 70.0))
		var t: Vector2 = W.project(tr["points"], a + Vector2(side * 30.0, r.randf_range(-40.0, 40.0)))[1]
		var pts: Array = [t, a, b, end]
		var l: float = W.length_of(pts)
		if l < best_len and bool(W.plan(sim, "lane", pts)["ok"]):
			best = pts
			best_len = l
	if best.is_empty():
		print("no slanting lane either")
	return best


## A line that can be cut: the points as given if they plan, else nudged a little until they do.
func _good_line(W, kind_id: String, pts: Array) -> Array:
	if bool(W.plan(sim, kind_id, pts)["ok"]):
		return pts
	for tries in 40:
		var r := RandomNumberGenerator.new()
		r.seed = tries + 1
		var q: Array = []
		for i in pts.size():
			var p: Vector2 = pts[i]
			if i > 0 and i < pts.size() - 1:
				p += Vector2(r.randf_range(-12.0, 12.0), r.randf_range(-12.0, 12.0))
			elif i == pts.size() - 1:
				p += Vector2(r.randf_range(-6.0, 6.0), r.randf_range(-6.0, 6.0))
			q.append(p)
		var pl: Dictionary = W.plan(sim, kind_id, q)
		if bool(pl["ok"]):
			return q
	print("no good line for ", kind_id, ": ", W.plan(sim, kind_id, pts)["why"])
	return []


## The middle of the thickest stand of trees within r of a point, on its side of the creek.
func _thickest_trees(near: Vector2, r: float) -> Vector2:
	var best := near
	var best_n := -1
	var my_side := signf(near.x - sim.terrain.creek_x(near.y))
	for t in sim.trees:
		if sim.is_felled(int(t["i"])):
			continue
		var tp := Vector2(float(t["x"]), float(t["z"]))
		if tp.distance_to(near) > r or tp.distance_to(near) < 40.0 or sim.on_others_land(tp.x, tp.y) or signf(tp.x - sim.terrain.creek_x(tp.y)) != my_side:
			continue
		var n := 0
		for u in sim.trees:
			if not sim.is_felled(int(u["i"])) and Vector2(float(u["x"]), float(u["z"])).distance_squared_to(tp) < 144.0:
				n += 1
		if n > best_n:
			best_n = n
			best = tp
	return best


## A left-click on the ground at p, as the player's mouse would make it.
func _click_ground(p: Vector2) -> void:
	var cam := root.get_viewport().get_camera_3d()
	var sp := cam.unproject_position(Vector3(p.x, main.terrain.height(p.x, p.y), p.y))
	root.get_viewport().warp_mouse(sp)
	await process_frame
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = sp
	ev.global_position = sp
	Input.parse_input_event(ev)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = sp
	up.global_position = sp
	Input.parse_input_event(up)
	await process_frame


# --- Step 48: hay for 1827 --------------------------------------------------------------
## From June 1825 (the end of the lending run): the player lays down a hay meadow by the Build button and a click; the
## household mows it in July; the Stores read firewood at the winter burn. Then on to the autumn of 1826 (the Ashbys
## come with two cows and no hay; Reed's stack) and the summer and autumn of 1827 (the newcomers' cows, the families'
## meadows, and those short buying from those with spare).
## Step 50: learning from what they see. From the hay run's save (the 1827 valley, 20 November 1827) to the summer of
## 1828: a family's card while it's learning, the journal when it has, and what it then builds.
func _run_looking() -> void:
	if not sim.load_game("user://hay_1827.json"):
		push_error("no hay_1827.json: run the hay mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var learned: Array = []
	sim.logged.connect(func(l):
		if " have learned to " in str(l):
			learned.append(l)
			print("  ", l))
	var shots := {}
	var guard := 0
	var watch := ""  # the family whose card is shot while it's learning
	while guard < 24 * 300 and not (sim.clock.year == 1828 and sim.clock.month == 7 and sim.clock.day == 15):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
		if sim.clock.hour != 11:
			continue
		# A family's card while it's about half way to something, from another family.
		if not shots.has("card"):
			for n in sim.neighbors:
				var kn: Dictionary = n.get("knowing", {})
				for p in kn:
					if float(kn[p].get("u", 0.0)) >= 0.4 and str(kn[p].get("from", "")) != sim.household.plural():
						watch = str(n["id"])
				if watch != "":
					break
			if watch != "":
				shots["card"] = true
				main._hud.set_panel_collapsed(false, false)
				_only_section("Neighbors")
				main._hud._family_open = watch
				main._hud._refresh_family_folds()
				main._hud._fit_pane()
				await _frames(12)
				var tl: Control = main._hud._neighbor_trade.get(watch)
				var sc: Node = tl.get_parent() if tl else null
				while sc and not (sc is ScrollContainer):
					sc = sc.get_parent()
				if sc:
					# The top of their entry at the top of the list, so what they came knowing shows first.
					var scr := sc as ScrollContainer
					scr.scroll_vertical = maxi(int(tl.global_position.y - scr.global_position.y) + scr.scroll_vertical - 4, 0)
				await _frames(8)
				await _shot("looking_1_learning")
				var wn: Dictionary = sim.Settlers.find(sim, watch)
				print("card ", sim.clock.date_text(), " ", wn["family_name"], " ", sim.Learning.card_lines(sim, wn))
				main._hud._family_open = ""
				main._hud._refresh_family_folds()
				main._hud.set_panel_collapsed(true, false)
		# The journal, the day something is learned from the Hales (or else the first learned at all).
		if not shots.has("journal") and not learned.is_empty():
			var from_hales := learned.any(func(l): return str(l).contains("at the %s'" % sim.household.plural()))
			if from_hales or learned.size() >= 6:
				shots["journal"] = true
				main._hud.set_panel_collapsed(false, false)
				_only_section("Journal")
				main._hud._refresh()
				await _frames(10)
				await _shot("looking_2_journal")
				main._hud.set_panel_collapsed(true, false)
				print("journal ", sim.clock.date_text())
		# What the watched family builds of what it learned: once it's built, on the first clear morning from May (a
		# meadow is drawn from April, when the grass comes up).
		if not shots.has("built") and watch != "" and sim.clock.month >= 5 and str(sim.weather.get("type", "clear")) == "clear":
			var wn2: Dictionary = sim.Settlers.find(sim, watch)
			for b in wn2.get("buildings", []):
				var lessons: Dictionary = wn2.get("lessons", {})
				if lessons.has(str(b.get("type", ""))) and str(b.get("status", "")) == "complete":
					shots["built"] = true
					await _settle()
					main._hud.show_building(str(b["id"]))
					_look(WorldData.vec3(b["position"]), 70.0, -45.0, 200.0)
					await _frames(12)
					await _shot("looking_3_what_they_built")
					main._hud._card.visible = false
					print("built ", sim.clock.date_text(), " ", wn2["family_name"], " ", b["type"])
					break
	print("learned in all: ", learned.size())
	for n in sim.neighbors:
		if not (n.get("knowing", {}) as Dictionary).is_empty() or not (n.get("lessons", {}) as Dictionary).is_empty():
			print("== ", n["family_name"], " lessons ", (n.get("lessons", {}) as Dictionary).keys(), " knowing ", n.get("knowing", {}), " regard ", roundi(sim.Exchange.regard(n)))
	var f := FileAccess.open(out_dir + "/journal_looking.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(learned)))
	f.close()
	quit()


## Step 51: when the whole household dies. From the 1827 valley (fifteen families and Jonas Reed): on the first clear
## morning of November the render ends the Hales with an illness (the game doesn't; it's how we see what comes after),
## the valley asks who the player follows now, the render carries on as the Pratts, and plays their first weeks.
func _run_carry() -> void:
	if not sim.load_game("user://town_1827.json"):
		push_error("no town_1827.json: run the town mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var said: Array = []
	sim.logged.connect(func(l):
		said.append(str(l))
		print("  ", l))
	var guard := 0
	while guard < 24 * 90 and not (sim.clock.month == 11 and sim.clock.hour == 9 and str(sim.weather.get("type", "clear")) == "clear"):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	var hb: Dictionary = sim.find_building(sim.household.home)
	var hale_pos := Vector3(float(hb["position"]["x"]), 0, float(hb["position"]["z"]))
	var hale_home := str(hb["id"])
	print("the end of the Hales: ", sim.clock.date_text(), " ", sim.clock.hour, ":00")
	for m in sim.household.living():
		sim._die(m, "")
	await _frames(4)
	while main._hud._announce.visible:
		main._hud._close_announce()
	var q := _pending_request("carry_on")
	print("asked: ", q.get("text", "none"))
	for o in q.get("options", []):
		print("   ", o["id"], ": ", o["label"], " — ", o.get("detail", ""))
	main._hud.set_panel_collapsed(true, false)
	main._hud.show_request(str(q["id"]))
	await _settle()
	_look(hale_pos, 46.0, -28.0, 200.0)
	await _frames(10)
	await _shot("carry_1_who_now")
	# The Pratts.
	var pr: Dictionary = sim.Settlers.find(sim, "household_000002")
	var pick := "family:household_000002" if not pr.is_empty() and (q["options"] as Array).any(func(o): return str(o["id"]) == "family:household_000002") else str(q["options"][0]["id"])
	main._hud._answer_request(str(q["id"]), pick)
	sim.set_speed(0)
	await _frames(6)
	await _settle()
	var cab: Dictionary = sim.find_building(sim.household.home)
	var cp := Vector3(float(cab["position"]["x"]), 0, float(cab["position"]["z"]))
	_look(cp, 44.0, -28.0, 200.0)
	await _frames(10)
	await _shot("carry_2_the_pratts_carry_on")
	while main._hud._announce.visible:
		main._hud._close_announce()
	# Their first days: the household is the Pratts.
	for i in 24 * 2:
		sim.step_hour()
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	while sim.clock.hour != 10:
		sim.step_hour()
	main._hud.set_panel_collapsed(false, false)
	_only_section("Household")
	main._hud._refresh()
	await _settle()
	_look(cp, 40.0, -30.0, 160.0)
	await _frames(12)
	await _shot("carry_3_the_household_now")
	# The Hales' place as they left it, their graves by the house; and their card among the neighbors.
	main._hud.set_panel_collapsed(true, false)
	await _settle()
	var hv: Node3D = main._building_views.get(hale_home)
	var gp: Vector3 = hv.to_global(Vector3(-7.1, 0.0, -9.0)) if hv else hale_pos
	gp.y = sim.terrain.height(gp.x, gp.z)
	var away := (gp - hale_pos)
	var yaw := rad_to_deg(atan2(away.x, away.z))
	_look(gp, 13.0, -20.0, yaw)
	await _frames(12)
	await _shot("carry_4_the_hales_place")
	main._hud.set_panel_collapsed(false, false)
	_only_section("Neighbors")
	var est: Dictionary = sim.Settlers.find(sim, "household_000001")
	main._hud._family_open = str(est.get("id", ""))
	main._hud._refresh_family_folds()
	main._hud._fit_pane()
	await _frames(12)
	var tl: Control = main._hud._neighbor_trade.get(str(est.get("id", "")))
	var sc: Node = tl.get_parent() if tl else null
	while sc and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc:
		var scr := sc as ScrollContainer
		var head: Control = main._hud._neighbor_lines.get(str(est.get("id", "")))
		var top: Control = head if head else tl
		scr.scroll_vertical = maxi(int(top.global_position.y - scr.global_position.y) + scr.scroll_vertical - 60, 0)
	await _frames(8)
	await _shot("carry_5_the_hales_card")
	main._hud._family_open = ""
	main._hud._refresh_family_folds()
	# A month on with the Pratts: the journal.
	while not (sim.clock.month == 12 and sim.clock.day >= 5 and sim.clock.hour == 10 and str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "overcast"]) and guard < 24 * 200:
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	_only_section("Journal")
	main._hud._refresh()
	await _settle()
	cab = sim.find_building(sim.household.home)
	cp = Vector3(float(cab["position"]["x"]), 0, float(cab["position"]["z"]))
	_look(cp, 52.0, -32.0, 200.0)
	await _frames(12)
	await _shot("carry_6_a_month_on")
	print("household ", sim.household.plural(), " living ", sim.household.living().size(), " food ", roundi(float(sim.stock["food"])), " hay ", roundi(float(sim.stock["hay"])), " firewood ", roundi(float(sim.stock["firewood"])),
		" cows ", sim.living_animals("cow").size(), " on ", sim.clock.date_text())
	var f := FileAccess.open(out_dir + "/journal_carry.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(said)))
	f.close()
	quit()


## Step 52: or a role (the owner, 3 Dec: "taking over and playing from Reed's perspective is an option"). From the
## 1827 valley: on the first clear morning of November the render ends the Hales with an illness (the game doesn't; it's
## how we see what comes after), carries on as Jonas Reed at his store, keeps his book open-handed, and plays five weeks.
func _run_reed() -> void:
	if not sim.load_game("user://town_1827.json"):
		push_error("no town_1827.json: run the town mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var said: Array = []
	sim.logged.connect(func(l):
		said.append(str(l))
		print("  ", l))
	var guard := 0
	while guard < 24 * 90 and not (sim.clock.month == 11 and sim.clock.hour == 9 and str(sim.weather.get("type", "clear")) == "clear"):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	print("the end of the Hales: ", sim.clock.date_text(), " ", sim.clock.hour, ":00")
	for m in sim.household.living():
		sim._die(m, "")
	await _frames(4)
	while main._hud._announce.visible:
		main._hud._close_announce()
	var q := _pending_request("carry_on")
	for o in q.get("options", []):
		print("   ", o["id"], ": ", o["label"], " — ", o.get("detail", ""))
	main._hud.set_panel_collapsed(true, false)
	main._hud.show_request(str(q["id"]))
	await _settle()
	var pst: Dictionary = sim.Trader.post(sim)
	var sp := Vector3(float(pst["position"]["x"]), 0, float(pst["position"]["z"]))
	_look(sp, 46.0, -28.0, 200.0)
	await _frames(6)
	main._hud._request_scroll.scroll_vertical = 100000  # to the end of the list: Jonas Reed, and nobody
	await _frames(8)
	await _shot("reed_1_or_jonas_reed")
	main._hud._answer_request(str(q["id"]), "reed")
	sim.set_speed(0)
	await _frames(6)
	await _settle()
	_look(sp, 40.0, -26.0, 210.0)
	await _frames(10)
	await _shot("reed_2_jonas_carries_on")
	while main._hud._announce.visible:
		main._hud._close_announce()
	# Behind the counter: the store's goods, takings and book; his standing orders. He keeps the book open-handed.
	sim.Trader.set_policy(sim, "credit", "open")
	main._hud.set_panel_collapsed(false, false)
	_only_section("Stores")
	main._hud._refresh()
	main._hud._open_trade()
	await _settle()
	await _frames(10)
	await _shot("reed_3_behind_the_counter")
	main._hud._trade_close()
	# His household: Jonas, and the Hales' animals.
	for i in 24 * 2:
		sim.step_hour()
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	while sim.clock.hour != 10:
		sim.step_hour()
	_only_section("Household")
	main._hud._refresh()
	await _settle()
	_look(sp, 36.0, -30.0, 160.0)
	await _frames(12)
	await _shot("reed_4_the_household_now")
	# The winter at the store: the journal (the wagon from Haldane, the families buying flour on his book, his own
	# table), to early February.
	while not (sim.clock.year == 1828 and sim.clock.month == 2 and sim.clock.day >= 5 and sim.clock.hour == 10 and str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "overcast"]) and guard < 24 * 200:
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	_only_section("Journal")
	main._hud._refresh()
	await _settle()
	_look(sp, 50.0, -32.0, 200.0)
	await _frames(12)
	await _shot("reed_5_the_winter_at_the_store")
	_only_section("Stores")
	main._hud._refresh()
	main._hud._open_trade()
	await _frames(10)
	await _shot("reed_6_the_counter_in_february")
	main._hud._trade_close()
	print("household ", sim.household.plural(), " living ", sim.household.living().size(), " food ", roundi(float(sim.stock["food"])), " till ", sim.Trader.till(sim),
		" lines ", sim.Trader.counter_lines(sim), " on ", sim.clock.date_text())
	var f := FileAccess.open(out_dir + "/journal_reed.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(said)))
	f.close()
	quit()


## The cows in for the winter (owner, 4 Dec: "they were all standing on the same square and looked like one cow with
## multiple heads next to the barn"): from a save (pasture_1827.json by default, the Hales with four cows and a barn),
## on to late November: the Hales' cows at the barn by day, and a family's cattle by their cabin.
func _run_barnyard() -> void:
	var from := _arg_value("from", "pasture_1827.json")
	if not sim.load_game("user://" + from):
		push_error("no save " + from)
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	main._hud.set_panel_collapsed(true, false)
	var guard := 0
	while guard < 24 * 60 and not (sim.clock.month == 11 and sim.clock.day >= 20 and sim.clock.hour == 11):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
	await _settle()
	await _frames(240)  # long enough for them to walk to their places
	var barn: Node3D = main._building_of("barn")
	var at: Vector3 = barn.global_position if barn else main.homestead_position
	print("cows: ", sim.living_animals("cow").map(func(c): return c["name"]), " housed ", sim.is_housed("cow"), " ", sim.clock.date_text())
	for c in sim.living_animals("cow"):
		var v: Node3D = main._animal_views.get(str(c["id"]))
		if v:
			print("  ", c["name"], " at ", v.position.snapped(Vector3(0.1, 0.1, 0.1)), " facing ", snappedf(rad_to_deg(v.rotation.y), 1.0))
	_look(at + barn.global_transform.basis.z * 5.0 if barn else at, 18.0, -28.0, float(_arg_value("yaw", "20")))
	await _frames(20)
	await _shot("barnyard_1_in_for_the_winter")
	for n in sim.neighbors:
		if sim.Cattle.herd(n).size() >= 2:
			var cab: Dictionary = sim.Settlers.cabin(n)
			if cab.is_empty():
				continue
			var cp := WorldData.vec3(cab.get("position", {}))
			_look(cp + Vector3(0.0, 0.0, -6.0), 26.0, -34.0, float(_arg_value("yaw", "20")))
			await _frames(20)
			await _shot("barnyard_2_the_%s_cattle" % str(n["family_name"]).to_lower())
			break
	quit()


## Step 53: the summer pasture. Played on from a save (the owner's own game as he left it, 11 December 1826, unless
## from= says otherwise), every request answered as it comes: in April 1827 the families with cattle propose the high
## ground (the card, then the ground staked out from above); the herd goes up in May; the household's youngest old
## enough minds it on their turn; the valley from above in July; the hay in by October; the herd comes down.
func _run_pasture() -> void:
	var from := _arg_value("from", "owner_1826_12_11.json")
	if not sim.load_game("user://" + from):
		push_error("no save " + from)
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var journal: Array = []
	sim.logged.connect(func(l):
		journal.append(str(l))
		if "pasture" in str(l) or "herd" in str(l):
			print("  ", l))
	print("from ", from, ": ", sim.clock.date_text(), " · ", sim.household.plural())
	main._hud.set_panel_collapsed(true, false)
	var shots := {}
	var guard := 0
	var home: Vector3 = main.homestead_position
	while guard < 24 * 340 and not shots.has("down"):
		sim.step_hour()
		guard += 1
		home = main.homestead_position
		var q := _pending_request("summer_pasture")
		if not q.is_empty() and not shots.has("ask"):
			# The proposal comes at dawn: the card over the valley in the morning light.
			shots["ask"] = true
			while sim.clock.hour != 10:
				sim.step_hour()
				while main._hud._announce.visible:
					main._hud._close_announce()
			await _settle()
			var mid := _pasture_middle()
			main._hud.show_request(str(q["id"]))
			_look(mid.lerp(home, 0.5), 210.0, -42.0, 200.0)
			await _frames(12)
			await _shot("pasture_1_the_proposal")
			main._hud._answer_request(str(q["id"]), "up")
			sim.set_speed(0)
			await _frames(4)
			while main._hud._announce.visible:
				main._hud._close_announce()
			# The high ground staked out, from above, with the Animals section.
			main._hud.set_panel_collapsed(false, false)
			_only_section("Animals")
			main._hud._refresh()
			_look(mid, 230.0, -58.0, 200.0)
			await _frames(14)
			await _shot("pasture_2_the_high_ground")
			main._hud.set_panel_collapsed(true, false)
			print("pasture laid out ", sim.clock.date_text(), ": ", sim.pasture.get("acres"), " acres of ", sim.pasture.get("where"), ", ", sim.pasture.get("full_kg"), " kg a summer; gate ", sim.pasture.get("gate"))
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
			if sim.clock.day == 1 and sim.Pasture.agreed(sim):
				var season: Dictionary = sim.pasture.get("season", {})
				var r: Dictionary = sim.Grass.in_reach(sim, sim.household.id, sim.hay_home())
				print("%s herd %s: head %d, grazed %d of %d; standing %d; turns %s; hay %d; grass in reach %d of %d; grazing %s" % [sim.clock.date_text(),
					"up" if sim.Pasture.up(sim) else "down", int(season.get("head", 0)), roundi(float(season.get("grazed", 0.0))), roundi(float(season.get("wanted", 0.0))),
					roundi(sim.Pasture._standing(sim)), str((sim.pasture.get("turns", {}) as Dictionary).get("served", {})), roundi(float(sim.stock["hay"])),
					roundi(float(r["standing"])), roundi(float(r["full"])), str(sim.grazing)])
		var clear_now := str(sim.weather.get("type", "clear")) in ["clear", "cloudy"]
		# The herd up, a few days after it goes up, mid-morning: the herd on the high ground, and the Animals section.
		if not shots.has("up") and sim.Pasture.up(sim) and sim.clock.month == 5 and sim.clock.day >= 18 and sim.clock.hour == 10 and (clear_now or sim.clock.day >= 28):
			shots["up"] = true
			await _settle()
			main._hud.set_panel_collapsed(false, false)
			_only_section("Animals")
			main._hud._refresh()
			var h: Dictionary = sim.Pasture.herd_at(sim)
			_look(Vector3(float(h["x"]), 0.0, float(h["z"])), 75.0, -36.0, 200.0)
			await _frames(14)
			await _shot("pasture_3_the_herd_up")
			main._hud.set_panel_collapsed(true, false)
		# The household's turn, from June: whoever minds the herd, at the herd.
		if not shots.has("turn") and sim.Pasture.up(sim) and sim.clock.month >= 6 and sim.clock.hour >= 9 and sim.clock.hour <= 15:
			for m in sim.household.living():
				var tk: Dictionary = sim.task_of(m)
				if str(tk.get("action", "")) == "mind_herd" and str(m.get("place", "")) == "site" and float(tk.get("done", 0.0)) >= 1.0:
					shots["turn"] = true
					await _settle()
					main._hud.show_person(str(m["id"]))
					var v: Node3D = main._views.get(str(m["id"]))
					_look(v.position if v else home, 30.0, -28.0, 200.0)
					await _frames(14)
					await _shot("pasture_4_minding_the_herd")
					main._hud._card.visible = false
					print("turn ", sim.clock.date_text(), " ", m["name"], " ", sim.Household.age_of(m, sim.clock))
					break
		# Mid-July from above: the pasture grazed on the high ground, the valley's grass standing for the mowers.
		if not shots.has("july") and sim.clock.month == 7 and sim.clock.day >= 15 and sim.clock.hour == 11 and (clear_now or sim.clock.day == 31):
			shots["july"] = true
			await _settle()
			_look(_pasture_middle(), 240.0, -60.0, 200.0)
			await _frames(14)
			await _shot("pasture_5_july")
		# The hay in, 1 October: the Stores.
		if not shots.has("hay") and sim.clock.month == 10 and sim.clock.hour == 10:
			shots["hay"] = true
			await _settle()
			main._hud.set_panel_collapsed(false, false)
			_only_section("Stores")
			main._hud._refresh()
			await _frames(6)
			main._hud._panel_scroll.scroll_vertical = 100000  # down to the hay
			await _frames(6)
			_look(home, 90.0, -45.0, 200.0)
			await _frames(10)
			await _shot("pasture_6_the_hay_in")
			main._hud._panel_scroll.scroll_vertical = 0
			main._hud.set_panel_collapsed(true, false)
		# 15 October, the herd down: the Journal.
		if not shots.has("down") and sim.Pasture.agreed(sim) and not (sim.pasture.get("years", []) as Array).is_empty() and sim.clock.hour == 10:
			shots["down"] = true
			await _settle()
			main._hud.set_panel_collapsed(false, false)
			_only_section("Journal")
			main._hud._refresh()
			_look(_pasture_middle(), 230.0, -55.0, 200.0)
			await _frames(14)
			await _shot("pasture_7_the_herd_comes_down")
	print("ended ", sim.clock.date_text(), " pasture ", sim.pasture.get("years", []))
	for n in sim.neighbors:
		if not sim.Cattle.herd(n).is_empty():
			print("  ", n["family_name"], " hay ", roundi(float(n["stock"].get("hay", 0.0))), " of ", roundi(sim.Cattle.hay_wanted(sim, n)), " made ", roundi(sim.Grass.made(sim, str(n["id"]))))
	sim.save_game(true, "user://pasture_1827.json")
	var f := FileAccess.open(out_dir + "/journal_pasture.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	quit()


## The middle of the summer pasture (where its cells are), or the house.
func _pasture_middle() -> Vector3:
	var cells: Array = sim.pasture.get("cells", [])
	if cells.is_empty():
		return main.homestead_position
	var sx := 0.0
	var sz := 0.0
	for idx in cells:
		var p: Vector2 = sim.Grass.centre(sim, int(idx))
		sx += p.x
		sz += p.y
	return Vector3(sx / cells.size(), 0.0, sz / cells.size())


## Step 49: grass that grows back. From the save of the lend run (a new world in June 1825, no meadow): the first
## wild grass mown, the Stores, the cows at grass, late summer from above, the next spring, and the 1827 valley.
func _run_grass() -> void:
	if not sim.load_game("user://lend_1825.json"):
		push_error("no lend_1825.json: run the lend mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var shots := {}
	var guard := 0
	var journal: Array = []
	sim.logged.connect(func(l): journal.append(l))
	while guard < 24 * 1000 and not shots.has("valley"):
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
			if sim.clock.day == 1 and sim.clock.month >= 5 and sim.clock.month <= 10:
				var r: Dictionary = sim.Grass.in_reach(sim, sim.household.id, sim.hay_home())
				print("%s grass in reach %d kg standing of %d; made %d; grazing %s; hay %d" % [sim.clock.date_text(), roundi(float(r["standing"])), roundi(float(r["full"])),
					roundi(sim.Grass.made(sim, sim.household.id)), str(sim.grazing), roundi(float(sim.stock["hay"]))])
		var home: Vector3 = main.homestead_position
		# Someone mowing the wild grass, once a few hundred kilos are in.
		if not shots.has("mow") and sim.clock.hour == 10 and sim.Grass.made(sim, sim.household.id) > 300.0:
			for m in sim.household.living():
				var tk: Dictionary = sim.task_of(m)
				if str(tk.get("action", "")) == "make_hay" and tk.get("site", {}).has("grass") and str(m.get("place", "")) == "site":
					shots["mow"] = true
					await _settle()
					var v: Node3D = main._views.get(str(m["id"]))
					_look(v.position if v else home, 30.0, -34.0, 200.0)
					await _frames(10)
					await _shot("grass_1_mowing")
					print("mowing ", sim.clock.date_text(), " ", m["name"], " at ", tk["site"], " made so far ", sim.Grass.made(sim, sim.household.id))
					main._hud.set_panel_collapsed(false, false)
					_only_section("Stores")
					main._hud._refresh()
					await _frames(6)
					main._hud._panel_scroll.scroll_vertical = 100000  # down to the hay
					await _frames(6)
					await _shot("grass_2_stores")
					main._hud._panel_scroll.scroll_vertical = 0
					main._hud.set_panel_collapsed(true, false)
					if OS.get_cmdline_user_args().has("stores_only"):
						quit()
						return
					break
		var clear_now := str(sim.weather.get("type", "clear")) == "clear"
		# Late summer from above, the first clear day from 20 August: the mown ground and the grazed, and the cow's card.
		if not shots.has("late") and sim.clock.year == 1825 and sim.clock.month == 8 and sim.clock.day >= 20 and sim.clock.hour == 11 and (clear_now or sim.clock.day == 31):
			shots["late"] = true
			await _settle()
			_look(home, 110.0, -55.0, 200.0)
			await _frames(10)
			await _shot("grass_3_late_summer")
			var cows: Array = sim.living_animals("cow")
			if not cows.is_empty():
				main._hud.show_animal(str(cows[0]["id"]))
				var av: Node3D = main._views.get(str(cows[0]["id"]))
				_look(av.position if av else home, 40.0, -40.0, 200.0)
				await _frames(10)
				await _shot("grass_4_the_cow")
				main._hud._card.visible = false
			print("late summer ", sim.clock.date_text(), " grazing ", sim.grazing)
		# The next June, the first clear day from the 5th: it's all back.
		if not shots.has("spring") and sim.clock.year == 1826 and sim.clock.month == 6 and sim.clock.day >= 5 and sim.clock.hour == 11 and (clear_now or sim.clock.day == 30):
			shots["spring"] = true
			await _settle()
			_look(home, 110.0, -55.0, 200.0)
			await _frames(10)
			await _shot("grass_5_next_june")
		# August 1827, the first clear day from the 15th: the valley from above, each farm's mown and grazed ground.
		if sim.clock.year == 1827 and sim.clock.month == 8 and sim.clock.day >= 15 and sim.clock.hour == 11 and (clear_now or sim.clock.day == 31):
			shots["valley"] = true
			await _settle()
			_look(Vector3(home.x - 30.0, 0.0, home.z + 40.0), 230.0, -58.0, 200.0)
			await _frames(12)
			await _shot("grass_6_the_valley_1827")
			print("valley ", sim.clock.date_text())
	var f := FileAccess.open(out_dir + "/journal_grass.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	for l in journal:
		if "grass within reach" in str(l):
			print("journal: ", l)
	quit()


func _run_hay() -> void:
	if not sim.load_game("user://lend_1825.json"):
		push_error("no lend_1825.json: run the lend mode first")
		quit(1)
		return
	await _frames(10)
	var picks := {"merchant": "salt_12", "trapper": "salt", "traveler": "work", "clark": "accept", "carpenter": "learn"}
	while main._hud._announce.visible:
		main._hud._close_announce()
	var home: Vector3 = main.homestead_position
	# Somewhere open near the house for a meadow, as a player would find it by moving the mouse.
	var spot := Vector3.ZERO
	var t: Dictionary = sim.structure_types["hay_meadow"]
	var w := float(t["footprint"]["width"])
	var d := float(t["footprint"]["depth"])
	var best := INF
	for gx in range(-90, 91, 6):
		for gz in range(-90, 91, 6):
			var c := Vector3(home.x + gx, 0.0, home.z + gz)
			if Vector2(gx, gz).length() >= best:
				continue
			if main.placement_problem(c, w, d, 0.0, "hay_meadow") == "":
				best = Vector2(gx, gz).length()
				spot = c
	print("meadow spot ", spot, " ", best, " m from the house")
	main._hud.set_panel_collapsed(false, false)
	_only_section("Build")
	_look(spot, 95.0, -55.0, 180.0)
	await _frames(8)
	main._hud._build_buttons["hay_meadow"].pressed.emit()
	await _frames(2)
	var cam := root.get_viewport().get_camera_3d()
	var sp := cam.unproject_position(Vector3(spot.x, main.terrain.height(spot.x, spot.z), spot.z))
	root.get_viewport().warp_mouse(sp)
	await _frames(10)
	await _shot("hay_1_placing")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = sp
	ev.global_position = sp
	Input.parse_input_event(ev)
	await _frames(3)
	var placed := sim.buildings.filter(func(b): return str(b.get("type", "")) == "hay_meadow")
	if placed.is_empty():
		print("the click didn't place it; placing as planned")
		sim.place_structure("hay_meadow", spot.x, spot.z, 0.0)
		placed = sim.buildings.filter(func(b): return str(b.get("type", "")) == "hay_meadow")
	var mb: Dictionary = placed[0]
	main._hud.set_panel_collapsed(true, false)
	print("meadow staked ", sim.clock.date_text())
	var guard := 0
	var shots := {}
	while guard < 24 * 120:
		sim.step_hour()
		guard += 1
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
		if not shots.has("done") and str(mb.get("status", "")) == "complete":
			shots["done"] = true
			print("meadow laid down ", sim.clock.date_text(), " cuts from ", mb.get("meadow_from"))
		if not shots.has("mowing") and sim.clock.hour == 10 and str(mb.get("status", "")) == "complete":
			for m in sim.household.living():
				var tk: Dictionary = sim.task_of(m)
				if str(tk.get("action", "")) == "make_hay" and str(tk.get("site", {}).get("meadow", "")) == str(mb["id"]) and str(m.get("place", "")) == "site" \
						and float(mb.get("meadow_cut", 0.0)) > 150.0:
					shots["mowing"] = true
					await _settle()
					var v: Node3D = main._views.get(str(m["id"]))
					_look(v.position if v else Vector3(float(mb["position"]["x"]), 0, float(mb["position"]["z"])), 26.0, -32.0, 160.0)
					await _frames(10)
					await _shot("hay_2_mowing")
					print("mowing ", sim.clock.date_text(), " ", m["name"], " cut so far ", mb.get("meadow_cut"))
					# The Stores in July: firewood at the winter burn.
					main._hud.set_panel_collapsed(false, false)
					_only_section("Stores")
					main._hud._refresh()
					await _frames(10)
					await _shot("hay_4_firewood_gauge")
					print("firewood: ", sim.stock["firewood"], " kg, ", sim.gauge_days("firewood"), " winter days, ", sim.days_of_supply("firewood"), " at today's burn")
					main._hud.set_panel_collapsed(true, false)
					break
		if shots.has("mowing") and sim.meadow_room(mb) < 1.0 and sim.clock.hour == 11:
			await _settle()
			main._hud.show_building(str(mb["id"]))
			_look(Vector3(float(mb["position"]["x"]), 0, float(mb["position"]["z"])), 70.0, -45.0, 160.0)
			await _frames(10)
			await _shot("hay_3_meadow_card")
			main._hud._card.visible = false
			print("mown out ", sim.clock.date_text(), " ", mb.get("meadow_cut"))
			break
	# On to the autumn of 1826 and 1827: the hay market.
	var market_lines := 0
	var counter_shot := false
	var families_shot := false
	var journal_shot := false
	var journal_day := ""
	var seen_lines := journal.size()
	while guard < 24 * 1000 and not (sim.clock.year == 1827 and sim.clock.month == 11 and sim.clock.day >= 20):
		sim.step_hour()
		guard += 1
		# A hay dealing between families in the autumn of 1827: the Journal, later that morning (in daylight).
		if journal_day == "" and sim.clock.year == 1827 and sim.clock.month >= 9:
			for i in range(seen_lines, journal.size()):
				var l: String = journal[i]
				if "of hay from the" in l or "of hay at Reed's" in l or ("lent the" in l and "of hay" in l):
					journal_day = sim.clock.date_text()
		if not journal_shot and journal_day != "" and sim.clock.hour == 11:
			journal_shot = true
			if journal_shot:
				await _settle()
				main._hud.set_panel_collapsed(false, false)
				_only_section("Journal")
				main._hud._refresh()
				await _frames(10)
				await _shot("hay_7_journal")
				main._hud.set_panel_collapsed(true, false)
				print("journal shot ", sim.clock.date_text())
		seen_lines = journal.size()
		_answer_all_step25(picks)
		while main._hud._announce.visible:
			main._hud._close_announce()
		if sim.clock.hour == 0:
			await process_frame
		if sim.clock.day == 2 and sim.clock.hour == 0 and sim.Trader.open(sim):
			print("Reed's stack ", sim.clock.date_text(), ": ", snappedf(float(sim.Trader.trader(sim)["stock"].get("hay", 0.0)), 1.0), " kg")
		# Reed's counter, the first morning he has a lot of hay on his stack (from the autumn of 1826), or on 2 November 1827.
		if not counter_shot and (sim.clock.year > 1826 or sim.clock.month >= 10) and sim.clock.hour == 10 and sim.Trader.open(sim) \
				and (float(sim.Trader.trader(sim)["stock"].get("hay", 0.0)) >= 200.0 or (sim.clock.year == 1827 and sim.clock.month == 11 and sim.clock.day == 2)):
			counter_shot = true
			await _settle()
			main._hud._open_trade()
			await _frames(10)
			await _shot("hay_5_reeds_counter")
			main._hud._trade_close()
			print("Reed's counter ", sim.clock.date_text(), " his stack ", sim.Trader.trader(sim)["stock"].get("hay", 0.0))
		if not families_shot and sim.clock.year == 1827 and sim.clock.month == 7 and sim.clock.day == 20 and sim.clock.hour == 11:
			families_shot = true
			await _settle()
			var mw: Array = []
			for n in sim.neighbors:
				for b in n.get("buildings", []):
					if str(b.get("type", "")) == "hay_meadow" and str(b.get("status", "")) == "complete":
						mw.append([n["family_name"], b["position"]])
			print("families' meadows, July 1827: ", mw)
			if not mw.is_empty():
				var pos: Dictionary = mw[0][1]
				_look(Vector3(float(pos["x"]), 0, float(pos["z"])), 60.0, -45.0, 160.0)
				await _frames(10)
				await _shot("hay_6_a_familys_meadow")
	# The journal's hay lines through the two autumns.
	for l in journal:
		if "of hay" in l and ("bought" in l or "lent" in l or "sold" in l):
			market_lines += 1
	print("hay dealings in the journal: ", market_lines)
	var f := FileAccess.open(out_dir + "/journal_hay.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(journal)))
	f.close()
	sim.save_game(true, "user://hay_1827.json")
	quit()


# --- Step 54: the valley so far ----------------------------------------------------------------------------------

## The valley so far, read from a played game's record. From a saved playthrough (from=, in user://): the tile across
## the top of the panel, then the page open at its top, its middle and its end.
##   -- sofar [from=pasture_1827.json] [prefix=sofar]
func _run_sofar() -> void:
	var from := _arg_value("from", "pasture_1827.json")
	var prefix := _arg_value("prefix", "sofar")
	if from != "new" and not sim.load_game("user://" + from):
		push_error("no save " + from)
		quit(1)
		return
	await _frames(10)
	var k := 0
	while main._hud._announce.visible and k < 12:
		main._hud._close_announce()
		k += 1
	sim.set_speed(0)
	print("from ", from, ": ", sim.clock.date_text(), " · ", sim.household.plural(), " · ", sim.Traits.summary(sim))
	var home: Vector3 = main.homestead_position
	main._hud.set_panel_collapsed(false, false)
	_only_section("")
	_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
	await _settle()
	await _frames(12)
	await _shot("%s_1_the_tile" % prefix)
	main._hud.open_valley()
	await _frames(14)
	await _shot("%s_2_the_page" % prefix)
	var bar: VScrollBar = main._hud._valley_scroll.get_v_scroll_bar()
	var n := 3
	while n <= 6 and bar.max_value - bar.page > 2.0 and int(main._hud._valley_scroll.scroll_vertical) < int(bar.max_value - bar.page):
		main._hud._valley_scroll.scroll_vertical = mini(int(main._hud._valley_scroll.scroll_vertical) + maxi(int(bar.page) - 40, 80), int(bar.max_value - bar.page))
		await _frames(8)
		await _shot("%s_%d_further_down" % [prefix, n])
		n += 1
	main._hud.open_valley(false)
	for sec in sim.Traits.read(sim):
		print("\n", str(sec["title"]).to_upper())
		for l in sec["lines"]:
			print("  [", l["date"], "] ", l["text"])
	quit()


## Steps 55 and 56: the director. `-- director [from=pasture_1827.json] [prefix=director] [pick=coin] [days=24]`
## plays a saved game on until the director puts a path to the household (anything else asked in those days gets its
## last answer, usually "no"), takes the picked answer as a player would click it, plays on `days` more, and shows the
## journal, the Game section and the mark on The valley so far.
## With `link=<address> model=<name>` the experimental link is on for the run (the settings file is left alone). The
## address is to be a stand-in for Ollama (tools/ollama_stand_in.py): not a model, its words canned, and the pictures
## are to be captioned so.
func _run_director() -> void:
	var from := _arg_value("from", "pasture_1827.json")
	var prefix := _arg_value("prefix", "director")
	var pick := _arg_value("pick", "coin")
	var days_on := _arg_value("days", "24").to_int()
	var address := _arg_value("link", "")
	var model := _arg_value("model", "stand-in:plain")
	if not sim.load_game("user://" + from):
		push_error("no save " + from)
		quit(1)
		return
	await _frames(10)
	var k := 0
	while main._hud._announce.visible and k < 12:
		main._hud._close_announce()
		k += 1
	sim.set_speed(0)
	var hud = main._hud
	var link = main._link
	if address != "":
		link.address = address
		link.model = model
		link.enabled = true
		hud._link_address.text = address
		hud._link_model.text = model
		link.status = link._idle_text()
		link.status_changed.emit()
	print("from ", from, ": ", sim.clock.date_text(), " · link ", "on (%s at %s)" % [model, address] if address != "" else "off")
	hud.set_panel_collapsed(false, false)
	_only_section("")
	var home: Vector3 = main.homestead_position
	_look(home + Vector3(-10, 0, 20), 150.0, -40.0, 200.0)
	# Play on until the director's question is in front of the household.
	var req: Dictionary = {}
	var d := 0
	while d < 14 and req.is_empty():
		for h in 24:
			sim.step_hour()
			if address != "":
				await process_frame  # a frame an hour: the link's question can go and its answer come
				await create_timer(0.03).timeout
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			if str(r["kind"]) == "opening":
				req = r
			else:
				hud._answer_request(str(r["id"]), str((r["options"] as Array)[-1]["id"]))
		d += 1
	if req.is_empty():
		print("the director put nothing to the household in ", d, " days")
		quit(1)
		return
	await _settle()
	await _frames(14)
	print(sim.clock.date_text(), ": ", req["title"], "\n  said: ", req.get("said", "(nothing: the game's own words only)"), "\n  ", Units.render(str(req["text"])))
	print("  the look: ", sim.Director.lines(sim, 1))
	await _shot("%s_1_the_question" % prefix)
	hud._answer_request(str(req["id"]), pick)
	await _frames(6)
	for i in days_on:
		for h in 24:
			sim.step_hour()
		for r in sim.requests.duplicate():
			if str(r["status"]) == "pending":
				hud._answer_request(str(r["id"]), str((r["options"] as Array)[-1]["id"]))
		await process_frame
	# On to the next hour in which the journal has a line about the opening (a party at the table, a week's wages):
	# the journal shows the newest first.
	var word := "table" if str(req.get("opening", "")) == "travellers_table" else "helped the"
	var hit := [false]
	var on_log := func(t: String): if t.contains(word): hit[0] = true
	sim.logged.connect(on_log)
	var hh := 0
	while not hit[0] and hh < 24 * 12 and pick not in ["no", "decline"]:
		sim.step_hour()
		hh += 1
		for r in sim.requests.duplicate():
			if str(r["status"]) == "pending":
				hud._answer_request(str(r["id"]), str((r["options"] as Array)[-1]["id"]))
	sim.logged.disconnect(on_log)
	await _settle()
	await _frames(10)
	_only_section("Journal")
	await _frames(12)
	await _shot("%s_2_the_journal" % prefix)
	_only_section("Game")
	await _frames(12)
	# Down the section to the director's part, as the wheel would bring it.
	hud._pane_scroll.scroll_vertical += int(hud._director_label.get_global_rect().position.y - hud._pane_scroll.get_global_rect().position.y) - 34
	await _frames(8)
	if address != "":
		await _shot("%s_3_the_director" % prefix)
	if address != "":
		link.find_models()
		var t0 := Time.get_ticks_msec()
		while str(link.status).begins_with("Asking") and Time.get_ticks_msec() - t0 < 6000:
			await process_frame
		print("  ", link.status)
		link.try_now()
		t0 = Time.get_ticks_msec()
		while (link.trial as Dictionary).is_empty() and not str(link.status).begins_with("No answer") and not str(link.status).begins_with("Nothing is open") and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
		print("  ", link.status)
		print("  it would put it: ", (link.trial as Dictionary).get("words", ""))
		await _frames(12)
		# Down to the link's own part, as the wheel would bring it: the box ticked, where Ollama is, which model.
		hud._pane_scroll.scroll_vertical += int(hud._link_on.get_global_rect().position.y - hud._pane_scroll.get_global_rect().position.y) - 6
		await _frames(8)
		await _shot("%s_3_the_link" % prefix)
		# And on down to what it last did.
		hud._pane_scroll.scroll_vertical += int(hud._link_status.get_global_rect().position.y - hud._pane_scroll.get_global_rect().position.y) - 40
		await _frames(8)
	await _shot("%s_3_the_game_section" % prefix)
	_only_section("")
	hud.open_valley()
	await _frames(14)
	var marks: Array = sim.Director.marks(sim)
	if not marks.is_empty():
		# Down to the kind the mark is under: the page's own scroll, as the wheel would move it.
		var bar: VScrollBar = hud._valley_scroll.get_v_scroll_bar()
		hud._valley_scroll.scroll_vertical = int(clampf(float(_arg_value("scroll", "0")), 0.0, maxf(bar.max_value - bar.page, 0.0)))
		await _frames(8)
	await _shot("%s_4_the_valley_so_far" % prefix)
	hud.open_valley(false)
	print("  marks: ", marks.map(func(m): return "%s: %s" % [str(m["date"]), str(m["text"])]))
	for l in sim.Director.Openings.arrangement_lines(sim):
		print("  bound to: ", Units.render(str(l)))
	quit()


## Step 57: the title screen. `-- title [from=<a saved game>.json] [prefix=title]` brings it up over a saved game
## (with none named, over a game of its own: the valley of 1826 three days in) and
## presses each line of its list as a click would, saying what followed (ok / FAIL): Continue, Esc both ways, the
## saved games (keep this moment under a name; go back to it three days on), a new game, the first morning with no
## game yet, the units, and Space while it is up. Shots of each page. (How it comes up when the game itself is
## started is not this run's to show: a tool makes the scene for itself and starts straight in. That is filmed from
## a real start: `godot --path game --write-movie <dir>/start.png --fixed-fps 12 --quit-after 60`.) With `dry` and
## --headless it takes no pictures and half a minute: the check to run after a change to the title screen (the two
## checks of the mouse itself need a window, and are passed over without one).
func _run_title() -> void:
	var from := _arg_value("from", "pasture_1827.json")
	var prefix := _arg_value("prefix", "title")
	var units0: String = Units.system
	var windowed := DisplayServer.get_name() != "headless"
	if not sim.load_game("user://" + from):
		if _arg_value("from", "") != "":
			push_error("no save " + from)
			quit(1)
			return
		# No saved game was named and the usual one is not there (saves are not in the repository, and the one this
		# run was written against went with a workspace on 31 Dec): the run makes a game of its own to stand behind
		# the title, the valley of 1826 three days in.
		sim.new_world("valley_1826")
		for i in 24 * 3 + 7:
			sim.step_hour()
		print("  (no saved game named: the valley of 1826, played on to %s)" % sim.clock.date_text())
	await _frames(10)
	var k := 0
	while main._hud._announce.visible and k < 12:
		main._hud._close_announce()
		k += 1
	var hud = main._hud
	var title = main._title
	var fails := [0]
	var ok := func(cond: bool, what: String):
		print("  ", "ok   " if cond else "FAIL ", what)
		if not cond:
			fails[0] += 1
	hud.set_panel_collapsed(false, false)
	_only_section("")
	var home: Vector3 = main.homestead_position
	var mine := home + Vector3(-10, 0, 20)
	_look(mine, 150.0, -40.0, 200.0)
	await _settle()
	var fov0: float = rig.camera().fov
	print("the title screen, over ", from, " (", sim.clock.date_text(), ")")
	ok.call(not title.is_open(), "a tool that makes the scene for itself starts straight in: no title screen")
	sim.set_speed(2)
	main.open_title(false, true)
	await _frames(6)
	ok.call(title.is_open() and sim.speed == 0 and not hud.visible and rig.held,
		"brought up over a running game: the game waits, the panels are away, the camera is the title's")
	ok.call(title.rows() == ["continue", "new", "saves", "how", "units", "quit"], "what there is to do: %s" % ", ".join(PackedStringArray(title.rows())))
	ok.call(title.detail("continue").begins_with(sim.clock.date_text()), "Continue says which game: %s" % title.detail("continue"))
	print("    New game: ", title.detail("new"), "  |  Saved games: ", title.detail("saves"))
	print("    along the bottom: ", title._record.text)
	var yaw_a: float = rig.yaw_deg
	await _frames(20)
	ok.call(rig.yaw_deg != yaw_a and Vector2(rig.position.x - home.x, rig.position.z - home.z).length() < 0.5,
		"the view turns slowly about the house the family lives in")
	await _shot("%s_1_the_title_screen" % prefix)
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.keycode = KEY_SPACE
	space.pressed = true
	main._unhandled_input(space)
	ok.call(sim.speed == 0, "Space while it is up is not the game's: the game still waits")
	title.press("continue")
	await _title_gone()
	ok.call(not title.is_open() and sim.speed == 2 and hud.visible and not rig.held,
		"Continue: the title is away, the panels are back, and the game goes on at the speed it had")
	var cam: Camera3D = rig.camera()
	ok.call(Vector2(rig.position.x - mine.x, rig.position.z - mine.z).length() < 0.01 and is_equal_approx(rig.distance, 150.0)
		and is_equal_approx(rig.pitch_deg, -40.0) and is_equal_approx(rig.yaw_deg, 200.0) and is_equal_approx(cam.fov, fov0)
		and is_zero_approx(cam.h_offset) and is_zero_approx(cam.v_offset), "the camera is back exactly where the player had it")
	sim.set_speed(0)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	hud.show_person(str(sim.household.living()[0]["id"]))
	main._unhandled_input(esc)
	await _frames(2)
	ok.call(not title.is_open() and not hud._card.visible, "Esc with someone's card open closes the card first")
	main._unhandled_input(esc)
	await _frames(3)
	ok.call(title.is_open(), "Esc in the game, with nothing open, brings the title screen")
	title.back()
	await _title_gone()
	ok.call(not title.is_open(), "and Esc on it goes back into the game")
	# The Game section's Menu button brings it too. And then the mouse and the keys themselves, as the window gets them.
	_only_section("Game")
	await _frames(4)
	await _shot("%s_0_the_menu_button" % prefix)
	hud.menu_requested.emit()
	await _frames(3)
	ok.call(title.is_open(), "the Game section's Menu button brings it")
	if windowed:
		var units_was: String = Units.system
		var spot: Vector2 = (title._rows["units"] as Button).get_global_rect().get_center()
		var move := InputEventMouseMotion.new()
		move.position = spot
		move.global_position = spot
		Input.parse_input_event(move)
		await _frames(3)
		ok.call((title._rows["units"] as Button).has_focus(), "the line under the mouse is the gold one")
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = spot
			click.global_position = spot
			Input.parse_input_event(click)
			await _frames(2)
		ok.call(Units.system != units_was, "a click on Units changes them (%s)" % title.detail("units").strip_edges())
		title.press("units")
	else:
		print("  --   (no window: the mouse itself is not tried)")
	(title._rows["continue"] as Button).grab_focus()
	for key in [KEY_DOWN, KEY_ENTER]:
		for down in [true, false]:
			var kev := InputEventKey.new()
			kev.keycode = key
			kev.physical_keycode = key
			kev.pressed = down
			Input.parse_input_event(kev)
			await _frames(2)
	ok.call(title.page() == "new", "the keys: down from Continue and Enter opens New game")
	Input.parse_input_event(esc)
	await _frames(3)
	ok.call(title.is_open() and title.page() == "main", "Esc from a page goes back to the list")
	title.close(true)
	_only_section("")
	# By night: the game is dark, and the valley behind the title is shown under a low sun.
	var before_night: Dictionary = sim.to_dict()
	while sim.clock.hour != 23:
		sim.step_hour()
	await _settle()
	await _frames(3)
	var dark: float = main._sun.light_energy
	await _shot("%s_5_eleven_at_night" % prefix)
	main.open_title(false, true)
	await _frames(4)
	# (The title keeps the night's own weather, and cloud dims the sun: daylight here is the most that weather gives.
	# Until step 62 this asked for 0.5 outright, which a wet night in another saved game does not reach.)
	var cloud: float = float(sim.weather_type().get("light", 1.0)) if sim.weather_enabled else 1.0
	ok.call(dark < 0.05 and main._sun.light_energy > 0.2 and main._sun.light_energy > 0.95 * cloud,
		"at eleven at night the game is dark (sun %.2f); behind the title the valley is in daylight, as much as that night's weather gives (sun %.2f of %.2f)" % [dark, main._sun.light_energy, cloud])
	await _shot("%s_6_the_title_at_night" % prefix)
	title.close(true)
	await _frames(3)
	ok.call(main._sun.light_energy < 0.05, "and it is night again the moment the title goes")
	sim.from_dict(before_night)
	sim.world_loaded.emit()
	await _settle()

	# The saved games: keep this moment under a name; three days on, go back to it.
	var date0: String = sim.clock.date_text()
	main.open_title(false, true)
	title.press("saves")
	await _frames(3)
	ok.call(title.page() == "saves" and title.rows().has("keep"), "Saved games: a page of its own, with Keep this moment at its head")
	title.press("keep")
	await _frames(3)
	ok.call(title._name_edit != null, "Keep this moment asks for a name")
	var label := "Before the frost"
	if title._name_edit != null:
		title._name_edit.text = label
		title._name_edit.text_submitted.emit(label)
	await _frames(3)
	var fname := ""
	for e in sim.list_states():
		if str(e.get("label", "")) == label:
			fname = str(e.get("file", ""))
	ok.call(fname != "" and title.rows().has("save:" + fname), "kept under the name given, and listed: %s (%s)" % [label, title.detail("save:" + fname)])
	await _shot("%s_2_saved_games" % prefix)
	title.close(true)
	for i in 24 * 3:
		sim.step_hour()
	var date1: String = sim.clock.date_text()
	main.open_title(false, true)
	title.press("saves")
	await _frames(3)
	title.press("save:" + fname)
	await _title_gone()
	ok.call(sim.clock.date_text() == date0 and date1 != date0 and not title.is_open(),
		"a saved game chosen (%s, from %s): that game, and straight into it" % [date0, date1])
	ok.call(sim.list_states().any(func(e): return str(e.get("kind", "")) == "before" and str(e.get("date", "")) == date1),
		"the game that was being played is kept first (%s)" % date1)

	# A new game: the ways to play, and nothing done until one is chosen.
	main.open_title(false, true)
	title.press("new")
	await _frames(6)
	var listed: Array = sim.Scenarios.ways(sim)
	var way_rows: Array = range(listed.size()).map(func(i): return "way:%d" % i)
	ok.call(title.page() == "new" and title.rows() == way_rows + ["back"] and listed.size() == 5 and sim.clock.date_text() == date0,
		"New game lists the ways to play (%s) and has done nothing yet" % "; ".join(PackedStringArray(way_rows.map(func(r): return title.title_of(r)))))
	if windowed:
		var view0: Vector2 = root.get_visible_rect().size
		ok.call(title.said_beside() and title._aside.position.y + title._aside.size.y <= (title._rows["back"] as Button).global_position.y + (title._rows["back"] as Button).size.y
			and title._aside.position.x + title._aside.size.x <= view0.x,
			"what the first of them is, is said beside the list the moment the page comes up, in a well no taller than the list (%d px)" % roundi(title._aside.size.y))
	await _shot("%s_3_a_new_game" % prefix)
	title.press("way:0")
	await _title_gone()
	ok.call(sim.clock.year == 1824 and sim.clock.month == 3 and sim.clock.day == 1 and not title.is_open(),
		"the way chosen: a new game, %s, and into it" % sim.clock.date_text())
	var first_home: Vector3 = main.homestead_position
	ok.call(Vector2(rig.position.x - first_home.x, rig.position.z - first_home.z).length() < 0.5 and is_equal_approx(rig.distance, 45.0),
		"the camera comes to rest over the new game's house, not over a place in the game that was")
	ok.call(sim.list_states().any(func(e): return str(e.get("label", "")) == "Before a new world" and str(e.get("date", "")) == date0),
		"the game that was being played is kept first, among the saves (%s)" % date0)

	# A way to play with a goal (step 58): the flood year, from the New game page into its first morning.
	main.open_title(false, true)
	title.press("new")
	await _frames(4)
	if windowed:
		(title._rows["way:1"] as Button).grab_focus()
	else:
		title._row_took_focus("way:1")
	await _frames(4)
	# (With no window there is no width to lay it out in: then it is said under the list, as in a narrow window.)
	ok.call("To come through" in title.said() and (not windowed or (title.said_beside()
		and title._aside.position.x >= (title._rows["way:0"] as Button).global_position.x + (title._rows["way:0"] as Button).size.x)),
		"%s the list, what the way is and what it is to come through it: %s" % ["beside" if title.said_beside() else "under", title.said().substr(0, 110)])
	if windowed:
		var view_size: Vector2 = root.get_visible_rect().size
		ok.call(title._aside.position.x + title._aside.size.x <= view_size.x and title._aside.position.y + title._aside.size.y <= title._record.position.y,
			"it is all on the screen, clear of the line along the bottom (to %d of %d across, %d of %d down)" % [
				roundi(title._aside.position.x + title._aside.size.x), roundi(view_size.x), roundi(title._aside.position.y + title._aside.size.y), roundi(view_size.y)])
	await _shot("%s_8_a_way_with_a_goal" % prefix)
	title.press("way:1")
	await _title_gone()
	await _frames(6)
	ok.call(str(sim.scenario.get("id", "")) == "flood_year" and hud._announce.visible and "The flood year" in str(hud._announce_title.text),
		"chosen: the flood year begins, and its first morning says what it is")
	await _shot("%s_9_its_first_morning" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	_only_section("Game")
	await _frames(4)
	ok.call(hud._way_label.visible and "from this morning" in str(hud._way_label.text) and "to go" in str(hud._sec_tile["Game"]["summary"].text),
		"the Game section and its tile say which game this is and how long is left (%s)" % str(hud._sec_tile["Game"]["summary"].text))
	await _shot("%s_10_this_game" % prefix)
	_only_section("")
	main.open_title(false, true)
	ok.call(title.detail("continue").begins_with("The flood year"), "and Continue names it: %s" % title.detail("continue"))
	title.close(true)
	# A way that starts in a valley already lived in (step 59): the hungry winter, from the New game page into the
	# valley of 1826, which is a record kept with the game.
	main.open_title(false, true)
	title.press("new")
	await _frames(4)
	var hungry_row := "way:%d" % listed.find(sim.Scenarios.way(sim, "hungry_winter"))
	if windowed:
		(title._rows[hungry_row] as Button).grab_focus()
	else:
		title._row_took_focus(hungry_row)
	await _frames(4)
	ok.call(title.title_of(hungry_row) == "THE HUNGRY WINTER" and "nine pigs" in title.said() and "To come through" in title.said(),
		"the hungry winter is on the list, with what it is and what it is to come through it beside it")
	if windowed:
		var view_size2: Vector2 = root.get_visible_rect().size
		ok.call(title._aside.position.x + title._aside.size.x <= view_size2.x and title._aside.position.y + title._aside.size.y <= title._record.position.y,
			"the longest of them is all on the screen too (%d of %d down)" % [roundi(title._aside.position.y + title._aside.size.y), roundi(view_size2.y)])
	await _shot("%s_11_the_hungry_winter" % prefix)
	title.press(hungry_row)
	await _title_gone()
	await _frames(6)
	var cabin_home: Dictionary = sim.find_building(sim.household.home)
	ok.call(str(sim.scenario.get("id", "")) == "hungry_winter" and sim.clock.date_text() == "1 October 1826" and str(cabin_home.get("type", "")) == "log_cabin"
		and hud._announce.visible and "The hungry winter" in str(hud._announce_title.text),
		"chosen: the game is the valley of 1826 on 1 October, the Hales in their cabin, and its first morning says what it is")
	await _shot("%s_12_its_first_morning" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	var standing := 0
	for n in sim.neighbors:
		for b in n.get("buildings", []):
			if str(b.get("type", "")) in ["log_cabin", "trading_post"] and main._building_views.has(str(b.get("id", ""))):
				standing += 1
	var now_home: Vector3 = main.homestead_position
	ok.call(standing == 3 and Vector2(rig.position.x - now_home.x, rig.position.z - now_home.z).length() < 0.5
		and Vector2(now_home.x - float(cabin_home["position"]["x"]), now_home.z - float(cabin_home["position"]["z"])).length() < 0.5,
		"the scene is that valley: the three neighbours' houses stand in it, and the camera rests over the Hales' cabin")
	for i in 4:  # (it begins at five, in the dark: on to nine, to see it)
		sim.step_hour()
	await _frames(8)
	await _shot("%s_13_the_valley_of_1826" % prefix)
	_only_section("Game")
	await _frames(4)
	ok.call(hud._way_label.visible and "every family in the valley" in str(hud._way_label.text) and "to go" in str(hud._sec_tile["Game"]["summary"].text),
		"the Game section says what is asked and how long is left (%s)" % str(hud._sec_tile["Game"]["summary"].text))
	_only_section("")
	main.open_title(false, true)
	ok.call(title.detail("continue").begins_with("The hungry winter"), "and Continue names it: %s" % title.detail("continue"))
	title.close(true)
	# How to play: a page to read.
	main.open_title(false, true)
	title.press("how")
	await _frames(6)
	ok.call(title.page() == "how" and title.rows() == ["back"], "How to play: a page to read, and Back")
	await _shot("%s_7_how_to_play" % prefix)
	title.close(true)
	# No game yet: Begin. (As the game is when it is first started: the plain valley, made and waiting.)
	sim.new_world()
	await _settle()
	main.open_title(true, true)
	await _frames(8)
	ok.call(title.title_of("continue") == "BEGIN" and not title.rows().has("new") and title.detail("continue").begins_with("1 March 1824"),
		"with no game yet the first line is Begin (%s)" % title.detail("continue"))
	await _shot("%s_4_the_first_morning" % prefix)
	var was: String = Units.system
	var words: String = title.detail("units")
	title.press("units")
	ok.call(Units.system != was and title.detail("units") != words, "the units can be set here: %s" % title.detail("units").strip_edges())
	title.press("units")
	ok.call(Units.system == was and title.detail("units") == words, "and back: %s" % title.detail("units").strip_edges())
	title.press("continue")
	await _title_gone()
	ok.call(not title.is_open() and hud.visible, "Begin: into the first morning")
	if fname != "":
		sim.delete_state(fname)  # the one this run made
	Units.set_system(units0)
	print("%d failed" % fails[0])
	quit(1 if fails[0] > 0 else 0)


func _title_gone() -> void:
	var n := 0
	while main._title.is_open() and n < 900:
		await process_frame
		n += 1


## Step 58: the two ways to play that have a goal, each played twice: as the family plays it by itself, and with the
## one thing done that its goal asks of the player (a cabin on high ground; two gardens all in potatoes). The only
## player actions are those, and a garden and a woodshed in the first week, as in the unattended run. Requests are
## answered the open-handed way. `-- ways [prefix=ways]`.
func _run_ways() -> void:
	var prefix := _arg_value("prefix", "ways")
	var hud = main._hud
	hud.set_panel_collapsed(false, false)
	# The flood year, by itself.
	await _way_begin("flood_year")
	_ways_to(5, 25, 15)
	var home: Vector3 = main.homestead_position
	_only_section("Journal")
	_look(home + Vector3(4, 0, 2), 46.0, -30.0, 205.0)
	await _settle()
	await _shot("%s_1_the_creek_in_the_house" % prefix)
	_ways_to(11, 1, 7)
	_only_section("")
	await _settle()
	print("flood year, by itself: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	await _shot("%s_2_came_through_in_part" % prefix)
	# The flood year again, with a cabin staked on high ground on 20 March.
	await _way_begin("flood_year")
	_ways_to(3, 20, 9)
	var spot := home
	var best := -INF
	for r in range(25, 66, 4):
		for k in 36:
			var a := TAU * k / 36.0
			var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
			if main.placement_problem(p, 6.0, 5.0, -20.0) != "":
				continue
			var margin: float = sim.floor_above_banks({"type": "log_cabin", "position": {"x": p.x, "y": sim.terrain.height(p.x, p.z), "z": p.z}})
			if margin > best:
				best = margin
				spot = p
	var cabin := sim.place_structure("log_cabin", spot.x, spot.z, -20.0)
	print("cabin staked ", sim.clock.date_text(), " at ", spot, ", floor ", snappedf(best, 0.1), " m above the banks")
	var guard := 0
	while guard < 24 * 150:
		_ways_hour()
		guard += 1
		if sim.clock.hour == 10 and str(sim.find_building(cabin).get("status", "")) == "complete" and sim.move_home(cabin):
			print("moved in ", sim.clock.date_text())
			break
	_ways_to(5, 25, 15)
	_only_section("Journal")
	var cab_pos: Vector3 = main.homestead_position
	_look(cab_pos.lerp(home, 0.25), 52.0, -24.0, rad_to_deg(atan2(cab_pos.x - home.x, cab_pos.z - home.z)))
	await _settle()
	await _shot("%s_3_from_the_cabin" % prefix)
	_ways_to(11, 1, 7)
	_only_section("")
	await _settle()
	print("flood year, with a cabin: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	await _shot("%s_4_came_through" % prefix)
	# A summer of frost, by itself.
	await _way_begin("summer_of_frost")
	_ways_to(6, 7, 12)
	_only_section("Journal")
	var garden: Dictionary = sim.gardens()[0]
	var gp := WorldData.vec3(garden["position"])
	_look(gp + Vector3(0, 0.5, 0), 22.0, -32.0, 150.0)
	await _settle()
	await _shot("%s_5_a_frost_in_june" % prefix)
	_ways_to(4, 1, 7)
	_only_section("")
	await _settle()
	print("summer of frost, by itself: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	await _shot("%s_6_the_harvest_fell_short" % prefix)
	# A summer of frost again: a second garden, and every bed in potatoes.
	await _way_begin("summer_of_frost")
	home = main.homestead_position
	var second := sim.place_structure("garden_plot", home.x + 26.0, home.z - 6.0, 0.0)
	_ways_to(4, 10, 9)
	for g in sim.gardens():
		for bed in (g["garden"]["beds"] as Array).size():
			sim.set_bed_plan(str(g["id"]), bed, "potatoes")
	print("a second garden (", second, "), and every bed in potatoes from ", sim.clock.date_text())
	_ways_to(8, 19, 12)
	_only_section("Journal")
	gp = WorldData.vec3(sim.gardens()[0]["position"]).lerp(WorldData.vec3(sim.find_building(second)["position"]), 0.5)
	_look(gp + Vector3(0, 0.5, 0), 30.0, -38.0, 330.0)
	await _settle()
	await _shot("%s_7_potatoes" % prefix)
	_ways_to(4, 1, 7)
	_only_section("")
	await _settle()
	print("summer of frost, two gardens of potatoes: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	await _shot("%s_8_came_through" % prefix)
	quit(0)


## Step 59: the hungry winter, played twice in the valley of 1826: by itself, with nobody answering the door; and
## with the door answered and the pigs killed for the valley. Every picture is the game's own, as it played.
func _run_hungry() -> void:
	var prefix := _arg_value("prefix", "hungry")
	var hud = main._hud
	hud.set_panel_collapsed(false, false)

	# --- By itself.
	sim.new_world("hungry_winter")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	_hungry_to(false, 10, 1, 10)
	var home: Vector3 = main.homestead_position
	var old: Vector3 = WorldData.vec3(sim.find_building("building_000001")["position"])
	_only_section("Neighbors")
	_look(home.lerp(old, 0.5) + Vector3(0, 0, 0), 150.0, -34.0, _arg_value("yaw", "200").to_float())
	await _settle()
	await _shot("%s_1_the_valley_in_october" % prefix)
	# 9 October: the Ashbys come up the road and ask for the old cabin.
	_hungry_to(false, 10, 9, 9)
	var asked: Array = sim.requests.filter(func(r): return str(r["kind"]) == "lease_lodging" and str(r["status"]) == "pending")
	if not asked.is_empty():
		hud.show_request(str(asked[0]["id"]))
	_only_section("")
	_look(old + Vector3(0, 0, 0), 60.0, -30.0, _arg_value("yaw", "200").to_float())
	await _settle()
	await _shot("%s_2_the_ashbys_ask" % prefix)
	_hungry_cards_away()
	# The day a family has nothing left to eat, it is said.
	var guard := 0
	while guard < 24 * 170 and not (hud._announce.visible and "Ashbys are out of food" in str(hud._announce_title.text)):
		_hungry_hour(false, "Ashbys are out of food")
		guard += 1
	print("said: ", str(hud._announce_title.text))
	while sim.clock.hour != 11 and guard < 24 * 171:
		_hungry_hour(false, "Ashbys are out of food")
		guard += 1
	var ashbys: Dictionary = sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Ashby")[0]
	var theirs: Dictionary = sim.find_any_building(str(ashbys.get("home", "")))
	_hungry_cards_away()
	_only_section("Neighbors")
	if not theirs.is_empty():
		_look_beside(WorldData.vec3(theirs["position"]), 46.0, -30.0, _arg_value("yaw", "200").to_float(), 2.0, 26.0)
	await _settle()
	await _shot("%s_3_out_of_food" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	_hungry_to(false, 4, 1, 7)
	_hungry_cards_away()
	_hungry_notice("The hungry winter")
	_only_section("")
	_look_beside(home, 64.0, -32.0, _arg_value("yaw", "200").to_float(), 6.0, 40.0)
	await _settle()
	print("the hungry winter, by itself: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	_hungry_told(0)
	await _shot("%s_4_came_through_in_part" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	_only_section("Neighbors")
	if not theirs.is_empty():
		_look(WorldData.vec3(theirs["position"]), 40.0, -30.0, _arg_value("yaw", "200").to_float())
	await _settle()
	await _shot("%s_5_their_place_stands" % prefix)

	# --- Played: the door answered the open-handed way, and the pigs killed for the valley.
	var second_from := journal.size()
	sim.new_world("hungry_winter")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	home = main.homestead_position
	# The first morning: the sow and the heaviest boar are kept, and the other boars marked with the pigs being fattened.
	var boars: Array = sim.living_animals("pig").filter(func(p): return str(p.get("role", "")) == "breeding" and str(p.get("sex", "")) == "male")
	boars.sort_custom(func(x, y): return float(x.get("weight_kg", 0)) > float(y.get("weight_kg", 0)))
	for i in range(1, boars.size()):
		sim.set_animal_role(str(boars[i]["id"]), "fattening")
	print("kept: the sow and ", str(boars[0].get("name", "")) if not boars.is_empty() else "no boar", "; to be killed: ",
		sim.living_animals("pig").filter(func(p): return str(p.get("role", "")) != "breeding").size())
	_hungry_to(true, 10, 1, 10)
	_only_section("Animals")
	_look(home, 34.0, -30.0, _arg_value("yaw", "200").to_float())
	if boars.size() > 1:
		hud.show_animal(str(boars[1]["id"]))  # one of the boars now marked: its card, with the three things a pig can be
	await _settle()
	await _shot("%s_6_the_pigs" % prefix)
	hud._card.visible = false
	# The first family to ask for food: the card as it comes, before it is answered.
	guard = 0
	var shown := false
	while guard < 24 * 200 and not (sim.clock.month == 2 and sim.clock.day == 10 and sim.clock.hour == 11):
		sim.step_hour()
		guard += 1
		if str(sim.scenario.get("state", "")) == "running":
			while hud._announce.visible:
				hud._close_announce()
		if sim.clock.hour != 7:
			continue
		var food_asks: Array = sim.requests.filter(func(r): return str(r["kind"]) == "food_short" and str(r["status"]) == "pending")
		if not shown and not food_asks.is_empty():
			shown = true
			hud.show_request(str(food_asks[0]["id"]))
			_only_section("")
			_look(home, 60.0, -30.0, _arg_value("yaw", "200").to_float())
			await _settle()
			print("asked: ", str(food_asks[0]["title"]), " on ", sim.clock.date_text())
			await _shot("%s_7_asked_for_food" % prefix)
		_hungry_play_morning()
	sim.set_speed(0)
	_hungry_cards_away()
	_only_section("Neighbors")
	_look(home.lerp(old, 0.5), 150.0, -34.0, _arg_value("yaw", "200").to_float())
	await _settle()
	await _shot("%s_8_february" % prefix)
	_hungry_to(true, 4, 1, 7)
	_hungry_cards_away()
	_hungry_notice("The hungry winter")
	_only_section("")
	_look_beside(home, 64.0, -32.0, _arg_value("yaw", "200").to_float(), 6.0, 40.0)
	await _settle()
	print("the hungry winter, the pigs killed for the valley: ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	_hungry_told(second_from)
	await _shot("%s_9_came_through" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	_only_section("Game")
	await _settle()
	await _shot("%s_10_the_measure" % prefix)
	quit(0)


## The sites in the country, and finding them (step 62). The valley of 1826, played on with every request answered
## open-handedly each morning. The player's own actions are these and no others: on a morning in June 1827 somebody
## is sent down the creek for a day, and on the three mornings after up the creek, into the east hills and into the
## west; then Ira Dunning is asked to measure the mill seat. Before that nothing is done on purpose: what the valley
## knows by June it has heard from travellers or come on at its work.
##   xvfb-run -s "-screen 0 1280x960x24" godot --path game -s res://tools/playthrough_shots.gd -- sites [until=1827-06-14]
##   godot --headless --path game -s res://tools/playthrough_shots.gd -- sites dry     (the checks alone: "0 failed")
func _run_sites() -> void:
	var prefix := _arg_value("prefix", "sites")
	var hud = main._hud
	var F = sim.Finding
	if OS.get_cmdline_user_args().has("dry"):
		await _check_sites()
		return
	hud.set_panel_collapsed(false, false)
	sim.new_world("valley_1826")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	var said: Array = []
	sim.logged.connect(func(l: String):
		if "Word of the country" in l or "came on " in l or "to look over the country" in l or "went " in l and "for the day" in l or "measure" in l:
			said.append(l)
			print("    | ", l.left(230)))
	var mid := Vector3(128.0, 0.0, 128.0)
	var tall := Vector2i(1280, _arg_value("tall", "960").to_int())
	var window0: Vector2i = root.size
	var taller := DisplayServer.screen_get_size().y >= tall.y
	# 1. The second morning: what the valley knows of the country round it.
	_sites_to(1826, 10, 2, 9)
	_hungry_cards_away()
	if taller:
		root.size = tall
		await _frames(8)
	await _sites_panel(mid, false)
	await _shot("%s_1_what_is_known_at_first" % prefix)
	if taller:
		root.size = window0
		await _frames(8)
	# On to June 1827, nobody sent anywhere: what is heard and what is come on by the way.
	var until := _arg_value("until", "1827-06-14").split("-")
	_sites_to(int(until[0]), int(until[1]), int(until[2]), 9)
	_hungry_cards_away()
	print("by ", sim.clock.date_text(), ": ", F.summary(sim))
	for e in F.entries(sim):
		print("    ", e["level"], "  ", e["name"], "  (", e["by"], ")")
	if taller:
		root.size = tall
		await _frames(8)
	await _sites_panel(mid, false)
	await _shot("%s_2_by_june_with_nobody_sent" % prefix)
	if taller:
		root.size = window0
		await _frames(8)
	# 3, 4. Somebody is sent down the creek: at midday out in the meadows, and the card when he is back.
	_sites_to(sim.clock.year, sim.clock.month, sim.clock.day + 1, 5)
	# (a fair morning: nobody is sent out to look over the country in the rain)
	var waited := 0
	while not str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "overcast", "partly_cloudy"] and waited < 14:
		_sites_to_next_morning(5)
		waited += 1
	print("the player sends somebody down the creek on ", sim.clock.date_text(), " (", str(sim.weather.get("type", "")), "): ", F.send_look(sim, "down"))
	var seen_out := false
	var guard := 0
	while not F.look_task(sim).is_empty() and guard < 24 * 5:
		_sites_hour("is back from")
		guard += 1
		var lt: Dictionary = F.look_task(sim)
		if not seen_out and not lt.is_empty() and str(lt.get("person", "")) != "" and sim.clock.hour == 12:
			seen_out = true
			_only_section("Household")
			await _settle()
			var who: Dictionary = sim.find_person(str(lt["person"]))
			var at := Vector3(float(lt["site"]["x"]), 0.0, float(lt["site"]["z"]))
			print(sim.clock.date_text(), " midday: ", who.get("name", ""), " · ", who.get("activity", ""))
			# (looking up the creek from the south-south-west, with him a little left of the middle: the road and the
			# creek behind him, and no tree of the far land standing against the lens)
			_look_beside(at, 28.0, -12.0, 330.0, 5.0, 0.0)
			await _settle()
			await _shot("%s_3_gone_down_the_creek" % prefix)
	_only_section("")
	_look(mid, 620.0, -40.0, 0.0)
	await _settle()
	print("the card: ", hud._announce_title.text, " | ", hud._announce_text.text.left(400).replace("\n", " / "))
	await _shot("%s_4_back_from_down_the_creek" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	# The three mornings after: up the creek, the east hills, the west.
	for way in ["up", "east", "west"]:
		_sites_to_next_morning(5)
		print("the player sends somebody ", F.ways(sim)[way]["label"], ": ", F.send_look(sim, way))
		guard = 0
		while not F.look_task(sim).is_empty() and guard < 24 * 6:
			_sites_hour("")
			guard += 1
	_sites_to_next_morning(9)
	_hungry_cards_away()
	print("by ", sim.clock.date_text(), ": ", F.summary(sim))
	# 5, 6. The map and the list with what was found.
	if taller:
		root.size = tall
		await _frames(8)
	await _sites_panel(mid, false)
	await _shot("%s_5_the_map_with_what_was_found" % prefix)
	var scr: ScrollContainer = hud._pane_scroll
	scr.scroll_vertical = maxi(int(hud._sites_box.global_position.y - scr.global_position.y) + scr.scroll_vertical - 8, 0)
	await _frames(6)
	await _shot("%s_6_the_list" % prefix)
	hud._country_far.button_pressed = true
	hud._country_far.pressed.emit()
	await _frames(4)
	scr.scroll_vertical = maxi(int(hud._country_map.global_position.y - scr.global_position.y) + scr.scroll_vertical - 64, 0)
	await _frames(6)
	await _shot("%s_7_the_map_to_the_river" % prefix)
	hud._country_near.button_pressed = true
	hud._country_near.pressed.emit()
	if taller:
		root.size = window0
		await _frames(8)
	# 8, 9. Ira Dunning is asked to measure the mill seat: the card the next evening, and the list with its figures.
	if F.surveyor_name(sim) != "":
		print("the player asks ", F.surveyor_name(sim), " to measure the mill seat: ", F.ask_measure(sim, "mill_seat"))
		guard = 0
		while F.level(sim, "mill_seat") != "measured" and guard < 24 * 4:
			_sites_hour(", measured")
			guard += 1
		_only_section("")
		_look(mid, 620.0, -40.0, 0.0)
		await _settle()
		print("the card: ", hud._announce_title.text, " | ", hud._announce_text.text.left(600).replace("\n", " / "))
		await _shot("%s_8_the_mill_seat_measured" % prefix)
		while hud._announce.visible:
			hud._close_announce()
		_hungry_cards_away()
		if taller:
			root.size = tall
			await _frames(8)
		await _sites_panel(mid, false)
		scr.scroll_vertical = maxi(int(hud._sites_box.global_position.y - scr.global_position.y) + scr.scroll_vertical - 8, 0)
		await _frames(6)
		await _shot("%s_9_the_list_with_figures" % prefix)
		if taller:
			root.size = window0
			await _frames(8)
	else:
		print("no surveyor lives in the valley on ", sim.clock.date_text(), ": nothing is measured")
	for e in F.entries(sim):
		print("    ", e["level"], "  ", e["name"], "  (", e["by"], ")")
		for fl in e.get("figures", []):
			print("        ", Units.render(str(fl)))
	var f := FileAccess.open(out_dir + "/journal_sites.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(said)))
	f.close()
	quit(0)


## The Land section open on the map of the nine squares, the valley seen from far back behind it.
func _sites_panel(mid: Vector3, wide: bool) -> void:
	var hud = main._hud
	_only_section("Land")
	await _frames(6)
	hud._fit_pane()
	hud._refresh()
	await _frames(4)
	if wide != hud._country_map.wide:
		(hud._country_far if wide else hud._country_near).button_pressed = true
		(hud._country_far if wide else hud._country_near).pressed.emit()
		await _frames(3)
	var scr: ScrollContainer = hud._pane_scroll
	scr.scroll_vertical = maxi(int(hud._country_map.global_position.y - scr.global_position.y) + scr.scroll_vertical - 64, 0)
	_look(mid, 950.0, -38.0, 0.0)
	await _settle()


## An hour of the game. Each morning every request waiting is answered the open-handed way. Notices are read away
## as they come, but one whose title has `keep` in it, which is left up to be looked at.
func _sites_hour(keep: String) -> void:
	sim.step_hour()
	var hud = main._hud
	if sim.clock.hour == 7:
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
			var pick := str(ids[0])
			for want in ["share", "give", "gift", "lend", "trade", "accept", "yes"]:
				if ids.has(want):
					pick = want
					break
			hud._answer_request(str(r["id"]), pick)
	var tries := 0
	while hud._announce.visible and tries < 12 and not (keep != "" and keep in str(hud._announce_title.text)):
		hud._close_announce()
		tries += 1
	sim.set_speed(0)


func _sites_to(year: int, month: int, day: int, hour: int) -> void:
	var guard := 0
	while not (sim.clock.year == year and sim.clock.month == month and sim.clock.day == day and sim.clock.hour == hour) and guard < 24 * 500:
		_sites_hour("")
		guard += 1


func _sites_to_next_morning(hour: int) -> void:
	var guard := 0
	_sites_hour("")
	while sim.clock.hour != hour and guard < 48:
		_sites_hour("")
		guard += 1


## The checks of the Land section's part on the country's sites (step 62): what it lists, the four ways, a look
## sent and called off, the surveyor's button. Ends "0 failed".
func _check_sites() -> void:
	var hud = main._hud
	var F = sim.Finding
	var fails := [0]
	var ok := func(cond: bool, what: String):
		print("  ", "ok   " if cond else "FAIL ", what)
		if not cond:
			fails[0] += 1
	sim.new_world("valley_1826")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	hud.set_panel_collapsed(false, false)
	_only_section("Land")
	await _frames(6)
	hud._refresh()
	await _frames(3)
	print("the Land section's part on the country's sites")
	var texts := func() -> String:
		var out: Array = []
		for c in hud._sites_box.get_children():
			if c is Label:
				out.append((c as Label).text)
		return "\n".join(PackedStringArray(out))
	var buttons := func() -> Dictionary:
		var out := {}
		var stack: Array = hud._sites_box.get_children()
		while not stack.is_empty():
			var c = stack.pop_back()
			if c is Button:
				out[(c as Button).text] = c
			stack.append_array(c.get_children())
		return out
	var t0: String = texts.call()
	# (The valley of 1826 begins with what its three years found, since step 63: the narrows, and two rumours told by the
	# fire in 1824. A rumour is listed by where it is said to lie, not by a name.)
	ok.call(hud._sites_box.is_visible_in_tree() and "3 heard of" in t0 and "Heard of · up the creek" in t0 and "The narrows" in t0 and "Heard of · down the creek, just below the valley" in t0 and "Heard of · down the creek, below the quick reach" in t0
		and not "mill seat" in t0 and not "east hillside" in t0 and not "Seen ·" in t0,
		"at first it lists what three years in the valley found: the narrows by report and two rumours, each with a direction and no name; nothing seen")
	var b0: Dictionary = buttons.call()
	ok.call(b0.has("Up the creek") and b0.has("Down the creek") and b0.has("East hills") and b0.has("West hills") and not (b0["Down the creek"] as Button).disabled and b0.size() == 4,
		"four ways to send somebody, and no other button")
	ok.call(hud._sites_box.size.x <= hud._pane_scroll.size.x, "it keeps within the panel's width (%d of %d px)" % [int(hud._sites_box.size.x), int(hud._pane_scroll.size.x)])
	(b0["Down the creek"] as Button).pressed.emit()
	await _frames(3)
	hud._refresh()
	await _frames(3)
	var b1: Dictionary = buttons.call()
	ok.call(not F.look_task(sim).is_empty() and str(F.look_task(sim)["way"]) == "down" and (b1["Up the creek"] as Button).disabled and b1.has("Call it off") and "goes down the creek" in str(texts.call()),
		"pressing one puts the day's looking on the list: the other ways wait, and it can be called off")
	(b1["Call it off"] as Button).pressed.emit()
	await _frames(3)
	hud._refresh()
	await _frames(3)
	ok.call(F.look_task(sim).is_empty() and not (buttons.call() as Dictionary).has("Call it off") and not ((buttons.call() as Dictionary)["Up the creek"] as Button).disabled, "called off, the four ways are open again")
	F.see(sim, "mill_seat", "Abel", "sent to look over the country", {}, true)
	F.hear(sim, "spring", "a trapper by the fire", true)
	hud._refresh()
	await _frames(3)
	var t2: String = texts.call()
	ok.call("Seen · the mill seat" in t2 and "It could become: a saw and grist mill" in t2 and "Heard of · on the east hillside" in t2 and "1 place seen and 3 heard of" in t2 and not (buttons.call() as Dictionary).keys().any(func(k): return "measure" in str(k)),
		"a place seen is listed with what it is and could become, one heard of as a rumour; with no surveyor in the valley there is nothing to press")
	var map = hud._country_map
	ok.call(map != null and map.is_visible_in_tree() and "has to be found" in hud._country_label.text, "the map's words say the land's contents have to be found")
	# the surveyor comes
	var arrival: Dictionary = {}
	for a in sim.Settlers.data(sim).get("arrivals", []):
		if str(a.get("family_name", "")) == "Dunning":
			arrival = a
	if not arrival.is_empty() and F.surveyor(sim).is_empty():
		sim.Settlers._arrive(sim, arrival)
	hud._refresh()
	await _frames(3)
	var b3: Dictionary = buttons.call()
	ok.call(b3.has("Ask Ira Dunning to measure it") and not (b3["Ask Ira Dunning to measure it"] as Button).disabled and b3.size() == 5, "with Ira Dunning in the valley, the place that has been seen can be measured: one button, on it")
	(b3["Ask Ira Dunning to measure it"] as Button).pressed.emit()
	await _frames(3)
	hud._refresh()
	await _frames(3)
	ok.call(sim.country_known.has("measuring") and ((buttons.call() as Dictionary)["Ask Ira Dunning to measure it"] as Button).disabled, "asked, it waits for its day and cannot be asked twice")
	var guard := 0
	while F.level(sim, "mill_seat") != "measured" and guard < 24 * 3:
		sim.step_hour()
		guard += 1
	while hud._announce.visible:
		hud._close_announce()
	hud._refresh()
	await _frames(3)
	var t3: String = texts.call()
	ok.call("Measured · the mill seat" in t3 and ("The creek falls 9.8 ft in 328 yd" in t3 or "The creek falls 3 m in 300 m" in t3) and not "[[" in t3 and not (buttons.call() as Dictionary).has("Ask Ira Dunning to measure it"),
		"measured, it has figures in the units the game is shown in, and the button is gone")
	# in the view: a cairn where somebody has stood, and the surveyor's stake beside it
	F.see(sim, "ledge", "Abel", "out hunting", {}, true)
	main._sync_site_marks()
	var view = main._country_view
	ok.call(view._cairns != null and view._cairns.multimesh.instance_count == 2 and view._stakes != null and view._stakes.multimesh.instance_count == 1,
		"in the view a cairn stands at each of the two places somebody has stood on, and a surveyor's stake at the one measured; nothing marks the spring, which is only heard of")
	print("%d failed" % fails[0])
	quit(1 if fails[0] > 0 else 0)


## The land round the valley (step 61): the valley of 1826 looked at from further off than it ever could be, up
## the creek and down it, the map at its two scales, the same under snow, and what drawing the land costs.
##   xvfb-run ... godot --path game -s res://tools/playthrough_shots.gd -- country [nomeasure]
##   godot --headless --path game -s res://tools/playthrough_shots.gd -- country dry     (the checks alone: "0 failed")
func _run_country() -> void:
	var prefix := _arg_value("prefix", "country")
	var hud = main._hud
	if OS.get_cmdline_user_args().has("dry"):
		await _check_country()
		return
	hud.set_panel_collapsed(false, false)
	sim.new_world("valley_1826")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	_hungry_to(false, 10, 1, 11)
	# (a fair day, so that the land is seen and not the weather)
	var days := 0
	while str(sim.weather.get("type", "clear")) != "clear" and days < 20:
		for h in 24:
			_hungry_hour(false)
		days += 1
	_hungry_cards_away()
	print("looked at on ", sim.clock.date_text(), ", ", str(sim.weather.get("type", "")))
	var home: Vector3 = main.homestead_position
	var mid := Vector3(128.0, 0.0, 128.0)
	var view = main._country_view
	print("the land round the valley: %d triangles of ground, %d trees; road beyond the valley: %s" % [view.ground_triangles, view.trees,
		"drawn" if not sim.Country.far_road(sim).is_empty() else "none yet"])
	_only_section("")
	if _arg_value("only", "") == "snow":
		main.set_draw_country(true)
		await _country_snow(prefix, mid)
		quit(0)
		return
	if _arg_value("only", "") == "view":
		# The Game section's part on the view: the box, the button, and what the button says when it has measured.
		main.set_draw_country(true)
		_look(home, 70.0, -18.0, 200.0)
		_only_section("Game")
		await _frames(6)
		var scr: ScrollContainer = hud._pane_scroll
		scr.scroll_vertical = maxi(int(hud._country_check.global_position.y - scr.global_position.y) + scr.scroll_vertical - 40, 0)
		await _settle()
		hud._measure_button.pressed.emit()
		await _frames(3)
		await _shot("%s_view_measuring" % prefix)
		while hud._measure_button.disabled:
			await process_frame
		await _frames(4)
		print("the Game section says: ", hud._measure_label.text)
		await _shot("%s_view_measured" % prefix)
		quit(0)
		return
	if _arg_value("only", "") == "maps":
		main.set_draw_country(true)
		await _country_maps(prefix, mid)
		quit(0)
		return
	# 1. As far back as the view ever went, with the land beyond not drawn: the valley's edge, and nothing.
	main.set_draw_country(false)
	_look(mid, 460.0, -32.0, 0.0)
	await _settle()
	await _shot("%s_1_the_valley_alone" % prefix)
	# 2. The same view with it drawn.
	main.set_draw_country(true)
	_look(mid, 460.0, -32.0, 0.0)
	await _settle()
	await _shot("%s_2_the_same_view" % prefix)
	# 3. Drawn back as far as the view now goes.
	_look(mid, 950.0, -38.0, 0.0)
	await _settle()
	await _shot("%s_3_the_country" % prefix)
	# 4. Down the creek: the quick reach, and the meadows below.
	_look(Vector3(60.0, 0.0, 900.0), 520.0, -30.0, 180.0)
	await _settle()
	await _shot("%s_4_the_meadows_below" % prefix)
	# 5. Up the creek: the flat above the valley, and the floor closing in.
	_look(Vector3(170.0, 0.0, -560.0), 480.0, -28.0, 0.0)
	await _settle()
	await _shot("%s_5_up_the_creek" % prefix)
	# 6. From the Hales' door, as the game is played: the hills go on.
	_look(home, 70.0, -18.0, 200.0)
	await _settle()
	await _shot("%s_6_from_the_house" % prefix)
	await _country_maps(prefix, mid)
	print("under the map of the squares: ", sim.Country.lines(sim, false)[0])
	for l in sim.Country.lines(sim, false).slice(1):
		print("under the map of the country: ", l)
	# What it costs to draw, from two views.
	if not OS.get_cmdline_user_args().has("nomeasure"):
		_only_section("")
		for v in [["from the house, as the game is played", home, 70.0, -18.0, 200.0], ["drawn back over the valley as far as the view went before", mid, 460.0, -32.0, 0.0],
				["drawn back as far as it goes now", mid, 950.0, -38.0, 0.0]]:
			_look(v[1], v[2], v[3], v[4])
			await _settle()
			var got: Array = []
			var hear := func(r: Dictionary): got.append(r)
			main.drawing_measured.connect(hear)
			main.measure_drawing(_arg_value("seconds", "3").to_float())
			while got.is_empty():
				await process_frame
			main.drawing_measured.disconnect(hear)
			var a: Dictionary = got[0]["without"]
			var b: Dictionary = got[0]["with"]
			print("measured %s: without the land %.1f ms a frame (%d triangles, %d draws); with it %.1f ms (%d triangles, %d draws)" % [str(v[0]),
				float(a["ms"]), int(a["triangles"]), int(a["draws"]), float(b["ms"]), int(b["triangles"]), int(b["draws"])])
	await _country_snow(prefix, mid)
	quit(0)


func _country_maps(prefix: String, mid: Vector3) -> void:
	var hud = main._hud
	# 7, 8. The map, at its two scales. The window is made taller for these two (as on a screen bigger than the
	# pictures' 1280 by 720, which the panel fills to the bottom): at 720 the map is there, and scrolled to.
	var tall := Vector2i(1280, _arg_value("tall", "960").to_int())
	var window0: Vector2i = root.size
	if DisplayServer.screen_get_size().y >= tall.y:
		root.size = tall
		await _frames(8)
	_only_section("Land")
	await _frames(6)
	hud._fit_pane()
	await _frames(4)
	var scr: ScrollContainer = hud._pane_scroll
	scr.scroll_vertical = maxi(int(hud._country_map.global_position.y - scr.global_position.y) + scr.scroll_vertical - 64, 0)
	_look(mid, 950.0, -38.0, 0.0)
	await _settle()
	await _shot("%s_7_the_map" % prefix)
	hud._country_far.button_pressed = true
	hud._country_far.pressed.emit()
	await _frames(4)
	scr.scroll_vertical = maxi(int(hud._country_map.global_position.y - scr.global_position.y) + scr.scroll_vertical - 64, 0)
	await _frames(4)
	await _shot("%s_8_the_map_to_the_river" % prefix)
	hud._country_near.button_pressed = true
	hud._country_near.pressed.emit()
	if root.size != window0:
		root.size = window0
		await _frames(8)


func _country_snow(prefix: String, mid: Vector3) -> void:
	var hud = main._hud
	# 9. Under snow, the creek frozen: the same country in January, in the afternoon (at midday, on a clear
	# day, snow is one white from the door to the skyline and the hills are not to be made out).
	_hungry_to(false, 1, 20, _arg_value("snowhour", "15").to_int())
	_hungry_cards_away()
	while hud._announce.visible:
		hud._close_announce()
	_only_section("")
	_look(mid, 950.0, -38.0, 0.0)
	await _settle()
	print("on ", sim.clock.date_text(), ": snow ", sim.weather.get("snow_cm", 0.0), " cm; creek frozen: ", sim.creek.get("frozen", false))
	await _shot("%s_9_under_snow" % prefix)


## The checks of the land round the valley as it is drawn (step 61): the ground has no gaps in it, the road lies
## on it, the woods keep out of the valley and the creek, the view goes where the land is drawn and no further,
## and the map is in its place. Ends "0 failed".
func _check_country() -> void:
	var hud = main._hud
	var fails := [0]
	var ok := func(cond: bool, what: String):
		print("  ", "ok   " if cond else "FAIL ", what)
		if not cond:
			fails[0] += 1
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	var drawn0: bool = bool(cfg.get_value("display", "country", true))
	sim.new_world("valley_1826")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	main.set_draw_country(true)
	await _frames(3)
	var view = main._country_view
	var t = sim.terrain
	print("the land round the valley, as it is drawn")
	# --- The ground: one height at every place, and no fine edge hanging off a coarse one.
	var verts: PackedVector3Array = view._ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var at := {}
	var two := 0
	for v in verts:
		var key := Vector2i(roundi(v.x * 2.0), roundi(v.z * 2.0))
		if at.has(key):
			if absf(float(at[key]) - v.y) > 0.002:
				two += 1
		else:
			at[key] = v.y
	ok.call(verts.size() > 20000 and two == 0, "the far ground is %d triangles (%d places), and no place in it has two heights" % [view.ground_triangles, at.size()])
	var nx: int = view._nx
	var nz: int = view._nz
	var hanging := 0
	var fine := 0
	var coarse := 0
	for j in nz:
		for i in nx:
			var kind: int = view._fine[j * nx + i]
			if kind == view.FINE_SQUARE:
				fine += 1
			if kind != view.COARSE_SQUARE:
				continue
			coarse += 1
			var x0: float = t.country_min.x + i * view.COARSE
			var z0: float = t.country_min.y + j * view.COARSE
			hanging += _hanging(at, Vector2(x0, z0), Vector2(x0 + view.COARSE, z0), view.FINE) + _hanging(at, Vector2(x0, z0 + view.COARSE), Vector2(x0 + view.COARSE, z0 + view.COARSE), view.FINE)
			hanging += _hanging(at, Vector2(x0, z0), Vector2(x0, z0 + view.COARSE), view.FINE) + _hanging(at, Vector2(x0 + view.COARSE, z0), Vector2(x0 + view.COARSE, z0 + view.COARSE), view.FINE)
	# the land beyond the nine squares meets their outer edge the same way
	var a: float = view.APRON
	var e: float = t.country_min.x
	while e < float(t.country_max.x):
		for edge in [[Vector2(e, t.country_min.y), Vector2(e + a, t.country_min.y)], [Vector2(e, t.country_max.y), Vector2(e + a, t.country_max.y)],
				[Vector2(t.country_min.x, e), Vector2(t.country_min.x, e + a)], [Vector2(t.country_max.x, e), Vector2(t.country_max.x, e + a)]]:
			hanging += _hanging(at, edge[0], edge[1], view.FINE)
		e += a
	ok.call(hanging == 0 and coarse > 10000 and fine > 300, "where fine squares (%d of them, round the valley and along the creek) lie against coarse ones (%d), and the nine squares against the land beyond, every edge is straight: nothing hangs open" % [fine, coarse])
	# the valley's own edge: the ring has the valley's heights there
	var off_edge := 0
	var on_edge := 0
	var s := 0.0
	while s <= t.size:
		for p in [Vector2(t.origin.x + s, t.origin.z), Vector2(t.origin.x + s, t.origin.z + t.size), Vector2(t.origin.x, t.origin.z + s), Vector2(t.origin.x + t.size, t.origin.z + s)]:
			var key2 := Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))
			on_edge += 1
			if not at.has(key2) or absf(float(at[key2]) - float(t.height(p.x, p.y))) > 0.002:
				off_edge += 1
		s += view.FINE
	ok.call(off_edge == 0, "along the valley's edge the far ground has the valley's own heights at every one of its %d points" % on_edge)
	# the creek's channel is drawn: in its fine squares the ground goes down to the bed
	var bedded := true
	for z in [-1000.0, -700.0, -300.0, 600.0, 900.0, 1250.0]:
		var cx: float = t.creek_x(z)
		var sq: int = view._fine[clampi(int((z - t.country_min.y) / view.COARSE), 0, nz - 1) * nx + clampi(int((cx - t.country_min.x) / view.COARSE), 0, nx - 1)]
		bedded = bedded and sq == view.FINE_SQUARE and absf(view.surface_height(cx, z) - t.bed(z)) < 0.01
	ok.call(bedded, "the creek's bed and banks are drawn above the valley and below it (its squares are fine ones)")
	# --- The road, the woods.
	var road_verts: PackedVector3Array = view._road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if view._road.mesh != null else PackedVector3Array()
	var lifted := true
	for v in road_verts:
		lifted = lifted and absf(v.y - view.surface_height(v.x, v.z) - view.ROAD_LIFT) < 0.002 and t.beyond(v.x, v.z) >= 0.0
	ok.call(road_verts.size() > 1000 and lifted, "the road beyond the valley lies on the ground as it is drawn, in %d pieces" % (road_verts.size() / 6))
	var mm: MultiMesh = view._woods.multimesh
	var wrong := 0
	for o in view.tree_places:
		if t.beyond(o.x, o.z) <= 0.0 or t.distance_to_creek(o.x, o.z) < t.channel_half_width + 3.99 or absf(o.y - view.surface_height(o.x, o.z)) > 0.01:
			wrong += 1
	ok.call(mm.instance_count == view.trees and view.tree_places.size() == view.trees and view.trees > 5000 and wrong == 0, "%d trees stand in the far woods: none in the valley (it has its own, each one counted), none in the creek, each on the ground as drawn" % view.trees)
	ok.call(sim.Country.far_road(sim).size() == 2, "the valley of 1826 has its road cut, so the road goes on from both ends")
	# how long it takes to make, once, when the game starts
	var again = load("res://scripts/world/country_view.gd").new()
	var t0 := Time.get_ticks_msec()
	again.build(t, (sim.region.get("country", {}) as Dictionary).get("woods", {}), StandardMaterial3D.new())
	var took := Time.get_ticks_msec() - t0
	again.free()
	ok.call(took < 4000, "it is made once, when the game starts: %d ms on this machine" % took)
	# --- The view: over the country while it is drawn, and back to the valley when it is not.
	ok.call(rig.max_distance == main.COUNTRY_VIEW_M and rig.world_min.x < t.origin.x - 600.0 and rig.world_max.y > t.origin.z + t.size + 600.0 and view.visible,
		"with the land drawn the view may draw back to %d m and move out over the eight squares" % int(main.COUNTRY_VIEW_M))
	_look(Vector3(-800.0, 0.0, 900.0), 900.0, -35.0, 40.0)
	await _frames(2)
	main.set_draw_country(false)
	await _frames(2)
	ok.call(not view.visible and rig.max_distance <= main.VALLEY_VIEW_M + 20.0 and rig.distance <= rig.max_distance and rig.world_min == Vector2(t.origin.x, t.origin.z)
		and rig.position.x >= t.origin.x and rig.position.z <= t.origin.z + t.size,
		"with it not drawn the view is brought back inside the valley and keeps to it, as before (no further off than %d m)" % int(rig.max_distance))
	var cfg2 := ConfigFile.new()
	cfg2.load(Units.SETTINGS_PATH)
	ok.call(bool(cfg2.get_value("display", "country", true)) == false, "and that is kept with the settings")
	main.set_draw_country(true)
	await _frames(2)
	# --- The map, in the Land section; the box and the button in the Game section.
	hud.set_panel_collapsed(false, false)
	_only_section("Land")
	await _frames(4)
	var map = hud._country_map
	ok.call(map != null and map.is_visible_in_tree() and not map.wide and "Nine squares" in hud._country_label.text and hud._country_near.button_pressed,
		"the Land section has the map, of the nine squares first: \"%s\"" % hud._country_label.text.left(60))
	hud._country_far.button_pressed = true
	hud._country_far.pressed.emit()
	await _frames(2)
	ok.call(map.wide and "rises" in hud._country_label.text and "Haldane" in hud._country_label.text, "and of the country to the river: \"%s\"" % hud._country_label.text.left(60))
	ok.call(hud._country_map.get_parent().get_index() >= 0 and hud._country_map.size.x <= hud._pane_scroll.size.x and hud._country_label.size.x <= hud._pane_scroll.size.x,
		"the map and its words keep within the panel's width (%d of %d px)" % [int(hud._country_map.size.x), int(hud._pane_scroll.size.x)])
	_only_section("Game")
	await _frames(4)
	ok.call(hud._country_check != null and hud._country_check.is_visible_in_tree() and hud._country_check.button_pressed and hud._measure_button.is_visible_in_tree(),
		"the Game section has the box to draw the land round the valley, ticked, and the button to measure it")
	hud._country_check.button_pressed = false
	await _frames(2)
	ok.call(not view.visible and not main.draw_country, "unticking the box stops the land being drawn")
	hud._country_check.button_pressed = true
	await _frames(2)
	ok.call(view.visible and main.draw_country, "and ticking it draws it again")
	main.set_draw_country(drawn0)
	print("%d failed" % fails[0])
	quit(1 if fails[0] > 0 else 0)


## How many drawn points along an edge (every `step` m between its ends) are off the straight line between the
## ends: a fine square's edge against a coarse one must lie along it, or there is a gap to see through.
func _hanging(at: Dictionary, from: Vector2, to: Vector2, step: float) -> int:
	var ka := Vector2i(roundi(from.x * 2.0), roundi(from.y * 2.0))
	var kb := Vector2i(roundi(to.x * 2.0), roundi(to.y * 2.0))
	if not at.has(ka) or not at.has(kb):
		return 1
	var n := int(round(from.distance_to(to) / step))
	var off := 0
	for m in range(1, n):
		var p := from.lerp(to, float(m) / n)
		var k := Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))
		if at.has(k) and absf(float(at[k]) - lerpf(float(at[ka]), float(at[kb]), float(m) / n)) > 0.002:
			off += 1
	return off


## The Game section opened and scrolled down to its part on sickness (the switch, how it stands, the door).
func _sickness_in_view() -> void:
	_only_section("Game")
	await _frames(4)
	var hud = main._hud
	var scr: ScrollContainer = hud._pane_scroll
	scr.scroll_vertical = maxi(int(hud._sick_on.global_position.y - scr.global_position.y) + scr.scroll_vertical - 34, 0)
	await _frames(2)


## The rule for sickness (step 60): a game in the valley of 1826 with its own luck, as a game a person starts has
## (luck=N; the write-up says which, and that it is one of the games in which the canker rash came). Played the plain
## way: the household carries on, and sends Abel when a watcher is asked for. dry: no pictures, the journal only.
##   xvfb-run ... godot --path game -s res://tools/playthrough_shots.gd -- sickness luck=66 [until=1827-06-01] [dry]
func _run_sickness() -> void:
	var prefix := _arg_value("prefix", "sickness")
	var dry := OS.get_cmdline_user_args().has("dry")
	var hud = main._hud
	var S = sim.Sickness
	var yaw := _arg_value("yaw", "200").to_float()
	hud.set_panel_collapsed(false, false)
	sim.new_world("valley_1826")
	S.set_luck(sim, _arg_value("luck", "66").to_int())
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	var from := journal.size()
	var home: Vector3 = main.homestead_position
	var until: PackedStringArray = _arg_value("until", "1827-07-01").split("-")
	print("the valley of 1826, luck %d: %s" % [int(sim.sickness["luck"]), S.status(sim)])
	_hungry_to(false, 10, 1, 10)
	_look(home, 70.0, -32.0, yaw)
	if not dry:
		await _sickness_in_view()
		await _settle()
		await _shot("%s_1_the_switch" % prefix)
	var done := {}
	var guard := 0
	while guard < 24 * 900 and not (sim.clock.year == int(until[0]) and sim.clock.month == int(until[1]) and sim.clock.day == int(until[2])):
		sim.step_hour()
		guard += 1
		sim.set_speed(0)
		var title := str(hud._announce_title.text) if hud._announce.visible else ""
		# A notice that comes at dawn is looked at an hour on, in the light (the same in a dry run, so the two play alike).
		if (("is abroad" in title and not done.has("abroad")) or (title.begins_with("The canker rash  ·") and not (done.has("first") and done.has("over")))) and sim.clock.hour < 7:
			continue
		# Word comes up the road.
		if not done.has("abroad") and "is abroad" in title:
			done["abroad"] = true
			print("  %s: the notice: %s" % [sim.clock.date_text(), title])
			if not dry:
				_hungry_cards_away()
				_only_section("")
				_look_beside(home, 64.0, -32.0, yaw, 6.0, 40.0)
				await _settle()
				await _shot("%s_2_word_comes_up_the_road" % prefix)
		# The first of it in the valley.
		if not done.has("first") and title.begins_with("The canker rash  ·") and S._open_outbreak(sim):
			done["first"] = true
			print("  %s: the notice: %s" % [sim.clock.date_text(), str(hud._announce_text.text).left(200)])
			if not dry:
				_hungry_cards_away()
				_only_section("")
				_look_beside(home, 64.0, -32.0, yaw, 6.0, 40.0)
				await _settle()
				await _shot("%s_3_in_the_valley" % prefix)
		if not done.has("over") and title.begins_with("The canker rash  ·") and not S._open_outbreak(sim) and done.has("first"):
			done["over"] = true
			print("  %s: the notice: %s" % [sim.clock.date_text(), str(hud._announce_text.text).left(240)])
			if not dry:
				_hungry_cards_away()
				await _sickness_in_view()
				_look_beside(home, 64.0, -32.0, yaw, 6.0, 40.0)
				await _settle()
				await _shot("%s_8_gone_from_the_valley" % prefix)
		while hud._announce.visible:
			hud._close_announce()
		if sim.clock.hour != 7:
			continue
		# The cards: the door (carry on), a watcher (Abel, who has had it, if he is offered).
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var kind := str(r["kind"])
			var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
			var pick := str(ids[0])
			for want in ["share", "give", "gift", "lend", "trade", "accept", "yes"]:
				if ids.has(want):
					pick = want
					break
			if kind == "sickness_door":
				pick = _arg_value("door", "open")
				if not done.has("door"):
					done["door"] = true
					print("  %s: asked: %s / %s" % [sim.clock.date_text(), str(r["title"]), str(r["text"])])
					if not dry:
						hud.show_request(str(r["id"]))
						_only_section("")
						_look(home, 60.0, -30.0, yaw)
						await _settle()
						await _shot("%s_4_keep_to_ourselves" % prefix)
			elif kind == "watch_sick":
				pick = str(ids[0])
				for id in ids:
					var who: Dictionary = sim.find_person(str(id).trim_prefix("send:"))
					if str(id).begins_with("send:") and S.has_had(who, "canker_rash"):
						pick = str(id)
						break
				if not done.has("watch"):
					done["watch"] = true
					print("  %s: asked: %s / %s" % [sim.clock.date_text(), str(r["title"]), str(r["text"])])
					if not dry:
						hud.show_request(str(r["id"]))
						_only_section("")
						var asking: Dictionary = sim.Settlers.find(sim, str(r["from"]))
						var theirs: Dictionary = sim.find_any_building(str(asking.get("home", "")))
						_look(WorldData.vec3(theirs["position"]) if not theirs.is_empty() else home, 60.0, -30.0, yaw)
						await _settle()
						await _shot("%s_6_a_watcher_asked_for" % prefix)
			hud._answer_request(str(r["id"]), pick)
			_hungry_cards_away()
		# Somebody down with it, two days in (who nurses them is on the card by then): one of the household if any is.
		if not done.has("card") and S._open_outbreak(sim):
			var down: Array = []
			for h in S.houses(sim):
				for m in h["people"]:
					if S.ill_with(m) != "" and not (m["illness"].get("by", []) as Array).is_empty():
						down.append(m)
			var ours: Array = down.filter(func(m): return S._is_hale(sim, m))
			var o: Dictionary = sim.sickness["outbreaks"][-1]
			if not ours.is_empty() or (not down.is_empty() and S.today(sim) - int(o["began_no"]) >= 6):
				done["card"] = true
				var who: Dictionary = ours[0] if not ours.is_empty() else down[0]
				print("  %s: the card of %s: %s" % [sim.clock.date_text(), str(who["name"]), " / ".join(PackedStringArray(S.person_lines(sim, who)))])
				if not dry:
					_only_section("Neighbors")
					hud.show_person(str(who["id"]))
					var hh: Dictionary = S._house_of(S.houses(sim), who)
					_look(Vector3(float(hh["x"]), 0.0, float(hh["z"])), 46.0, -30.0, yaw)
					await _settle()
					await _shot("%s_5_down_with_it" % prefix)
					hud._card.visible = false
		# The worst of it: the morning the most are down at once so far, a week or more in.
		if S._open_outbreak(sim) and not dry:
			var o2: Dictionary = sim.sickness["outbreaks"][-1]
			var down_now := 0
			for h in S.houses(sim):
				down_now += (h["people"] as Array).filter(func(m): return S.ill_with(m) != "").size()
			if down_now >= int(_arg_value("many", "6")) and not done.has("many"):
				done["many"] = true
				print("  %s: %d down at once: %s" % [sim.clock.date_text(), down_now, S.status(sim)])
				await _sickness_in_view()
				_look(home.lerp(WorldData.vec3(sim.find_building("building_000001")["position"]), 0.5), 150.0, -34.0, yaw)
				await _settle()
				await _shot("%s_7_the_valley_with_it" % prefix)
	print("the valley of 1826, luck %d, on %s: %s" % [int(sim.sickness["luck"]), sim.clock.date_text(), S.status(sim)])
	for l in S.past_lines(sim):
		print("  ", l)
	print("  the road came in: ", sim.sickness.get("chances", {}))
	for i in range(from, journal.size()):
		var l := journal[i]
		for word in ["canker rash", "nursing", "to watch", "of watching", "keep to themselves", "carry on as they were", "door is open", "scholars", "Word comes", "burned itself out", "has died"]:
			if word in l:
				print("    | ", l.left(190))
				break
	if not dry:
		while sim.clock.hour != 11:
			sim.step_hour()
		sim.set_speed(0)
		while hud._announce.visible:
			hud._close_announce()
		_hungry_cards_away()
		await _sickness_in_view()
		_look(home, 70.0, -32.0, yaw)
		await _settle()
		await _shot("%s_9_the_record" % prefix)
	quit(0)


## Looks so that a place sits to one side of the middle of the picture (where a notice stands): the view is aimed
## so many metres to the right of the place and so many beyond it.
func _look_beside(place: Vector3, dist: float, pitch: float, yaw: float, right_m: float, beyond_m: float) -> void:
	var a := deg_to_rad(yaw)
	_look(place + Vector3(cos(a), 0, -sin(a)) * right_m + Vector3(-sin(a), 0, -cos(a)) * beyond_m, dist, pitch, yaw)


## Reads notices away until the one wanted is the one showing (or there are none).
func _hungry_notice(wanted: String) -> void:
	var hud = main._hud
	var tries := 0
	while hud._announce.visible and tries < 20 and not (wanted in str(hud._announce_title.text)):
		hud._close_announce()
		tries += 1


## What the journal said in a playing that the write-up tells: the pigs killed, what was asked and sent, who ran out
## of food, who died. (From the line the playing began at.)
func _hungry_told(from: int) -> void:
	for i in range(from, journal.size()):
		var l := journal[i]
		var words: Array = ["butchered", "will butcher", "asks for food", "asks to lease", "out of food", "has died", "The last of", "finished their cabin", "leased", "A deal with", "left the valley", "have packed"]
		words.append_array(Array(_arg_value("told", "").replace("_", " ").split(",", false)))  # told=word,word: and lines with these in them
		for word in words:
			if word in l:
				print("    | ", l.left(170))
				break


## Any card of something asked is put away without being answered (it stays asked), so that a picture shows the valley.
func _hungry_cards_away() -> void:
	var hud = main._hud
	hud._request_queue.clear()
	hud._request.visible = false
	hud._request_current = ""


## An hour of the hungry winter. By itself, nothing is answered and nothing sent. Played, each morning the door is
## answered the open-handed way, a pig is killed when the larder is low or a family is nearly out, and food is sent
## to a family that is nearly out (_hungry_play_morning). Notices are read away while the way runs, but for the one
## a picture is wanted of.
func _hungry_hour(play: bool, keep := "") -> void:
	sim.step_hour()
	var hud = main._hud
	if play and sim.clock.hour == 7:
		_hungry_play_morning()
	if str(sim.scenario.get("state", "")) == "running":
		var tries := 0
		while hud._announce.visible and tries < 12 and not (keep != "" and keep in str(hud._announce_title.text)):
			hud._close_announce()
			tries += 1
	sim.set_speed(0)


func _hungry_play_morning() -> void:
	for r in sim.requests.duplicate():
		if str(r["status"]) != "pending":
			continue
		var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
		var pick := str(ids[0])
		for want in ["share", "give", "gift", "lend", "trade", "accept", "yes"]:
			if ids.has(want):
				pick = want
				break
		main._hud._answer_request(str(r["id"]), pick)
	var ex = sim.Exchange
	var ours: float = ex.has(sim, ex.HALES, "food")
	var our_use: float = ex.use_per_day(sim, ex.HALES, "food")
	var hungry: Array = sim.neighbors.filter(func(n): return not n.has("left") and not sim.Settlers.living(n).is_empty() and ex.days_of(sim, str(n["id"]), "food") < 10.0)
	if (sim.clock.month == 12 or sim.clock.month <= 2) and not sim.living_animals("pig").is_empty() and sim.why_not("butcher") == "" \
			and (ours < our_use * 25.0 or (not hungry.is_empty() and ours < our_use * 14.0 + 20.0)) and sim.perform("butcher"):
		print("  ", sim.clock.date_text(), ": a pig to be killed (", roundi(ours), " kg in the larder, ", hungry.size(), " families nearly out)")
	for n in hungry:
		var nid := str(n["id"])
		var kg: float = snappedf(minf(minf(ex.use_per_day(sim, nid, "food") * 20.0, ex.has(sim, ex.HALES, "food") - our_use * 14.0), ex.room(sim, nid, "food")), 1.0)
		if kg >= 5.0 and bool(ex.propose(sim, nid, {"food": kg}, {}).get("ok", false)):
			print("  ", sim.clock.date_text(), ": ", roundi(kg), " kg of food sent to the ", sim.Settlers.plural(n))


func _hungry_to(play: bool, month: int, d: int, hour: int) -> void:
	var guard := 0
	while not (sim.clock.month == month and sim.clock.day == d and sim.clock.hour == hour) and guard < 24 * 400:
		_hungry_hour(play)
		guard += 1


## Begins a way to play as New game does, reads its first notice away, and does what the unattended run does in the
## first week: a garden and a woodshed by the house.
func _way_begin(id: String) -> void:
	sim.new_world(id)
	await _frames(6)
	while main._hud._announce.visible:
		main._hud._close_announce()
	sim.set_speed(0)
	for i in 26:
		_ways_hour()
	var home: Vector3 = main.homestead_position
	sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
	sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
	print("--- ", id, " from ", sim.clock.date_text())


## An hour of a way to play: requests answered the open-handed way, notices read away while the way is running (the
## one that ends it is left up, to be seen).
func _ways_hour() -> void:
	sim.step_hour()
	for r in sim.requests.duplicate():
		if str(r["status"]) != "pending":
			continue
		var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
		var pick := str(ids[0])
		for want in ["share", "give", "gift", "lend", "trade", "accept", "yes"]:
			if ids.has(want):
				pick = want
				break
		main._hud._answer_request(str(r["id"]), pick)
	if str(sim.scenario.get("state", "")) == "running":
		while main._hud._announce.visible:
			main._hud._close_announce()
	sim.set_speed(0)


func _ways_to(month: int, d: int, hour: int) -> void:
	var guard := 0
	while not (sim.clock.month == month and sim.clock.day == d and sim.clock.hour == hour) and guard < 24 * 400:
		_ways_hour()
		guard += 1


# --- Step 63: the meadows below -------------------------------------------------------------------------------

## `-- meadows [answer=common|shares|stake|out] [stake=2] [prefix=meadows] [dry]`: the valley of 1826 played on,
## every other request answered open-handedly. The player's acts: on the first fair morning somebody is sent down
## the creek, and sees the meadows; when the valley is asked whose they are to be, the household gives `answer`;
## where they go to whoever stakes them, it sends somebody to mark `stake` pieces, one a morning. Pictures: the
## card that asks; the card that says how it was settled; (staking) the one sent down and the list with the
## pieces; mowers in the meadows in July; the Land section's account of the summer; the herd on the aftermath in
## September, where they are held in common; and the line on The valley so far. With `dry`, no game is played:
## the Land section's part on the meadows is checked (see _check_meadows) and it ends "0 failed".
func _run_meadows() -> void:
	var prefix := _arg_value("prefix", "meadows")
	var answer := _arg_value("answer", "common")
	var to_stake := _arg_value("stake", "2").to_int()
	var hud = main._hud
	var F = sim.Finding
	var M = sim.Meadows
	if OS.get_cmdline_user_args().has("dry"):
		await _check_meadows()
		return
	# "hard": a game from March 1824 in which the household refuses, or sets hard terms, whenever it is asked
	# anything, to the morning the valley would have been asked (the owner, 24 Dec: "unless the Hales turn out to be
	# authoritarian"). Otherwise the valley of 1826, every request answered open-handedly.
	_meadows_hard = OS.get_cmdline_user_args().has("hard")
	hud.set_panel_collapsed(false, false)
	sim.new_world("" if _meadows_hard else "valley_1826")
	await _frames(6)
	sim.set_speed(0)
	while hud._announce.visible:
		hud._close_announce()
	sim.logged.connect(func(l: String):
		if "meadows" in l or "herd is brought down" in l or "herd came down" in l:
			print("    | ", l.left(260)))
	var mid := Vector3(128.0, 0.0, 128.0)
	var tall := Vector2i(1280, _arg_value("tall", "960").to_int())
	var window0: Vector2i = root.size
	var taller := DisplayServer.screen_get_size().y >= tall.y
	# The player's first act: somebody is sent down the creek, on the first fair morning.
	if _meadows_hard:
		# The first days as the unattended games have them: a garden and a woodshed by the house.
		for i in 26:
			_meadows_hour()
		var home: Vector3 = main.homestead_position
		sim.place_structure("garden_plot", home.x + 14.0, home.z - 6.0, 0.0)
		sim.place_structure("woodshed", home.x + 6.0, home.z - 9.0, 0.0)
		_meadows_next_morning(5)
	else:
		_meadows_to(1826, 10, 2, 5)
	var waited := 0
	while not str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "overcast", "partly_cloudy"] and waited < 14:
		_meadows_next_morning(5)
		waited += 1
	print("the player sends somebody down the creek on ", sim.clock.date_text(), ": ", F.send_look(sim, "down"))
	# On to the morning the valley is asked.
	var guard := 0
	while _meadows_card().is_empty() and guard < 24 * (1700 if _meadows_hard else 700):
		_meadows_hour()
		guard += 1
	var req := _meadows_card()
	if req.is_empty():
		push_error("the valley was never asked about the meadows")
		quit(1)
		return
	print("asked on ", sim.clock.date_text(), " at ", sim.clock.hour, ":00; the meadows: ", F.level(sim, "meadows_below"), "; households: ", sim.Traits.households(sim).size(),
		"; the valley decides: ", str(sim.Traits.rule(sim).get("word", "")), "; the household's answers so far: ", sim.dealings)
	hud.show_request(str(req["id"]))
	_only_section("")
	_look(mid, 620.0, -40.0, 0.0)
	await _settle()
	await _frames(8)
	print("the card: ", hud._request_title.text, " | ", hud._request_text.text.replace("\n", " / "))
	for o in req["options"]:
		print("    [", o["label"], "] ", Units.render(str(o["detail"])))
	await _shot("%s_1_the_valley_is_asked" % prefix)
	hud._answer_request(str(req["id"]), answer)
	await _frames(8)
	_meadows_notice("meadows below")
	await _frames(6)
	print("the card: ", hud._announce_title.text, " | ", hud._announce_text.text.replace("\n", " / "))
	await _shot("%s_2_how_it_was_settled" % prefix)
	while hud._announce.visible:
		hud._close_announce()
	for e in sim.meadows.get("voices", []):
		print("    ", e["name"], ": ", e["voice"], "  (", e["why"], ")")
	# First to stake: the household sends somebody down, a piece a morning.
	if M.holding(sim) == "stake" and to_stake > 0:
		var shot_out := false
		var tries := 0
		while M.pieces_of(sim, M.us(sim)) < to_stake and M.unstaked_m2(sim) > 0.0 and tries < 30:
			tries += 1
			_meadows_next_morning(5)
			print("the player sends somebody to stake a piece on ", sim.clock.date_text(), ": ", M.send_stake(sim))
			guard = 0
			while not M.stake_task(sim).is_empty() and guard < 24 * 4:
				_meadows_hour()
				guard += 1
				var st: Dictionary = M.stake_task(sim)
				if not shot_out and not st.is_empty() and str(st.get("person", "")) != "" and sim.clock.hour == 12:
					shot_out = true
					_only_section("Household")
					await _settle()
					var who: Dictionary = sim.find_person(str(st["person"]))
					print(sim.clock.date_text(), " midday: ", who.get("name", ""), " · ", who.get("activity", ""))
					_look_beside(Vector3(float(st["site"]["x"]), 0.0, float(st["site"]["z"])), 28.0, -12.0, 330.0, 5.0, 0.0)
					await _settle()
					await _shot("%s_3_gone_down_to_stake" % prefix)
		# on until the meadows are all staked, or ten days have gone
		guard = 0
		while M.unstaked_m2(sim) > 0.0 and guard < 24 * 14:
			_meadows_hour()
			guard += 1
		_meadows_next_morning(9)
		_hungry_cards_away()
		print("staked by ", sim.clock.date_text(), ": ", Units.render(M.holders_text(sim)), "; left: ", Units.render(sim.tok("land", M.unstaked_m2(sim))))
		# One of the household's own stakes, from near by, with the others' beyond it.
		for st2 in sim.meadows.get("stakes", []):
			if str(st2.get("party", "")) == M.us(sim) and st2.has("x"):
				_only_section("")
				_look(Vector3(float(st2["x"]), 0.0, float(st2["z"])), 34.0, -14.0, 330.0)
				await _settle()
				await _shot("%s_4b_a_stake_in_the_meadows" % prefix)
				break
		if taller:
			root.size = tall
			await _frames(8)
		await _meadows_panel(mid)
		await _shot("%s_4_who_holds_what" % prefix)
		if taller:
			root.size = window0
			await _frames(8)
	# July: mowers in the meadows, on a fair day.
	_meadows_to(1828, 7, 8, 5)
	var found := false
	var days := 0
	while not found and days < 40:
		_meadows_next_morning(11)
		days += 1
		var there: Array = _meadows_mowers()
		if there.size() >= 2 and str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "partly_cloudy"]:
			found = true
			_only_section("Household")
			await _settle()
			var c := Vector3.ZERO
			for p in there:
				c += p
			c /= float(there.size())
			print(sim.clock.date_text(), " 11:00: ", there.size(), " mowing in the meadows below; the Hales: ", ", ".join(PackedStringArray(sim.household.living().map(func(m): return "%s (%s)" % [Household.first_name(m), str(m.get("activity", ""))]))))
			# Close on the household's own mowers where it has any down there, the families' beyond them.
			var near: Vector3 = c
			for t in sim.tasks:
				if str(t.get("action", "")) == "make_hay" and (t.get("site", {}) as Dictionary).has("meadows") and str(t.get("person", "")) != "":
					near = Vector3(float(t["site"]["x"]), 0.0, float(t["site"]["z"]))
					break
			_look(near, 46.0, -15.0, 330.0)
			await _settle()
			await _shot("%s_5_mowing_in_the_meadows" % prefix)
			_look(Vector3(c.x, 0.0, c.z), 260.0, -30.0, 0.0)
			await _settle()
			await _shot("%s_6_the_meadows_from_above" % prefix)
	if not found:
		print("no fair morning with two mowers in the meadows was found in forty days")
	_hungry_cards_away()
	if taller:
		root.size = tall
		await _frames(8)
	await _meadows_panel(mid)
	await _shot("%s_7_the_summer_s_account" % prefix)
	if taller:
		root.size = window0
		await _frames(8)
	# September: held in common, the herd on the aftermath.
	_meadows_to(1828, 9, 20, 5)
	var down := false
	days = 0
	while not down and days < 24 and M.holding(sim) == "common":
		_meadows_next_morning(12)
		days += 1
		if bool(M.year(sim).get("herd_down", false)) and str(sim.weather.get("type", "clear")) in ["clear", "cloudy", "partly_cloudy"]:
			down = true
			var h: Dictionary = sim.Pasture.herd_at(sim)
			print(sim.clock.date_text(), " midday: the herd is at ", h, "; the meadows' account: ", M.year(sim))
			_only_section("Animals")
			await _settle()
			_look(Vector3(float(h.get("x", 0.0)), 0.0, float(h.get("z", 0.0))), 70.0, -18.0, 330.0)
			await _settle()
			await _shot("%s_8_the_herd_on_the_aftermath" % prefix)
	# The end of October: the year's line, and the page of the valley so far.
	_meadows_to(1828, 11, 2, 9)
	_hungry_cards_away()
	while hud._announce.visible:
		hud._close_announce()
	print("by ", sim.clock.date_text(), ":")
	for line in M.land_lines(sim):
		print("    ", Units.render(str(line)).replace("\n", "\n      "))
	_only_section("")
	_look(mid, 620.0, -40.0, 0.0)
	await _settle()
	hud.open_valley()
	await _frames(14)
	var bar: VScrollBar = hud._valley_scroll.get_v_scroll_bar()
	for sec in sim.Traits.read(sim):
		for l in sec["lines"]:
			if "meadows" in str(l["text"]):
				print("  the valley so far, ", str(sec["title"]), ": [", l["date"], "] ", Units.render(str(l["text"])))
	await _shot("%s_9_the_valley_so_far" % prefix)
	if bar.max_value - bar.page > 2.0:
		hud._valley_scroll.scroll_vertical = mini(int(hud._valley_scroll.scroll_vertical) + maxi(int(bar.page) - 40, 80), int(bar.max_value - bar.page))
		await _frames(8)
		await _shot("%s_10_further_down" % prefix)
	hud.open_valley(false)
	print("hay in the stacks on ", sim.clock.date_text(), ": the Hales ", roundi(float(sim.stock.get("hay", 0.0))), " kg; ",
		", ".join(PackedStringArray(sim.Traits.families(sim).filter(func(n): return not sim.Cattle.herd(n).is_empty()).map(func(n): return "%s %d of %d" % [
			str(n["family_name"]), roundi(float(n["stock"].get("hay", 0.0))), roundi(sim.Cattle.winter_take(sim, n))]))))
	quit()


## The meadows' run plays the household hard (see _run_meadows).
var _meadows_hard := false


## The pending card about the meadows, or {}.
func _meadows_card() -> Dictionary:
	for r in sim.requests:
		if str(r.get("kind", "")) == "meadows_below" and str(r.get("status", "")) == "pending":
			return r
	return {}


## An hour of the meadows' run: every request but the meadows' own is answered the open-handed way at seven, and
## notices are read away.
func _meadows_hour() -> void:
	sim.step_hour()
	var hud = main._hud
	if sim.clock.hour == 7:
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending" or str(r.get("kind", "")) == "meadows_below":
				continue
			var ids: Array = (r["options"] as Array).map(func(o): return str(o["id"]))
			var pick := str(ids[0])
			# (the hard answers are the unattended games' own: soak.gd, HARD_WAYS)
			for want in (["hard", "share", "pass", "neighbors", "each", "home", "abel", "dear", "decline", "refuse", "cut_all", "shut"] if _meadows_hard
					else ["share", "give", "gift", "lend", "trade", "accept", "yes", "up", "shared", "together"]):
				if ids.has(want):
					pick = want
					break
			hud._answer_request(str(r["id"]), pick)
	var tries := 0
	while hud._announce.visible and tries < 12:
		hud._close_announce()
		tries += 1


func _meadows_to(year: int, month: int, day: int, hour: int) -> void:
	var guard := 0
	while not (sim.clock.year == year and sim.clock.month == month and sim.clock.day == day and sim.clock.hour == hour) and guard < 24 * 800:
		_meadows_hour()
		guard += 1


func _meadows_next_morning(hour: int) -> void:
	var guard := 0
	_meadows_hour()
	while sim.clock.hour != hour and guard < 48:
		_meadows_hour()
		guard += 1


## Reads notices away until the one wanted is the one showing (or there are none).
func _meadows_notice(wanted: String) -> void:
	var hud = main._hud
	var tries := 0
	while hud._announce.visible and tries < 20 and not (wanted in str(hud._announce_title.text)):
		hud._close_announce()
		tries += 1


## Where the people mowing in the meadows are, this hour: the household's own and the families'.
func _meadows_mowers() -> Array:
	var out: Array = []
	for t in sim.tasks:
		if str(t.get("action", "")) == "make_hay" and (t.get("site", {}) as Dictionary).has("meadows") and str(t.get("person", "")) != "":
			out.append(Vector3(float(t["site"]["x"]), 0.0, float(t["site"]["z"])))
	for n in sim.neighbors:
		for j in n.get("plan", []):
			if str(j.get("kind", "")) == "hay" and (j.get("site", {}) as Dictionary).has("meadows") and sim.clock.hour >= int(j.get("start", 0)) and sim.clock.hour < int(j.get("start", 0)) + ceili(float(j.get("hours", 0.0))):
				out.append(Vector3(float(j["site"]["x"]), 0.0, float(j["site"]["z"])))
	return out


## The Land section open on the list of the country, scrolled to the meadows' entry, the valley seen from far back.
func _meadows_panel(mid: Vector3) -> void:
	var hud = main._hud
	_only_section("Land")
	await _frames(6)
	hud._fit_pane()
	hud._refresh()
	await _frames(4)
	var scr: ScrollContainer = hud._pane_scroll
	var target: Control = hud._sites_box
	for c in hud._sites_box.get_children():
		if c is Label and ("the meadows below" in (c as Label).text or "The meadows below" in (c as Label).text):
			target = c
			break
	scr.scroll_vertical = maxi(int(target.global_position.y - scr.global_position.y) + scr.scroll_vertical - 8, 0)
	_look(mid, 950.0, -38.0, 0.0)
	await _settle()
	await _frames(6)


## The checks of the Land section's part on the meadows below (step 63): the card that asks, the card that says how
## it was settled, what the list says under each way of holding them, the household's own staking. Ends "0 failed".
func _check_meadows() -> void:
	var hud = main._hud
	var F = sim.Finding
	var M = sim.Meadows
	var fails := [0]
	var ok := func(cond: bool, what: String):
		print("  ", "ok   " if cond else "FAIL ", what)
		if not cond:
			fails[0] += 1
	var texts := func() -> String:
		var out: Array = []
		for c in hud._sites_box.get_children():
			if c is Label:
				out.append((c as Label).text)
		return "\n".join(PackedStringArray(out))
	var buttons := func() -> Dictionary:
		var out := {}
		var stack: Array = hud._sites_box.get_children()
		while not stack.is_empty():
			var c = stack.pop_back()
			if c is Button:
				out[(c as Button).text] = c
			stack.append_array(c.get_children())
		return out
	var begin := func():
		sim.new_world("valley_1826")
		sim.set_speed(0)
		sim.weather_enabled = false
		for r in sim.requests:
			if str(r["status"]) == "pending":
				r["status"] = "lapsed"
		hud._request_queue.clear()
		hud._request.visible = false
		hud._request_current = ""
		F.see(sim, "meadows_below", "Abel", "sent to look over the country", {}, true)
		sim.pasture = {"status": "agreed", "years": [{"year": 1827, "head": 9}], "history": [], "cells": [], "season": {}, "turns": {}}
		sim.clock.from_dict({"year": 1828, "month": 3, "day": 2, "hour": 6, "total_hours": sim.clock.total_hours})
		while hud._announce.visible:
			hud._close_announce()
	print("the Land section's part on the meadows below")
	begin.call()
	await _frames(6)
	hud.set_panel_collapsed(false, false)
	_only_section("Land")
	await _frames(6)
	hud._refresh()
	await _frames(3)
	var t0: String = texts.call()
	ok.call("Seen · the meadows below" in t0 and not "Held in common" in t0 and not "before the valley" in t0 and not (buttons.call() as Dictionary).has("Stake a piece for the household"),
		"seen and not yet asked about: the list says what they are, and nothing of whose")
	M.day_start(sim)
	await _frames(6)
	var req := _meadows_card()
	var opt_buttons: Array = []
	for c in hud._request_options.get_children():
		if c is Button:
			opt_buttons.append((c as Button).text)
	ok.call(not req.is_empty() and hud._request.visible and "The meadows below: whose are they to be?" in hud._request_title.text
		and opt_buttons == ["Hold them in common", "Divide them in shares", "Let them be staked", "Keep out of it"] and not "[[" in hud._request_text.text,
		"the card that asks is up, with the four answers and no unrendered quantity in it")
	var card: Control = hud._request
	var win := Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)), int(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))
	ok.call(card.size.x <= win.x and card.size.y <= win.y - 40, "the card fits the game's window (%d by %d in %d by %d)" % [int(card.size.x), int(card.size.y), win.x, win.y])
	hud._refresh()
	await _frames(3)
	ok.call("Whose they are to be is before the valley now." in str(texts.call()), "while it waits, the list says it is before the valley")
	# staked
	hud._answer_request(str(req["id"]), "stake")
	await _frames(6)
	ok.call(hud._announce.visible and "The meadows below" in hud._announce_title.text and "(" in hud._announce_text.text and not "[[" in hud._announce_text.text,
		"answered, a card says how it was settled and how the households spoke: %s" % hud._announce_title.text)
	while hud._announce.visible:
		hud._close_announce()
	if M.holding(sim) != "stake":
		# (the families did not carry staking in this valley: set it so, to check the staking list)
		sim.meadows["holding"] = "stake"
		sim.meadows["stakes"] = []
	hud._refresh()
	await _frames(3)
	var t1: String = texts.call()
	var b1: Dictionary = buttons.call()
	ok.call("For whoever stakes them, since 2 March 1828" in t1 and "Nobody has staked any yet" in t1 and "How the households spoke" in t1 and b1.has("Stake a piece for the household")
		and not (b1["Stake a piece for the household"] as Button).disabled and not "[[" in t1,
		"first to stake: the list says so, how the households spoke, that nobody holds any yet, and has a button to stake a piece")
	ok.call(hud._sites_box.size.x <= hud._pane_scroll.size.x, "it keeps within the panel's width (%d of %d px)" % [int(hud._sites_box.size.x), int(hud._pane_scroll.size.x)])
	(b1["Stake a piece for the household"] as Button).pressed.emit()
	await _frames(3)
	hud._refresh()
	await _frames(3)
	var b2: Dictionary = buttons.call()
	ok.call(not M.stake_task(sim).is_empty() and b2.has("Call off the staking") and not b2.has("Stake a piece for the household") and "to stake a piece" in str(texts.call()),
		"pressed, the day's marking is on the list and can be called off")
	(b2["Call off the staking"] as Button).pressed.emit()
	await _frames(3)
	hud._refresh()
	await _frames(3)
	ok.call(M.stake_task(sim).is_empty() and (buttons.call() as Dictionary).has("Stake a piece for the household"), "called off, the button is back")
	M.stake(sim, M.us(sim), "Abel", M.spot(sim, sim.hay_home(), M.us(sim)))
	hud._refresh()
	await _frames(3)
	main._sync_site_marks()
	await _frames(2)
	var cv = main._country_view
	ok.call("Staked so far: the Hales" in str(texts.call()) and cv != null and cv._stakes != null and cv._stakes.multimesh.instance_count == 1 and cv._cairns != null and cv._cairns.multimesh.instance_count == 1,
		"a piece staked is on the list, and a stake stands in the meadows where it was marked (beside the cairn of the one who first saw them)")
	var guard := 0
	while M.stake(sim, "household_000003", "Caleb") > 0.0 and guard < 20:
		guard += 1
	hud._refresh()
	await _frames(3)
	ok.call("None is left unstaked." in str(texts.call()) and not (buttons.call() as Dictionary).has("Stake a piece for the household"), "all staked, there is nothing left to press")
	# in common, in July
	begin.call()
	M.day_start(sim)
	await _frames(4)
	hud._answer_request(str(_meadows_card()["id"]), "common")
	await _frames(4)
	while hud._announce.visible:
		hud._close_announce()
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 12, "hour": 9, "total_hours": sim.clock.total_hours})
	M.mow(sim, M.us(sim), 150.0)
	hud._refresh()
	await _frames(3)
	var t3: String = texts.call()
	ok.call("Held in common since 2 March 1828 (settled by the families)" in t3 and "This summer:" in t3 and "Standing for the Hales to mow" in t3 and "of it by the Hales" in t3
		and not (buttons.call() as Dictionary).has("Stake a piece for the household") and not "[[" in t3,
		"held in common, in July: the list gives the summer's account (grown, cut, what stands for the household) and no staking")
	ok.call(hud._sites_box.size.x <= hud._pane_scroll.size.x, "and still keeps within the panel's width (%d of %d px)" % [int(hud._sites_box.size.x), int(hud._pane_scroll.size.x)])
	sim.tasks.clear()
	sim._queue("make_hay", true, {"site": M.site_for(sim, M.us(sim), sim.hay_home())})
	sim._assign_tasks()
	sim._update_activities()
	ok.call(sim.household.living().any(func(m): return str(m.get("activity", "")) == "Mowing in the meadows below"), "one of the household sent to mow there is listed as mowing in the meadows below")
	hud.open_valley()
	await _frames(10)
	var page := ""
	for col in hud._valley_cols:
		page += (col as RichTextLabel).get_parsed_text() + "\n"
	hud.open_valley(false)
	ok.call("The meadows below: the families settled it together" in page and "The meadows below the valley" in page and not "[[" in page,
		"The valley so far has both lines: how it was settled, and the meadows among what is held in common")
	print("%d failed" % fails[0])
	quit(1 if fails[0] > 0 else 0)
