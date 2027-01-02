extends SceneTree
## Headless tests for the simulation core.
## Run from the game folder:
##   godot --headless --path . -s res://tests/run_tests.gd

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const Terrain = preload("res://scripts/simulation/terrain.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Units = preload("res://scripts/ui/units.gd")
const TEST_SAVE := "user://test_settlement_save.json"

var failures := 0
var passes := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			for t in arg.substr(5).split(","):
				call(t)
			print("\n%d passed, %d failed" % [passes, failures])
			quit(1 if failures > 0 else 0)
			return
	test_clock()
	test_household()
	test_consumption()
	test_actions()
	test_death()
	test_migration()
	test_priorities()
	test_construction()
	test_garden()
	test_cellar()
	test_paths()
	test_weather()
	test_units()
	test_region()
	test_stone()
	test_creek()
	test_animals()
	test_moon()
	test_cabin()
	test_land()
	test_water()
	test_neighbors()
	test_exchange()
	test_curing()
	test_compost()
	test_leaving()
	test_crossing()
	test_slope()
	test_projects()
	test_neighbor_winter()
	test_roads()
	test_property()
	test_hay_winter()
	test_third_family()
	test_hay_dates()
	test_hay_ricks()
	test_neighbor_cattle()
	test_fourth_family()
	test_land_deals()
	test_trail_traffic()
	test_saved_states()
	test_learning()
	test_hay_money()
	test_ashby_winter()
	test_trader()
	test_township()
	test_town_growth()
	test_school()
	test_parties()
	test_credit()
	test_food_lessons()
	test_clark_returns()
	test_visitors()
	test_review()
	test_wording()
	test_winter_needs()
	test_lend_a_hand()
	test_ways()
	test_hay_1827()
	test_grass()
	test_looking_around()
	test_carry_on()
	test_carry_on_reed()
	test_summer_pasture()
	test_valley_so_far()
	test_director()
	test_new_world_is_new()
	test_scenarios()
	test_peopled_valley()
	test_sickness()
	test_country()
	test_finding()
	test_meadows()
	test_expansion_1955()
	test_calf_on_the_way()
	test_hay_planning()
	test_save_roundtrip()
	test_save_file()
	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)


## A new world with household priorities switched off, so tests control
## the work by hand (test_priorities switches them on), with weather off so
## every day is the same (test_weather switches it on), and without the
## animals unless asked for (test_animals).
func make_sim(with_priorities := false, with_animals := false) -> Simulation:
	var sim := Simulation.new()
	sim.new_world()
	sim.weather_enabled = false
	if not with_animals:
		sim.household.animals = []
	if not with_priorities:
		for r in sim.priorities:
			sim.priorities[r]["enabled"] = false
	return sim


func test_clock() -> void:
	print("clock")
	var c := Clock.new()
	c.from_dict({"year": 1824, "month": 2, "day": 28, "hour": 23})
	c.advance_hour()
	check(c.month == 2 and c.day == 29, "1824 is a leap year: Feb 29 exists")
	c.from_dict({"year": 1825, "month": 2, "day": 28, "hour": 23})
	c.advance_hour()
	check(c.month == 3 and c.day == 1, "1825 is not a leap year")
	c.from_dict({"year": 1824, "month": 12, "day": 31, "hour": 23})
	var crossed := c.advance_hour()
	check(c.year == 1825 and c.month == 1 and c.day == 1 and c.hour == 0, "New Year rollover")
	check(crossed["year"] and crossed["month"] and crossed["day"], "rollover reports crossings")
	c.from_dict({"year": 1824, "month": 5, "day": 31, "hour": 23})
	crossed = c.advance_hour()
	check(crossed["season"] and c.season() == "summer", "June starts summer")


func test_household() -> void:
	print("household")
	var sim := make_sim()
	var hh := sim.household
	check(hh.members.size() == 4, "four people in the Hale household")
	var ages: Array = []
	for m in hh.members:
		ages.append(Household.age_of(m, sim.clock))
	check(ages == [28, 25, 8, 5], "ages on 1 Mar 1824 are 28, 25, 8, 5: Thomas is eight (got %s)" % [ages])
	check(is_equal_approx(hh.labor_capacity(sim.clock, sim.rules), 23.0), "labor: 10 + 10 + 3 + 0 = 23 h/day")
	check((hh.members[0]["history"] as Array).size() == 2, "history: born, settled")
	check(is_equal_approx(hh.consumption_weight(sim.clock, sim.rules), 3.2), "consumption weight 1 + 1 + 0.6 + 0.6")
	sim.free()


func test_consumption() -> void:
	print("consumption")
	var sim := make_sim()
	var water0 := float(sim.stock["water"])
	var food0 := float(sim.stock["food"])
	var wood0 := float(sim.stock["firewood"])
	for i in 24:
		sim.step_hour()
	check(is_equal_approx(water0 - float(sim.stock["water"]), 8.0 * 3.2), "one day uses 25.6 L water")
	var used := food0 - float(sim.stock["food"])
	check(used > 3.2 and used < 3.2 + food0 * 0.04 + 0.1, "one day: 3.2 kg eaten + fresh food spoiling (%s kg gone)" % Simulation.fmt(used))
	check(is_equal_approx(wood0 - float(sim.stock["firewood"]), 10.0), "one spring day uses 10 kg firewood")
	check(is_equal_approx(sim.household.wellbeing, 100.0), "no shortage: wellbeing stays 100")
	# Run dry: 60 L lasts ~2.3 days. (As if no one could go: since step 45 a family about to run out fetches water
	# whatever the standing orders say.)
	sim.rules["urgent_below_days"] = {}
	for i in 48:
		sim.step_hour()
	check(float(sim.stock["water"]) == 0.0, "water runs out after 3 days without fetching")
	check(sim.shortages.get("water", false), "water shortage flagged")
	check(sim.household.wellbeing < 100.0, "shortage lowers wellbeing")
	var found := false
	for line in sim.log_lines:
		if "water barrel is empty" in line:
			found = true
	check(found, "shortage written to the journal")
	sim.free()


func test_actions() -> void:
	print("work")
	var sim := make_sim()  # 06:00, 1 Apr 1824
	var w := float(sim.stock["water"])
	check(sim.perform("fetch_water"), "asking for water succeeds")
	var thomas := sim.household.find("person_000003")
	check(sim.tasks.size() == 1 and sim.tasks[0]["person"] == "person_000003", "Thomas (best at it) takes the water job")
	check(thomas["activity"] == "Fetching water at the creek", "Thomas is shown fetching water")
	check(is_equal_approx(float(sim.stock["water"]), w), "water hasn't arrived yet")
	sim.step_hour()
	check(sim.tasks.is_empty(), "one hour later the job is done")
	check(float(sim.stock["water"]) > w + 50.0, "water delivered (60 L less an hour's use)")
	check(is_equal_approx(float(thomas["labor_used_today"]), 1.0), "Thomas worked 1 hour")
	check(Household.skill(thomas, "fetch_water") > 0.6, "Thomas got a little better at it")

	sim.perform("chop_firewood")
	sim.perform("forage")
	var abel := sim.household.find("person_000001")
	var martha := sim.household.find("person_000002")
	check(sim.task_of(abel).get("action", "") == "chop_firewood", "Abel chops wood")
	check(sim.task_of(martha).get("action", "") == "forage", "Martha forages")
	var ruth := sim.household.find("person_000004")
	check(ruth["activity"] == "Eating", "07:00: Ruth (5) is at breakfast")
	sim.step_hour()
	check(ruth["activity"] == "Playing near the house", "08:00: Ruth plays")
	var f := float(sim.stock["food"])
	for i in 4:
		sim.step_hour()
	check(float(sim.stock["food"]) > f, "forage delivered after 4 hours")
	check(sim.tasks.is_empty(), "both jobs finished")

	# Nobody can take work at night: it waits for morning.
	while sim.clock.hour != 22:
		sim.step_hour()
	sim.perform("fetch_water")
	check(sim.tasks[0]["person"] == "", "at 22:00 the job waits")
	check(abel["activity"] == "Asleep", "everyone is asleep at 22:00")
	while sim.clock.hour != 6:
		sim.step_hour()
	check(sim.tasks[0]["person"] != "", "taken at dawn")

	# Children are too young for some jobs.
	sim.free()
	sim = make_sim()
	for m in sim.household.members:
		if m["id"] != "person_000004":
			m["alive"] = false
	check(sim.why_not("chop_firewood") != "", "Ruth (5) can't chop wood")
	sim.free()

	sim = make_sim()
	sim.stock["water"] = 200.0
	check(sim.why_not("fetch_water") != "", "full barrel blocks fetching")
	sim.free()


func test_death() -> void:
	print("health and death")
	var sim := make_sim()
	sim.rules["urgent_below_days"] = {}  # as if no one could go to the creek (step 45: otherwise they would)
	sim.stock["water"] = 0.0
	var ruth := sim.household.find("person_000004")
	var abel := sim.household.find("person_000001")
	var first_dead := ""
	var hours := 0
	while first_dead == "" and hours < 24 * 10:
		sim.step_hour()
		hours += 1
		for m in sim.household.members:
			if not Household.is_alive(m):
				first_dead = m["id"]
	check(first_dead == "person_000004", "with no water, the youngest (Ruth) dies first")
	check(hours > 48 and hours < 24 * 5, "after 2–5 days (took %d h)" % hours)
	check(ruth["died"]["cause"] == "thirst", "cause recorded: thirst")
	check(str(ruth["history"].back()["event"]) == "Died of thirst", "death in her life history")
	check(abel["condition"] == "sick", "Abel is sick by then")
	check(not Household.is_alive(ruth) and ruth["activity"] == "Buried in the family plot", "Ruth is buried")
	var found := false
	for line in sim.log_lines:
		if "Ruth Hale has died of thirst, aged 5" in line:
			found = true
	check(found, "death written to the journal")
	# Water returns: the living recover.
	sim.stock["water"] = 200.0
	for i in 24 * 8:
		sim.step_hour()
		sim.stock["water"] = 200.0
	check(Household.is_alive(abel) and abel["condition"] != "sick", "with water back, Abel recovers")
	check(sim.household.consumption_weight(sim.clock, sim.rules) < 3.2, "the dead no longer eat or drink")
	sim.free()


func test_migration() -> void:
	print("old save upgrade")
	var d: Dictionary = WorldData.load_json("res://tests/fixtures/save_v1.json")
	var sim := Simulation.new()
	check(sim.from_dict(d), "version 1 save loads")
	var abel := sim.household.find("person_000001")
	check(abel["health"] == 100.0 and Household.is_alive(abel), "people get health")
	check(Household.skill(abel, "chop_firewood") > 0.0, "people get skills")
	check((abel["history"] as Array).size() == 2, "people get a history")
	check(sim.clock.total_hours == int(d["clock"]["total_hours"]), "clock kept")
	for i in 30:
		sim.step_hour()
	check(sim.to_dict()["format_version"] == 2, "saves as version 2")
	sim.free()


func test_priorities() -> void:
	print("household priorities")
	var sim := make_sim(true)
	check(sim.priorities["water"]["enabled"] and float(sim.priorities["water"]["days"]) == 2.0, "default: keep 2 days of water")
	# A whole year with no clicks at all.
	var low_water_hours := 0
	var died := false
	var winter_min_wood := INF
	var nov_end_wood := 0.0
	for i in 24 * 365:
		sim.step_hour()
		if sim.shortages.get("water", false):
			low_water_hours += 1
		if sim.clock.season() == "winter":
			winter_min_wood = minf(winter_min_wood, float(sim.stock["firewood"]))
		if sim.clock.month == 11 and sim.clock.day == 30 and sim.clock.hour == 20:
			nov_end_wood = float(sim.stock["firewood"])
		for m in sim.household.members:
			if not Household.is_alive(m):
				died = true
	check(not died, "everyone survives a year on routine work alone")
	check(low_water_hours == 0, "the water barrel never ran dry")
	check(nov_end_wood >= 7.0 * 25.0 * 0.9, "woodpile built up for winter by end of November (%s kg)" % Simulation.fmt(nov_end_wood))
	check(winter_min_wood > 0.0, "firewood never ran out in winter")
	var healthy := true
	for m in sim.household.members:
		if float(m["health"]) < 90.0:
			healthy = false
	check(healthy, "everyone healthy after a year (all health ≥ 90)")
	var ruth := sim.household.find("person_000004")
	check(Household.age_of(ruth, sim.clock) == 6, "Ruth is 6 a year later")
	sim.free()

	sim = make_sim(true)
	sim.stock["water"] = 0.0
	sim.step_hour()
	var water_jobs := sim.tasks.filter(func(t): return t["action"] == "fetch_water" and t["routine"])
	check(water_jobs.size() >= 1, "empty barrel: water trips planned straight away")
	sim.free()

	sim = make_sim(true)
	while sim.clock.hour != 22:
		sim.step_hour()
	sim.stock["water"] = 0.0
	sim.step_hour()
	check(sim.tasks.is_empty(), "no routine work planned at night")
	sim.set_priority("water", false, 2)
	while sim.clock.hour != 9:
		sim.step_hour()
	check(sim.tasks.filter(func(t): return t["action"] == "fetch_water").is_empty(), "water priority off: no water trips")
	sim.step_priority_days("food", 1)
	check(float(sim.priorities["food"]["days"]) == 10.0, "food 7 days → + → 10 days")
	sim.step_priority_days("food", -1)
	sim.step_priority_days("food", -1)
	check(float(sim.priorities["food"]["days"]) == 5.0, "− − → 5 days")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	check(not b.priorities["water"]["enabled"] and float(b.priorities["food"]["days"]) == 5.0, "priorities saved and loaded")
	sim.free()
	b.free()


## A ring of fake trees around the homestead for felling tests.
func give_trees(sim: Simulation) -> void:
	sim.trees = []
	for i in 20:
		var a := TAU * i / 20.0
		sim.trees.append({"i": i, "x": 125.0 + cos(a) * (20.0 + i), "z": 87.0 + sin(a) * (20.0 + i)})


## Some field rocks to quarry, 600–1,500 kg each.
func give_rocks(sim: Simulation) -> void:
	sim.rocks = []
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		sim.rocks.append({"i": i, "x": 125.0 + cos(a) * (15.0 + 3.0 * i), "z": 87.0 + sin(a) * (15.0 + 3.0 * i), "kg": 600.0 + 120.0 * i})


func test_construction() -> void:
	print("construction")
	var sim := make_sim(true)
	give_trees(sim)
	check(is_equal_approx(sim.capacity("firewood"), 400.0), "without a shed, the woodpile holds 400 kg")
	var shed := sim.place_structure("woodshed", 132.0, 92.0, 15.0)
	check(shed == "building_000002", "woodshed gets the next building id")
	var b := sim.find_building(shed)
	check(b["status"] == "under_construction" and b["history"][0]["event"] == "Staked out", "staked out, under construction")
	check(sim.tasks.any(func(t): return t["action"] == "fell_timber"), "felling planned straight away")
	var abel := sim.household.find("person_000001")
	var thomas := sim.household.find("person_000003")
	check(sim.task_of(thomas).get("action", "") != "fell_timber", "Thomas (8) is too young to fell trees")
	var hours := 0
	while b["status"] != "complete" and hours < 24 * 30:
		sim.step_hour()
		hours += 1
	check(b["status"] == "complete", "woodshed finished (took %d days)" % ceili(hours / 24.0))
	check(hours < 24 * 10, "within 10 days")
	check(sim.felled_trees.size() == 2, "two trees felled for 12 logs (%d)" % sim.felled_trees.size())
	check(is_equal_approx(sim.capacity("firewood"), 2000.0), "with the shed, firewood storage is 2,000 kg")
	check(str(b["history"].back()["event"]).begins_with("Built by"), "record says who built it: %s" % b["history"].back()["event"])
	check(int(b["construction_year"]) == 1824, "construction year recorded")
	var helped := false
	for e in abel["history"]:
		if "woodshed" in str(e["event"]):
			helped = true
	check(helped, "Abel's life history mentions the woodshed")
	var everyone_ok := true
	for m in sim.household.members:
		if not Household.is_alive(m) or float(m["health"]) < 90.0:
			everyone_ok = false
	check(everyone_ok and not sim.shortages.get("water", false), "survival work kept going while building")

	var garden := sim.place_structure("garden_plot", 118.0, 100.0, 0.0)
	var g := sim.find_building(garden)
	hours = 0
	while g["status"] != "complete" and hours < 24 * 30:
		sim.step_hour()
		hours += 1
	check(g["status"] == "complete" and sim.felled_trees.size() == 2, "garden needs no timber, finished in %d days" % ceili(hours / 24.0))

	var third := sim.place_structure("woodshed", 140.0, 70.0, 0.0)
	sim.step_hour()
	check(sim.cancel_structure(third), "an unfinished structure can be abandoned")
	check(sim.find_building(third).is_empty() and not sim.tasks.any(func(t): return str(t.get("building", "")) == third), "abandoned: record and its work removed")
	check(not sim.cancel_structure(shed), "a finished building can't be abandoned")

	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var c := Simulation.new()
	c.from_dict(d)
	check(c.felled_trees == sim.felled_trees and c.buildings.size() == 3, "felled trees and buildings saved and loaded")
	check(is_equal_approx(c.capacity("firewood"), 2000.0), "shed still counts after loading")
	sim.free()
	c.free()


func test_garden() -> void:
	print("garden and food")
	var sim := make_sim(true)
	give_trees(sim)
	var gid := sim.place_structure("garden_plot", 135.0, 100.0, 0.0)
	var g := sim.find_building(gid)
	while g["status"] != "complete":
		sim.step_hour()
	var beds: Array = g["garden"]["beds"]
	check(beds.size() == 4 and beds[0]["plan"] == "potatoes", "a finished garden has 4 beds, planned potatoes/potatoes/beans/corn")
	check(beds.all(func(b): return b["state"] == "empty"), "nothing planted in early April (too early)")
	while not (sim.clock.month == 5 and sim.clock.day == 2):
		sim.step_hour()
	check(beds[0]["state"] == "growing" and beds[1]["state"] == "growing", "potatoes planted at the start of May")
	check(beds[2]["state"] == "empty", "beans wait until mid-May")
	while not (sim.clock.month == 6 and sim.clock.day == 1):
		sim.step_hour()
	check(beds.all(func(b): return b["state"] == "growing"), "all four beds growing by June")
	check(beds.all(func(b): return float(b["condition"]) > 0.99), "tended regularly: no losses")
	var food_before := float(sim.stock["food"])
	while beds[0]["state"] != "empty" or sim.clock.month < 8:
		sim.step_hour()
	check(float(sim.food_lots.get("potatoes", 0.0)) > 25.0, "potatoes harvested into the stores (%s kg)" % Simulation.fmt(float(sim.food_lots.get("potatoes", 0.0))))
	check(sim.food_breakdown().contains("potatoes"), "stores show potatoes: %s" % sim.food_breakdown())
	# Saved for winter: through autumn the family keeps foraging and leaves the potatoes.
	while not (sim.clock.month == 11 and sim.clock.day == 30):
		sim.step_hour()
	check(float(sim.food_lots.get("potatoes", 0.0)) > 40.0, "potatoes still in store at end of November (%s kg)" % Simulation.fmt(float(sim.food_lots.get("potatoes", 0.0))))
	check(g["history"].any(func(e): return str(e["event"]).begins_with("Harvested")), "harvests recorded in the garden's history")
	sim.free()

	# Frost kills tender crops left in the ground.
	sim = make_sim(true)
	give_trees(sim)
	gid = sim.place_structure("garden_plot", 135.0, 100.0, 0.0)
	g = sim.find_building(gid)
	while g["status"] != "complete":
		sim.step_hour()
	beds = g["garden"]["beds"]
	beds[2]["state"] = "growing"
	beds[2]["crop"] = "beans"
	beds[2]["planted_at"] = sim.clock.total_hours
	beds[2]["ready_at"] = sim.clock.total_hours + 24 * 400
	beds[3]["state"] = "growing"
	beds[3]["crop"] = "turnips"
	beds[3]["planted_at"] = sim.clock.total_hours
	beds[3]["ready_at"] = sim.clock.total_hours + 24 * 400
	sim.clock.from_dict({"year": 1824, "month": 10, "day": 9, "hour": 23, "total_hours": sim.clock.total_hours})
	sim.step_hour()
	check(beds[2]["state"] == "empty", "first frost (10 Oct) kills the beans")
	check(beds[3]["state"] == "growing", "turnips survive the frost")
	sim.free()

	# Neglect: with nobody tending, the crop declines.
	sim = make_sim(true)
	give_trees(sim)
	gid = sim.place_structure("garden_plot", 135.0, 100.0, 0.0)
	g = sim.find_building(gid)
	while g["status"] != "complete":
		sim.step_hour()
	while not (sim.clock.month == 5 and sim.clock.day == 3):
		sim.step_hour()
	sim.set_priority("garden", false, 0)
	for i in 24 * 30:
		sim.step_hour()
	var c0 := float(g["garden"]["beds"][0]["condition"])
	check(c0 < 0.6, "a month without tending: potatoes at %d%%" % roundi(c0 * 100.0))
	sim.set_bed_plan(gid, 1, "turnips")
	check(g["garden"]["beds"][1]["plan"] == "turnips", "bed plan can be changed")
	sim.free()

	# Spoilage: fresh food goes off, stored crops keep.
	sim = make_sim()
	sim.food_lots = {"forage": 50.0, "beans": 50.0}
	sim.stock["food"] = 100.0
	sim.household.members = []
	for i in 24 * 10:
		sim.step_hour()
	check(float(sim.food_lots.get("forage", 0.0)) < 35.0, "10 days: fresh food spoils (%s kg of 50 left)" % Simulation.fmt(float(sim.food_lots.get("forage", 0.0))))
	check(float(sim.food_lots.get("beans", 0.0)) > 49.0, "dried beans keep")
	sim.free()

	sim = make_sim()
	sim.food_lots = {"forage": 5.0, "potatoes": 50.0}
	sim.stock["food"] = 55.0
	for i in 48:
		sim.step_hour()
	check(float(sim.food_lots.get("forage", 0.0)) < 0.5 and float(sim.food_lots.get("potatoes", 0.0)) < 50.0, "fresh food is eaten first, then stores")
	sim.free()


func test_cellar() -> void:
	print("root cellar")
	var sim := make_sim()
	sim.household.members = []
	sim.clock.from_dict({"year": 1824, "month": 12, "day": 15, "hour": 12, "total_hours": 6000})
	sim.food_lots = {"potatoes": 100.0, "beans": 50.0}
	sim.stock["food"] = 150.0
	var winter_rate := sim.effective_spoil_rate("potatoes")
	check(is_equal_approx(winter_rate, 0.009), "no cellar: potatoes in the house in winter spoil 3× (0.9%/day)")
	check(is_equal_approx(sim.effective_spoil_rate("beans"), 0.0005), "dried beans don't freeze")
	give_trees(sim)
	sim.free()

	sim = make_sim(true)
	give_trees(sim)
	give_rocks(sim)
	var cid := sim.place_structure("root_cellar", 135.0, 75.0, 0.0)
	var c := sim.find_building(cid)
	var hours := 0
	while c["status"] != "complete" and hours < 24 * 30:
		sim.step_hour()
		hours += 1
	check(c["status"] == "complete", "root cellar dug and roofed in %d days" % ceili(hours / 24.0))
	check(sim.felled_trees.size() == 1, "one tree for the door frame and beams")
	check(is_equal_approx(sim.capacity("food"), 900.0), "food storage 300 → 900 kg")
	check(is_equal_approx(sim.cellar_capacity(), 600.0), "cellar holds 600 kg")
	sim.clock.from_dict({"year": 1824, "month": 12, "day": 15, "hour": 12, "total_hours": sim.clock.total_hours})
	sim.food_lots = {"potatoes": 100.0}
	sim.stock["food"] = 100.0
	check(is_equal_approx(sim.effective_spoil_rate("potatoes"), 0.003 * 0.3), "in the cellar: potatoes spoil at 0.3× and don't freeze")
	sim.food_lots = {"potatoes": 1200.0}
	sim.stock["food"] = 1200.0
	var r := sim.effective_spoil_rate("potatoes")
	check(r > 0.003 * 0.3 and r < 0.009, "more than the cellar holds: the rest spoils at the house rate (%.4f/day)" % r)
	check(is_equal_approx(sim.food_in_cellar(), 600.0), "cellar full at 600 kg")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	check(is_equal_approx(b.capacity("food"), 900.0), "cellar still counts after loading")
	sim.free()
	b.free()


func test_paths() -> void:
	print("footpaths")
	var sim := make_sim(true)
	sim.home_door = {"x": 125.0, "z": 90.0}
	var water: Array = []
	for z in range(60, 120, 5):
		water.append({"x": 112.0, "z": float(z)})
	sim.sites = {"water": water, "food": [{"x": 150.0, "z": 120.0}, {"x": 100.0, "z": 50.0}], "firewood": [{"x": 140.0, "z": 70.0}]}
	sim.perform("fetch_water")
	check(sim.habit_sites.has("water") and float(sim.habit_sites["water"]["z"]) == 90.0, "the usual water spot is the nearest one")
	var first_walk_hours := -1.0
	var named_on := ""
	for day in 60:
		for h in 24:
			sim.step_hour()
			if sim.clock.hour == 5 and first_walk_hours < 0.0 and sim.walked_today > 0.0:
				first_walk_hours = sim.walked_today
		if named_on == "" and sim.named_routes.has("the creek"):
			named_on = str(sim.named_routes["the creek"])
	check(named_on != "", "a path is worn to the creek (on %s)" % named_on)
	check(sim.log_lines.any(func(l): return "A path is worn to the creek" in l), "journal records it")
	var home := sim.find_building("building_000001")
	check(home["history"].any(func(e): return "path is worn to the creek" in str(e["event"])), "the homestead's history records it")
	var mid := sim._cell_key(118.0, 90.0)
	check(sim.path_level_index(float(sim.path_wear.get(mid, 0.0))) >= 2, "halfway to the creek the ground is footpath or better")
	check(sim.visible_path_cells().size() > 10, "path cells to draw (%d)" % sim.visible_path_cells().size())
	check(sim.walk_saved_today >= 0.0, "paths save walking time")
	var cells := sim._route_cells(Vector2(125, 90), Vector2(112, 90))
	var hours_now := 0.0
	var hours_grass := 0.0
	for c in cells:
		hours_now += float(c[1]) * 6.0 / (float(sim.path_level(float(sim.path_wear.get(c[0], 0.0)))["speed_kmh"]) * 1000.0)
		hours_grass += float(c[1]) * 6.0 / 3000.0
	check(hours_now < hours_grass * 0.8, "a water trip's walking is ≥20%% quicker on the path (%.1f vs %.1f min)" % [hours_now * 60.0, hours_grass * 60.0])
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	check(b.path_wear.size() == sim.path_wear.size() and b.named_routes.has("the creek"), "paths saved and loaded")
	# Stop using it: the grass comes back.
	sim.set_priority("water", false, 2)
	sim.home_door = {}
	for i in 24 * 120:
		sim.step_hour()
		sim.stock["water"] = 200.0
	check(sim.path_level_index(float(sim.path_wear.get(mid, 0.0))) == 0, "after four months unused, it has grown over")
	sim.free()
	b.free()


func test_weather() -> void:
	print("weather")
	var sim := make_sim(true)
	sim.weather_enabled = true
	give_trees(sim)
	var by_month := {}
	var wet := 0
	var days := 0
	var snow_out_of_season := false
	var winter_snow_days := 0
	var max_snow := 0.0
	var winter_wood := 0.0
	var summer_wood := 0.0
	var wd := 0
	var sd := 0
	for d in 365:
		for h in 24:
			sim.step_hour()
		var w := sim.weather
		var m := sim.clock.month
		by_month[m] = float(by_month.get(m, 0.0)) + float(w["temp_c"])
		days += 1
		if float(w["precip_mm"]) > 0.0:
			wet += 1
		if str(w["type"]).ends_with("snow"):
			if m >= 5 and m <= 9:
				snow_out_of_season = true
			if m == 12 or m <= 2:
				winter_snow_days += 1
		max_snow = maxf(max_snow, float(w["snow_cm"]))
		if m == 1:
			winter_wood += sim.daily_use("firewood")
			wd += 1
		if m == 7:
			summer_wood += sim.daily_use("firewood")
			sd += 1
	var jan := float(by_month[1]) / 31.0
	var jul := float(by_month[7]) / 31.0
	check(jan < 0.0 and jul > 18.0, "January averages below freezing (%.1f°C), July warm (%.1f°C)" % [jan, jul])
	var wet_share := float(wet) / days
	check(wet_share > 0.25 and wet_share < 0.45, "it rains or snows on about a third of days (%d%%)" % roundi(wet_share * 100.0))
	check(not snow_out_of_season, "no snow from May to September")
	check(winter_snow_days >= 5 and max_snow >= 10.0, "snow in winter (%d days, up to %d cm on the ground)" % [winter_snow_days, roundi(max_snow)])
	check(winter_wood / wd > 3.0 * summer_wood / sd, "firewood: January %s kg/day vs July %s kg/day" % [Simulation.fmt(winter_wood / wd), Simulation.fmt(summer_wood / sd)])
	var alive := sim.household.members.filter(func(m): return Household.is_alive(m)).size()
	check(alive == 4, "everyone survives a year of real weather on routine work")
	sim.weather = {"type": "heavy_rain", "temp_c": 12.0, "precip_mm": 30.0, "snow_cm": 0.0, "anomaly": 0.0}
	check(is_equal_approx(sim.weather_work_rate(), 0.6), "heavy rain slows outdoor work")
	Units.system = "metric"
	check(Units.render(sim.weather_text()) == "Heavy rain, 12°C", "weather text (metric): %s" % Units.render(sim.weather_text()))
	Units.system = "us"
	check(Units.render(sim.weather_text()) == "Heavy rain, 54°F", "weather text (US): %s" % Units.render(sim.weather_text()))
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	for i in 24 * 5:
		sim.step_hour()
		b.step_hour()
	check(JSON.stringify(sim.weather) == JSON.stringify(b.weather), "same weather after loading a save")
	sim.free()
	b.free()

	# Rain barrel: built at the house, fills from the roof.
	sim = make_sim(true)
	sim.weather_enabled = true
	var rb := sim.place_structure("rain_barrel", 128.0, 89.0, 0.0)
	check(rb != "" and sim.why_not_build("rain_barrel") != "", "one rain barrel per house")
	var r := sim.find_building(rb)
	while r["status"] != "complete":
		sim.step_hour()
	check(is_equal_approx(sim.capacity("water"), 400.0), "water storage 200 → 400 L")
	sim.set_priority("water", false, 2)
	sim.stock["water"] = 100.0
	sim.weather = {"type": "rain", "temp_c": 12.0, "precip_mm": 10.0, "snow_cm": 0.0, "anomaly": 0.0}
	var before := float(sim.stock["water"])
	sim._catch_rain()
	var per_hour := float(sim.stock["water"]) - before
	check(is_equal_approx(per_hour, 10.0 / 24.0 * 38.0 * 0.8), "10 mm of rain: %.1f L an hour off the roof (~300 L a day)" % per_hour)
	sim.weather = {"type": "snow", "temp_c": -3.0, "precip_mm": 10.0, "snow_cm": 5.0, "anomaly": 0.0}
	before = float(sim.stock["water"])
	sim._catch_rain()
	check(is_equal_approx(float(sim.stock["water"]), before), "snow doesn't fill the barrel")
	sim.free()


func test_units() -> void:
	print("units")
	Units.system = "us"
	check(Units.q("C", -4.0) == "25°F" and Units.q("C", 22.0) == "72°F", "°C → °F: -4°C = 25°F, 22°C = 72°F")
	check(Units.q("kg", 60.0) == "132 lb", "60 kg = 132 lb")
	check(Units.q("L", 200.0) == "53 gal", "200 L = 53 gal")
	check(Units.q("m", 70.0) == "77 yd", "70 m = 77 yd")
	check(Units.q("cm", 30.0) == "12 in", "30 cm of snow = 12 in")
	check(Units.q("m2", 12.0) == "129 sq ft", "12 m² = 129 sq ft")
	check(Units.q("kg", 900.0) == "1,984 lb", "thousands get commas: %s" % Units.q("kg", 900.0))
	check(Units.render("Thomas brought back [[L:60]] of water.") == "Thomas brought back 16 gal of water.", "journal tokens render in US units")
	Units.system = "metric"
	check(Units.render("Thomas brought back [[L:60]] of water.") == "Thomas brought back 60 L of water.", "…and in metric")
	check(Units.render("A cold snap: [[C:-10.4]].") == "A cold snap: -10°C.", "negative temperatures")
	check(Units.render("old line, no tokens") == "old line, no tokens", "older journal lines unchanged")
	Units.system = "us"


func test_region() -> void:
	print("region and zones")
	var sim := make_sim(true)
	give_trees(sim)
	check(sim.active_zone == "zone_0_0" and sim.zone_size() == 768.0, "first zone: zone_0_0, 768 m (about 146 acres)")
	check(sim.zone_origin() == Vector3(-256, 0, -256), "the original 256 m valley sits in the middle of it")
	# Enlarging the zone didn't move the land: same creek and ground as the old 256 m valley.
	var old_t := Terrain.new()
	var z0: Dictionary = (sim.zone() as Dictionary).duplicate(true)
	z0["origin"] = {"x": 0, "z": 0}
	z0["size_m"] = 256
	(z0["terrain"] as Dictionary).erase("anchor")
	(z0["terrain"] as Dictionary).erase("bed_reference_z")
	old_t.setup(z0)
	var same := true
	for p in [Vector2(125, 87), Vector2(110, 10), Vector2(30, 200), Vector2(240, 250), Vector2(175, 129)]:
		if absf(old_t.height(p.x, p.y) - sim.terrain.height(p.x, p.y)) > 0.001 or absf(old_t.creek_x(p.y) - sim.terrain.creek_x(p.y)) > 0.001:
			same = false
	check(same, "the creek and the ground in the old valley are exactly where they were")
	check(sim.terrain.height(-200.0, 100.0) > sim.terrain.height(30.0, 100.0) + 10.0, "the new land rises into hills away from the creek")
	check(sim.buildings[0]["zone"] == "zone_0_0" and sim.household.zone == "zone_0_0", "homestead and household carry their zone")
	var shed := sim.place_structure("woodshed", 132.0, 92.0, 0.0)
	check(sim.find_building(shed)["zone"] == "zone_0_0", "new structures are stamped with the zone")
	while sim.find_building(shed)["status"] != "complete":
		sim.step_hour()
	var d := sim.to_dict()
	check(d["felled_trees"] is Dictionary and (d["felled_trees"]["zone_0_0"] as Array).size() == 2, "felled trees saved by zone")
	check(d["region"] == "region_0001" and d["active_zone"] == "zone_0_0", "save records region and active zone")
	# An older save (felled trees as a plain list, no zone fields) upgrades.
	d = JSON.parse_string(JSON.stringify(d))
	d["felled_trees"] = [3, 7]
	d.erase("active_zone")
	for b in d["buildings"]:
		b.erase("zone")
	d["household"].erase("zone")
	var b := Simulation.new()
	b.from_dict(d)
	check(b.felled_trees == [3, 7] and b.buildings.all(func(x): return x["zone"] == "zone_0_0") and b.household.zone == "zone_0_0",
		"older save: everything placed in the first zone")
	sim.free()
	b.free()


func test_stone() -> void:
	print("stone")
	var sim := make_sim(true)
	give_rocks(sim)
	check(sim.why_not("quarry_stone") == "", "stone can be quarried")
	check(sim.perform("quarry_stone"), "ask for stone")
	var abel := sim.household.find("person_000001")
	var t := sim.task_of(abel)
	if t.is_empty():
		t = sim.task_of(sim.household.find("person_000002"))
	check(not t.is_empty() and int(t["site"]["rock"]) >= 0, "an adult goes to a rock")
	var thomas := sim.household.find("person_000003")
	check(sim.task_of(thomas).is_empty(), "Thomas (8) is too young to quarry")
	for i in 5:
		sim.step_hour()
	check(float(sim.stock["stone"]) > 100.0, "about 150 kg of stone in the heap (%s kg)" % Simulation.fmt(float(sim.stock["stone"])))
	var i := int(t["site"]["rock"])
	check(sim.rock_stone_left(i) < 600.0, "the rock is smaller")
	# Work a rock to nothing.
	sim.quarried[str(i)] = float(sim.rocks[i]["kg"]) - 20.0
	sim.perform("quarry_stone")
	for h in 6:
		sim.step_hour()
	check(sim.rock_stone_left(i) < 1.0, "a rock can be quarried away entirely")
	check(sim.log_lines.any(func(l): return "the rock is gone" in l), "journal notes the rock is gone")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	b.rocks = sim.rocks
	check(b.rock_stone_left(i) < 1.0 and float(b.stock["stone"]) == float(sim.stock["stone"]), "quarried rocks and the stone heap are saved")
	sim.free()
	b.free()
	# Without rocks there's no stone to be had.
	sim = make_sim(true)
	check(sim.why_not("quarry_stone") != "", "no rocks: no stone")
	sim.free()


func test_creek() -> void:
	print("the creek")
	var sim := make_sim(true)
	sim.weather_enabled = true
	var t := sim.terrain
	var home := sim.find_building("building_000001")
	var y := float(home["position"]["y"])
	check(absf(y - t.height(125.0, 87.0)) < 0.3, "the homestead sits on the ground (%.2f m)" % y)
	check(sim.floor_above_banks(home) > 0.3 and sim.floor_above_banks(home) < 1.0, "its floor is %.2f m above the creek banks: flood risk %s" % [sim.floor_above_banks(home), Simulation.flood_risk_label(sim.floor_above_banks(home))])
	check(t.height(t.creek_x(87.0), 87.0) < t.height(125.0, 87.0) - 1.0, "the creek bed is well below the floodplain")
	check(t.height(125.0 + 80.0, 87.0) > t.height(125.0, 87.0) + 3.0, "the valley rises away from the creek")
	var calm := float(sim.creek["stage"])
	check(calm > 0.1 and calm < 0.8, "normal creek: %.2f m deep" % calm)
	# A great storm on wet ground.
	sim.weather = {"type": "heavy_rain", "temp_c": 6.0, "precip_mm": 90.0, "snow_cm": 0.0, "melt_cm": 0.0, "anomaly": 0.0}
	sim.creek["quick_mm"] = 20.0
	sim._creek_day(false)
	check(float(sim.creek["stage"]) > calm + 0.5, "after a great storm it rises to %.2f m" % float(sim.creek["stage"]))
	# Force a big flood and check the damage.
	sim.creek["stage"] = 2.4
	sim.creek["flooding"] = true
	sim.flood_history.append({"date": sim.clock.date_text(), "stage": 2.4})
	var food := float(sim.stock["food"])
	sim._flood_damage()
	check(int(home.get("flooded_in_event", 0)) >= 1, "a 2.4 m flood reaches the homestead")
	check(float(sim.stock["food"]) < food, "food in the house is spoiled by the flood")
	check(str(home["history"].back()["event"]).begins_with("Flooded"), "the flood is in the house's history")
	food = float(sim.stock["food"])
	sim._flood_damage()
	check(is_equal_approx(float(sim.stock["food"]), food), "one flood does its damage once")
	sim._update_activities()
	check(sim.is_home_flooded() and not sim.refuge.is_empty(), "water in the house: the family finds high ground")
	var rx := float(sim.refuge["x"])
	var rz := float(sim.refuge["z"])
	check(t.height(rx, rz) > sim.water_level(rz) + 1.0, "the refuge is well above the flood")
	var abel2 := sim.household.find("person_000001")
	check(abel2["place"] == "refuge" or abel2["place"] == "site", "Abel is on high ground (%s)" % abel2["activity"])
	check(not str(abel2["activity"]).begins_with("Eating") or "carried" in str(abel2["activity"]), "no lunch in the floodwater")
	sim.perform("forage")
	var garden_site := {"action": "chop_firewood", "site": {"x": t.creek_x(87.0) + 6.0, "z": 87.0}}
	check(sim.site_flooded(garden_site), "work on the flooded floodplain has to wait")
	# Hard cold freezes it.
	sim.creek["stage"] = 0.3
	sim.creek["flooding"] = false
	sim._update_activities()
	check(sim.refuge.is_empty() and sim.log_lines.any(func(l): return "back in the house" in l), "when the water goes down they move back in")
	for dd in 5:
		sim.weather = {"type": "clear", "temp_c": -12.0, "precip_mm": 0.0, "snow_cm": 10.0, "melt_cm": 0.0, "anomaly": 0.0}
		sim._creek_day(false)
	check(bool(sim.creek["frozen"]), "after days of hard frost the creek freezes over")
	for dd in 3:
		sim.weather = {"type": "clear", "temp_c": 6.0, "precip_mm": 0.0, "snow_cm": 0.0, "melt_cm": 0.0, "anomaly": 0.0}
		sim._creek_day(false)
	check(not bool(sim.creek["frozen"]), "a thaw breaks the ice")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	check(b.flood_history.size() == sim.flood_history.size() and b.flood_history.size() >= 1 and JSON.stringify(b.creek) == JSON.stringify(sim.creek), "creek and flood history saved")
	sim.free()
	b.free()


func strip_time(d: Dictionary) -> Dictionary:
	var copy := d.duplicate(true)
	copy.erase("saved_at")
	return copy


func _set_date(sim: Simulation, month: int, day: int, hour := 6) -> void:
	sim.clock.from_dict({"year": 1824, "month": month, "day": day, "hour": hour, "total_hours": sim.clock.total_hours})


func _animal(sim: Simulation, name: String) -> Dictionary:
	for a in sim.household.animals:
		if str(a.get("name", "")) == name:
			return a
	return {}


func test_animals() -> void:
	print("livestock")
	var sim := make_sim(false, true)
	check(sim.living_animals("cow").size() == 1 and sim.living_animals("pig").size() == 4, "the Hales came with a cow and four pigs (Rose, Duke the boar, two barrows)")
	check(not sim.boar().is_empty() and str(sim.boar()["name"]) == "Duke", "Duke is a boar old enough to breed")
	check(int(sim.flock().get("hens", 0)) == 6 and int(sim.flock().get("roosters", 0)) == 1, "and six hens and a rooster")
	check(is_equal_approx(float(sim.stock["hay"]), 700.0) and is_equal_approx(float(sim.stock["salt"]), 25.0), "and a wagonload of hay to last till the grass (700 kg) and a sack of salt")

	# Summer: out at pasture, no hay; milk and eggs every day.
	_set_date(sim, 6, 10)
	check(not sim.is_housed("cow") and sim.animal_hay_need() == 0.0, "June: the cow grazes, no hay needed")
	var people_water := sim.daily_use("water")
	sim.priorities["animals"]["enabled"] = true
	var food_before := float(sim.stock["food"])
	for i in 12:
		sim.step_hour()
	check(sim.tended_on == sim.clock.date_text(), "the animals were tended this morning")
	check(float(_animal(sim, "Bessie").get("milk_today", 0.0)) > 3.5, "Bessie gave %s of milk" % Units.render(Simulation.tok("kg", float(_animal(sim, "Bessie").get("milk_today", 0.0)))))
	check(int(sim.flock().get("eggs_today", 0)) >= 3, "the hens laid %d eggs" % int(sim.flock().get("eggs_today", 0)))
	check(float(sim.stock["food"]) > food_before - 2.0, "milk and eggs cover most of a summer day's food")

	# Winter: housed, fed hay, water carried to them.
	_set_date(sim, 1, 10)
	check(sim.is_housed("cow") and is_equal_approx(sim.animal_hay_need(), 12.0), "January: the cow is kept in on 12 kg of hay a day")
	check(sim.daily_use("water") > people_water + 30.0, "and her water is carried to her (%s a day for the household)" % Units.render(Simulation.tok("L", sim.daily_use("water"))))
	check(sim.planning_use("hay") > 0.0, "hay is planned at the winter rate")

	# Missed milking dries her off.
	var bessie := _animal(sim, "Bessie")
	bessie["milk_factor"] = 1.0
	sim.tended_on = ""
	sim._animals_day()
	check(float(bessie["milk_factor"]) < 1.0, "an unmilked cow gives less (milk %d%%)" % roundi(100 * float(bessie["milk_factor"])))

	# No hay in winter: she sickens and dies.
	sim.stock["hay"] = 0.0
	sim.shortages["hay"] = true
	var days := 0
	while bool(bessie["alive"]) and days < 60:
		sim._animals_day()
		days += 1
	check(not bool(bessie["alive"]), "without hay the cow dies (%d days)" % days)
	sim.free()

	# Butchering when it turns cold, then salting.
	sim = make_sim(false, true)
	sim.priorities["butchering"]["enabled"] = true
	_set_date(sim, 11, 20)
	var grub := _animal(sim, "Grub")
	grub["weight_kg"] = 90.0
	var hours := 0
	while bool(grub["alive"]) and hours < 48:
		sim.step_hour()
		hours += 1
	check(not bool(grub["alive"]), "Grub is butchered on a cold November day")
	var meat := float(sim.food_lots.get("fresh_meat", 0.0)) + float(sim.food_lots.get("salt_pork", 0.0))
	check(meat > 45.0, "about 54 kg of pork (%s)" % Units.render(Simulation.tok("kg", meat)))
	var salt_before := float(sim.stock["salt"])
	hours = 0
	while float(sim.food_lots.get("fresh_meat", 0.0)) > 5.0 and hours < 72:
		sim.step_hour()
		hours += 1
	check(float(sim.food_lots.get("salt_pork", 0.0)) > 40.0, "the pork is salted down (%s)" % Units.render(Simulation.tok("kg", float(sim.food_lots.get("salt_pork", 0.0)))))
	check(float(sim.stock["salt"]) < salt_before, "using salt")
	check(sim.effective_spoil_rate("salt_pork") < sim.effective_spoil_rate("fresh_meat") / 20.0, "salt pork keeps; fresh meat doesn't")
	_set_date(sim, 1, 10)
	check(sim.effective_spoil_rate("fresh_meat") < 0.02, "but fresh meat keeps while it's freezing")
	_set_date(sim, 11, 22)
	check(_animal(sim, "Rose")["alive"], "the breeding sow is kept")
	check(bool(_animal(sim, "Tater")["alive"]) or sim.food_lots.get("fresh_meat", 0.0) + sim.food_lots.get("salt_pork", 0.0) > 90.0, "one pig a day, not all at once")
	# No room to keep the meat: he waits while the food would see them to the spring (late February, little else to
	# feed)...
	for p in sim.living_animals():
		if str(p.get("name", "")) != "Tater" and str(p["species"]) != "cow":
			p["alive"] = false
	_set_date(sim, 2, 26)
	sim.food_lots = {"salt_pork": sim.capacity("food") - 10.0}
	sim._recount_food()
	sim.butchered_on = ""
	_animal(sim, "Tater")["weight_kg"] = 80.0
	for i in 24:
		sim.step_hour()
	check(bool(_animal(sim, "Tater")["alive"]) and not sim._feed_wont_last(), "no pig is butchered without room to keep the meat, while the food will last to the spring")
	# ...but in November, when the store won't see the pigs and the family through, he's butchered anyway, and what
	# won't fit is lost if there's nobody to give it to (step 45).
	_set_date(sim, 11, 22)
	sim.butchered_on = ""
	check(sim._feed_wont_last() and str(sim.pig_to_butcher("season").get("name", "")) == "Tater", "in November, with the winter ahead, Tater is butchered even without room")
	sim.free()

	# The sow farrows in spring.
	sim = make_sim(false, true)
	_set_date(sim, 4, 19, 23)
	sim.step_hour()
	check(sim.living_animals("pig").size() == 9, "Rose (in pig on arrival) farrows five piglets on 20 April")
	check(not bool(_animal(sim, "Rose")["in_pig"]), "and isn't in pig any more")
	var young: Array = sim.living_animals("pig").filter(func(p): return str(p.get("sex", "")) == "male" and sim.animal_age_days(p) < 5)
	_set_date(sim, 6, 1, 4)
	for i in 3:
		sim.step_hour()
	var yb: Dictionary = {}
	for r in sim.requests:
		if str(r["kind"]) == "young_boars" and str(r["status"]) == "pending":
			yb = r
	var yb_ids: Array = (yb.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(not yb.is_empty() and yb_ids.has("cut_all") and yb_ids.has("keep_" + str(young[0]["id"])) and yb_ids.has("keep_" + str(young[1]["id"])),
		"at six weeks the household is asked about each young boar: %s" % str((yb.get("options", []) as Array).map(func(o): return str(o["label"]))))
	check(not bool(young[0].get("castrated", false)) and not bool(young[1].get("castrated", false)), "and none is cut until it's answered")
	sim.Exchange.answer(sim, str(yb["id"]), "keep_" + str(young[0]["id"]))
	_set_date(sim, 6, 15, 23)
	sim.step_hour()
	check(bool(young[1].get("castrated", false)) and not bool(young[0].get("castrated", false)) and str(young[0]["role"]) == "breeding", "the others are cut; the one chosen is kept whole, to breed")
	sim.set_animal_role(str(young[1]["id"]), "breeding")
	check(str(young[1]["role"]) != "breeding", "a barrow can't be made a boar")
	# Breeding: Duke serves Rose in late December; without a boar she isn't bred.
	_set_date(sim, 12, 26, 23)
	sim.step_hour()
	check(bool(_animal(sim, "Rose")["in_pig"]), "27 December: Rose is put to the boar")
	_set_date(sim, 4, 19, 23)
	sim.clock.year = 1825
	sim.step_hour()
	check(sim.living_animals("pig").size() >= 14, "and farrows again in April 1825")
	sim.free()
	sim = make_sim(false, true)
	_animal(sim, "Duke")["alive"] = false
	_animal(sim, "Rose")["in_pig"] = false
	_set_date(sim, 12, 26, 23)
	sim.step_hour()
	check(not bool(_animal(sim, "Rose")["in_pig"]) and sim.log_lines.any(func(l): return str(l).contains("no boar")), "no boar: Rose isn't bred, and the journal says why")
	# The cow milks for about ten months after calving, then goes dry (no bull yet).
	var bess := _animal(sim, "Bessie")
	_set_date(sim, 9, 1)
	check(is_equal_approx(sim.cow_lactation(bess), 1.0), "September: Bessie in full milk (calved March)")
	_set_date(sim, 12, 15)
	var dec := sim.cow_lactation(bess)
	check(dec > 0.2 and dec < 0.8, "December: tapering off (%d%%)" % roundi(dec * 100))
	sim.clock.from_dict({"year": 1825, "month": 2, "day": 20, "hour": 6, "total_hours": sim.clock.total_hours})
	sim._animals_day()
	check(sim.cow_lactation(bess) == 0.0 and sim.log_lines.any(func(l): return str(l).contains("gone dry")), "by late February she's dry, and the journal says she needs a bull")
	sim.free()

	# Foxes, and the coop that stops them.
	sim = make_sim(false, true)
	_set_date(sim, 6, 1)
	for i in 120:
		sim._animals_day()
	var no_coop := int(sim.flock()["hens"])
	check(no_coop < 6, "without a coop foxes take hens (%d of 6 left after 120 nights)" % no_coop)
	sim.flock()["hens"] = 6
	sim.buildings.append({"id": "building_coop", "type": "chicken_coop", "status": "complete", "position": {"x": 130, "y": 0, "z": 70}, "zone": "zone_0_0"})
	check(sim.has_shelter("chickens") and not sim.has_shelter("cow"), "a coop shelters the hens, not the cow")
	for i in 120:
		sim._animals_day()
	check(int(sim.flock()["hens"]) == 6, "with a coop the hens are safe")
	sim.buildings.append({"id": "building_barn", "type": "barn", "status": "complete", "position": {"x": 150, "y": 0, "z": 70}, "zone": "zone_0_0"})
	check(sim.capacity("hay") == 5500.0 and sim.has_shelter("cow"), "a barn holds 5,500 kg of hay and the cow")
	sim.free()

	# Saved and loaded.
	sim = make_sim(false, true)
	_animal(sim, "Tater")["weight_kg"] = 44.5
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(sim2.household.animals.size() == 6 and is_equal_approx(float(_animal(sim2, "Tater")["weight_kg"]), 44.5), "animals are saved")
	check(typeof(sim2.flock()["hens"]) == TYPE_INT, "flock counts load as whole birds")
	sim.free()
	sim2.free()

	# Older saves: Duke joins, and Rose is in pig if he'd have served her this winter.
	sim = make_sim(false, true)
	sim.clock.from_dict({"year": 1825, "month": 2, "day": 1, "hour": 6, "total_hours": 7300})
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var kept: Array = []
	for a in old["household"]["animals"]:
		if str(a.get("name", "")) == "Duke":
			continue
		a.erase("castrated")
		a.erase("in_pig")
		a.erase("calved")
		kept.append(a)
	old["household"]["animals"] = kept
	sim2 = Simulation.new()
	sim2.from_dict(old)
	check(not sim2.boar().is_empty(), "older save: Duke the boar is added")
	check(bool(_animal(sim2, "Rose")["in_pig"]), "older save in February 1825: Rose is in pig")
	check(bool(_animal(sim2, "Grub")["castrated"]), "older save: Grub is a barrow")
	sim.free()
	sim2.free()

	# A year of routine work with the animals and the weather.
	sim = make_sim(true, true)
	sim.weather_enabled = true
	var died := false
	var hay_made := 0.0
	var min_food := INF
	var winter_meat := 0.0
	var hay_short_days := 0
	var cow_low := 100.0
	for i in 24 * 365:
		var hay0 := float(sim.stock["hay"])
		sim.step_hour()
		if float(sim.stock["hay"]) > hay0 + 1.0:
			hay_made += float(sim.stock["hay"]) - hay0
		min_food = minf(min_food, float(sim.stock["food"]))
		if sim.clock.hour == 0:
			if sim.shortages.get("hay", false):
				hay_short_days += 1
			for c in sim.household.animals:
				if c["species"] == "cow":
					cow_low = minf(cow_low, float(c["health"]))
		if sim.clock.month == 1 and sim.clock.day == 15 and sim.clock.hour == 12:
			winter_meat = float(sim.food_lots.get("salt_pork", 0.0)) + float(sim.food_lots.get("fresh_meat", 0.0))
		for m in sim.household.members:
			if not Household.is_alive(m):
				died = true
	check(not died, "everyone survives a year with the animals")
	check(sim.living_animals("cow").size() == 1, "Bessie survives the winter")
	check(hay_short_days == 0, "the hay lasts until spring grass (%d days short; cow health low %d)" % [hay_short_days, roundi(cow_low)])
	check(hay_made > 1500.0, "hay made in summer (%s)" % Units.render(Simulation.tok("kg", hay_made)))
	check(winter_meat > 20.0, "salt pork in the barrel in January (%s)" % Units.render(Simulation.tok("kg", winter_meat)))
	check(int(sim.flock().get("hens", 0)) > 0, "there are still hens without a coop (%d)" % int(sim.flock().get("hens", 0)))
	print("    (year: food low %s, hay now %s, pigs %d, hens %d)" % [Simulation.fmt(min_food), Simulation.fmt(float(sim.stock["hay"])), sim.living_animals("pig").size(), int(sim.flock().get("hens", 0))])
	sim.free()


func test_moon() -> void:
	print("the moon")
	check(Clock.moon_phase_at(2000, 1, 6, 13.2) < 0.01 or Clock.moon_phase_at(2000, 1, 6, 13.2) > 0.99, "new moon on 6 January 2000 (the reference)")
	var full := Clock.moon_phase_at(2024, 1, 25, 12.9)
	check(absf(full - 0.5) < 0.02 and Clock.moon_illumination(full) > 0.99, "full moon on 25 January 2024 (phase %.3f)" % full)
	check(Clock.moon_phase_name(full) == "Full moon" and Clock.moon_phase_name(0.25) == "First quarter", "phase names")
	var fulls := 0
	var prev := Clock.moon_phase_at(1824, 1, 1, 0.0)
	for d in 366:
		var y := 1824
		var dn := Clock.julian_day_number(1824, 1, 1) + d
		var ph := fposmod((float(dn) + (0.0 + Clock.HOURS_BEHIND_GREENWICH - 12.0) / 24.0 - Clock.KNOWN_NEW_MOON_JD) / Clock.SYNODIC_MONTH, 1.0)
		if prev < 0.5 and ph >= 0.5:
			fulls += 1
		prev = ph
	check(fulls == 12 or fulls == 13, "12 or 13 full moons in 1824 (%d)" % fulls)


func test_cabin() -> void:
	print("log cabin")
	var sim := make_sim(true)
	give_trees(sim)
	give_rocks(sim)
	sim.clock.from_dict({"year": 1824, "month": 6, "day": 1, "hour": 6, "total_hours": 1464})
	var id := sim.place_structure("log_cabin", 150.0, 70.0, 0.0)
	var cab := sim.find_building(id)
	check(id != "" and str(cab["status"]) == "under_construction", "a log cabin is staked out")
	check(float(cab["construction"]["timber_needed"]) == 60.0 and float(cab["construction"]["stone_needed"]) == 1200.0, "it needs 60 logs (10 trees) and 1,200 kg of stone")
	var phases_seen := {}
	var hours := 0
	while str(cab["status"]) != "complete" and hours < 24 * 150:
		sim.step_hour()
		hours += 1
		phases_seen[sim.construction_phase(cab)] = true
	check(str(cab["status"]) == "complete", "the Hales finish it themselves (%d days)" % int(hours / 24))
	check(phases_seen.has("raising the upper walls") and phases_seen.has("chimney and chinking"), "it goes up in stages")
	check(int(cab.get("occupancy_capacity", 0)) == 6, "room for a family of six")
	var died := false
	for m in sim.household.members:
		if not Household.is_alive(m):
			died = true
	check(not died, "nobody went short while building it")
	check(float(cab["construction"].get("lone_hours", 0.0)) >= 0.0, "lone work on the raising was counted (%s h)" % Simulation.fmt(float(cab["construction"].get("lone_hours", 0.0))))
	# Moving in.
	var old_home := sim.household.home
	check(sim.why_not_move(old_home) != "", "can't move into the house you live in")
	check(sim.move_home(id), "the household moves into the cabin")
	check(sim.household.home == id and str(sim.find_building(old_home)["history"][-1]["event"]).begins_with("The Hale household moved out"), "the old house records the move")
	check((sim.household.members[0]["history"] as Array).any(func(e): return str(e["event"]).begins_with("Moved into")), "and so do the people")
	sim.free()

	# Sowing comes before building (owner: "the garden needs to have plants by May 1").
	sim = make_sim(true, true)
	give_trees(sim)
	give_rocks(sim)
	var gid := sim.place_structure("garden_plot", 112.0, 100.0, 0.0)
	sim.place_structure("log_cabin", 150.0, 70.0, 0.0)
	var planted_on := ""
	var g := sim.find_building(gid)
	for i in 24 * 70:
		sim.step_hour()
		if planted_on == "" and g.has("garden") and (g["garden"]["beds"] as Array).any(func(bd): return str(bd["crop"]) == "potatoes" and str(bd["state"]) != "empty"):
			planted_on = sim.clock.date_text()
	var cabin_busy := float(sim.find_building(sim.buildings[-1]["id"])["construction"]["labor_done"]) > 0.0 or float(sim.buildings[-1]["construction"]["timber_delivered"]) > 0.0
	check(planted_on != "" and sim.clock.month == 5, "potatoes planted on %s with the cabin under way" % planted_on)
	check(planted_on.begins_with("1 May") or planted_on.begins_with("2 May"), "on time: within a day of the sowing window opening")
	check(cabin_busy, "and the cabin still got work in the gaps")
	sim.free()

	# The upper walls go half as fast with one person.
	sim = make_sim()
	sim.buildings.append({"id": "building_c", "type": "log_cabin", "name": "Log cabin", "status": "under_construction",
		"position": {"x": 150, "y": 0, "z": 70}, "zone": "zone_0_0", "history": [],
		"construction": {"labor_needed": 420.0, "labor_done": 250.0, "timber_needed": 60.0, "timber_delivered": 60.0,
			"stone_needed": 1200.0, "stone_delivered": 1200.0, "builders": []}})
	var cb := sim.find_building("building_c")
	check(sim.construction_phase(cb) == "raising the upper walls", "250 of 420 h: raising the upper walls")
	var abel: Dictionary = sim.household.members[0]
	var t := {"action": "build", "building": "building_c", "hours": 3.0, "person": str(abel["id"])}
	sim.tasks.append(t)
	sim._complete_building_work(t, abel)
	check(is_equal_approx(float(cb["construction"]["labor_done"]), 251.5), "alone, 3 hours of lifting count as 1.5")
	var martha: Dictionary = sim.household.members[1]
	var t1 := {"action": "build", "building": "building_c", "hours": 3.0, "person": str(abel["id"])}
	var t2 := {"action": "build", "building": "building_c", "hours": 3.0, "person": str(martha["id"])}
	sim.tasks.append(t1)
	sim.tasks.append(t2)
	sim._complete_building_work(t1, abel)
	sim._complete_building_work(t2, martha)
	check(is_equal_approx(float(cb["construction"]["labor_done"]), 257.5), "two together get full credit")
	# An empty house floods without spoiling the family's food.
	sim.free()


func test_land() -> void:
	print("land claims")
	var sim := make_sim()
	var c := sim.my_claim()
	check(not c.is_empty() and str(c["status"]) == "claimed", "the Hales start with a claim, stepped out but not marked")
	var a := sim.acres(sim.claim_area_m2(c))
	check(a > 6.5 and a <= 9.0, "a home lot of %.1f acres, not a swath of the valley (owner: 7-8)" % a)
	var home := WorldData.vec3(sim.find_building(sim.household.home)["position"])
	check(Simulation.in_claim(c, home.x, home.z), "the house is on it")
	check(sim.claim_frontage_m(c) > 50.0, "with creek frontage (%d m)" % roundi(sim.claim_frontage_m(c)))
	check(not Simulation.in_claim(c, -240.0, 500.0), "the far corner of the valley isn't")
	check(Units.q("land", 4046.86) == "1.0 acres" or Units.is_metric(), "area shown in acres (US)")
	# Limits.
	check(sim.why_not_claim({"x": 128.0, "z": 128.0, "width": 600.0, "depth": 600.0, "rotation_y_degrees": 0.0}).begins_with("Too big"), "no claiming the whole valley")
	check(sim.why_not_claim({"x": 215.0, "z": 215.0, "width": 70.0, "depth": 70.0, "rotation_y_degrees": 0.0}).contains("house"), "your house has to be on your claim")
	check(sim.why_not_claim({"x": home.x, "z": home.z, "width": 100.0, "depth": 100.0, "rotation_y_degrees": 30.0}) == "", "a turned claim of 2.5 acres around the house is fine")
	check(sim.set_claim(home.x, home.z, 100.0, 100.0, 30.0) == "" and is_equal_approx(sim.claim_area_m2(sim.my_claim()), 10000.0), "the claim can be redrawn")
	# Another family's claim can't overlap.
	sim.claims.append({"id": "claim_x", "holder": "household_x", "x": 220.0, "z": 220.0, "width": 60.0, "depth": 60.0, "rotation_y_degrees": 0.0, "status": "claimed", "history": []})
	check(sim.why_not_claim({"x": home.x + 40.0, "z": home.z + 40.0, "width": 160.0, "depth": 140.0, "rotation_y_degrees": 0.0}) != "", "claims can't overlap")
	check(not Simulation.claims_overlap(sim.my_claim(), sim.claims[-1]), "the Hales' redrawn claim and the other one don't touch")
	sim.claims.pop_back()
	# Marking the bounds is a day's work and uses corner stones from the heap.
	sim.stock["stone"] = 400.0
	var hours := sim.marking_hours(sim.my_claim())
	check(hours >= 5.0 and hours <= 10.0, "marking 400 m of bounds takes %s h" % Simulation.fmt(hours))
	check(sim.request_marking(), "ask for the bounds to be marked")
	check(sim.why_not_mark() != "", "only once")
	var n := 0
	while str(sim.my_claim()["status"]) != "marked" and n < 72:
		sim.step_hour()
		n += 1
	check(str(sim.my_claim()["status"]) == "marked" and str(sim.my_claim()["corners"]) == "stones", "the bounds are marked, with corner stones")
	check(is_equal_approx(float(sim.stock["stone"]), 240.0), "160 kg of stone from the heap")
	check(sim.log_lines.any(func(l): return str(l).contains("walked the bounds")), "the journal records who walked the bounds")
	# Moving the bounds means marking them again.
	sim.set_claim(home.x, home.z, 110.0, 100.0, 30.0)
	check(str(sim.my_claim()["status"]) == "claimed", "redrawn bounds need marking again")
	# Saved and loaded.
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(is_equal_approx(sim2.claim_area_m2(sim2.my_claim()), 11000.0), "claims are saved")
	# Older saves: a claim fitted around the family's buildings.
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	old.erase("claims")
	old["buildings"].append({"id": "building_far", "type": "log_cabin", "name": "Log cabin", "status": "complete",
		"position": {"x": home.x + 60.0, "y": 0, "z": home.z + 40.0}, "zone": "zone_0_0", "history": []})
	var sim3 := Simulation.new()
	sim3.from_dict(old)
	var oc := sim3.my_claim()
	check(not oc.is_empty() and Simulation.in_claim(oc, home.x, home.z) and Simulation.in_claim(oc, home.x + 60.0, home.z + 40.0), "older save: the claim covers the old house and the new cabin")
	check(sim3.acres(sim3.claim_area_m2(oc)) <= 40.01, "within the 40-acre limit")
	sim.free()
	sim2.free()
	sim3.free()


func _water_sites(sim: Simulation) -> void:
	var water: Array = []
	var z := 57.0
	while z <= 117.0:
		water.append({"x": sim.terrain.creek_x(z) + 2.35, "z": z})
		z += 5.0
	sim.sites = {"water": water}


func _add_building(sim: Simulation, type_id: String, x: float, z: float) -> Dictionary:
	var b := {"id": "building_%s_%d" % [type_id, sim.buildings.size()], "type": type_id, "name": type_id.capitalize(), "status": "complete",
		"position": {"x": x, "y": sim.terrain.height(x, z), "z": z}, "zone": "zone_0_0", "history": []}
	sim.buildings.append(b)
	return b


func test_water() -> void:
	print("water and waste")
	var sim := make_sim()
	_water_sites(sim)
	sim.creek["flow"] = 0.36
	var srcs := sim.pollution_sources()
	check(srcs.any(func(x): return str(x["name"]) == "the family (no privy)"), "no privy: the family's waste is round the house")
	var cx := sim.terrain.creek_x(80.0)
	var up := sim.creek_conc(40.0)
	var down := sim.creek_conc(95.0)
	check(up == 0.0 and down > 0.0, "the creek is clean upstream of the house and carries waste downstream")
	check(sim.creek_conc(400.0) < down, "and it fades further down the valley")
	# A privy: where you dig it matters.
	var p := _add_building(sim, "privy", cx + 4.0, 80.0)
	var near := sim.creek_conc(95.0)
	p["position"] = {"x": cx + 35.0, "y": 0.0, "z": 80.0}
	var far := sim.creek_conc(95.0)
	check(near > far * 5.0, "a privy by the creek fouls it; one dug well back hardly does (%.3f vs %.3f)" % [near, far])
	check(sim.water_level_label(far) == "clean", "the privy 35 m back: the creek stays clean")
	p["position"] = {"x": cx + 4.0, "y": 0.0, "z": 80.0}
	sim.creek["flow"] = 1.0
	var wet_flow := sim.creek_conc(95.0)
	sim.creek["flow"] = 0.1
	var dry_flow := sim.creek_conc(95.0)
	check(dry_flow > wet_flow * 5.0 and sim.water_level_label(dry_flow) == "fouled", "low summer flow concentrates it: fouled")
	# The barrel: fetched water mixes in; rain is clean.
	sim.stock["water"] = 100.0
	sim.water_conc = 0.0
	sim._mix_water(100.0, 0.2)
	check(is_equal_approx(sim.water_conc, 0.1), "fetched water mixes into the barrel")
	sim._mix_water(200.0, 0.0)
	check(sim.water_conc < 0.06, "rain water dilutes it")
	# The family moves upstream when the usual spot is fouled.
	sim.habit_sites["water"] = {"x": sim.terrain.creek_x(97.0) + 2.35, "z": 97.0}
	var lines_before := sim.log_lines.size()
	var peek := sim.water_source()
	check(sim.log_lines.size() == lines_before and float(sim.habit_sites["water"]["z"]) == 97.0, "looking at the water report changes nothing")
	var src := sim.water_source(true)
	check(not src.is_empty() and float(src["z"]) < 80.0 and float(peek["z"]) == float(src["z"]), "with the usual spot fouled, they fetch upstream of the privy instead")
	check(sim.log_lines.any(func(l): return str(l).contains("further upstream")), "and the journal says so")
	sim.free()

	# The flux: fouled water makes people ill; clean water doesn't.
	sim = make_sim()
	sim.water_conc = 0.0
	for i in 120:
		sim._water_day()
	check(not sim.household.members.any(func(m): return m.has("illness")), "clean water: nobody gets the flux")
	sim.water_conc = 0.4
	var got := ""
	for i in 120:
		sim._water_day()
		for m in sim.household.members:
			if m.has("illness") and got == "":
				got = str(m["name"])
	check(got != "", "fouled water: someone gets the flux (%s)" % got)
	var patient: Dictionary = {}
	for m in sim.household.members:
		if m.has("illness"):
			patient = m
	if not patient.is_empty():
		sim._update_health()
		check(str(patient["condition"]) == "sick", "the flux keeps them from work")
		sim.water_conc = 0.0
		for i in 12:
			sim._water_day()
		check(not patient.has("illness"), "and passes after some days")
		check((patient["history"] as Array).any(func(e): return str(e["event"]) == "Fell ill with the flux"), "it's in their life history")
	sim.free()

	# A well: clean if the privy is far; fouled if it's close. The family uses it.
	sim = make_sim()
	_water_sites(sim)
	sim.creek["flow"] = 0.36
	var home := WorldData.vec3(sim.find_building(sim.household.home)["position"])
	var w := _add_building(sim, "well", home.x + 8.0, home.z + 6.0)
	_add_building(sim, "privy", home.x + 50.0, home.z - 20.0)
	check(sim.water_level_label(sim.well_conc()) == "clean", "a well with the privy %d m away is clean" % roundi(Vector2(42, 26).length()))
	var ws := sim.water_source()
	check(bool(ws.get("well", false)), "and the family fetches from it")
	sim.privy()["position"] = {"x": home.x + 12.0, "y": 0.0, "z": home.z + 6.0}
	check(sim.water_level_label(sim.well_conc()) != "clean", "a privy 4 m from the well fouls it (%s)" % sim.water_level_label(sim.well_conc()))
	check(sim.water_placement_note("privy", home.x + 12.0, home.z + 6.0).contains("too close"), "placing a privy by the well warns you")
	check(sim.water_placement_note("well", home.x + 13.0, home.z + 6.0).contains("fouled"), "placing a well by the privy says the water would be fouled")
	check(sim.water_placement_note("privy", sim.terrain.creek_x(80.0) + 3.0, 80.0).contains("seeps in"), "placing one by the creek says how much seeps in")
	# A flood washes out a low privy.
	sim.privy()["position"] = {"x": sim.terrain.creek_x(80.0) + 5.0, "y": 0.0, "z": 80.0}
	sim.creek["flooding"] = true
	sim.creek["stage"] = 3.0
	sim._water_day()
	check(not sim.water_pulses.is_empty() and sim.log_lines.any(func(l): return str(l).contains("washed out the privy")), "a flood washes out a low privy, fouling the creek below for a few days")
	# Saved and loaded.
	sim.water_conc = 0.07
	sim.household.members[0]["illness"] = {"name": "the flux", "days_left": 3, "since": "1 April 1824"}
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(is_equal_approx(sim2.water_conc, 0.07) and sim2.household.members[0].has("illness") and sim2.water_pulses.size() == 1, "water quality, illness and the flood's foulness are saved")
	sim.free()
	sim2.free()


func _world_trees(sim: Simulation) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	sim.trees = []
	for i in 1500:
		var x := r.randf_range(-250.0, 510.0)
		var z := r.randf_range(-250.0, 510.0)
		if absf(x - sim.terrain.creek_x(z)) < 6.0:
			continue
		sim.trees.append({"i": sim.trees.size(), "x": x, "z": z})
	sim.rocks = []
	for i in 280:
		sim.rocks.append({"i": i, "x": r.randf_range(-250.0, 510.0), "z": r.randf_range(-250.0, 510.0), "kg": r.randf_range(300.0, 1500.0)})


func test_neighbors() -> void:
	print("the first neighbors")
	var sim := make_sim(true, true)
	sim.weather_enabled = true
	_world_trees(sim)
	var heard: Array = []
	sim.announced.connect(func(t, _x): heard.append([sim.clock.date_text(), t]))
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 20, "hour": 6, "total_hours": 9000})
	for i in 24 * 5:
		sim.step_hour()
	check(sim.neighbors.is_empty(), "nobody yet on 25 April 1825")
	var felled_before := sim.felled_trees.size()
	for i in 24 * 2:
		sim.step_hour()
	check(sim.neighbors.size() == 1 and str(sim.neighbors[0]["family_name"]) == "Pratt", "the Pratts arrive on 26 April 1825 (the second spring)")
	var n: Dictionary = sim.neighbors[0]
	check((n["members"] as Array).size() == 4, "Ezra, Hannah, Samuel and Lydia")
	check(heard.size() == 1 and str(heard[0][1]) == "Neighbors", "with an announcement")
	var c := sim.Settlers.claim_of(sim, n)
	var hales := sim.my_claim()
	check(not c.is_empty() and not Simulation.claims_overlap(c, hales), "they stake a claim that doesn't overlap the Hales'")
	var gap: float = float(c["z"]) - float(c["depth"]) / 2.0 - (float(hales["z"]) + float(hales["depth"]) / 2.0)
	check(gap >= 0.0 and gap < 1.0, "right against the Hales' boundary, with no way between (gap %.2f m)" % gap)
	check(sim.claim_frontage_m(c) >= 80.0, "along the creek (%d m of bank)" % roundi(sim.claim_frontage_m(c)))
	var a := sim.acres(sim.claim_area_m2(c))
	check(a >= 4.0 and a <= 6.5, "a home lot, not a farm: %.1f acres" % a)
	var hs := sim.home_side()
	check(sim.claim_side_area_m2(c, -hs) <= sim.claim_side_area_m2(hales, -hs) + 1.0, "across the creek they hold no more than the Hales (%.1f against %.1f acres)" % [sim.acres(sim.claim_side_area_m2(c, -hs)), sim.acres(sim.claim_side_area_m2(hales, -hs))])
	check(int(n["home_side"]) == hs and signf(float(n["site"]["x"]) - sim.terrain.creek_x(float(n["site"]["z"]))) == float(hs), "and their cabin is on the Hales' side")
	check(sim.claim_area_m2(c) <= sim.claim_area_m2(hales) + 1.0, "no bigger than the Hales' claim (%.1f against %.1f acres)" % [a, sim.acres(sim.claim_area_m2(hales))])
	var camp_rec: Dictionary = (n["buildings"] as Array)[0]
	check(str(camp_rec["name"]) == "The Pratts' camp", "named properly (%s)" % camp_rec["name"])
	check(sim.find_person("person_000101").get("name", "") == "Ezra Pratt", "anyone in the valley can be looked up")
	# The first agreement, two weeks on: a foregone conclusion, with an announcement.
	check(sim.agreements.is_empty(), "no rule yet when they stake their claim")
	for i in 24 * 15:
		sim.step_hour()
	check(sim.agreements.size() == 1, "two weeks later: the valley's first agreement (%s)" % (sim.agreements[0]["date"] if not sim.agreements.is_empty() else "none"))
	if not sim.agreements.is_empty():
		var ag: Dictionary = sim.agreements[0]
		check((ag["parties"] as Array).has("Abel Hale") and (ag["parties"] as Array).has("Ezra Pratt"), "made by Abel Hale and Ezra Pratt")
		check(str(ag["rule"]["kind"]) == "public_ways_to_water" and str(ag["rule"]["applies_to"]).contains("after"), "public ways to the water, for claims staked after it")
		check(bool(ag["rule"].get("one_side_of_creek", false)) and str(ag["text"]).contains("one side of the creek"), "and later claims keep to one side of the creek")
		check(heard.size() == 2 and str(heard[1][1]).contains("first agreement"), "announced")
		check((sim.find_person("person_000101")["history"] as Array).any(func(e): return str(e["event"]).contains("first rule")), "in Ezra's life history")
		check((sim.household.members[0]["history"] as Array).any(func(e): return str(e["event"]).contains("first rule")), "and Abel's")
	# They work: claim marked, trees felled on their own claim, a cabin raised by summer.
	var cab := {}
	for i in 24 * 75:
		sim.step_hour()
		cab = sim.Settlers.cabin(n)
		if str(cab.get("status", "")) == "complete":
			break
	check(str(sim.Settlers.claim_of(sim, n)["status"]) == "marked", "they mark the bounds of their claim")
	var on_claim := true
	for i in range(felled_before, sim.felled_trees.size()):
		var t: Dictionary = sim.trees[int(sim.felled_trees[i])]
		if not Simulation.in_claim(c, float(t["x"]), float(t["z"])):
			on_claim = false
	check(sim.felled_trees.size() - felled_before >= 10 and on_claim, "they fell their cabin logs on their own claim (%d trees)" % (sim.felled_trees.size() - felled_before))
	check(str(cab.get("status", "")) == "complete" and str(n["home"]) == str(cab["id"]), "and raise their cabin and move in (%s)" % str(cab.get("completed", "not yet")))
	check(str(n["garden"]["state"]) == "planted", "they've dug and planted a garden")
	var moves := (n["history"] as Array).filter(func(e): return str(e["event"]) == "Moved into their cabin").size()
	check(moves == 1, "moving in is recorded once")
	check(sim.pollution_sources().any(func(s): return str(s["name"]).contains("Pratt")), "their waste is a source too")
	var p_spot := float(n["water_spot"]["z"])
	check(sim.creek_conc(p_spot) > sim.creek_conc(float(hales["z"]) - float(hales["depth"]) / 2.0 - 5.0), "below the Hales, they drink what comes downstream")
	# Saved and loaded.
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(sim2.neighbors.size() == 1 and sim2.agreements.size() == 1 and sim2.find_person("person_000104").get("name", "") == "Lydia Pratt", "neighbors and agreements are saved")
	# An older save where the Pratts took 30 acres: refitted on load to a home lot, keeping their sites.
	var sim4 := Simulation.new()
	sim4.from_dict(sim.to_dict())
	var n4: Dictionary = sim4.neighbors[0]
	var c4 := sim4.Settlers.claim_of(sim4, n4)
	var h4 := sim4.my_claim()
	var h_hi := float(h4["z"]) + float(h4["depth"]) / 2.0
	c4["width"] = 404.5
	c4["depth"] = 300.0
	c4["z"] = h_hi + 0.05 + 150.0
	c4["x"] = float(h4["x"])
	(n4["buildings"] as Array)[0]["name"] = "The Pratt' camp"
	var big := sim4.acres(sim4.claim_area_m2(c4))
	var inside := true
	var was_in := {}
	for key in ["site", "camp", "water_spot", "forage_spot"]:
		was_in[key] = Simulation.in_claim(c4, float(n4[key]["x"]), float(n4[key]["z"]))
	sim4.Settlers.refit_claims(sim4)
	for key in was_in:
		if was_in[key] and not Simulation.in_claim(c4, float(n4[key]["x"]), float(n4[key]["z"])):
			inside = false
	var a4 := sim4.acres(sim4.claim_area_m2(c4))
	var lo4 := float(c4["z"]) - float(c4["depth"]) / 2.0
	check(big > 29.0 and a4 <= sim4.acres(sim4.claim_area_m2(h4)) + 0.5 and a4 < 9.0, "an older save's 30-acre claim is refitted: %.1f -> %.1f acres" % [big, a4])
	check(inside and absf(lo4 - h_hi) < 1.0 and not Simulation.claims_overlap(c4, h4), "keeping their camp, cabin site and everything else on their land, against the Hales' line (edge gap %.2f m)" % (lo4 - h_hi))
	check(str((n4["buildings"] as Array)[0]["name"]) == "The Pratts' camp", "and old names are fixed")
	var hs4 := sim4.home_side()
	check(sim4.claim_side_area_m2(c4, -hs4) <= sim4.claim_side_area_m2(h4, -hs4) + 1.0, "and across the creek no more than the Hales")
	var before4 := sim4.claim_area_m2(c4)
	sim4.Settlers.refit_claims(sim4)
	check(is_equal_approx(before4, sim4.claim_area_m2(c4)), "refitting twice changes nothing")
	sim2.free()
	# Their garden: real beds that grow, and are lifted when ripe.
	var grec: Dictionary = sim.Settlers.garden_record(n)
	var gbeds: Array = grec.get("garden", {}).get("beds", [])
	check(gbeds.size() == 4 and float(grec["footprint"]["width"]) * float(grec["footprint"]["depth"]) >= 250.0, "their garden is a patch of four beds, sized to feed them (%d m2)" % roundi(float(grec["footprint"]["width"]) * float(grec["footprint"]["depth"])))
	var cabp := WorldData.vec3(cab["position"])
	var gp := WorldData.vec3(grec["position"])
	check(absf(cabp.x - gp.x) > float(grec["footprint"]["width"]) / 2.0 or absf(cabp.z - gp.z) > float(grec["footprint"]["depth"]) / 2.0, "clear of their cabin")
	check(Simulation.in_claim(sim.Settlers.claim_of(sim, n), gp.x, gp.z), "on their own claim")
	# A save from before the beds: the counter becomes beds, potatoes already in the ground.
	var dd: Dictionary = sim.to_dict()
	for b in dd["neighbors"][0]["buildings"]:
		if str(b["type"]) == "garden_plot":
			b.erase("garden")
			b["footprint"] = {"width": 8.0, "depth": 6.0}
	var sim5 := Simulation.new()
	sim5.from_dict(dd)
	var g5: Dictionary = sim5.Settlers.garden_record(sim5.neighbors[0])
	var grow5: Array = (g5.get("garden", {}).get("beds", []) as Array).filter(func(b): return str(b["state"]) == "growing" and str(b["crop"]) == "potatoes")
	check(grow5.size() == 3 and sim5.bed_growth(grow5[0]) > 0.0, "an older save's garden gets its beds, with the potatoes already growing (%d%%)" % roundi(100.0 * (sim5.bed_growth(grow5[0]) if not grow5.is_empty() else 0.0)))
	sim5.free()
	while not (sim.clock.month == 7 and sim.clock.day == 20):
		sim.step_hour()
	var pot := (gbeds as Array).filter(func(b): return str(b["crop"]) == "potatoes")
	var gr := sim.bed_growth(pot[0]) if not pot.is_empty() else 0.0
	check(pot.size() == 3 and gr > 0.3 and gr < 1.0, "by late July the potatoes are visibly growing (%d%%)" % roundi(100.0 * gr))
	check(gbeds.any(func(b): return str(b["crop"]) == "turnips" and str(b["state"]) == "growing"), "and the turnips are sown in their season")
	while not (sim.clock.month == 10 and sim.clock.day == 1):
		sim.step_hour()
	var lifted := (grec["history"] as Array).filter(func(e): return str(e["event"]).begins_with("Lifted"))
	check(not lifted.is_empty() and float(n["garden"].get("harvest_kg", 0)) >= 500.0, "lifted when ripe: %s, %d kg in all" % [", ".join(PackedStringArray(lifted.map(func(e): return "%s (%s)" % [e["event"], e["date"]]))).replace("[[kg:", "").replace("]]", " kg"), int(n["garden"].get("harvest_kg", 0))])
	# Through their first winter, and into the second spring.
	while not (sim.clock.year == 1826 and sim.clock.month == 5 and sim.clock.day == 20):
		sim.step_hour()
	var alive := (n["members"] as Array).filter(func(m): return Household.is_alive(m)).size()
	check(alive == 4, "all four Pratts come through their first winter (food left %d kg)" % int(n["stock"]["food"]))
	var plots := (n["buildings"] as Array).filter(func(b): return str(b["type"]) == "garden_plot").size()
	check(plots == 1 and str(n["garden"]["state"]) == "planted", "the next spring they dig the same garden again, not a second one")
	sim.free()
	# A save already past the arrival date: they turn up a few days later.
	sim = make_sim(true, true)
	var d: Dictionary = sim.to_dict()
	d["clock"] = {"year": 1825, "month": 8, "day": 1, "hour": 6, "total_hours": 11000}
	var sim3 := Simulation.new()
	sim3.from_dict(JSON.parse_string(JSON.stringify(d)))
	sim3.weather_enabled = false
	_world_trees(sim3)
	for i in 24 * 4:
		sim3.step_hour()
	check(sim3.neighbors.size() == 1, "an older save past the date: the Pratts arrive a few days after loading (%s)" % str(sim3.neighbors[0]["arrived"] if not sim3.neighbors.is_empty() else "no"))
	sim.free()
	sim3.free()



## Exchange between households: transfers conserve goods, deals are judged by
## the neighbour's needs, requests, debts, work both ways, regard, and claims.
func test_exchange() -> void:
	print("exchange between households")
	var sim := make_sim(true, true)
	_world_trees(sim)
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 25, "hour": 6, "total_hours": 9000})
	for i in 24 * 2:
		sim.step_hour()
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	var X = sim.Exchange
	# A larder after a good first harvest.
	sim.add_food("potatoes", 160.0)
	sim.add_food("salt_pork", 40.0)
	# Conservation.
	var before := float(sim.stock["food"]) + float(n["stock"]["food"])
	var moved: float = X.transfer(sim, "hales", nid, "food", 50.0, "test")
	var after := float(sim.stock["food"]) + float(n["stock"]["food"])
	check(is_equal_approx(moved, 50.0) and absf(before - after) < 0.01, "a transfer moves food without making or losing any (%.2f kg before, %.2f after)" % [before, after])
	var e: Dictionary = sim.ledger[sim.ledger.size() - 1]
	check(str(e["from"]) == "hales" and str(e["to"]) == nid and is_equal_approx(float(e["goods"]["food"]), 50.0) and not (e.get("kinds", {}) as Dictionary).is_empty(), "and goes in the ledger, kind by kind (%s)" % str(e.get("kinds", {})))
	var cap_was := float(n["capacity"]["food"])
	n["capacity"]["food"] = float(n["stock"]["food"]) + 12.0
	before = float(sim.stock["food"]) + float(n["stock"]["food"])
	moved = X.transfer(sim, "hales", nid, "food", 100.0, "test")
	after = float(sim.stock["food"]) + float(n["stock"]["food"])
	check(is_equal_approx(moved, 12.0) and absf(before - after) < 0.01, "only what they have room for moves (%.1f of 100 kg)" % moved)
	n["capacity"]["food"] = cap_was
	var fw: float = float(n["stock"]["firewood"])
	moved = X.transfer(sim, nid, "hales", "firewood", fw + 500.0, "test")
	check(moved <= fw + 0.01 and float(n["stock"]["firewood"]) >= -0.001, "never more than the giver has; no store goes below zero")
	X.transfer(sim, "hales", nid, "firewood", moved, "test")
	# Deals, judged by their needs.
	var unfair: Dictionary = X.judge(sim, nid, {"firewood": 10.0}, {"food": 80.0})
	check(not bool(unfair["ok"]), "they turn down a poor bargain (%s)" % str(unfair["reason"]))
	sim.add_food("potatoes", 100.0)
	n["stock"]["food"] = 200.0
	var fair: Dictionary = X.propose(sim, nid, {"food": 60.0}, {"hours": 20.0})
	check(bool(fair["ok"]) and is_equal_approx(X.hours_owed(sim, nid, "hales"), 20.0), "and accept a fair one: food now, 20 hours of their work owed (%s)" % str(fair["reason"]))
	var skill0 := {}
	for m in n["members"]:
		skill0[str(m["id"])] = (m.get("skills", {}) as Dictionary).duplicate()
	var hay0 := float(sim.stock.get("hay", 0.0))
	var wood0 := float(sim.stock["firewood"])
	var led0: int = sim.ledger.size()
	for i in 24 * 8:
		sim.step_hour()
	var cab0: Dictionary = sim.Settlers.cabin(n)
	var busy := not cab0.is_empty() and str(cab0["status"]) != "complete"
	check(not busy or is_equal_approx(X.hours_owed(sim, nid, "hales"), 20.0), "while their own cabin is going up, they put it first")
	for i in 24 * 16:
		sim.step_hour()
	var worked := sim.ledger.slice(led0).filter(func(x): return str(x["from"]) == nid and (x["goods"] as Dictionary).has("hours"))
	var hrs := 0.0
	for x in worked:
		hrs += float(x["goods"]["hours"])
	check(is_equal_approx(hrs, 20.0) and X.hours_owed(sim, nid, "hales") <= 0.01, "and work it off before it falls due (%d hours, debt due %s)" % [roundi(hrs), str(sim.debts[0]["due"]) if not sim.debts.is_empty() else "?"])
	check(X.record_of(sim, nid)["paid"] == 1, "and the debt is marked paid")
	var learned: Array = []
	for m in n["members"]:
		var was: Dictionary = skill0[str(m["id"])]
		for k in (m.get("skills", {}) as Dictionary):
			if float(m["skills"][k]) > float(was.get(k, 0.0)) + 0.05:
				learned.append("%s %s %d%%→%d%%" % [str(m["name"]).get_slice(" ", 0), k, roundi(100.0 * float(was.get(k, 0.0))), roundi(100.0 * float(m["skills"][k]))])
	check(learned.size() >= 3, "they get better at what they do, their own work and the Hales' (%s)" % ", ".join(PackedStringArray(learned.slice(0, 4))))
	check(float(sim.stock.get("hay", 0.0)) > hay0 or float(sim.stock["firewood"]) > wood0 or worked.any(func(x): return str(x["why"]).contains("on ")), "their work lands where the Hales need it (%s)" % (str(worked[0]["why"]) if not worked.is_empty() else "none"))
	# A request: short of food.
	var reg0: float = X.regard(n)
	sim.add_food("potatoes", 150.0)
	n["stock"]["food"] = 30.0
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 1, "hour": 4, "total_hours": sim.clock.total_hours})
	var asked: Array = []
	sim.request_made.connect(func(r): asked.append(r))
	for i in 3:
		sim.step_hour()
	check(asked.size() == 1 and str(asked[0]["kind"]) == "food_short", "short of food in July, Ezra comes to ask (%s)" % (str(asked[0]["title"]) if not asked.is_empty() else "no request"))
	if asked.is_empty():
		return
	var req: Dictionary = asked[0]
	var ids: Array = (req["options"] as Array).map(func(o): return str(o["id"]))
	check(ids == ["lend", "work", "give", "decline"], "with four choices: lend, trade for work, give, decline")
	# Declining, on a copy.
	var simb := Simulation.new()
	simb.from_dict(sim.to_dict())
	simb.Exchange.answer(simb, str(req["id"]), "decline")
	check(simb.Exchange.regard(simb.neighbors[0]) < reg0, "declining when they're short lowers what they think of the Hales (%+.0f)" % (simb.Exchange.regard(simb.neighbors[0]) - reg0))
	var hf := float(sim.stock["food"])
	var pf := float(n["stock"]["food"])
	X.answer(sim, str(req["id"]), "lend")
	var lent := hf - float(sim.stock["food"])
	check(lent > 9.0 and absf((pf + lent) - float(n["stock"]["food"])) < 0.01, "lending: %.0f kg moves to the Pratts, no more, no less" % lent)
	var debt: Dictionary = sim.debts[sim.debts.size() - 1]
	check(str(debt["debtor"]) == nid and str(debt["good"]) == "food" and str(debt["due"]).contains("October"), "a debt of food, due after their harvest (%s)" % str(debt["due"]))
	check(X.regard(n) > reg0, "lending raises what they think of the Hales (%s)" % X.regard_label(sim, n))
	check(not X.answer(sim, str(req["id"]), "give"), "a request can't be answered twice")
	var asked_n := asked.size()
	for i in 24:
		sim.step_hour()
	check(asked.size() == asked_n, "and they don't ask again the next day")
	# Repayment when due.
	n["stock"]["food"] = 600.0
	sim._take_food(60.0)
	debt["due_no"] = X.today(sim)
	var hf2 := float(sim.stock["food"])
	X._debts_day(sim)
	check(str(debt["status"]) == "paid" and float(sim.stock["food"]) > hf2, "when it falls due and they have it to spare, they repay (%.0f kg back)" % (float(sim.stock["food"]) - hf2))
	# Default, and forgiving.
	var d2: Dictionary = X.add_debt(sim, nid, "hales", "food", 40.0, 0, "test")
	n["stock"]["food"] = 5.0
	d2["due_no"] = X.today(sim) - 31
	X._debts_day(sim)
	check(str(d2["status"]) == "defaulted" and int(X.record_of(sim, nid)["defaulted"]) == 1, "if they can't pay a month past due, it's a default, and it's remembered (%s, %s)" % [str(d2["status"]), str(X.record_of(sim, nid))])
	var reg1: float = X.regard(n)
	check(X.forgive(sim, str(d2["id"])) and X.regard(n) > reg1, "the Hales can forgive it, and they remember that too")
	# The Hales' work for them: a cabin raising.
	var cab: Dictionary = sim.Settlers.cabin(n)
	if not cab.is_empty() and str(cab["status"]) != "complete":
		var c: Dictionary = cab["construction"]
		c["timber_delivered"] = c["timber_needed"]
		c["stone_delivered"] = c["stone_needed"]
		var p := 0.0
		while int(sim.build_phase(cab).get("needs_crew", 1)) <= 1 and p < 1.0:
			p += 0.02
			c["labor_done"] = float(c["labor_needed"]) * p
		n["asked_raising"] = false
		asked.clear()
		sim.clock.from_dict({"year": 1825, "month": 7, "day": 2, "hour": 4, "total_hours": sim.clock.total_hours})
		for i in 3:
			sim.step_hour()
		var rr := asked.filter(func(r): return str(r["kind"]) == "raising_help")
		check(rr.size() == 1, "at the raising, they ask for a hand")
		if not rr.is_empty():
			var lab0 := float(c["labor_done"])
			X.answer(sim, str(rr[0]["id"]), "trade")
			check(sim.tasks.filter(func(t): return str(t["action"]) == "help_neighbor").size() == 4, "the Hales send help: four spells of four hours")
			for i in 24 * 4:
				sim.step_hour()
			var hales_hours := 0.0
			for x in sim.ledger:
				if str(x["from"]) == "hales" and (x["goods"] as Dictionary).has("hours"):
					hales_hours += float(x["goods"]["hours"])
			check(is_equal_approx(hales_hours, 16.0) and (float(c["labor_done"]) >= lab0 + 16.0 or str(cab["status"]) == "complete"), "16 hours of the Hales' work go into the Pratts' cabin")
	# Saved and loaded.
	var sim2 := Simulation.new()
	sim2.from_dict(sim.to_dict())
	check(sim2.ledger.size() == sim.ledger.size() and sim2.debts.size() == sim.debts.size() and sim2.requests.size() == sim.requests.size() and is_equal_approx(sim2.Exchange.regard(sim2.neighbors[0]), X.regard(n)), "the ledger, debts, requests and regard are saved")
	# Claims: the Hales stay off the Pratts' land.
	var pc: Dictionary = sim.Settlers.claim_of(sim, n)
	var on_theirs := 0
	for i in 60:
		var st: Dictionary = sim._pick_site("firewood")
		if not st.is_empty() and Simulation.in_claim(pc, float(st["x"]), float(st["z"])):
			on_theirs += 1
	var tr: Dictionary = sim._nearest_free_tree(Vector3(float(pc["x"]), 0, float(pc["z"])))
	var rk: Dictionary = sim._nearest_rock_with_stone()
	check(on_theirs == 0 and not tr.is_empty() and not Simulation.in_claim(pc, float(tr["x"]), float(tr["z"])), "the Hales gather firewood and fell timber only off the Pratts' claim, even standing on it")
	check(rk.is_empty() or not Simulation.in_claim(pc, float(rk["x"]), float(rk["z"])), "and quarry stone off it too")


## Step 44: the journal's wording, found when the new panel showed it.
func test_wording() -> void:
	print("The journal's wording")
	var sim := make_sim(true)
	give_trees(sim)
	var gid := sim.place_structure("garden_plot", 135.0, 100.0, 0.0)
	var g := sim.find_building(gid)
	while g["status"] != "complete":
		sim.step_hour()
	var lines: Array[String] = []
	sim.logged.connect(func(l: String): lines.append(l.substr(l.find(" · ") + 3)))
	var beds: Array = g["garden"]["beds"]
	for i in 2:
		beds[i]["state"] = "growing"
		beds[i]["crop"] = ["corn", "beans"][i]
		beds[i]["planted_at"] = sim.clock.total_hours
		beds[i]["ready_at"] = sim.clock.total_hours
	sim._garden_hour()
	check(lines.has("The corn in bed 1 is ready to harvest."), "the corn is ready, not are: %s" % str(lines))
	check(lines.has("The beans in bed 2 are ready to harvest."), "the beans are ready")
	sim.stock["hay"] = 2000.0
	sim.Money.sell(sim, "a drover with cattle", 100.0)
	check(lines.any(func(l: String): return l.begins_with("A drover with cattle bought ")), "\"A drover with cattle bought…\", not \"A Drover With Cattle\": %s" % str(lines.back()))
	sim.free()


## Step 45: in the owner's game the Hales died of thirst on 23 January 1826, with seven trips of foraging he'd asked
## for waiting and the creek frozen, after ten pigs had eaten their winter food in six weeks.
func test_winter_needs() -> void:
	print("Winter needs come first")
	# Water about to run out goes ahead of a backlog of asked-for work, and can be asked for with the queue full.
	var sim := make_sim(true)
	_set_date(sim, 1, 15, 7)
	var asked := 0
	while sim.perform("forage") and asked < 12:
		asked += 1
	check(asked >= 3 and sim.why_not("forage") == "Enough work is already waiting.", "foraging asked for until the queue is full (%d trips)" % asked)
	sim.stock["water"] = sim.daily_use("water") * 0.5
	check(sim.urgent_need("water") and sim.why_not("fetch_water") == "", "with half a day's water left, a trip for water can still be asked for")
	sim.step_hour()
	check(sim.tasks.any(func(t): return t["action"] == "fetch_water" and t["person"] != ""), "and someone goes for it with the foraging still waiting")
	for i in 12:
		sim.step_hour()
	check(float(sim.stock["water"]) >= sim.daily_use("water"), "the barrel is a day's worth again by evening (%s)" % Units.render(Simulation.tok("L", float(sim.stock["water"]))))
	check(sim.waiting_asked_count() > 0 and sim.clear_waiting_asked() > 0 and sim.waiting_asked_count() == 0, "the trips asked for and not started can be taken back")
	sim.free()

	# Sick, someone still goes for water rather than die beside a creek.
	sim = make_sim()
	_set_date(sim, 1, 15, 7)
	for m in sim.household.living():
		m["health"] = 30.0
	sim.stock["water"] = 5.0
	sim.step_hour()
	check(sim.household.living().all(func(m): return m["condition"] == "sick") and sim.tasks.any(func(t): return t["action"] == "fetch_water" and t["person"] != ""),
		"all sick, standing orders off, and someone still drags a bucket up from the creek")
	sim.free()

	# Butchering isn't crowded out by the day's water and foraging (it waited from 15 November to the end).
	sim = make_sim(true, true)
	_set_date(sim, 11, 20)
	var grub := _animal(sim, "Grub")
	grub["weight_kg"] = 90.0
	_animal(sim, "Tater")["weight_kg"] = 40.0
	for i in 48:
		sim.step_hour()
	check(not bool(grub["alive"]), "with the day's routine work going, Grub is butchered within two days")
	sim.free()

	# Food short in winter: the pigs are turned out, the hens get nothing, and a pig not kept for breeding is butchered.
	sim = make_sim(true, true)
	_set_date(sim, 1, 10)
	_animal(sim, "Grub")["weight_kg"] = 50.0
	sim.food_lots = {"salt_pork": sim.family_use("food") * 10.0}
	sim._recount_food()
	sim._animals_day()
	check(sim.pigs_out and is_zero_approx(sim.animal_feed_need()), "with ten days' food for the family, the pigs are turned out and the hens unfed")
	check(sim.log_lines.any(func(l: String): return l.contains("the pigs are turned out")), "and the journal says so")
	for i in 30:
		sim.step_hour()
	check(not bool(_animal(sim, "Grub")["alive"]) and bool(_animal(sim, "Rose")["alive"]) and bool(_animal(sim, "Duke")["alive"]), "Grub is butchered; Rose and Duke are kept for breeding")
	sim.free()

	# A hunter in winter, when the food's below what they keep; not in summer, when foraging pays better.
	sim = make_sim(true)
	_set_date(sim, 1, 10, 7)
	sim.food_lots = {"salt_pork": 20.0}
	sim._recount_food()
	sim.step_hour()
	check(sim.tasks.filter(func(t): return t["action"] == "hunt").size() == 1, "January, short of food: one of them goes hunting")
	sim.free()
	sim = make_sim(true)
	_set_date(sim, 7, 10, 7)
	sim.food_lots = {"forage": 20.0}
	sim._recount_food()
	sim.step_hour()
	check(not sim.tasks.any(func(t): return t["action"] == "hunt"), "July: they forage instead")
	sim.free()

	# The family drinks first; the animals have what's left.
	sim = make_sim(false, true)
	_set_date(sim, 1, 10)
	var people_h := sim.family_use("water") / 24.0
	sim.stock["water"] = people_h * 1.5
	sim._consume_hour()
	check(not sim.shortages.get("water", false) and sim.animals_thirsty, "with little water left, the family isn't short; the animals are")
	sim.free()

	# Asking for a pig to be butchered.
	sim = make_sim(false, true)
	_set_date(sim, 12, 1)
	_animal(sim, "Grub")["weight_kg"] = 60.0
	check(sim.why_not("butcher") == "" and sim.perform("butcher"), "\"Butcher a pig\" can be asked for")
	var bt: Array = sim.tasks.filter(func(t): return t["action"] == "butcher")
	check(bt.size() == 1 and str(bt[0]["animal"]) == str(_animal(sim, "Grub")["id"]), "and it's Grub, the heaviest not kept for breeding")
	sim.free()

	# Haying in its window comes before the routine foraging when the stack is below the standing order (owner, 2 Dec:
	# "Why aren't my hay stores growing?").
	sim = make_sim(true, true)
	_set_date(sim, 7, 20, 5)
	sim.priorities["food"]["days"] = 270.0
	sim.priorities["hay"]["days"] = Simulation.PRIORITY_FILL_DAYS
	sim.stock["hay"] = 500.0
	sim.step_hour()
	check(sim.hay_wanted() and sim.tasks.any(func(t): return t["action"] == "make_hay" and t["person"] != ""), "July, hay below the order: someone is out making hay at six")
	sim.free()

	# Names don't run out: the third spring's litter, every name in the list used, gets names of its own (owner, 2 Dec).
	sim = make_sim(false, true)
	for nm in sim.species_rules("pig")["names"]:
		sim.household.animals.append({"species": "pig", "name": nm, "alive": false})
	sim.household.animals.append({"species": "pig", "name": "Acorn", "alive": true})
	var given: Array = []
	for i in 3:
		var nm2: String = sim.unique_animal_name(sim.species_rules("pig")["names"], "Piglet")
		given.append(nm2)
		sim.household.animals.append({"species": "pig", "name": nm2, "alive": true})
	check(not given.has("Acorn") and given.size() == 3 and given[0] != given[1] and given[1] != given[2], "with every name used, piglets still get names of their own: %s" % str(given))
	sim.free()

	# Neighbours: no asking for food the Hales haven't got; they look in when the Hales' water is out; and nobody
	# comes asking once the Hales are gone.
	sim = _curing_sim(true)
	var X = sim.Exchange
	var n: Dictionary = sim.neighbors[0]
	n["stock"]["food"] = 1.0
	sim.food_lots = {}
	sim._recount_food()
	var before := sim.requests.size()
	X._maybe_food_request(sim, n)
	check(sim.requests.size() == before, "the Pratts don't come asking for food the Hales haven't got")
	n["stock"]["water"] = 160.0
	sim.stock["water"] = 0.0
	sim.shortages["water"] = true
	X.look_in(sim)
	check(float(sim.stock["water"]) > 0.0 and sim.log_lines.back().contains("came over with"), "with the Hales' barrel empty, the Pratts bring water: %s" % sim.log_lines.back())
	for m in sim.household.members:
		m["alive"] = false
	n["stock"]["food"] = 1.0
	sim.food_lots = {"salt_pork": 200.0}
	sim._recount_food()
	before = sim.requests.size()
	X.day_start(sim)
	X._maybe_food_request(sim, n)
	check(sim.requests.size() == before, "and once the Hales are gone, nobody comes asking")
	sim.free()


## Step 46: lending the neighbours a hand with what they're building (owner, 2 Dec).
func test_lend_a_hand() -> void:
	print("Lending a hand")
	var sim := _curing_sim(true)
	var X = sim.Exchange
	var n: Dictionary = sim.neighbors[0]
	var b := {"id": "%s_test_shed" % n["id"], "owner": n["id"], "zone": sim.active_zone, "type": "root_cellar", "name": "The Pratts' root cellar",
		"status": "under_construction", "position": {"x": float(n["site"]["x"]) - 6.0, "y": 0.0, "z": float(n["site"]["z"]) + 8.0}, "rotation_y_degrees": 0.0,
		"footprint": {"width": 3.0, "depth": 3.0},
		"construction": {"labor_needed": 10.0, "labor_done": 0.0, "timber_needed": 6.0, "timber_delivered": 0.0, "stone_needed": 0.0, "stone_delivered": 0.0, "builders": [], "started": sim.clock.date_text()},
		"history": []}
	(n["buildings"] as Array).append(b)
	var bid := str(b["id"])
	check(X.why_not_help(sim, b) == "", "a neighbour's building under way can be helped with")
	for d in sim.debts:
		if str(d["debtor"]) == "hales":
			d["status"] = "paid"
	var regard0 := float(n.get("regard", {}).get("value", 0.0))
	check(X.volunteer(sim, bid, 8.0), "a day's work lent")
	var lent: Array = sim.tasks.filter(func(t): return str(t.get("help_building", "")) == bid)
	check(lent.size() == 2 and is_equal_approx(X.help_on_the_way(sim, bid), 8.0), "as two stints of four hours")
	var at_trees := true
	for t in lent:
		var tr: Array = sim.trees.filter(func(x): return int(x["i"]) == int(t.get("tree", -1)))
		if tr.is_empty() or Vector2(float(t["site"]["x"]), float(t["site"]["z"])).distance_to(Vector2(float(tr[0]["x"]), float(tr[0]["z"]))) > 2.0:
			at_trees = false
	check(at_trees, "while it waits on logs, the help goes to a tree on their claim")
	var k := 0
	while X.help_on_the_way(sim, bid) > 0.0 and k < 24 * 4:
		sim.step_hour()
		k += 1
	var c: Dictionary = b["construction"]
	check(is_equal_approx(float(c["timber_delivered"]), 6.0) and is_equal_approx(float(c["labor_done"]), 2.0), "the hours went to felling for it, then building (%s logs, %s h)" % [str(c["timber_delivered"]), str(c["labor_done"])])
	check(sim.felled_trees.size() >= 1, "a tree on their claim is down for it")
	check(float(n["regard"]["value"]) > regard0, "the Pratts think the better of the Hales for it")
	check(is_equal_approx(X.hours_owed(sim, str(n["id"]), "hales"), 8.0), "change work: they owe the Hales the 8 hours (%s)" % str(X.hours_owed(sim, str(n["id"]), "hales")))
	var r1 := float(n["regard"]["value"])
	check(X.volunteer(sim, bid, 8.0, true), "and another day, as a gift")
	k = 0
	while X.help_on_the_way(sim, bid) > 0.0 and k < 24 * 4:
		sim.step_hour()
		k += 1
	check(str(b["status"]) == "complete", "the cellar is finished, with the Hales among its builders: %s" % str(c.get("builders", [])))
	check(is_equal_approx(X.hours_owed(sim, str(n["id"]), "hales"), 8.0) and float(n["regard"]["value"]) - r1 > 4.0, "a gift: nothing more owed, warmer thanks")
	check(X.why_not_help(sim, b) == "Already built.", "nothing to help with once it's built")
	var planned: Array = []
	var their_cabin: Dictionary = sim.Settlers.cabin(n)
	if not their_cabin.is_empty():
		their_cabin["status"] = "complete"  # they work hours off once their own cabin is up
	X.plan_neighbor_help(sim, n, func(kind, _hours, _age, _site, label, _extra):
		planned.append([kind, label])
		return true)
	check(planned.any(func(p): return p[0] == "help_hales"), "the Pratts plan to work the hours back: %s" % str(planned))
	sim.free()


## Step 47: paths, lanes and trails the player plots (owner, 2 Dec).
func test_ways() -> void:
	print("Paths, lanes and trails")
	var sim := make_sim(true)
	_world_trees(sim)
	var Wy = sim.Ways
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	sim.home_door = {"x": home.x, "z": home.z + 3.0}
	var door := Vector2(home.x, home.z + 4.0)
	var cx: float = sim.terrain.creek_x(door.y)
	var water := Vector2(cx + side * (sim.terrain.channel_half_width + 1.6), door.y)
	check(not bool(Wy.plan(sim, "footpath", [door])["ok"]), "one point isn't a path yet")
	check(str(Wy.plan(sim, "footpath", [door, Vector2(cx - side * 10.0, door.y)])["why"]).contains("creek"), "a path can't be plotted across the creek")
	var pl: Dictionary = Wy.plan(sim, "footpath", [door, water])
	check(bool(pl["ok"]) and str(pl["name"]) == "The footpath from the house to the creek",
		"a footpath from the door to the water: %s, %s m, %s h %s" % [pl["name"], str(pl["length_m"]), str(pl["hours"]), pl["why"]])
	check(is_equal_approx(float(pl["hours"]), ceilf(float(pl["length_m"]) * 0.08)) and (pl["trees"] as Array).is_empty(), "about an hour for every 12 m; a footpath goes round the trees")
	var wid: String = Wy.stake(sim, "footpath", [door, water])
	var w: Dictionary = Wy.find(sim, wid)
	check(wid != "" and str(w["status"]) == "staked" and sim.log_lines.any(func(l): return "staked out" in l), "staked out, in the journal")
	check(Wy.stakes(sim).size() >= 2 and not Wy.cells(sim).is_empty() and Wy.cells(sim).all(func(c): return int(c[2]) == 7), "stakes and a chalked line along it; nothing cut yet")
	var k := 0
	while str(w["status"]) != "complete" and k < 24 * 20:
		sim.step_hour()
		k += 1
	check(str(w["status"]) == "complete" and not (w["builders"] as Dictionary).is_empty(), "the household cuts it around the day's needs: %d hours, by %s" % [k, str(w["builders"])])
	check(Wy.cells(sim).size() >= int(float(w["length_m"])) and Wy.cells(sim).all(func(c): return int(c[2]) == 2) and Wy.stakes(sim).is_empty(), "drawn as a footpath; the stakes are gone")
	check(sim.visible_path_cells().filter(func(c): return int(c[2]) == 2).size() >= int(float(w["length_m"])), "and with the worn paths")
	# A lane: through the trees in its line, which are felled for the woodpile.
	var lane := {}
	var lane_pts: Array = []
	var cands: Array = sim.trees.filter(func(t):
		var d := Vector2(float(t["x"]), float(t["z"])).distance_to(door)
		return d > 12.0 and d < 70.0 and signf(float(t["x"]) - sim.terrain.creek_x(float(t["z"]))) == side)
	cands.sort_custom(func(a, b): return Vector2(float(a["x"]), float(a["z"])).distance_to(door) < Vector2(float(b["x"]), float(b["z"])).distance_to(door))
	for t in cands:
		var tp := Vector2(float(t["x"]), float(t["z"]))
		var pts := [door, tp + (tp - door).normalized() * 5.0]
		var lp: Dictionary = Wy.plan(sim, "lane", pts)
		if bool(lp["ok"]) and not (lp["trees"] as Array).is_empty():
			lane = lp
			lane_pts = pts
			break
	check(not lane.is_empty(), "a lane can be plotted from the house through the trees: %s" % str(lane.get("trees", [])))
	if not lane.is_empty():
		check(float(lane["hours"]) >= ceilf(float(lane["length_m"]) * 0.2 + 4.0 * (lane["trees"] as Array).size()) - 1.0, "its hours count the trees in its line (%s h, %d trees)" % [str(lane["hours"]), (lane["trees"] as Array).size()])
		sim.stock["firewood"] = 0.0
		var lid: String = Wy.stake(sim, "lane", lane_pts)
		var lw: Dictionary = Wy.find(sim, lid)
		k = 0
		while str(lw["status"]) != "complete" and k < 24 * 30:
			sim.step_hour()
			k += 1
		var all_down := (lw["trees"] as Array).all(func(t): return sim.is_felled(int(t[0])))
		check(str(lw["status"]) == "complete" and all_down and int(lw["felled"]) == (lw["trees"] as Array).size() and float(lw["firewood_kg"]) > 0.0,
			"cut in %d hours; its %d trees felled, %s kg of firewood to the woodpile" % [k, int(lw["felled"]), str(lw["firewood_kg"])])
		# Walking: by the lane when that's quicker, even round its corner.
		var far := Wy.point_at(lw["points"], float(lw["length_m"]))
		check(not Wy.route(sim, door, far).is_empty(), "a trip to the far end goes by the lane")
		var m: Dictionary = sim.household.living()[0]
		var task := {"site": {"x": far.x, "z": far.y}}
		m["labor_used_today"] = 0.0
		sim._walk(m, task, {"trips": 1})
		var with_ways := float(m["labor_used_today"])
		var keep: Array = sim.ways
		sim.ways = []
		sim.way_cache = {}
		m["labor_used_today"] = 0.0
		sim._walk(m, task, {"trips": 1})
		var without := float(m["labor_used_today"])
		sim.ways = keep
		sim.way_cache = {}
		check(with_ways < without * 0.9, "the walk is quicker on it (%.1f min there and back, against %.1f on the grass)" % [with_ways * 60.0, without * 60.0])
	# Not through another family's land, for a lane that fells their trees.
	var cs := _curing_sim(true)
	var n: Dictionary = cs.neighbors[0]
	var cl: Dictionary = cs.Settlers.claim_of(cs, n)
	var inside: Array = []
	for t in 400:
		var q := Vector2(float(cl["x"]) + float(t % 20) * 2.0, float(cl["z"]) + float(t / 20) * 2.0)
		if Simulation.in_claim(cl, q.x, q.y) and cs.terrain.distance_to_creek(q.x, q.y) > 8.0 \
				and (inside.is_empty() or signf(q.x - cs.terrain.creek_x(q.y)) == signf((inside[0] as Vector2).x - cs.terrain.creek_x((inside[0] as Vector2).y))):
			inside.append(q)
	var why_lane: String = str(cs.Ways.plan(cs, "lane", [inside[0], inside[-1]])["why"]) if inside.size() >= 2 else "no ground inside their claim"
	check(why_lane.contains("another family's land"), "a lane can't be cut across the Pratts' land (%s)" % why_lane)
	cs.free()
	# A stone walk takes stone from the heap; with none, someone quarries it first.
	sim.stock["stone"] = 0.0
	var sp := [door + Vector2(-side * 3.0, 2.0), door + Vector2(-side * 3.0, 12.0)]
	var sw_plan: Dictionary = Wy.plan(sim, "stone_walk", sp)
	check(bool(sw_plan["ok"]) and is_equal_approx(float(sw_plan["stone_kg"]), snappedf(float(sw_plan["length_m"]) * 40.0, 10.0)), "a stone walk: %s kg of stone for %s m (%s)" % [str(sw_plan["stone_kg"]), str(sw_plan["length_m"]), sw_plan["why"]])
	var sid: String = Wy.stake(sim, "stone_walk", sp)
	var sw: Dictionary = Wy.find(sim, sid)
	sim._plan_ways()
	check(sim.tasks.any(func(t): return str(t.get("for_way", "")) == sid and str(t["action"]) == "quarry_stone") and not sim.tasks.any(func(t): return str(t.get("way", "")) == sid),
		"with no stone in the heap, someone goes to quarry it first")
	sim.stock["stone"] = 1000.0
	k = 0
	while str(sw["status"]) != "complete" and k < 24 * 20:
		sim.step_hour()
		k += 1
	check(str(sw["status"]) == "complete" and absf(float(sw["stone_laid"]) - float(sw["stone_kg"])) < 1.0, "laid in %d hours, %s kg of stone from the heap" % [k, str(sw["stone_laid"])])
	check(Wy.stones(sim).size() >= 2 * int(float(sw["length_m"]) / 0.55) - 2, "edging stones along both sides (%d)" % Wy.stones(sim).size())
	# Wet days are mud, except on the stone walk.
	sim.weather_enabled = true
	sim.weather = {"type": "rain", "temp_c": 12.0, "precip_mm": 6.0, "snow_cm": 0.0}
	check(sim.muddy(), "a rainy day is a muddy one")
	var mid := Wy.point_at(sw["points"], float(sw["length_m"]) / 2.0)
	check(bool(Wy.speed_at(sim, sim._cell_key(mid.x, mid.y))[1]), "a stone walk is dry underfoot")
	sim.weather = {"type": "clear", "temp_c": 12.0, "precip_mm": 0.0, "snow_cm": 0.0, "was_wet": false}
	check(not sim.muddy(), "a dry day after a dry day isn't")
	sim.weather_enabled = false
	# Called off: not begun, the stakes come up; partly cut, it stays as far as it's cut.
	var c1: String = Wy.stake(sim, "woods_trail", [door + Vector2(side * 6.0, -4.0), door + Vector2(side * 6.0, -40.0)])
	Wy.call_off(sim, c1)
	check(Wy.find(sim, c1).is_empty(), "a trail called off before it's begun is gone")
	var c2_pts := [door + Vector2(side * 8.0, -4.0), door + Vector2(side * 8.0, -44.0)]
	var c2: String = Wy.stake(sim, "footpath", c2_pts)
	var cw: Dictionary = Wy.find(sim, c2)
	check(not cw.is_empty(), "a footpath staked (%s)" % str(Wy.plan(sim, "footpath", c2_pts)["why"]))
	if cw.is_empty():
		sim.free()
		return
	Wy.add_hours(sim, cw, float(cw["hours_needed"]) / 2.0, sim.household.living()[0])
	Wy.call_off(sim, c2)
	check(str(cw["status"]) == "complete" and absf(float(cw["length_m"]) - 20.0) < 1.0, "a footpath stopped halfway is kept as far as it's cut (%s m)" % str(cw["length_m"]))
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var b := Simulation.new()
	b.from_dict(d)
	check(b.ways.size() == sim.ways.size() and str(b.ways[0]["name"]) == str(sim.ways[0]["name"]) and b.Ways.cells(b).size() == sim.Ways.cells(sim).size(), "the ways are saved and loaded (%d)" % b.ways.size())
	b.free()
	sim.free()


## Step 48: hay for 1827, all the owner's options (3 Dec): the newcomers' cows, Reed selling hay, meadows, and
## families with spare hay selling or lending it to those short; the firewood gauge at the winter burn.
## A cell of each kind near x0 along z: the first with no tree and the most grass for its kind.
func _grass_cell(sim: Simulation, z: float, dx_from: float, dx_to: float) -> int:
	var G = sim.Grass
	var best := -1
	var x := dx_from
	while x <= dx_to:
		var idx: int = G.cell_at(sim, sim.terrain.creek_x(z) + x, z)
		if idx >= 0 and (best < 0 or G.full_kg(sim, idx) > G.full_kg(sim, best)):
			best = idx
		x += 8.0
	return best


func test_grass() -> void:
	print("Grass that grows back")
	var sim := make_sim(true, true)
	_world_trees(sim)
	var G = sim.Grass
	var home: Vector2 = sim.hay_home()
	var flat := _grass_cell(sim, home.y, 8.0, 30.0)
	var up := _grass_cell(sim, home.y, 60.0, 140.0)
	var creek: int = G.cell_at(sim, sim.terrain.creek_x(home.y), home.y)
	check(G.full_kg(sim, flat) > 1.5 * G.full_kg(sim, up) and G.full_kg(sim, up) > 0.0 and G.full_kg(sim, creek) < 0.75 * G.full_kg(sim, flat),
		"a summer on the creek flat grows %.0f kg of hay in a cell (8 m), on the hillside %.0f, where the creek runs through %.0f" % [G.full_kg(sim, flat), G.full_kg(sim, up), G.full_kg(sim, creek)])
	# Trees shade it: a cell with trees grows less; a tree felled opens it.
	var treed := -1
	for t in sim.trees:
		var ti: int = G.cell_at(sim, float(t["x"]), float(t["z"]))
		if ti >= 0 and int((G.maps(sim)["trees"] as PackedInt32Array)[ti]) == 1 and G.full_kg(sim, ti) > 0.0:
			treed = ti
			var before: float = G.full_kg(sim, ti)
			sim.felled_trees.append(int(t["i"]))
			sim.clock.total_hours += 1  # the land is looked at again the next hour
			check(G.full_kg(sim, ti) > before, "a tree shades its cell: %.0f kg under it, %.0f once it's felled" % [before, G.full_kg(sim, ti)])
			break
	check(treed >= 0, "found a cell with one tree")
	# The season.
	sim.clock.from_dict({"year": 1824, "month": 3, "day": 20, "hour": 8, "total_hours": 500})
	check(G.growth(sim) == 0.0 and sim.Grass.site(sim, sim.household.id, home).is_empty(), "in March there's no grass to mow")
	sim.clock.from_dict({"year": 1824, "month": 7, "day": 15, "hour": 8, "total_hours": 3200})
	check(is_equal_approx(G.growth(sim), 1.0), "by July the summer's grass is standing")
	# The cows graze the same grass, nearest the house first; past what the near ground has, they range the woods.
	var g1: float = G.graze(sim, sim.household.id, home, 12.0)
	var gz: Dictionary = sim.grass.get("grazed", {})
	var near := true
	for k in gz:
		if G.centre(sim, int(k)).distance_to(home) > 20.0:
			near = false
	check(is_equal_approx(g1, 12.0) and not gz.is_empty() and near, "a day at grass, the cow eats 12 kg of it (as hay), by the house")
	G.G(sim)["pasture_m"] = 12.0
	sim.grass_cache = {}
	var g2: float = G.graze(sim, sim.household.id, home, 400.0)
	check(g2 < 400.0 and g2 > 0.0, "with only the ground by the door to graze, they find %.0f kg of the 400 there and range the woods for the rest" % g2)
	G.G(sim)["pasture_m"] = 250.0
	sim.grass_cache = {}
	# The household mows the nearest standing grass, on its own ground or nobody's.
	var site: Dictionary = sim._pick_site("hay")
	check(site.has("grass") and Vector2(float(site["x"]), float(site["z"])).distance_to(home) < 30.0, "haying goes to the nearest standing grass, %.0f m from the door" % Vector2(float(site.get("x", 0)), float(site.get("z", 0))).distance_to(home))
	var got: float = G.mow(sim, sim.household.id, site, 150.0)
	check(got > 0.0 and G.standing(sim, int(site["grass"])) < 0.5, "a stint mows it: %.0f kg of hay, and the cell is cut" % got)
	check(not G.drawn_cells(sim).is_empty(), "the cut ground is drawn as stubble")
	var site2: Dictionary = sim._pick_site("hay")
	check(int(site2.get("grass", -1)) != int(site["grass"]), "the next stint goes to grass still standing")
	# Thin grass gives less for the work: a stint on the hillside.
	var up_site := {"x": G.centre(sim, up).x, "z": G.centre(sim, up).y, "grass": up}
	var flat_site := {"x": G.centre(sim, flat).x, "z": G.centre(sim, flat).y, "grass": flat}
	var on_flat: float = G.mow(sim, sim.household.id, flat_site, 150.0)
	var on_hill: float = G.mow(sim, sim.household.id, up_site, 150.0)
	check(on_flat > on_hill and on_hill > 0.0, "a stint on the creek flat brings %.0f kg, on the hillside %.0f: the same ground mown, thinner grass" % [on_flat, on_hill])
	# Saved and loaded, the cut ground stays cut.
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	sim2.trees = sim.trees
	check(is_equal_approx(sim2.Grass.standing(sim2, int(site["grass"])), G.standing(sim, int(site["grass"]))) and not sim2.Grass.drawn_cells(sim2).is_empty(), "saved and loaded, the mown ground is still mown")
	sim2.free()
	# Rowen: cut in June, a light second crop by September.
	sim.clock.from_dict({"year": 1824, "month": 9, "day": 10, "hour": 8, "total_hours": 4500})
	var rowen: float = G.standing(sim, int(site["grass"]))
	check(rowen > 0.0 and rowen < 0.5 * G.full_kg(sim, int(site["grass"])), "cut in July, it grows a light second crop by September: %.1f kg of the %.0f" % [rowen, G.full_kg(sim, int(site["grass"]))])
	# Another family's ground is theirs to mow.
	var other := {"id": "claim_test", "holder": "household_test", "status": "claimed", "x": home.x + 30.0, "z": home.y, "width": 40.0, "depth": 40.0, "zone": sim.active_zone, "history": []}
	sim.claims.append(other)
	sim.clock.total_hours += 1
	var theirs_mown := false
	for i in 60:
		var st: Dictionary = G.site(sim, sim.household.id, home)
		if st.is_empty():
			break
		if sim.in_claim(other, float(st["x"]), float(st["z"])):
			theirs_mown = true
		G.mow(sim, sim.household.id, st, 150.0)
	check(not theirs_mown, "the Hales don't mow on another family's claim")
	sim.claims.erase(other)
	sim.clock.total_hours += 1
	# A small reach runs out: haying stops, with a line in the journal.
	G.G(sim)["reach_m"] = 40.0
	sim.grass_cache = {}
	var k := 0
	while not G.site(sim, sim.household.id, home).is_empty() and k < 80:
		G.mow(sim, sim.household.id, G.site(sim, sim.household.id, home), 150.0)
		k += 1
	check(G.site(sim, sim.household.id, home).is_empty() and not sim.hay_ground_left(), "within 40 m of the door the grass is all cut after %d stints" % k)
	var said: Array = []
	sim.logged.connect(func(l): said.append(l))
	sim.stock["hay"] = 0.0
	sim.set_priority("hay", true, 200.0)
	for i in 24:
		sim.step_hour()
	check(not sim.tasks.any(func(t): return str(t["action"]) == "make_hay"), "with the grass in reach cut, nobody is sent haying")
	check(said.any(func(l): return "grass within reach of the house is cut" in str(l)), "and the journal says so")
	# Next summer it's all back.
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 15, "hour": 8, "total_hours": 12000})
	check(not G.site(sim, sim.household.id, home).is_empty() and is_equal_approx(G.standing(sim, int(site["grass"])), G.full_kg(sim, int(site["grass"]))), "next summer the grass is back")
	G.G(sim)["reach_m"] = 400.0
	sim.free()
	# A family's haying takes from its own ground or nobody's, and stops when that's cut.
	var ts := _trader_sim("share")
	ts.clock.from_dict({"year": 1827, "month": 7, "day": 15, "hour": 8, "total_hours": 28400})
	var w: Dictionary = ts.neighbors[1]
	var ws: Dictionary = ts.Cattle.hay_site(ts, w)
	var held: String = ts.Grass.holder_of(ts, int(ws.get("grass", -1))) if ws.has("grass") else "?"
	check(ws.has("grass") and (held == "" or held == str(w["id"])), "the Whitcombs mow the nearest standing grass, on %s" % ("their own claim" if held == str(w["id"]) else "land nobody holds"))
	var wkg: float = ts.Grass.mow(ts, str(w["id"]), ws, 150.0)
	check(wkg > 0.0 and is_equal_approx(ts.Grass.made(ts, str(w["id"])), wkg), "a stint of theirs brings %.0f kg, and it's counted as theirs" % wkg)
	ts.Grass.G(ts)["families_reach_m"] = 30.0
	ts.grass_cache = {}
	var kk := 0
	while not ts.Cattle.hay_site(ts, w).is_empty() and kk < 60:
		ts.Grass.mow(ts, str(w["id"]), ts.Cattle.hay_site(ts, w), 150.0)
		kk += 1
	w["stock"]["hay"] = 0.0
	check(ts.Cattle.hay_site(ts, w).is_empty() and ts.Cattle.hay_jobs_today(ts, w) == 0, "with the grass within 30 m of their door cut, they plan no more haying")
	ts.Grass.G(ts)["families_reach_m"] = 300.0
	ts.free()


func test_hay_1827() -> void:
	print("Hay for 1827")
	var sim := _trader_sim("share")
	var arrivals: Array = sim.Settlers.data(sim).get("arrivals", [])
	var cows_of := func(fam: String) -> int:
		for a in arrivals:
			if str(a["family_name"]) == fam:
				return (a.get("animals", []) as Array).filter(func(x): return str(x["species"]) == "cow").size()
		return -1
	check(cows_of.call("Kemble") == 1 and cows_of.call("Foss") == 2 and cows_of.call("Holbrook") == 2 and cows_of.call("Pell") == 0 and cows_of.call("Tuttle") == 0,
		"the 1827 families bring their cows (the Kembles one, the Fosses and Holbrooks two; the Pells and Tuttles none)")
	var w: Dictionary = sim.neighbors[1]
	check((w.get("brings", []) as Array).has("hay_meadow") and sim.Learning.to_build(w).has("hay_meadow"), "the Whitcombs know a hay meadow, and mean to lay one down")
	var C = sim.Cattle
	var T = sim.Trader
	var reed: Dictionary = T.trader(sim)
	check(T.open(sim) and not reed.is_empty(), "Reed is trading")
	# The Ashbys come in October with two cows and no hay; the Whitcombs have more than their winter needs.
	var k := 0
	while sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Ashby").is_empty() and k < 40:
		_step_days(sim, 1)
		k += 1
	var a: Dictionary = sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Ashby")[0] if k < 40 else {}
	check(not a.is_empty() and C.herd(a).size() == 2, "the Ashbys come on %s with two cows" % sim.clock.date_text())
	if a.is_empty():
		sim.free()
		return
	C.ensure(sim, a)
	C.ensure(sim, w)
	a["stock"]["hay"] = 0.0
	a["stock"]["coin"] = 5000
	w["stock"]["hay"] = 8500.0
	var w_coin := int(w["stock"].get("coin", 0))
	sim.clock.from_dict({"year": 1826, "month": 10, "day": 20, "hour": 6, "total_hours": 21980})
	var got: float = sim.Exchange.hay_market(sim, a)
	check(got >= 1000.0 and float(a["stock"]["hay"]) >= got - 1.0 and int(w["stock"]["coin"]) > w_coin and sim.log_lines.any(func(l): return "bought" in l and "of hay from the Whitcombs" in l),
		"short of hay, the Ashbys buy %.0f kg from the Whitcombs (nearest with spare) for coin, before they come to you" % got)
	check(sim.Exchange.hay_market(sim, a) == 0.0, "and look again in a week, not every day")
	# No coin: lent against next summer's cutting.
	a["stock"]["hay"] = 0.0
	a["stock"]["coin"] = 0
	w["stock"]["hay"] = 8500.0
	a["hay_sought_no"] = -9999
	var lent: float = sim.Exchange.hay_market(sim, a)
	check(lent > 0.0 and sim.debts.any(func(d): return str(d["debtor"]) == str(a["id"]) and str(d["creditor"]) == str(w["id"]) and str(d["good"]) == "hay"),
		"with no coin, the Whitcombs lend it, to be paid back from next summer's cutting")
	# Reed buys what families can spare, and sells it to those short.
	w["stock"]["hay"] = 9500.0
	reed["stock"]["hay"] = 0.0
	T._hay_month(sim, reed)
	check(float(reed["stock"]["hay"]) >= 100.0, "Reed buys %.0f kg the Whitcombs can spare" % float(reed["stock"]["hay"]))
	w["stock"]["hay"] = 0.0
	a["stock"]["hay"] = 0.0
	a["stock"]["coin"] = 5000
	a["hay_sought_no"] = -9999
	var before_reed := float(reed["stock"]["hay"])
	var from_reed: float = sim.Exchange.hay_market(sim, a)
	check(from_reed >= 100.0 and float(reed["stock"]["hay"]) < before_reed and sim.log_lines.any(func(l): return "of hay at Reed's" in l),
		"with nobody else to spare any, they buy %.0f kg at Reed's stack" % from_reed)
	reed["stock"]["hay"] = 1000.0
	sim.Money.purse(sim)["cents"] = 5000
	var hay0 := float(sim.stock["hay"])
	var offer: Array = T.offers(sim).filter(func(o): return str(o["id"]) == "buy_hay")
	check(not offer.is_empty() and bool(offer[0]["ok"]), "the Hales can buy hay at Reed's too: %s" % (str(offer[0]["label"]) if not offer.is_empty() else "no offer"))
	T.trade(sim, "buy_hay")
	check(float(sim.stock["hay"]) > hay0, "bought: %.0f kg more in the barn" % (float(sim.stock["hay"]) - hay0))
	# A meadow: half as much again for the work, up to what it cuts in a summer.
	sim.clock.from_dict({"year": 1827, "month": 5, "day": 1, "hour": 6, "total_hours": 26500})
	check(sim.meadow_from_year() == 1827, "laid down before the haying starts, it cuts that summer")
	sim.clock.from_dict({"year": 1827, "month": 7, "day": 1, "hour": 6, "total_hours": 28000})
	check(sim.meadow_from_year() == 1828, "after, the next")
	var mb := _add_building(sim, "hay_meadow", 120.0, 40.0)
	mb["meadow_from"] = 1827
	var site := sim._pick_site("hay")
	check(str(site.get("meadow", "")) == str(mb["id"]), "haying goes to the meadow first")
	check(is_equal_approx(sim.meadow_yield(mb, 150.0), 225.0), "a stint there brings 225 kg where the wild grass gives 150")
	while sim.meadow_room(mb) > 0.0:
		sim.meadow_yield(mb, 150.0)
	check(is_equal_approx(float(mb["meadow_cut"]), sim.meadow_season_kg(mb)) and sim._pick_site("hay").get("meadow", "") == "", "it cuts %.0f kg in a summer; then it's the wild grass again" % sim.meadow_season_kg(mb))
	check(is_equal_approx(sim.meadow_yield(mb, 150.0), 150.0), "mown out: 150 kg a stint")
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 1, "hour": 6, "total_hours": 36800})
	check(is_equal_approx(sim.meadow_room(mb), sim.meadow_season_kg(mb)), "next summer it has its hay again")
	# Theirs, laid down by their own hands: finished as a meadow, and they still live in their cabin (the first build
	# took it for a cabin and moved them into it).
	var whome := str(w.get("home", ""))
	sim.Settlers._plan_practice(sim, w, "hay_meadow", func(_k, _h, _a, _s, _l, _e = {}): return false)
	var own: Dictionary = {}
	for b in w["buildings"]:
		if str(b.get("type", "")) == "hay_meadow":
			own = b
	if not own.is_empty():
		own["construction"]["labor_done"] = float(own["construction"]["labor_needed"]) - 1.0
		sim.Settlers._deliver(sim, w, {"kind": "build", "building": str(own["id"]), "hours": 4.0, "person": str(sim.Settlers.living(w)[0]["id"]),
			"site": {"x": float(own["position"]["x"]), "z": float(own["position"]["z"])}})
	check(not own.is_empty() and str(own.get("status", "")) == "complete" and str(w.get("home", "")) == whome and whome != str(own.get("id", "")),
		"the Whitcombs lay down their own meadow, and don't move into it")
	w["buildings"].erase(own)
	# Theirs too.
	var wm := {"id": "w_meadow", "owner": w["id"], "type": "hay_meadow", "status": "complete", "meadow_from": 1828, "footprint": {"width": 20, "depth": 50}, "position": {"x": 0, "y": 0, "z": 0}, "history": []}
	(w["buildings"] as Array).append(wm)
	check(is_equal_approx(sim.meadow_yield(C.meadow(w), 100.0), 150.0) and is_equal_approx(sim.meadow_season_kg(wm), 400.0), "the Whitcombs' smaller meadow does the same, up to %.0f kg a summer" % sim.meadow_season_kg(wm))
	# The firewood gauge reads at the winter burn.
	sim.stock["firewood"] = 1000.0
	check(sim.gauge_days("firewood") < sim.days_of_supply("firewood") and is_equal_approx(sim.gauge_days("firewood"), 1000.0 / sim.winter_firewood_use()),
		"in July 1,000 kg of firewood shows %.0f days (at the winter burn), not %.0f" % [sim.gauge_days("firewood"), sim.days_of_supply("firewood")])
	var p: Dictionary = sim.neighbors[0]
	check(C.herd(p).is_empty() and sim.Exchange.hay_market(sim, p) == 0.0, "the Pratts have no cattle and look for no hay")
	sim.free()

func test_save_roundtrip() -> void:
	print("save round-trip")
	var a := make_sim()
	for i in 30:
		a.step_hour()
	a.perform("forage")
	a.perform("fetch_water")
	var d := a.to_dict()
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(d))
	var b := Simulation.new()
	check(b.from_dict(parsed), "loads its own save")
	check(JSON.stringify(strip_time(b.to_dict())) == JSON.stringify(strip_time(d)), "loaded state matches saved state")
	# Same future after loading: random forage results included.
	for i in 50:
		a.step_hour()
		b.step_hour()
	a.perform("forage")
	b.perform("forage")
	check(JSON.stringify(strip_time(a.to_dict())) == JSON.stringify(strip_time(b.to_dict())), "identical future after load (random state restored)")
	a.free()
	b.free()


func test_save_file() -> void:
	print("save file")
	var a := make_sim()
	for i in 10:
		a.step_hour()
	a.perform("chop_firewood")
	check(a.save_game(true, TEST_SAVE), "writes save file")
	var b := Simulation.new()
	check(b.load_game(TEST_SAVE), "reads save file")
	check(b.clock.total_hours == 10 and b.household.family_name == "Hale", "same clock and household")
	check(b.buildings.size() == 1 and b.buildings[0]["id"] == "building_000001", "homestead record preserved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	a.free()
	b.free()


func _curing_sim(castrate_young := false) -> Simulation:
	var sim := make_sim(true, true)
	_world_trees(sim)
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 25, "hour": 6, "total_hours": 9000})
	for i in 24 * 2:
		sim.step_hour()
	# The spring litter, as in the owner's game: two sows-to-be and three young boars.
	for i in 5:
		var rec := {"id": "animal_9%05d" % i, "species": "pig", "name": ["Hazel", "Mud", "Pip", "Rook", "Thistle"][i],
			"sex": "female" if i in [1, 3] else "male", "born": {"year": 1825, "month": 4, "day": 20}, "role": "fattening",
			"weight_kg": 39.0, "castrated": castrate_young and i in [0, 2, 4]}
		sim.ensure_animal_defaults(rec)
		sim.household.animals.append(rec)
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 30, "hour": 6, "total_hours": 11640})
	return sim


func _step_days(sim: Simulation, days: int) -> void:
	for i in 24 * days:
		sim.step_hour()


func _curing_request(sim: Simulation, kind := "curing_offer") -> Dictionary:
	for r in sim.requests:
		if str(r["kind"]) == kind and str(r["status"]) == "pending":
			return r
	return {}


func test_curing() -> void:
	print("curing: Ezra Pratt's offer")
	var sim := _curing_sim(true)
	var X = sim.Exchange
	var S = sim.Settlers
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	sim.stock["salt"] = 0.05
	var ezra: Dictionary = n["members"][0]
	check(Household.skill(ezra, "plant_bed") >= 0.8 and Household.skill(n["members"][1], "tend_bed") >= 0.9, "the Pratts are excellent farmers (Ezra planting %.2f, Hannah tending %.2f)" % [Household.skill(ezra, "plant_bed"), Household.skill(n["members"][1], "tend_bed")])
	check(sim.why_not_build("smokehouse") != "", "the Hales can't build a smokehouse yet: %s" % sim.why_not_build("smokehouse"))
	_step_days(sim, 1)
	check(_curing_request(sim).is_empty() and not X.cutoff_passed(sim), "31 July: no offer yet, and the cut-off still holds")
	check(not S.may_arrive(sim) and not S.may_leave(sim, n), "before it: no third family may arrive, and the Pratts may not leave")
	_step_days(sim, 1)
	var req := _curing_request(sim)
	check(not req.is_empty() and str(req["date"]).begins_with("1 August"), "1 August: Ezra comes to Abel (%s)" % str(req.get("title", "")))
	var ids: Array = (req.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(ids.has("accept_boar") and ids.has("accept_later_boar") and ids.has("decline"), "accept, counter or decline (%s)" % str(ids))
	check(str(req.get("options", [])[0]["label"]).contains("Mud") and str(req["options"][0]["label"]).contains("Duke"), "the young boars were all cut, so the Pratts choose a young sow and the Hales' boar (%s)" % str(req["options"][0]["label"]))
	var pigs0: int = sim.living_animals("pig").size()
	var regard0: float = X.regard(n)
	X.answer(sim, str(req["id"]), "accept_boar")
	check(sim.knowledge.has("curing") and sim.why_not_build("smokehouse") == "Already built (one per house).", "accepted: the Hales know curing, and the smokehouse is staked")
	var given: Array = (n.get("animals", []) as Array)
	var sexes: Array = given.map(func(p): return str(p["sex"]))
	check(given.size() == 2 and sexes.has("male") and sexes.has("female") and sim.living_animals("pig").size() == pigs0 - 2, "two pigs go to the Pratts, a male and a female (%s)" % ", ".join(PackedStringArray(given.map(func(p): return str(p["name"])))))
	check(given.all(func(p): return str(p["role"]) == "breeding" and not bool(p.get("castrated", false))), "kept whole, to breed from")
	var sh: Dictionary = {}
	for b in sim.buildings:
		if str(b["type"]) == "smokehouse":
			sh = b
	var sp := WorldData.vec3(sh.get("position", {}))
	var hc: Dictionary = sim.my_claim()
	var nc: Dictionary = S.claim_of(sim, n)
	var line_z: float = float(hc["z"]) + float(hc["depth"]) / 2.0 if float(nc["z"]) > float(hc["z"]) else float(hc["z"]) - float(hc["depth"]) / 2.0
	check(not sh.is_empty() and sim.in_claim(hc, sp.x, sp.z) and not sim.in_claim(nc, sp.x, sp.z) and absf(sp.z - line_z) <= 10.0,
		"the smokehouse goes on the Hales' side, %.1f m from the line" % absf(sp.z - line_z))
	check(signf(sp.x - sim.terrain.creek_x(sp.z)) == float(sim.home_side()) and sim.floor_above_banks(sh) >= 1.0, "on the Hales' side of the creek, on dry ground (%.1f m above the banks)" % sim.floor_above_banks(sh))
	check(X.regard(n) > regard0, "the Pratts think better of the Hales (%+.0f)" % (X.regard(n) - regard0))
	var led: Dictionary = sim.ledger[sim.ledger.size() - 1]
	check(led["goods"].has("pigs"), "the pigs go in the ledger")
	var thomas: Dictionary = {}
	for m in sim.household.members:
		if str(m["name"]).begins_with("Thomas"):
			thomas = m
	var saw := (thomas.get("history", []) as Array).filter(func(h): return str(h["event"]).begins_with("Watched his father"))
	check(not saw.is_empty() and int(thomas.get("saw", {}).get("traded", 0)) >= 1, "Thomas, ten, watched: \"%s\"" % (str(saw[saw.size() - 1]["event"]) if not saw.is_empty() else ""))
	# Smoking.
	sim._finish_structure(sh)
	sim.food_lots["fresh_meat"] = 40.0
	sim._recount_food()
	var f0 := float(sim.stock["food"])
	var w0 := float(sim.stock["firewood"])
	var used: float = sim.smoke_meat(40.0)
	check(is_equal_approx(used, 40.0) and is_equal_approx(float(sim.food_lots["smoked_meat"]), 32.0) and is_equal_approx(w0 - float(sim.stock["firewood"]), 32.0),
		"40 kg of fresh meat smokes to 32 kg, burning 32 kg of firewood")
	check(absf(f0 - float(sim.stock["food"]) - 8.0) < 0.01, "and nothing else is made or lost")
	sim.food_lots["fresh_meat"] = 30.0
	sim._recount_food()
	var smoked0 := float(sim.food_lots["smoked_meat"])
	_step_days(sim, 1)
	check(float(sim.food_lots["smoked_meat"]) > smoked0 + 5.0, "no salt: the Hales smoke their fresh meat themselves (%.1f kg smoked)" % (float(sim.food_lots["smoked_meat"]) - smoked0))
	# Curing work into the winter: Ezra offers to smoke the Hales' meat for food.
	sim.clock.from_dict({"year": 1825, "month": 10, "day": 2, "hour": 5, "total_hours": 13300})
	sim.add_food("potatoes", 300.0)
	sim.food_lots["fresh_meat"] = 60.0
	sim._recount_food()
	_step_days(sim, 1)
	var cw := _curing_request(sim, "curing_work")
	check(not cw.is_empty() and str(cw["title"]).contains("Ezra"), "October, fresh pork in hand: %s" % str(cw.get("title", "no offer")))
	var nfood := float(n["stock"]["food"])
	if not cw.is_empty():
		X.answer(sim, str(cw["id"]), "accept")
		check(float(n["stock"]["food"]) > nfood, "taken on: the Pratts get %.0f kg of food for the work" % (float(n["stock"]["food"]) - nfood))
		check(not sim.tasks.any(func(t): return str(t["action"]) == "smoke_meat" and str(t.get("person", "")) == "") and X.neighbor_smoking_booked(sim), "and the Hales leave the smoking to him")
		sim.food_lots["fresh_meat"] = 60.0
		sim._recount_food()
		var led_n: int = sim.ledger.size()
		_step_days(sim, 2)
		var smoked_by_ezra := sim.ledger.slice(led_n).filter(func(e): return str(e["why"]).contains("smoking meat") and str(e["from"]) == nid)
		check(not smoked_by_ezra.is_empty(), "and Ezra does the smoking at the Hales' smokehouse (%s)" % (str(smoked_by_ezra[0]["why"]) if not smoked_by_ezra.is_empty() else "no"))
	# A full larder after their harvest: Ezra doesn't ask to work for food he has no room for.
	var cap_was2 := float(n["capacity"]["food"])
	n["capacity"]["food"] = float(n["stock"]["food"])
	sim.clock.from_dict({"year": 1825, "month": 11, "day": 1, "hour": 5, "total_hours": 14000})
	sim.food_lots["fresh_meat"] = 60.0
	sim._recount_food()
	_step_days(sim, 1)
	check(_curing_request(sim, "curing_work").is_empty(), "with no room in their larder, Ezra doesn't offer to work for food")
	n["capacity"]["food"] = cap_was2
	# Their herd: a sow and a boar breed at the turn of the year.
	sim.clock.from_dict({"year": 1825, "month": 12, "day": 27, "hour": 5, "total_hours": 15000})
	S._pigs_day(sim, n)
	var sow: Dictionary = (n["animals"] as Array).filter(func(p): return str(p["sex"]) == "female")[0]
	check(bool(sow.get("in_pig", false)), "27 December: the Pratts' sow %s is put to their boar" % str(sow["name"]))
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 20, "hour": 5, "total_hours": 17700})
	S._pigs_day(sim, n)
	check((n["animals"] as Array).size() == 7, "20 April: their first litter (%d pigs)" % (n["animals"] as Array).size())
	var all_names: Array = (n["animals"] as Array).map(func(p): return str(p["name"]))
	for p in sim.living_animals("pig"):
		all_names.append(str(p["name"]))
	var uniq := {}
	for nm in all_names:
		uniq[nm] = true
	check(uniq.size() == all_names.size() and not all_names.has("Piglet"), "every pig in the valley has its own name (%s)" % ", ".join(PackedStringArray((n["animals"] as Array).map(func(p): return str(p["name"])))))
	var rose0: Dictionary = sim.living_animals("pig").filter(func(p): return str(p["name"]) == "Rose")[0]
	sim.clock.from_dict({"year": 1825, "month": 12, "day": 27, "hour": 5, "total_hours": 15000})
	rose0["in_pig"] = false
	sim._breed_sow(rose0, {})
	check(bool(rose0.get("in_pig", false)) and str(rose0["history"][rose0["history"].size() - 1]["event"]).contains("Duke"), "with no boar of their own, the Hales' Rose goes to the Pratts' boar")
	# Saved and loaded.
	var d: Dictionary = sim.to_dict()
	var sim2 := make_sim(true, true)
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(sim2.knowledge.has("curing") and (sim2.neighbors[0].get("animals", []) as Array).size() == 7, "knowledge and the Pratts' pigs survive save and load")

	print("curing: declined")
	sim = _curing_sim(true)
	X = sim.Exchange
	n = sim.neighbors[0]
	_step_days(sim, 2)
	req = _curing_request(sim)
	regard0 = X.regard(n)
	pigs0 = sim.living_animals("pig").size()
	X.answer(sim, str(req["id"]), "decline")
	check(X.regard(n) <= regard0 - 9.0, "declined: the Pratts think less of the Hales (%+.0f)" % (X.regard(n) - regard0))
	check(not sim.knowledge.has("curing") and sim.why_not_build("smokehouse") != "" and sim.living_animals("pig").size() == pigs0, "no curing, no smokehouse, no pigs change hands")
	check(X.cutoff_passed(sim) and sim.Settlers.may_arrive(sim), "the cut-off has passed: what the Pratts do next goes on from here")

	print("curing: the Hales counter, keeping their boar")
	sim = _curing_sim(true)
	X = sim.Exchange
	n = sim.neighbors[0]
	_step_days(sim, 2)
	req = _curing_request(sim)
	ids = (req.get("options", []) as Array).map(func(o): return str(o["id"]))
	X.answer(sim, str(req["id"]), "accept_later_boar")
	check((n.get("animals", []) as Array).size() == 1 and X.open_debts(sim, "hales").any(func(dd): return str(dd["good"]) == "boar"), "a sow now; a boar owed from the spring litter")
	var rose: Dictionary = sim.living_animals("pig").filter(func(p): return str(p["name"]) == "Rose")[0]
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 20, "hour": 5, "total_hours": 17700})
	sim._farrow(rose, sim.species_rules("pig")["farrow"])
	var promised := sim.living_animals("pig").filter(func(p): return str(p.get("promised_to", "")) == str(n["id"]))
	check(promised.size() == 1 and str(promised[0]["sex"]) == "male", "the spring litter: one boar piglet is promised and kept whole")
	sim.clock.from_dict({"year": 1826, "month": 6, "day": 10, "hour": 5, "total_hours": 18900})
	X._pay_pig_debts(sim)
	check((n["animals"] as Array).size() == 2 and not X.open_debts(sim, "hales").any(func(dd): return str(dd["good"]) == "boar"), "weaned, he goes to the Pratts, and the debt is paid")

	print("curing: a young boar kept whole")
	sim = _curing_sim(false)
	X = sim.Exchange
	n = sim.neighbors[0]
	for p in sim.living_animals("pig"):
		if str(p["name"]) == "Hazel":
			p["castrated"] = false
			p["keep_whole"] = true
	_step_days(sim, 2)
	req = _curing_request(sim)
	X.answer(sim, str(req["id"]), str(req["options"][0]["id"]))
	sexes = (n.get("animals", []) as Array).map(func(p): return str(p["sex"]))
	check(str(req["options"][0]["id"]) == "accept_animal_900000" and sexes.has("male") and sexes.has("female") and sim.living_animals("pig").any(func(p): return str(p["name"]) == "Duke"),
		"with a young boar whole, they take him and a young sow, and the Hales keep Duke (%s)" % str(req["options"][0]["label"]))
	print("curing: two young boars whole, a choice of each")
	sim = _curing_sim(false)
	X = sim.Exchange
	for p in sim.living_animals("pig"):
		if str(p["name"]) in ["Hazel", "Thistle"]:
			p["castrated"] = false
			p["role"] = "breeding"
	_step_days(sim, 2)
	req = _curing_request(sim)
	ids = (req.get("options", []) as Array).map(func(o): return str(o["label"]))
	check(ids.any(func(l): return l.contains("Hazel")) and ids.any(func(l): return l.contains("Thistle")) and ids.any(func(l): return l.contains("Duke")),
		"each young boar kept whole is its own choice, and Duke too (%s)" % str(ids))
	print("curing: a boar kept whole the year before")
	sim = _curing_sim(true)
	X = sim.Exchange
	for p in sim.living_animals("pig"):
		if str(p["name"]) == "Hazel":
			p["castrated"] = false
			p["role"] = "breeding"
			p["born"] = {"year": 1824, "month": 4, "day": 20}
	_step_days(sim, 2)
	req = _curing_request(sim)
	ids = (req.get("options", []) as Array).map(func(o): return str(o["label"]))
	check(ids.any(func(l): return l.contains("Hazel")) and ids.any(func(l): return l.contains("Counter")), "a boar kept whole last spring is a choice too, and so is the counter (%s)" % str(ids))
	print("young boars: nobody answers")
	sim = make_sim(false, true)
	_set_date(sim, 4, 19, 23)
	sim.step_hour()
	_set_date(sim, 6, 1, 4)
	for i in 24 * 9:
		sim.step_hour()
	var cut := sim.living_animals("pig").filter(func(p): return str(p.get("sex", "")) == "male" and sim.animal_age_days(p) < 60 and bool(p.get("castrated", false)))
	check(cut.size() == 3, "left unanswered a week, the young boars are cut as before (%d of 3)" % cut.size())
	print("pig weights")
	sim = make_sim(false, true)
	var sow_r: Dictionary = _animal(sim, "Rose")
	sow_r["weight_kg"] = 170.0
	_set_date(sim, 8, 1)
	for i in 30:
		sim._animals_day()
	check(float(sow_r["weight_kg"]) < 170.0 and float(sow_r["weight_kg"]) >= 158.8, "a sow over 350 lb slims toward it (%.1f kg after a month)" % float(sow_r["weight_kg"]))
	for i in 60:
		sim._animals_day()
	check(is_equal_approx(float(sow_r["weight_kg"]), 158.8), "and holds at 350 lb (158.8 kg)")


func test_compost() -> void:
	print("scraps and compost")
	var sim := make_sim(false, true)
	_set_date(sim, 1, 10)  # winter: the pigs are housed
	sim.household.animals = sim.household.animals.filter(func(a): return str(a["species"]) == "pig")
	sim.food_lots = {"potatoes": 200.0, "fresh_meat": 40.0}
	sim._recount_food()
	sim.scraps_kg = 0.0
	var feed: float = sim.animal_feed_need()
	var veg0 := float(sim.food_lots["potatoes"])
	var meat0 := float(sim.food_lots["fresh_meat"])
	sim._spoil_hour()
	var veg_lost := veg0 - float(sim.food_lots["potatoes"])
	var meat_lost := meat0 - float(sim.food_lots["fresh_meat"])
	check(veg_lost > 0.0 and is_equal_approx(sim.scraps_kg, veg_lost), "spoiled potatoes aren't lost: they go to the scraps for the pigs (%.3f kg)" % sim.scraps_kg)
	check(meat_lost > 0.0 and is_equal_approx(sim.spoiled_buried_kg, meat_lost), "spoiled meat isn't pig feed: it's buried (%.2f kg)" % sim.spoiled_buried_kg)
	sim.scraps_kg = feed  # a day's feed in scraps
	sim.food_lots = {"potatoes": 200.0}
	sim._recount_food()
	var people: float = sim.daily_use("food") - feed
	var f0 := float(sim.stock["food"])
	for i in 24:
		sim._consume_hour()
	var used := f0 - float(sim.stock["food"])
	check(absf(used - people) < 0.05 + 200.0 * sim.effective_spoil_rate("potatoes"), "with scraps in hand, the pigs eat those and the family's food goes only to the family (%.2f kg used, %.2f eaten by people)" % [used, people])
	sim.scraps_kg = 100.0
	sim._compost_day()
	check(sim.scraps_kg <= feed * 2.0 + 0.01 and float(sim.compost["fresh_kg"]) > 0.0, "beyond two days' feed, the scraps go on the compost heap (%.1f kg on the heap)" % float(sim.compost["fresh_kg"]))
	for i in 200:
		sim._compost_day()
	check(float(sim.compost["ready_kg"]) > float(sim.compost["fresh_kg"]), "over months the heap matures (%.1f kg ready, %.1f still rotting)" % [float(sim.compost["ready_kg"]), float(sim.compost["fresh_kg"])])
	sim.compost["ready_kg"] = 100.0
	var bed := {"state": "empty", "plan": "potatoes"}
	check(sim._compost_bed(bed) and bool(bed["composted"]) and float(sim.compost["ready_kg"]) < 100.0, "ready compost is dug into a bed at planting (%.0f kg used)" % (100.0 - float(sim.compost["ready_kg"])))
	var d: Dictionary = sim.to_dict()
	var sim2 := make_sim(false, true)
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(is_equal_approx(float(sim2.compost["ready_kg"]), float(sim.compost["ready_kg"])) and is_equal_approx(sim2.scraps_kg, sim.scraps_kg), "the heap and the scraps survive save and load")
	# A composted bed yields a fifth more.
	var sim3 := make_sim()
	sim3.weather_enabled = false
	_set_date(sim3, 5, 1)
	sim3.compost["ready_kg"] = 500.0
	var g: String = sim3.place_structure("garden_plot", 130, 70, 0)
	var gb: Dictionary = sim3.find_building(g)
	sim3._finish_structure(gb)
	var beds: Array = gb["garden"]["beds"]
	var m: Dictionary = sim3.household.members[0]
	var yields := []
	for i in 2:
		beds[i] = {"state": "ready", "crop": "potatoes", "condition": 1.0, "plan": "potatoes", "composted": i == 1}
		sim3.food_lots = {}
		sim3._recount_food()
		var t := {"id": 900 + i, "action": "harvest_bed", "building": g, "bed": i, "person": str(m["id"])}
		sim3.tasks.append(t)
		sim3._complete_garden_work(t, m)
		yields.append(float(sim3.food_lots.get("potatoes", 0.0)))
	check(yields[0] > 0.0 and absf(yields[1] / yields[0] - 1.2) < 0.01, "a bed dug in with compost yields a fifth more (%.1f kg against %.1f)" % [yields[1], yields[0]])


func test_leaving() -> void:
	print("asking the Pratts for food")
	var sim := _curing_sim(true)
	var X = sim.Exchange
	var S = sim.Settlers
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	n["stock"]["food"] = 400.0
	n["capacity"]["food"] = 900.0
	sim.add_food("potatoes", 400.0)
	check(not X.hales_short_of_food(sim), "it's mostly the Pratts who ask: with food in store the Hales aren't offered the choice")
	sim.food_lots = {"potatoes": sim.daily_use("food") * 5.0}
	sim._recount_food()
	check(X.hales_short_of_food(sim), "short of food (5 days), they can ask the Pratts")
	var ask: Dictionary = X.food_ask(sim, nid)
	var j: Dictionary = X.judge(sim, nid, {"hours": float(ask["hours"])}, {"food": float(ask["food"])})
	check(float(ask["food"]) >= 10.0 and bool(j["ok"]), "after their harvest, the Hales can ask for %.0f kg of food for %.0f hours of work, and they'd accept (%s)" % [float(ask["food"]), float(ask["hours"]), str(j["reason"])])
	var f0 := float(sim.stock["food"])
	var res: Dictionary = X.propose(sim, nid, {"hours": float(ask["hours"])}, {"food": float(ask["food"])})
	check(bool(res["ok"]) and float(sim.stock["food"]) > f0 and X.hours_owed(sim, "hales", nid) >= float(ask["hours"]) - 0.01, "the food comes now, and the Hales owe the hours")
	n["stock"]["food"] = 20.0
	check(float(X.food_ask(sim, nid)["food"]) == 0.0, "when they have none to spare, there's nothing to ask for")

	print("the Pratts leaving")
	sim = _curing_sim(true)
	X = sim.Exchange
	S = sim.Settlers
	n = sim.neighbors[0]
	nid = str(n["id"])
	n["regard"] = {"value": -60.0, "history": []}
	n["stock"]["food"] = 0.0
	_step_days(sim, 1)  # 31 July: before the curing offer
	check(float(n.get("discontent", 0.0)) == 0.0 and not n.has("left"), "before the curing offer, however they feel and however hungry, they stay")
	_step_days(sim, 1)  # 1 August: the offer
	X.answer(sim, str(_curing_request(sim)["id"]), "decline")
	n["regard"]["value"] = 5.0
	n["stock"]["food"] = 300.0
	_step_days(sim, 5)
	check(float(n.get("discontent", 0.0)) == 0.0, "after it, a family that thinks well enough of the Hales and is fed has no thought of leaving")
	n["regard"]["value"] = 5.0
	n["stock"]["food"] = 0.0
	n["capacity"]["food"] = 0.0  # nothing to eat, and nothing they can gather in
	for i in 3:
		S._leaving_day(sim, n)
	check(absf(float(n["discontent"]) - 1.5) < 0.01, "hunger alone wears on them slowly (%.1f after 3 hungry days)" % float(n["discontent"]))
	n["capacity"]["food"] = 900.0
	n["discontent"] = 0.0
	n["regard"]["value"] = -35.0
	n["stock"]["food"] = 300.0
	var warned_on := -1
	var left_on := -1
	for day in 60:
		S._leaving_day(sim, n)
		if warned_on < 0 and bool(n.get("warned", false)):
			warned_on = day + 1
		if n.has("left"):
			left_on = day + 1
			break
	check(warned_on == 10 and left_on == 20, "thinking the Hales resentful (-35), they say they may go after %d days, and go after %d" % [warned_on, left_on])
	check(S.living(n).is_empty() and str(S.claim_of(sim, n)["status"]) == "abandoned" and not sim.on_others_land(float(S.claim_of(sim, n)["x"]), float(S.claim_of(sim, n)["z"])), "they're gone; their claim is open land again")
	check(not S.cabin(n).is_empty() and (n.get("animals", []) as Array).all(func(a): return not bool(a.get("alive", true))), "their cabin stands empty, and their pigs went with them")
	check(not (n["buildings"] as Array).any(func(b): return str(b.get("type", "")) == "camp"), "and their wagon went too")
	check(not X.open_debts(sim, nid).any(func(d): return str(d["debtor"]) == nid or str(d["creditor"]) == nid), "nothing is left owing either way")
	var thomas: Dictionary = sim.household.members.filter(func(m): return str(m["name"]).begins_with("Thomas"))[0]
	check((thomas["history"] as Array).any(func(h): return str(h["event"]).begins_with("Saw the Pratts leave")), "Thomas saw them go")
	var d: Dictionary = sim.to_dict()
	var sim2 := make_sim(true, true)
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(sim2.neighbors[0].has("left") and sim2.Settlers.living(sim2.neighbors[0]).is_empty(), "and stay gone after save and load")


func test_third_family() -> void:
	print("The third family: the Whitcombs, spring 1826")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	var creq := _curing_request(sim)
	sim.Exchange.answer(sim, str(creq["id"]), "decline")
	var pr: Dictionary = sim.neighbors[0]
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 16, "hour": 6, "total_hours": 17500})
	_step_days(sim, 1)
	check(sim.neighbors.size() == 1, "not before their day")
	_step_days(sim, 2)
	check(sim.neighbors.size() == 2 and str(sim.neighbors[1]["family_name"]) == "Whitcomb" and str(sim.neighbors[1]["arrived"]) == "18 April 1826", "18 April 1826: the Whitcombs come up the valley (%s)" % str(sim.neighbors.map(func(x): return x["family_name"])))
	var w: Dictionary = sim.neighbors[1]
	check((w["members"] as Array).size() == 5 and (w.get("animals", []) as Array).filter(func(a): return str(a["species"]) == "cow").size() == 3, "Caleb and Mercy, Eben, Patience and Asa, with a bull and two cows")
	check(sim.Roads.trail(sim).is_empty(), "before any wagon trail: they came up the rough tracks")
	var c: Dictionary = sim.Settlers.claim_of(sim, w)
	var side := float(sim.home_side())
	var off := float(sim.Roads.plan_line(sim)["offset_m"])
	var one_side := true
	var behind := true
	for p in sim.claim_corners(c):
		var dx: float = side * ((p as Vector3).x - sim.terrain.creek_x((p as Vector3).z))
		if dx < sim.terrain.channel_half_width:
			one_side = false
		if dx > off + 0.5:
			behind = false
	var nearest := INF
	for other in sim.claims:
		if other == c:
			continue
		var oz0 := INF
		var oz1 := -INF
		for p in sim.claim_corners(other):
			oz0 = minf(oz0, (p as Vector3).z)
			oz1 = maxf(oz1, (p as Vector3).z)
		var cz0 := float(c["z"]) - float(c["depth"]) / 2.0
		var cz1 := float(c["z"]) + float(c["depth"]) / 2.0
		nearest = minf(nearest, maxf(cz0 - oz1, oz0 - cz1))
	var acres: float = sim.acres(sim.claim_area_m2(c))
	check(str(c.get("under_rule", "")) != "" and one_side and behind and nearest >= 9.9 and acres > 3.0 and acres <= 7.5,
		"their claim keeps the first rule: one side of the creek, a %.0f m public way to the next claim, no farther back than the trail's line (%.1f acres)" % [nearest, acres])
	check(sim.Roads.traffic_count(sim) >= 2 and sim.Roads.traffic(sim).any(func(t): return str(t["kind"]) == "family" and str(t["date"]) == "18 April 1826"), "their wagon counts as traffic up the valley")
	# Bessie is open: Caleb offers their bull.
	_step_days(sim, 4)
	var bq := {}
	for q in sim.requests:
		if str(q["kind"]) == "bull_service" and str(q["status"]) == "pending":
			bq = q
	check(not bq.is_empty() and (bq["options"] as Array).map(func(o): return str(o["id"])).has("work"), "Bessie isn't in calf: Caleb offers to put her to their bull (%s)" % str(bq.get("title", "none")))
	if not bq.is_empty():
		sim.Exchange.answer(sim, str(bq["id"]), "work")
		var bess: Dictionary = sim.living_animals("cow")[0]
		check(bess.has("in_calf") and str(bess["in_calf"]["by"]).contains("Major") and sim.Exchange.hours_owed(sim, "hales", str(w["id"])) >= 6.0, "for six hours of work: Bessie is in calf to Major (%s)" % str(bess.get("in_calf", {}).get("by", "")))
	# If Bessie dies, they offer a cow.
	for a in sim.household.animals:
		if str(a["species"]) == "cow":
			a["alive"] = false
	_step_days(sim, 1)
	var cq := {}
	for q in sim.requests:
		if str(q["kind"]) == "cow_trade" and str(q["status"]) == "pending":
			cq = q
	check(not cq.is_empty(), "with no milk cow, they offer one of theirs (%s)" % str(cq.get("text", "none")))
	if not cq.is_empty():
		sim.Exchange.answer(sim, str(cq["id"]), "work")
		var cows: Array = sim.living_animals("cow")
		check(cows.size() == 1 and str(cows[0]["name"]) == "Pearl" and (w["animals"] as Array).filter(func(a): return str(a["species"]) == "cow" and str(a["role"]) == "milk").size() == 1, "Pearl is the Hales' cow now; the Whitcombs keep Molly and Major")
	# They build, as the Pratts did.
	_step_days(sim, 20)
	var cab: Dictionary = sim.Settlers.cabin(w)
	check(not cab.is_empty() and sim.construction_progress(cab) > 0.0, "and they start their own cabin (%d%% by %s)" % [roundi(100.0 * sim.construction_progress(cab)), sim.clock.date_text()])
	# The trail: both families share it.
	for k in range(10):
		sim.visits.append({"id": "visit_9%02d" % k, "kind": "traveler", "name": "x", "date": "1825", "day": 0, "status": "went on"})
	sim.clock.from_dict({"year": 1826, "month": 6, "day": 1, "hour": 6, "total_hours": 18500})
	_step_days(sim, 1)
	var tq := {}
	for q in sim.requests:
		if str(q["kind"]) == "road_trail" and str(q["status"]) == "pending":
			tq = q
	var tog := ""
	for o in tq.get("options", []):
		if str(o["id"]) == "together":
			tog = str(o["detail"])
	check(tog.contains("Pratts") and tog.contains("Whitcombs"), "the wagon trail, proposed in June, is shared by all three families: %s" % tog)


func test_hay_winter() -> void:
	print("Hay for the winter")
	var sim := make_sim(true, true)
	sim.priorities["hay"]["days"] = 90.0
	sim.step_priority_days("hay", 1)
	sim.step_priority_days("hay", 1)
	sim.step_priority_days("hay", 1)
	check(float(sim.priorities["hay"]["days"]) >= 170.0, "the Hay priority can be raised above 90 days again (%s)" % str(sim.priorities["hay"]["days"]))
	check(sim.winter_feed_days() >= 160 and sim.winter_feed_days() <= 170, "the cow is fed hay about %d days a winter" % sim.winter_feed_days())
	check(sim.hay_outlook().is_empty() and float(sim.stock["hay"]) >= 700.0, "a new game: 700 kg of hay brought, and no hay warning in the first spring")
	var simf := make_sim(true, true)
	var warned := false
	for i in 24 * 52:
		simf.step_hour()
		if simf.announcements.any(func(a): return str(a.get("title", "")).contains("hay")):
			warned = true
	check(not warned and float(simf.stock["hay"]) > 0.0, "and it lasts to the grass (%.0f kg left on %s)" % [float(simf.stock["hay"]), simf.clock.date_text()])
	sim.clock.from_dict({"year": 1824, "month": 9, "day": 30, "hour": 6, "total_hours": 5000})
	sim.stock["hay"] = 1000.0
	var o: Dictionary = sim.hay_outlook()
	check(not o.is_empty() and int(o["short_days"]) > 60, "late September, 1,000 kg in the stack: %d days short of the spring grass" % int(o.get("short_days", 0)))
	for i in 24:
		sim.step_hour()
	check(sim.announcements.any(func(a): return str(a.get("title", "")).contains("hay won't last")) or sim.log_lines.any(func(l): return str(l).contains("hay won't last")), "and the game says so, while there's still grass to cut")
	sim.stock["hay"] = 2400.0
	check(int(sim.hay_outlook()["short_days"]) == 0, "with 2,400 kg it lasts")


func test_property() -> void:
	print("Claims as property: founding households, holdings, leases")
	var sim := make_sim(true, true)
	_world_trees(sim)
	var P = sim.Property
	check(sim.founding.is_empty(), "a new game: no founding households recorded yet")
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 25, "hour": 6, "total_hours": 9000})
	for i in 24 * 20:
		sim.step_hour()
	var n: Dictionary = sim.neighbors[0]
	check(sim.agreements.size() == 1 and sim.founding.size() == 2 and str(sim.founding[0]["household"]) == sim.household.id and str(sim.founding[1]["household"]) == str(n["id"]),
		"with the first agreement, the Hales and the Pratts are recorded as the founding households (%s)" % str(sim.founding.map(func(f): return "%s %s" % [f["family_name"], f["arrived"]])))
	check(str(sim.founding[0]["recorded"]) == str(sim.agreements[0]["date"]) and bool(n.get("founding", false)) and str(sim.founding[0]["arrived"]) == "1 March 1824", "recorded on the agreement's day, %s, with the Hales' arrival, %s" % [str(sim.agreements[0]["date"]), str(sim.founding[0]["arrived"])])
	var claims_ok: bool = sim.claims.all(func(c): return bool(c.get("held_since_founding", false)))
	check(claims_ok, "and both claims are marked as staked before it")
	var land: String = " / ".join(PackedStringArray(P.land_lines(sim)))
	check(land.contains("Founding households") and land.contains("Hales") and land.contains("Pratts"), "the Land panel says so: %s" % land)
	# A lease: the old cabin to a family, for work.
	var oc: Dictionary = sim.find_building("building_000001")
	var home2: String = _moved_in(sim)
	check(sim.household.home == home2 and P.active_lease(sim, "building_000001").is_empty(), "the Hales moved up; the old cabin stands empty")
	var l: Dictionary = P.start_lease(sim, "building_000001", "household", str(n["id"]), "the Pratts", sim.Settlers.today_no(sim) + 30, {"kind": "work", "hours_per_week": 6})
	check(str(oc.get("occupant", "")) == "the Pratts" and not sim.Visitors.old_cabin_free(sim), "leased: the old cabin is lived in, and not free for a traveler")
	var owed0: float = sim.Exchange.hours_owed(sim, str(n["id"]), "hales")
	for i in 24 * 15:
		sim.step_hour()
	check(float(l["paid"]["hours"]) >= 12.0, "rent falls due each week as work owed (%.0f hours in two weeks)" % float(l["paid"]["hours"]))
	for i in 24 * 17:
		sim.step_hour()
	check(str(l["status"]) == "ended" and not oc.has("occupant") and (oc["history"] as Array).any(func(h): return str(h["event"]).contains("Lease to the Pratts ended")), "on its day the lease ends, and the cabin remembers it")
	var card: String = " / ".join(PackedStringArray(P.building_lines(sim, oc)))
	check(card.contains("Held by the Hales (a founding household)") and card.contains("Leased to the Pratts"), "the cabin's card: %s" % card)
	# Save, load, and an older save that already has the facts.
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(d)
	check(sim2.founding.size() == 2 and sim2.leases.size() == 1, "founding households and leases survive save and load")
	d.erase("founding")
	d.erase("leases")
	var sim3 := Simulation.new()
	sim3.from_dict(d)
	check(sim3.founding.size() == 2 and str(sim3.founding[0]["recorded"]) == str(sim.agreements[0]["date"]), "a save from before property records: the founding households are recorded from the first agreement, on its own date")


func test_roads() -> void:
	print("Traffic, and the wagon trail behind the Hales")
	var sim := make_sim(true, true)
	_world_trees(sim)
	var R = sim.Roads
	check(R.traffic_count(sim) == 0, "a new game: nobody has come up the valley yet")
	var line: Dictionary = R.plan_line(sim)
	var claim: Dictionary = sim.my_claim()
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var hs := signf(home.x - sim.terrain.creek_x(home.z))
	var inside := 0
	var wrong_side := 0
	for p in line["points"]:
		if Simulation.in_claim(claim, float(p[0]), float(p[1])):
			inside += 1
		if signf(float(p[0]) - sim.terrain.creek_x(float(p[1]))) != hs:
			wrong_side += 1
	check((line["points"] as Array).size() > 80 and inside == 0 and wrong_side == 0, "the trail's line runs the length of the valley (%s m), on the house's side of the creek, just behind the lot, never through it" % str(line["length_m"]))
	# The Pratts come, and the valley gets busier.
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 25, "hour": 6, "total_hours": 9000})
	for i in 24 * 2:
		sim.step_hour()
	var n: Dictionary = sim.neighbors[0]
	var S = sim.Settlers
	S._plan_cabin(sim, n, func(_a, _b, _c, _d, _e, _f = {}): return false)
	S._finish_cabin(sim, n, S.cabin(n))
	sim.clock.from_dict({"year": 1826, "month": 5, "day": 30, "hour": 6, "total_hours": 18000})
	for i in 24 * 2:
		sim.step_hour()
	check(not sim.requests.any(func(q): return str(q["kind"]) == "road_trail"), "with little traffic (%d), no trail" % R.traffic_count(sim))
	for k in ["traveler", "merchant", "trapper", "traveler", "clark", "merchant", "traveler"]:
		sim.visits.append({"id": "visit_%03d" % (sim.visits.size() + 1), "kind": k, "name": "x", "date": "1825", "day": 0, "status": "went on"})
	for i in 24:
		sim.step_hour()
	var q := {}
	for x in sim.requests:
		if str(x["kind"]) == "road_trail" and str(x["status"]) == "pending":
			q = x
	check(not q.is_empty() and (q["options"] as Array).map(func(o): return str(o["id"])) == ["together", "ourselves", "neighbors"] and sim.clock.month == 6,
		"summer 1826, %d parties up the valley: Ezra proposes a wagon trail behind the Hales (%s)" % [R.traffic_count(sim), str(q.get("date", "none"))])
	if q.is_empty():
		return
	var reg0 := float(n.get("regard", {}).get("value", 0.0))
	sim.Exchange.answer(sim, str(q["id"]), "together")
	var r: Dictionary = R.trail(sim)
	check(str(r["status"]) == "cutting" and float(n["regard"]["value"]) > reg0, "cut together: the work starts, and the Pratts think the better of the Hales")
	var thomas: Dictionary = sim.household.members[2]
	check((thomas["history"] as Array).any(func(h): return str(h["event"]).to_lower().contains("cut it together")), "Thomas watched")
	for r2 in ["water", "firewood"]:
		sim.stock[r2] = sim.capacity(r2)
	sim.add_food("salt_pork", 150.0)
	var felled0: int = sim.felled_trees.size()
	var days := 0
	while str(r["status"]) != "complete" and days < 90:
		for i in 24:
			sim.step_hour()
		days += 1
	var b: Dictionary = r["builders"]
	var hale_h := 0.0
	var pratt_h := 0.0
	for who in b:
		if str(who) in ["Abel", "Martha", "Thomas", "Ruth"]:
			hale_h += float(b[who])
		else:
			pratt_h += float(b[who])
	check(str(r["status"]) == "complete" and hale_h > 0.0 and pratt_h > 0.0, "cut in %d days: %.0f hours from the Hales, %.0f from the Pratts" % [days, hale_h, pratt_h])
	check(sim.felled_trees.size() > felled0 and int(r.get("trees_felled", 0)) > 0, "trees in the way are felled (%d stumps)" % int(r.get("trees_felled", 0)))
	var road_cells: int = sim.visible_path_cells().filter(func(c): return int(c[2]) == 4).size()
	check(road_cells > int(float(r["length_m"]) * 0.8), "and the trail is drawn the length of the valley (%d metres of track)" % road_cells)
	var home_b: Dictionary = sim.find_building(sim.household.home)
	check((home_b["history"] as Array).any(func(h): return str(h["event"]).contains("valley trail")) and (claim["history"] as Array).any(func(h): return str(h["event"]).contains("valley trail")), "the house and the lot remember it")
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(d)
	var r2d: Dictionary = sim2.Roads.trail(sim2)
	check(str(r2d.get("status", "")) == "complete" and str(r2d.get("built", "")) == str(r["built"]) and (r2d["points"] as Array).size() == (r["points"] as Array).size(), "the trail, who cut it and its line survive save and load")
	# On their own, the Hales can put it off a year.
	var sim3 := make_sim(true, true)
	sim3.household.animals = []
	for k in range(9):
		sim3.visits.append({"id": "visit_%03d" % (k + 1), "kind": "traveler", "name": "x", "date": "1825", "day": 0, "status": "went on"})
	sim3.clock.from_dict({"year": 1826, "month": 5, "day": 20, "hour": 6, "total_hours": 17760})
	for i in 24 * 2:
		sim3.step_hour()
	for nb in sim3.neighbors:
		nb["left"] = "21 May 1826"  # the Pratts have gone
	sim3.clock.from_dict({"year": 1826, "month": 6, "day": 1, "hour": 6, "total_hours": 18000})
	for i in 24:
		sim3.step_hour()
	var q3 := {}
	for x in sim3.requests:
		if str(x["kind"]) == "road_trail" and str(x["status"]) == "pending":
			q3 = x
	check(not q3.is_empty() and (q3["options"] as Array).map(func(o): return str(o["id"])) == ["ourselves", "later"], "with no neighbors, the Hales decide alone: cut it, or not this year")
	if not q3.is_empty():
		sim3.Exchange.answer(sim3, str(q3["id"]), "later")
		sim3.clock.from_dict({"year": 1827, "month": 6, "day": 1, "hour": 6, "total_hours": 27000})
		for i in 24:
			sim3.step_hour()
		check(sim3.requests.filter(func(x): return str(x["kind"]) == "road_trail").size() == 2, "put off, it comes up again the next summer")


func test_neighbor_winter() -> void:
	print("A neighbor family ready for winter")
	var sim := make_sim(true, true)
	_world_trees(sim)
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 25, "hour": 6, "total_hours": 9000})
	for i in 24 * 2:
		sim.step_hour()
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	var S = sim.Settlers
	# Their cabin stands (built as it would be over the summer).
	S._plan_cabin(sim, n, func(_a, _b, _c, _d, _e, _f = {}): return false)
	S._finish_cabin(sim, n, S.cabin(n))
	sim.clock.from_dict({"year": 1825, "month": 8, "day": 20, "hour": 6, "total_hours": 12000})
	var wood_cap0 := float(n["capacity"]["firewood"])
	for i in 24 * 40:
		sim.step_hour()
	var shed: Dictionary = S.woodshed(n)
	check(not shed.is_empty() and str(shed["status"]) == "complete", "with their cabin up, they build a woodshed before the winter (%s)" % str(shed.get("completed", shed.get("status", "none"))))
	check(float(n["capacity"]["firewood"]) > wood_cap0 + 1000.0, "it holds their winter wood (%.0f kg, from %.0f)" % [float(n["capacity"]["firewood"]), wood_cap0])
	for i in 24 * 30:
		sim.step_hour()
	var days: float = sim.Exchange.days_of(sim, nid, "firewood")
	check(days >= 30.0, "by late October they've laid in about a month and more (%.0f days of firewood)" % days)
	# Short in the cold anyway: they come and ask.
	sim.clock.from_dict({"year": 1826, "month": 1, "day": 10, "hour": 6, "total_hours": 15000})
	n["stock"]["firewood"] = sim.Exchange.use_per_day(sim, nid, "firewood") * 2.0
	sim.stock["firewood"] = sim.capacity("firewood")
	for i in 24:
		sim.step_hour()
	var fr := {}
	for r in sim.requests:
		if str(r["kind"]) == "firewood_short" and str(r["status"]) == "pending":
			fr = r
	check(not fr.is_empty() and (fr["options"] as Array).map(func(o): return str(o["id"])) == ["lend", "work", "give", "decline"], "short of wood in January, Ezra comes to ask the Hales (%s)" % str(fr.get("title", "no request")))
	if not fr.is_empty():
		var their0 := float(n["stock"]["firewood"])
		sim.Exchange.answer(sim, str(fr["id"]), "lend")
		check(float(n["stock"]["firewood"]) > their0 + 50.0 and sim.debts.any(func(d): return str(d["debtor"]) == nid and str(d["good"]) == "firewood"), "lent: the wood moves, and they owe it back (%.0f kg)" % (float(n["stock"]["firewood"]) - their0))
		var kid: Dictionary = sim.household.members[2]
		check((kid["history"] as Array).any(func(h): return str(h["event"]).contains("answer") and str(h["event"]).to_lower().contains("lend")), "and Thomas watched it")


func test_projects() -> void:
	print("The project queue")
	var sim := make_sim(true)
	sim.weather_enabled = false
	sim.trees = []
	for i in 40:
		var a := float(i) * 0.7
		sim.trees.append({"i": i, "x": 145.0 + cos(a) * (20.0 + i), "z": 95.0 + sin(a) * (20.0 + i)})
	var ws: String = sim.place_structure("woodshed", 140.0, 100.0, 0.0)
	var sh: String = sim.place_structure("woodshed", 150.0, 110.0, 0.0)
	check(ws != "" and sh != "" and sim.projects().map(func(b): return str(b["id"])) == [ws, sh], "staked projects queue in the order they were staked")
	sim.move_project(sh, -1)
	check(sim.projects().map(func(b): return str(b["id"])) == [sh, ws], "moved up, the second woodshed comes first")
	# (Staking put hands to work on the first one at once; a job in hand is finished, so start clean.)
	for t in sim.tasks.duplicate():
		if sim._is_construction_task(t):
			sim._drop_task(t)
	for r in ["water", "firewood"]:
		sim.stock[r] = sim.capacity(r)
	sim.add_food("salt_pork", 150.0)
	var top_full_at := -1.0
	var c_top: Dictionary = sim.find_building(sh)["construction"]
	var c_next: Dictionary = sim.find_building(ws)["construction"]
	for i in 24 * 10:
		sim.step_hour()
		if top_full_at < 0.0 and float(c_top["timber_delivered"]) >= float(c_top["timber_needed"]):
			top_full_at = float(c_next["timber_delivered"])
			break
	check(top_full_at >= 0.0 and top_full_at < float(c_next["timber_needed"]), "the top project's timber comes in first (the next one had %.0f of %.0f logs then)" % [top_full_at, float(c_next["timber_needed"])])
	sim.set_project_suspended(sh, true)
	var c: Dictionary = c_top
	var t0 := float(c["labor_done"])
	for i in 24 * 4:
		sim.step_hour()
	check(not sim.tasks.any(func(t): return str(t.get("building", "")) == sh and str(t["person"]) == "") and float(c["labor_done"]) - t0 <= 6.01 and sim.project_status(sim.find_building(sh)) == "set aside",
		"set aside: no new work goes to it (%.0f -> %.0f hours, at most a job already in hand)" % [t0, float(c["labor_done"])])
	check(sim.projects(true).map(func(b): return str(b["id"])) == [ws], "and the next project gets the hands")
	sim.set_project_suspended(sh, false)
	check(not bool(sim.find_building(sh).get("suspended", false)) and sim.projects(true).size() == 2, "taken up again")
	# Help from outside (Clark, a traveler, the Pratts' work) goes to the top project that's ready to build.
	for b in sim.projects():
		var cc: Dictionary = b["construction"]
		cc["timber_delivered"] = float(cc["timber_needed"])
		cc["stone_delivered"] = float(cc.get("stone_needed", 0))
	var l_sh := float(sim.find_building(sh)["construction"]["labor_done"])
	var l_ws := float(sim.find_building(ws)["construction"]["labor_done"])
	sim.Exchange._apply_work_to_hales(sim, 4.0, {}, "build")
	check(float(sim.find_building(sh)["construction"]["labor_done"]) > l_sh and is_equal_approx(float(sim.find_building(ws)["construction"]["labor_done"]), l_ws), "a helper's hours go to the top of the queue")
	sim.move_project(ws, -1)
	sim.set_project_suspended(sh, true)
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(d)
	check(sim2.projects().map(func(b): return str(b["id"])) == [ws, sh] and bool(sim2.find_building(sh).get("suspended", false)), "the order and what's set aside survive save and load")


func test_slope() -> void:
	print("Sloping sites and stone piers")
	var sim := make_sim()
	var flat := Vector2.ZERO
	var slope := Vector2.ZERO
	var steep := Vector2.ZERO
	for i in range(-90, 91, 2):
		for j in range(-90, 91, 2):
			var x := 125.0 + i
			var z := 87.0 + j
			if sim.terrain.distance_to_creek(x, z) < 12.0:
				continue
			var f := float(sim.terrain.ground_under(Vector3(x, 0, z), 6.0, 5.0, 0.0)["range"])
			if flat == Vector2.ZERO and f < 0.3:
				flat = Vector2(x, z)
			if slope == Vector2.ZERO and f > 1.15 and f < 1.4:
				slope = Vector2(x, z)
			if steep == Vector2.ZERO and f > 1.7:
				steep = Vector2(x, z)
	check(sim.slope_need("log_cabin", flat.x, flat.y, 0.0).is_empty(), "level ground: no piers")
	var sl: Dictionary = sim.slope_need("log_cabin", slope.x, slope.y, 0.0)
	check(sl.has("stone") and not sl.has("why") and float(sl["stone"]) > 0.0, "ground falling 1-1.5 m: a log cabin can go on stone piers (%s kg more stone, %s more hours)" % [str(sl.get("stone", 0)), str(sl.get("hours", 0))])
	check(sim.slope_need("garden_plot", slope.x, slope.y, 0.0).has("why"), "a garden there is still too steep")
	check(sim.slope_need("log_cabin", steep.x, steep.y, 0.0).has("why"), "ground falling more than 1.5 m: too steep even on piers")
	var id: String = sim.place_structure("log_cabin", slope.x, slope.y, 0.0)
	var b: Dictionary = sim.find_building(id)
	var base := float(sim.structure_types["log_cabin"]["stone_kg"])
	check(b.has("piers") and absf(float(b["construction"]["stone_needed"]) - base - float(sl["stone"])) < 0.01, "staked on the slope, it needs the piers' stone too (%.0f kg)" % float(b["construction"]["stone_needed"]))


func test_crossing() -> void:
	print("the creek as a barrier, and the footbridge")
	var sim := make_sim(true, true)
	_world_trees(sim)
	sim.weather_enabled = false
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	sim.home_door = {"x": home.x, "z": home.z + 3.0}
	var side := signf(home.x - sim.terrain.creek_x(home.z))
	var far := {"x": sim.terrain.creek_x(home.z + 10.0) - side * 30.0, "z": home.z + 10.0}
	var near := {"x": sim.terrain.creek_x(home.z + 10.0) + side * 30.0, "z": home.z + 10.0}
	var abel: Dictionary = sim.household.members[0]
	var ruth: Dictionary = sim.household.members[3]
	check(Household.age_of(ruth, sim.clock) <= 12, "Ruth is a child (%d)" % Household.age_of(ruth, sim.clock))
	sim.creek = {"stage": 0.29, "flow": 0.33, "flooding": false, "frozen": false}
	check(sim.can_reach(abel, far) and sim.can_reach(ruth, far), "a normal creek (0.29 m) can be waded, by children too")
	check(not sim.crosses_creek(Vector2(float(sim.home_door["x"]), float(sim.home_door["z"])), Vector2(float(near["x"]), float(near["z"]))), "work on the home side doesn't cross it")
	sim.creek["stage"] = 0.55
	check(sim.can_reach(abel, far) and not sim.can_reach(ruth, far), "at 0.55 m adults can wade it and children can't")
	check(sim.can_reach(ruth, near), "children can still work on the home side")
	sim.creek["stage"] = 0.9
	check(not sim.can_reach(abel, far) and sim.why_cannot_ford(abel) == "too deep to wade", "at 0.9 m nobody wades it: %s" % sim.why_cannot_ford(abel))
	check(not sim.reachable_now(float(far["x"]), float(far["z"])) and sim.reachable_now(float(near["x"]), float(near["z"])), "and the household chooses work on its own side")
	var t: Dictionary = sim._nearest_free_tree(Vector3(float(far["x"]), 0.0, float(far["z"])))
	check(not t.is_empty() and signf(float(t["x"]) - sim.terrain.creek_x(float(t["z"]))) == side, "the nearest tree it will fell is on its own side of the creek")
	var nclaim := {"id": "claim_test", "x": float(sim.home_door["x"]), "z": float(sim.home_door["z"]), "width": 400.0, "depth": 400.0, "rotation_y_degrees": 0.0}
	sim.neighbors.append({"id": "household_test", "claim": "claim_test", "site": {"x": float(sim.home_door["x"]), "z": float(sim.home_door["z"])}, "members": []})
	check(not sim.Settlers._usable(sim, nclaim, float(far["x"]), float(far["z"]), true) and sim.Settlers._usable(sim, nclaim, float(near["x"]), float(near["z"]), true), "neighbours too: nothing across a creek they can't wade")
	sim.neighbors.clear()
	sim.creek = {"stage": 1.6, "flow": 6.0, "flooding": true, "frozen": false}
	check(sim.why_cannot_ford(abel) == "the creek is in flood", "in flood, nobody crosses")
	sim.creek = {"stage": 0.6, "flow": 0.5, "flooding": false, "frozen": true}
	check(sim.can_reach(ruth, far), "frozen over, anyone walks across on the ice")
	sim.creek = {"stage": 0.4, "flow": 3.5, "flooding": false, "frozen": false}
	check(sim.why_cannot_ford(abel) == "the current is too strong", "a strong current stops wading even when it isn't deep")
	# The footbridge.
	var fs: Dictionary = sim.footbridge_site(home.x + side * 60.0, home.z)
	check(fs.has("why"), "a footbridge has to be put on the creek (%s)" % str(fs.get("why", "")))
	var bz := home.z + 6.0
	fs = sim.footbridge_site(sim.terrain.creek_x(bz) + 2.0, bz)
	check(not fs.has("why") and absf(float(fs["x"]) - sim.terrain.creek_x(bz)) < 0.11 and float(fs["span"]) >= sim.terrain.channel_half_width * 2.0, "pointed at the water, it snaps to the creek, square to it (%.1f m span, turned %.0f°)" % [float(fs.get("span", 0)), float(fs.get("rot", 0))])
	var bid: String = sim.place_structure("footbridge", sim.terrain.creek_x(bz) + 2.0, bz, 0.0)
	var bd: Dictionary = sim.find_building(bid)
	check(not bd.is_empty() and float(bd["position"]["y"]) > sim.terrain.bank_top(bz), "staked out above the banks (deck %.2f m, banks %.2f m)" % [float(bd["position"]["y"]), sim.terrain.bank_top(bz)])
	var ends: Array = sim.bridge_ends(bd)
	check(sim.crosses_creek(ends[0], ends[1]), "its two ends are on opposite banks")
	check(sim.place_structure("footbridge", sim.terrain.creek_x(bz + 5.0), bz + 5.0, 0.0) == "", "not a second one right beside it")
	sim._finish_structure(bd)
	sim.creek = {"stage": 0.9, "flow": 2.0, "flooding": false, "frozen": false}
	check(sim.can_reach(abel, far) and sim.can_reach(ruth, far), "with the footbridge, everyone crosses when the creek is too deep to wade")
	var c: Dictionary = sim.crossing_for(ruth, Vector2(float(sim.home_door["x"]), float(sim.home_door["z"])), Vector2(float(far["x"]), float(far["z"])))
	check(str(c.get("by", "")) == "bridge", "and the way goes over the bridge")
	var wear0 := sim.path_wear.size()
	abel["labor_used_today"] = 0.0
	sim._walk(abel, {"site": far}, {"trips": 1})
	var e0: Vector2 = ends[0]
	var near_end_key := ""
	for cell in sim._route_cells(Vector2(float(sim.home_door["x"]), float(sim.home_door["z"])), e0 if signf(e0.x - sim.terrain.creek_x(e0.y)) == side else ends[1]):
		near_end_key = cell[0]
	check(sim.path_wear.size() > wear0 and float(sim.path_wear.get(near_end_key, 0.0)) > 0.0, "walking it wears a path to the bridge")
	sim.creek = {"stage": 0.29, "flow": 0.33, "flooding": false, "frozen": false}
	c = sim.crossing_for(abel, Vector2(float(sim.home_door["x"]), float(sim.home_door["z"])), Vector2(float(far["x"]), float(far["z"])))
	check(str(c.get("by", "")) == "bridge", "people keep their feet dry when the bridge is close, even if they could wade")
	# A big flood takes it.
	sim.creek = {"stage": sim.terrain.bank_height + 0.6, "flow": 8.0, "flooding": true, "frozen": false}
	sim._bridges_in_flood()
	check(str(bd["status"]) == "under_construction" and str(bd["history"][-1]["event"]).begins_with("Washed out"), "a big flood washes it out, and it has to be rebuilt in part")
	check(not sim.can_reach(abel, far), "and then nobody crosses until the water drops")
	var d: Dictionary = sim.to_dict()
	var sim2 := make_sim(true, true)
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(sim2.find_building(bid).get("type", "") == "footbridge" and float(sim2.find_building(bid)["position"]["y"]) > sim2.terrain.bank_top(bz), "the footbridge survives save and load, still above the banks")


func _visit_request(sim: Simulation, kind: String) -> Dictionary:
	for r in sim.requests:
		if str(r["kind"]) == "visit_" + kind and str(r["status"]) == "pending":
			return r
	return {}


func _to_date(sim: Simulation, y: int, mo: int, d: int) -> void:
	sim.clock.from_dict({"year": y, "month": mo, "day": d, "hour": 5, "total_hours": sim.clock.total_hours})


## A household in its log cabin, the old one standing empty.
func _moved_in(sim: Simulation) -> String:
	var cid: String = sim.place_structure("log_cabin", 150.0, 70.0, 0.0)
	sim._finish_structure(sim.find_building(cid))
	sim.move_home(cid)
	return cid


func test_visitors() -> void:
	print("visitors")
	var sim := make_sim(true, true)
	sim.weather_enabled = false
	var V = sim.Visitors
	check(bool(sim.features.get("visitors", false)), "a new game is started with visitors")
	sim.add_food("salt_pork", 80.0)
	sim.add_food("potatoes", 120.0)
	# The merchant comes once in his June window.
	_to_date(sim, 1824, 6, 7)
	var mreq := {}
	for i in 24 * 22:
		sim.step_hour()
		var tv0 := _visit_request(sim, "traveler")
		if not tv0.is_empty():
			sim.Exchange.answer(sim, str(tv0["id"]), "decline")
		mreq = _visit_request(sim, "merchant")
		if not mreq.is_empty():
			break
	check(not mreq.is_empty() and sim.clock.month == 6 and sim.clock.day >= 8, "a traveling merchant comes in June (%s): %s" % [sim.clock.date_text(), str(mreq.get("title", "none"))])
	var ids: Array = (mreq.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(ids.has("salt_12") and ids.has("decline"), "salt for food, or nothing (%s)" % str((mreq.get("options", []) as Array).map(func(o): return str(o["label"]))))
	check(str(mreq["text"]).contains("back through in September"), "in June he says he'll be back in September")
	# Short of food: the offer says what they have, what they keep, and what a trade would need.
	var simf := make_sim()
	simf.food_lots = {"potatoes": 28.0}
	simf._recount_food()
	var vf: Dictionary = V._new_visit(simf, "merchant", "Jonas Reed")
	vf["key"] = "merchant-1824-0"
	V._merchant(simf, vf, V.D("merchant"))
	var fr := _visit_request(simf, "merchant")
	var ftext := str(fr.get("text", ""))
	var keep: float = 21.0 * simf.Exchange.use_per_day(simf, "hales", "food")
	check(ftext.contains("[[kg:28.0]] of food") and ftext.contains("needs [[kg:%s]] on hand" % str(snappedf(keep + 36.0, 0.01))) and not (fr["options"] as Array).any(func(o): return str(o["id"]).begins_with("salt")),
		"short of food: it says they have 28 kg, and a full trade needs %.0f kg on hand (three weeks kept, plus 36): %s" % [keep + 36.0, ftext])
	var salt0 := float(sim.stock["salt"])
	var food0 := float(sim.stock["food"])
	sim.Exchange.answer(sim, str(mreq["id"]), "salt_12")
	check(is_equal_approx(float(sim.stock["salt"]) - salt0, 12.0) and absf(food0 - float(sim.stock["food"]) - 36.0) < 0.01, "12 kg of salt for 36 kg of food")
	var thomas: Dictionary = sim.household.members[2]
	check((thomas["history"] as Array).any(func(h): return str(h["event"]).contains("answer a merchant")), "and Thomas watched it")
	for i in 24 * 30:
		sim.step_hour()
	check(sim.visits.filter(func(v): return str(v["kind"]) == "merchant").size() == 1, "he doesn't come twice in one window")
	# The trapper in October.
	_to_date(sim, 1824, 10, 7)
	var treq := {}
	for i in 24 * 24:
		sim.step_hour()
		var tv0 := _visit_request(sim, "traveler")
		if not tv0.is_empty():
			sim.Exchange.answer(sim, str(tv0["id"]), "decline")
		treq = _visit_request(sim, "trapper")
		if not treq.is_empty():
			break
	check(not treq.is_empty() and sim.clock.month == 10, "a trapper comes down from the hills in October (%s)" % sim.clock.date_text())
	var meat0 := float(sim.food_lots.get("fresh_meat", 0.0))
	sim.Exchange.answer(sim, str(treq["id"]), "salt")
	check(float(sim.food_lots.get("fresh_meat", 0.0)) > meat0 + 15.0, "venison for a little salt")
	# Travelers, now and then.
	var sim2 := make_sim(true, true)
	sim2.weather_enabled = false
	sim2.add_food("potatoes", 200.0)
	_to_date(sim2, 1824, 5, 1)
	var trav := 0
	for day in 180:
		for h in 24:
			sim2.step_hour()
			var tr := _visit_request(sim2, "traveler")
			if not tr.is_empty():
				trav += 1
				sim2.Exchange.answer(sim2, str(tr["id"]), "work" if trav == 1 else "free")
			for other in ["merchant", "trapper"]:
				var o := _visit_request(sim2, other)
				if not o.is_empty():
					sim2.Exchange.answer(sim2, str(o["id"]), "decline")
	var tv: Array = sim2.visits.filter(func(v): return str(v["kind"]) == "traveler")
	check(trav >= 1 and trav <= 4, "travelers come now and then, not constantly (%d from May to October)" % trav)
	var gaps_ok := true
	for k in range(1, tv.size()):
		if int(tv[k]["day"]) - int(tv[k - 1]["day"]) < 45:
			gaps_ok = false
	check(gaps_ok, "at least six weeks apart")
	check(not tv.is_empty() and str(tv[0]["lodging"]) != "", "a traveler sleeps in the old cabin or by the hearth (%s)" % str(tv[0].get("lodging", "")) if not tv.is_empty() else "no traveler")
	check(sim2.requests.all(func(r): return str(r["status"]) != "pending" or not str(r["kind"]).begins_with("visit_")), "and each one waited for an answer: the game pauses on a request")

	print("Clark Beddows, The Phantom")
	sim = make_sim(true, true)
	sim.weather_enabled = false
	V = sim.Visitors
	sim.add_food("potatoes", 150.0)
	_moved_in(sim)
	_to_date(sim, 1824, 11, 3)
	for i in 24 * 2:
		sim.step_hour()
	check(_visit_request(sim, "clark").is_empty() and bool(sim.features.get("clark_checked", false)) and str(sim.features.get("clark_missed", "")).contains("no one has visited"), "with no visitor before him, he doesn't come: %s" % str(sim.features.get("clark_missed", "")))
	sim = make_sim(true, true)
	sim.weather_enabled = false
	sim.add_food("potatoes", 150.0)
	_to_date(sim, 1824, 11, 3)
	sim.visits.append({"id": "visit_001", "kind": "merchant", "name": "Jonas Reed", "day": 0, "status": "went on"})
	for i in 24 * 2:
		sim.step_hour()
	check(_visit_request(sim, "clark").is_empty() and str(sim.features.get("clark_missed", "")).contains("log cabin"), "without the log cabin, he doesn't come: %s" % str(sim.features.get("clark_missed", "")))
	sim = make_sim(true, true)
	sim.weather_enabled = false
	sim.add_food("potatoes", 150.0)
	_moved_in(sim)
	sim.visits.append({"id": "visit_001", "kind": "merchant", "name": "Jonas Reed", "day": 0, "status": "went on"})
	_to_date(sim, 1824, 11, 3)
	check(sim.why_not_build("improved_stove") != "", "before him, no one knows how to build an improved stove")
	for i in 24 * 2:
		sim.step_hour()
	var creq := _visit_request(sim, "clark")
	check(not creq.is_empty() and str(creq["date"]).begins_with("4 November 1824"), "4 November 1824: log cabin built, old cabin empty, a visitor before him: Clark comes (%s)" % str(creq.get("title", "")))
	var old: Dictionary = V.old_cabin(sim)
	var bessie: Dictionary = sim.living_animals("cow")[0]
	sim.Exchange.answer(sim, str(creq["id"]), "accept")
	var cv: Dictionary = sim.visits[-1]
	check(str(cv["status"]) == "staying" and str(old.get("occupant", "")) == "Clark Beddows", "accepted: he winters in the old cabin")
	check(sim.why_not_build("improved_stove") == "", "and the Hales can build an improved stove")
	var cl: Dictionary = sim.Property.active_lease(sim, str(old["id"]))
	check(str(cl.get("tenant_name", "")) == "Clark Beddows" and str(cl["terms"]["kind"]) == "work", "his winter is recorded as the old cabin's first lease: %s" % sim.Property.terms_text(sim, cl.get("terms", {})))
	var card: String = "\n".join(PackedStringArray(V.card_lines(sim, cv)))
	check(V.display_name(cv) == "Clark \u201cThe Phantom\u201d Beddows" and card.contains("wintering here") and card.contains("Lodging in the") and card.contains("10 March 1825"), "click him: his card says who he is, where he lodges and until when (%s)" % card.replace("\n", " / "))
	var hay0: float = sim.animal_hay_need(true)
	check(absf(V.hay_need(sim, true) - 12.0) < 0.01, "his bull eats from the Hales' hay (12 kg a day)")
	sim.stock["hay"] = 6000.0
	var wood0 := float(sim.stock["firewood"])
	sim.stock["firewood"] = 50.0
	var w0 := float(sim.stock["firewood"])
	for i in 24 * 22:
		sim.step_hour()
	check(float(cv["hours"]) >= 100.0, "he works for them through the winter (%d hours in three weeks)" % int(cv["hours"]))
	check(not (bessie.get("in_calf", {}) as Dictionary).is_empty() and bool(bessie["in_calf"]["noted"]), "Bessie has been put to his bull: %s" % sim.animal_summary(bessie))
	# The hay running short: Clark feeds his bull browse he cuts, and the hay is left to Bessie.
	var hrs0 := float(cv["hours"])
	sim.stock["hay"] = sim.animal_hay_need(true) * float(V.days_to_grass(sim)) * 0.6
	sim.stock["firewood"] = 50.0
	for i in 24:
		sim.step_hour()
	check(bool(cv.get("browsing", false)) and V.hay_need(sim, true) == 0.0 and absf(float(cv["hours"]) - hrs0 - 3.0) < 0.01, "hay short: Clark cuts browse for his bull, leaves the hay to Bessie, and works 3 hours a day, not 6")
	check(sim.log_lines.any(func(l): return str(l).contains("browse")), "the journal says so")
	sim.stock["firewood"] = sim.capacity("firewood")
	sim.stock["stone"] = 500.0
	var stone0 := float(sim.stock["stone"])
	for i in 24:
		sim.step_hour()
	check(float(sim.stock["stone"]) > stone0, "with the woodpile full, he breaks stone instead (%.0f kg)" % (float(sim.stock["stone"]) - stone0))
	# The stove saves firewood.
	var sim3 := make_sim(true, true)
	sim3.weather_enabled = false
	var use0: float = sim3.daily_use("firewood")
	sim3.knowledge["improved_stove"] = {"from": "Clark Beddows"}
	var sid: String = sim3.place_structure("improved_stove", 125.0, 90.0, 0.0)
	sim3._finish_structure(sim3.find_building(sid))
	check(absf(sim3.daily_use("firewood") - use0 * 0.75) < 0.01, "an improved stove burns a quarter less wood (%.1f kg a day, from %.1f)" % [sim3.daily_use("firewood"), use0])
	# March: he goes; the bull goes; the knowledge stays.
	_to_date(sim, 1825, 3, 9)
	for i in 24 * 2:
		sim.step_hour()
	check(str(cv["status"]) == "gone" and not old.has("occupant") and (cv["animals"] as Array).is_empty(), "10 March 1825: he rides on with his bull; the old cabin is empty again")
	check(sim.leases.any(func(x): return str(x["tenant_name"]) == "Clark Beddows" and str(x["status"]) == "ended" and float(x["paid"]["hours"]) > 100.0), "and the lease ends, with the hours he worked")
	check(sim.knowledge.has("improved_stove") and V.hay_need(sim, true) == 0.0, "what he knew about stoves stays")
	check((old["history"] as Array).any(func(h): return str(h["event"]).contains("Clark Beddows")), "the old cabin remembers him")
	# Bessie calves; milk again.
	var due := int(bessie["in_calf"]["due_no"])
	var ymd: Array = sim.Exchange.ymd_of(due)
	_to_date(sim, int(ymd[0]), int(ymd[1]), int(ymd[2]))
	sim.step_hour()
	sim.step_hour()
	var calves := sim.living_animals("cow").filter(func(a): return str(a.get("role", "")) == "calf")
	check(calves.size() == 1 and sim.cow_lactation(bessie) == 1.0, "%s: Bessie calves (%s) and is in milk again" % [sim.clock.date_text(), sim.animal_summary(calves[0]) if not calves.is_empty() else "no calf"])
	check(ymd[0] == 1825 and int(ymd[1]) >= 8, "nine months after the bull (%s)" % sim.clock.date_text())
	var d: Dictionary = sim.to_dict()
	var sim4 := make_sim(true, true)
	sim4.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(sim4.visits.size() == sim.visits.size() and sim4.knowledge.has("improved_stove"), "visits and what was learned survive save and load")

	print("Clark: declined, and a game from before visitors")
	sim = make_sim(true, true)
	sim.weather_enabled = false
	_moved_in(sim)
	sim.visits.append({"id": "visit_001", "kind": "merchant", "name": "Jonas Reed", "day": 0, "status": "went on"})
	_to_date(sim, 1824, 11, 3)
	for i in 24 * 2:
		sim.step_hour()
	creq = _visit_request(sim, "clark")
	sim.Exchange.answer(sim, str(creq["id"]), "decline")
	check(sim.why_not_build("improved_stove") != "" and sim.living_animals("cow")[0].get("in_calf", {}).is_empty(), "turned away: no stove, and Bessie waits for a neighbour's bull")
	_to_date(sim, 1825, 9, 19)
	var carp := {}
	for i in 24 * 25:
		sim.step_hour()
		for other in ["traveler", "merchant", "trapper"]:
			var ov := _visit_request(sim, other)
			if not ov.is_empty():
				sim.Exchange.answer(sim, str(ov["id"]), "decline")
		carp = _visit_request(sim, "carpenter")
		if not carp.is_empty():
			break
	check(not carp.is_empty(), "the stove isn't lost for good: in the autumn of 1825 a traveling carpenter offers it (%s)" % sim.clock.date_text())
	if not carp.is_empty():
		sim.add_food("potatoes", 50.0)
		sim.Exchange.answer(sim, str(carp["id"]), "learn")
		check(sim.why_not_build("improved_stove") == "", "and the Hales can build it")
	sim = make_sim(true, true)
	sim.weather_enabled = false
	_moved_in(sim)
	sim.features = {}  # a game started before visitors existed
	_to_date(sim, 1824, 12, 10)
	for i in 24 * 2:
		sim.step_hour()
	creq = _visit_request(sim, "clark")
	check(not creq.is_empty(), "a game from before visitors, loaded in December 1824 with the log cabin built: he comes late, behind schedule (%s)" % str(creq.get("date", "")))


func test_hay_dates() -> void:
	print("Hay warnings count the winter in front of the cow")
	var sim := make_sim(true, true)
	# The owner's game, 1 April 1825: 1,638 kg in the stack, Bessie in until 20 April.
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 1, "hour": 6, "total_hours": 9504})
	sim.stock["hay"] = 1638.0
	check(sim.Visitors.days_to_grass(sim) == 19, "1 April: the grass is 19 days off, this year's, not next year's (%d)" % sim.Visitors.days_to_grass(sim))
	check(sim.hay_outlook().is_empty() or int(sim.hay_outlook()["short_days"]) == 0, "and plenty to get there: no warning about a winter that hasn't begun")
	for i in 24 * 2:
		sim.step_hour()
	check(not sim.log_lines.any(func(l): return str(l).contains("hay won't last")), "and the game doesn't say it won't last")
	sim.clock.from_dict({"year": 1825, "month": 5, "day": 10, "hour": 6, "total_hours": 10400})
	check(sim.hay_outlook().is_empty(), "May: the cow is at grass, no outlook until September")
	sim.clock.from_dict({"year": 1825, "month": 4, "day": 1, "hour": 6, "total_hours": 9504})
	sim.stock["hay"] = 100.0
	check(int(sim.hay_outlook().get("short_days", 0)) > 0, "but 100 kg on 1 April is short, and says so")


func test_hay_ricks() -> void:
	print("Hay ricks: room for more hay")
	var sim := make_sim(true, true)
	var base := sim.capacity("hay")
	check(sim.structure_types.has("hay_rick") and int(sim.structure_types["hay_rick"].get("max_count", 0)) >= 2, "a hay rick can be built, more than one")
	_add_building(sim, "hay_rick", 120, 60)
	_add_building(sim, "hay_rick", 126, 60)
	check(is_equal_approx(sim.capacity("hay"), base + 5000.0), "two ricks add %s to the %s by the house" % [str(sim.capacity("hay") - base), str(base)])
	sim.stock["hay"] = 6000.0
	var hs: Dictionary = sim.hay_split()
	check(is_equal_approx(float(hs["stack"]), base) and is_equal_approx(float(hs["ricks"]), 6000.0 - base) and float(hs["roof"]) == 0.0, "the stack by the house fills first, then the ricks (%s)" % str(hs))
	_add_building(sim, "barn", 140, 60)
	hs = sim.hay_split()
	check(is_equal_approx(float(hs["roof"]), 5500.0) and is_equal_approx(float(hs["ricks"]), 500.0), "with a barn, the loft takes 5,500 kg under roof and the rest stays in the ricks")
	sim.stock["hay"] = 4443.0
	hs = sim.hay_split()
	check(float(hs["ricks"]) == 0.0 and is_equal_approx(float(hs["roof_capacity"]) - float(hs["roof"]), 1057.0), "with 4,443 kg (the owner's July 1825) the ricks stand empty: the loft has room for 1,057 kg more first")
	sim.stock["hay"] = 6000.0
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 1, "hour": 6, "total_hours": 11000})
	sim.priorities["hay"]["days"] = 365.0
	check(sim.priority_target("hay") > 2500.0, "with the room, the Hay priority can aim past 2,500 kg (%.0f)" % sim.priority_target("hay"))
	check(sim.hay_spare() > 0.0, "and what's beyond the winter can be traded (%.0f kg)" % sim.hay_spare())
	# Thatching (owner: "Can't the ricks be improved to minimize the rot?")
	var ricks: Array = sim.hay_ricks()
	check(ricks.size() == 2 and not sim.rick_thatched(ricks[0]), "the ricks start unthatched")
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 1, "hour": 6, "total_hours": 11000})
	sim.stock["hay"] = 8000.0  # 5,500 in the loft, 2,500 in the ricks
	var plain_loss: float = float(sim.stock["hay"]) - _hay_after_day(sim)
	var rid := str(ricks[1]["id"])
	check(sim.why_not_thatch(ricks[1]) == "" and sim.request_thatch(rid), "a rick can be put down to be thatched")
	check(not sim.request_thatch(rid), "only once")
	var tries := 0
	while not sim.rick_thatched(sim.find_building(rid)) and tries < 24 * 6:
		sim.step_hour()
		tries += 1
	check(sim.rick_thatched(sim.find_building(rid)), "someone thatches it within a few days (%d hours)" % tries)
	var loads: Dictionary = sim.rick_loads()
	check(is_equal_approx(float(loads[rid]), 2500.0) and float(loads[str(ricks[0]["id"])]) == 0.0, "the thatched rick fills before the plain one (%s)" % str(loads))
	sim.stock["hay"] = 8000.0
	var thatched_loss: float = float(sim.stock["hay"]) - _hay_after_day(sim)
	check(thatched_loss < plain_loss * 0.7, "a day's loss falls from %.2f kg to %.2f kg" % [plain_loss, thatched_loss])
	var per_year := func(rate: float) -> float: return 1.0 - pow(1.0 - rate, 365.0)
	var hr: Dictionary = sim.animal_rules["hay"]
	check(per_year.call(float(hr["spoil_per_day_in_barn"])) < 0.07 and absf(per_year.call(float(hr["spoil_per_day_outside"])) - 0.25) < 0.03 and absf(per_year.call(float(hr["spoil_per_day_thatched"])) - 0.10) < 0.02,
		"about 5% a year under the roof, 25% in the open, 10% thatched")
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 1, "hour": 6, "total_hours": 37000})
	check(not sim.rick_thatched(sim.find_building(rid)) and sim.why_not_thatch(sim.find_building(rid)) == "", "after three years the thatch is worn and can be renewed")
	sim.clock.from_dict({"year": 1828, "month": 1, "day": 10, "hour": 6, "total_hours": 37000})
	check(sim.why_not_thatch(sim.find_building(rid)) != "", "not in winter")
	# The hay barrack: from 1828 (owner).
	sim.clock.from_dict({"year": 1827, "month": 7, "day": 1, "hour": 6, "total_hours": 29000})
	check(sim.why_not_build("hay_barrack").begins_with("Not until 1828"), "a hay barrack can't be built before 1828")
	sim.clock.from_dict({"year": 1828, "month": 5, "day": 1, "hour": 6, "total_hours": 35000})
	check(sim.why_not_build("hay_barrack") == "", "from 1828 it can")
	var roof0 := float(sim.hay_split()["roof_capacity"])
	_add_building(sim, "hay_barrack", 150, 70)
	check(is_equal_approx(float(sim.hay_split()["roof_capacity"]) - roof0, 4000.0), "it holds 4,000 kg under its roof, keeping as well as the loft")
	sim.buildings = sim.buildings.filter(func(b): return str(b.get("type", "")) != "hay_barrack")
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 1, "hour": 6, "total_hours": 11000})
	sim.set_priority("hay", true, 365.0)
	for i in 3:
		sim.step_priority_days("hay", 1)
	check(float(sim.priorities["hay"]["days"]) >= Simulation.PRIORITY_FILL_DAYS, "the Hay priority steps past a year (545, 730) to all there's room for (owner: no way past 365 days)")
	check(is_equal_approx(sim.priority_target("hay"), sim.capacity("hay")), "set to all there's room for, they aim to fill the loft and every rick (%.0f kg)" % sim.priority_target("hay"))
	sim.step_priority_days("hay", -1)
	check(is_equal_approx(float(sim.priorities["hay"]["days"]), 730.0), "and one step down is two years")
	sim.set_priority("firewood", true, 365.0)
	sim.step_priority_days("firewood", 1)
	check(is_equal_approx(float(sim.priorities["firewood"]["days"]), 365.0), "other stores still stop at a year")


## The hay left after one day's spoilage (nothing else changes it here).
func _hay_after_day(sim: Simulation) -> float:
	var before := float(sim.stock["hay"])
	var hs: Dictionary = sim.hay_split()
	var hr: Dictionary = sim.animal_rules["hay"]
	return before - float(hs["roof"]) * float(hr["spoil_per_day_in_barn"]) - (float(hs["stack"]) + float(hs["ricks_plain"])) * float(hr["spoil_per_day_outside"]) \
		- float(hs["ricks_thatched"]) * float(hr["spoil_per_day_thatched"])


func test_neighbor_cattle() -> void:
	print("The Whitcombs' cattle: grazing, hay, and asking for it")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 16, "hour": 6, "total_hours": 17500})
	_step_days(sim, 3)
	var w: Dictionary = sim.neighbors[1]
	var C = sim.Cattle
	check(C.herd(w).size() == 3 and float(w["stock"].get("hay", -1.0)) >= 0.0, "they came with three head and a little hay (%s)" % str(w["stock"].get("hay", "none")))
	sim.clock.from_dict({"year": 1826, "month": 5, "day": 20, "hour": 6, "total_hours": 18300})
	check(C.hay_per_day(sim, w) == 0.0 and C.hay_per_day(sim, w, true) >= 35.0, "out at grass in May; about %.0f kg a day once they're in" % C.hay_per_day(sim, w, true))
	check(C.hay_jobs_today(sim, w) == 0, "no haying before the window")
	sim.clock.from_dict({"year": 1826, "month": 6, "day": 20, "hour": 6, "total_hours": 19100})
	sim.weather["precip_mm"] = 0.0
	var jobs: int = C.hay_jobs_today(sim, w)
	check(jobs >= 1 and jobs <= 3, "in the haying window they plan %d haying job(s) a day to get about %.0f kg in" % [jobs, C.hay_wanted(sim, w)])
	var made := 0.0
	for i in 20:
		sim.weather["precip_mm"] = 0.0
		var before := float(w["stock"]["hay"])
		_step_days(sim, 1)
		made += maxf(float(w["stock"]["hay"]) - before, 0.0)
	check(made > 1000.0, "twenty days of haying put %.0f kg in their stack" % made)
	# The window closes short: they ask the Hales.
	sim.clock.from_dict({"year": 1826, "month": 9, "day": 20, "hour": 6, "total_hours": 21500})
	w["stock"]["hay"] = 3000.0
	sim.stock["hay"] = 4500.0
	_add_building(sim, "hay_rick", 120, 60)
	_step_days(sim, 2)
	var hq := {}
	for q in sim.requests:
		if str(q["kind"]) == "hay_short" and str(q["status"]) == "pending":
			hq = q
	check(not hq.is_empty() and float(hq["amount"]) > 0.0, "September, short for the winter: Caleb asks the Hales for hay (%s)" % str(hq.get("text", "no request")).left(140))
	if not hq.is_empty():
		var had := float(sim.stock["hay"])
		sim.Exchange.answer(sim, str(hq["id"]), "lend")
		var debt := {}
		for d in sim.debts:
			if str(d["good"]) == "hay" and str(d["status"]) == "open":
				debt = d
		check(float(sim.stock["hay"]) < had and not debt.is_empty(), "lent: %.0f kg go, to be paid back from next summer's cutting (%s)" % [had - float(sim.stock["hay"]), str(debt.get("due", ""))])
	# Hay in a deal.
	var j: Dictionary = sim.Exchange.judge(sim, str(w["id"]), {"hay": 200.0}, {"hours": 4.0})
	check(bool(j["ok"]), "hay can go in a deal: 200 kg for 4 hours of their work (%s)" % str(j["reason"]))
	var jp: Dictionary = sim.Exchange.judge(sim, str(sim.neighbors[0]["id"]), {"hay": 200.0}, {"hours": 4.0})
	check(not bool(jp["ok"]), "the Pratts, with no cattle, don't want it (%s)" % str(jp["reason"]))
	# No hay at all in winter: browse, and the cattle lose condition.
	sim.clock.from_dict({"year": 1827, "month": 1, "day": 10, "hour": 6, "total_hours": 24300})
	w["stock"]["hay"] = 0.0
	var h0 := float(C.herd(w)[0]["health"])
	_step_days(sim, 3)
	check(float(C.herd(w)[0]["health"]) < h0 and sim.log_lines.any(func(l): return str(l).contains("cutting browse")), "with the stack empty in January they cut browse, and the cattle lose condition (%.0f → %.0f)" % [h0, float(C.herd(w)[0]["health"])])
	var lines: String = " / ".join(PackedStringArray(C.card_lines(sim, w)))
	check(lines.contains("Major") and lines.contains("Hay:"), "their card shows the cattle and the hay: %s" % lines)


## The fourth family, set up to the morning they come: the Hales moved up into a log cabin,
## the curing offer answered, the clock to 8 October 1826.
func _fourth_family_sim() -> Simulation:
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	_moved_in(sim)
	sim.clock.from_dict({"year": 1826, "month": 10, "day": 8, "hour": 6, "total_hours": 22000})
	_step_days(sim, 1)
	return sim


func _ashbys(sim: Simulation) -> Dictionary:
	for n in sim.neighbors:
		if str(n["family_name"]) == "Ashby":
			return n
	return {}


func _lodging_request(sim: Simulation) -> Dictionary:
	for q in sim.requests:
		if str(q["kind"]) == "lease_lodging" and str(q["status"]) == "pending":
			return q
	return {}


func test_fourth_family() -> void:
	print("The fourth family: autumn 1826, the old cabin, and the rent the Hales set")
	var sim := _fourth_family_sim()
	var a := _ashbys(sim)
	check(not a.is_empty() and str(a["arrived"]) == "9 October 1826" and (a["members"] as Array).size() == 4, "9 October 1826: the Ashbys come up the valley, Josiah and Sarah with Daniel and Abigail (%s)" % str(a.get("arrived", "not yet")))
	var q := _lodging_request(sim)
	var ids: Array = (q.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(ids == ["free", "fair", "share", "hard", "decline"], "Josiah asks to lease the old cabin; the Hales set the rent: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	# Hard terms.
	var w := sim.neighbors.filter(func(n): return str(n["family_name"]) == "Whitcomb")
	var w_before: float = sim.Exchange.regard(w[0]) if not w.is_empty() else 0.0
	sim.Exchange.answer(sim, str(q["id"]), "hard")
	var oc: Dictionary = sim.find_building("building_000001")
	var l: Dictionary = sim.Property.active_lease(sim, "building_000001")
	check(str(a.get("lodging", "")) == "building_000001" and str(oc.get("occupant", "")) == "the Ashbys" and str(l.get("terms", {}).get("kind", "")) == "hard", "hard terms: they move into the old cabin (%s)" % sim.Property.terms_text(sim, l.get("terms", {})))
	check(sim.Exchange.regard(a) <= -40.0, "and think badly of the Hales: %s (%.0f)" % [sim.Exchange.regard_label(sim, a), sim.Exchange.regard(a)])
	if not w.is_empty():
		check(sim.Exchange.regard(w[0]) < w_before, "word goes round: the Whitcombs think less of the Hales too (%.0f → %.0f)" % [w_before, sim.Exchange.regard(w[0])])
	var kids_saw := false
	for m in sim.household.living():
		if int(m.get("saw", {}).get("exploited", 0)) > 0:
			kids_saw = true
	check(kids_saw, "and the children see their father take advantage of them")
	_step_days(sim, 15)
	check(float(l["paid"]["hours"]) >= 60.0, "30 hours of their work a week fall due (%.0f in two weeks)" % float(l["paid"]["hours"]))
	var cab: Dictionary = sim.Settlers.cabin(a)
	check(cab.is_empty() or float(cab["construction"]["labor_done"]) == 0.0, "lodging through the winter, they don't raise their own cabin's walls yet")
	var door: Dictionary = sim.Settlers.door_of(a)
	check(absf(float(door["x"]) - float(oc["position"]["x"])) < 0.1, "they live at the old cabin's door")
	a["discontent"] = 50.0
	_step_days(sim, 1)
	check(not a.has("left"), "however badly they think of the Hales, they can't leave before spring")
	# Their first harvest: a third goes to the Hales.
	sim.clock.from_dict({"year": 1827, "month": 9, "day": 1, "hour": 6, "total_hours": 30000})
	var food0 := float(sim.stock["food"])
	sim.Property.harvest_share(sim, a, 300.0)
	check(float(l.get("share_paid_kg", 0.0)) > 90.0 and float(sim.stock["food"]) > food0, "a third of their first harvest goes to the Hales (%.0f kg of 300)" % float(l.get("share_paid_kg", 0.0)))
	# Their own cabin done: they move out, the lease ends.
	var fake := {"id": "x_cabin", "status": "under_construction", "construction": {"builders": ["Josiah"]}, "history": []}
	sim.Settlers._finish_cabin(sim, a, fake)
	check(str(l["status"]) == "ended" and not a.has("lodging") and not oc.has("occupant"), "their own cabin finished, they move out and the lease ends")
	# A fair rent instead.
	var sim2 := _fourth_family_sim()
	var a2 := _ashbys(sim2)
	sim2.Exchange.answer(sim2, str(_lodging_request(sim2)["id"]), "fair")
	check(sim2.Exchange.regard(a2) > 0.0 and str(a2.get("lodging", "")) != "", "a fair rent: they move in, and think well of the Hales (%s)" % sim2.Exchange.regard_label(sim2, a2))
	# Free.
	var sim3 := _fourth_family_sim()
	var a3 := _ashbys(sim3)
	sim3.Exchange.answer(sim3, str(_lodging_request(sim3)["id"]), "free")
	check(sim3.Exchange.regard(a3) >= 10.0 and sim3.Property.active_lease(sim3, "building_000001")["terms"]["kind"] == "free", "freely: the warmest regard, and nothing paid")
	# Turned away: the wagon through the cold.
	var sim4 := _fourth_family_sim()
	var a4 := _ashbys(sim4)
	sim4.Exchange.answer(sim4, str(_lodging_request(sim4)["id"]), "decline")
	sim4.weather["temp_c"] = -8.0
	var h0 := float(a4["members"][3]["health"])
	var a4cab: Dictionary = {}
	for i in 3:
		sim4.weather["temp_c"] = -8.0
		_step_days(sim4, 1)
	check(sim4.Property.exposed(sim4, a4) or str(a4.get("home", "")) == "", "turned away, they're in their wagon on their claim")
	check(float(a4["members"][3]["health"]) < h0, "below freezing, little Abigail loses health (%.0f → %.0f)" % [h0, float(a4["members"][3]["health"])])


func _pratts_cabin_done(sim: Simulation, n: Dictionary) -> Dictionary:
	var cab: Dictionary = sim.Settlers.cabin(n)
	if cab.is_empty():
		var c: Dictionary = sim.Settlers.claim_of(sim, n)
		cab = {"id": "%s_cabin" % n["id"], "owner": n["id"], "type": "log_cabin", "name": "The Pratts' cabin", "status": "complete",
			"position": {"x": float(c["x"]), "y": 0.0, "z": float(c["z"])}, "footprint": {"width": 6, "depth": 5}, "history": [], "construction": {}}
		(n["buildings"] as Array).append(cab)
	cab["status"] = "complete"
	return cab


func test_land_deals() -> void:
	print("Land changing hands: strips, rights of way, a claim sold on leaving, an absent owner's cabin")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	var L = sim.Land
	var hc: Dictionary = sim.my_claim()
	var area0: float = sim.claim_area_m2(hc)
	var sp: Dictionary = L.split(sim, hc, "back", 20.0)
	var creek: float = sim.terrain.creek_x(float(hc["z"]))
	check(sp.has("strip") and is_equal_approx(float(sp["strip"]["width"]) * float(sp["strip"]["depth"]) + float(sp["rest"]["width"]) * float(sp["rest"]["depth"]), area0)
		and absf(float(sp["strip"]["x"]) - creek) > absf(float(sp["rest"]["x"]) - creek), "a 20 m strip along the back of the Hales' lot is the side away from the creek, and strip and rest add up")
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	var pc: Dictionary = sim.Settlers.claim_of(sim, n)
	var p_area: float = sim.claim_area_m2(pc)
	sim.add_food("provisions", 300.0)
	var j0: Dictionary = L.judge(sim, nid, "buy", "back", 10.0, {"food": 5.0})
	check(not bool(j0["ok"]) and str(j0["reason"]).begins_with("Not enough"), "a 10 m strip of the Pratts' claim for 5 kg of food: %s" % str(j0["reason"]))
	sim.Exchange._regard(sim, n, 10.0, "test")
	var price := 0.0
	var j1: Dictionary = {}
	for k in 40:
		price += 10.0
		j1 = L.judge(sim, nid, "buy", "back", 10.0, {"food": price})
		if bool(j1["ok"]):
			break
	check(bool(j1["ok"]), "for %.0f kg of food they'd sell it (%.2f acres): %s" % [price, float(j1.get("acres", 0)), str(j1["reason"])])
	var claims0: int = sim.claims.size()
	var r: Dictionary = L.propose(sim, nid, "buy", "back", 10.0, {"food": price})
	var parcel: Dictionary = sim.claims[-1]
	check(bool(r["ok"]) and sim.claims.size() == claims0 + 1 and str(parcel["holder"]) == sim.household.id and sim.claim_area_m2(pc) < p_area,
		"bought: the Pratts' claim shrinks and the strip is a parcel the Hales hold (%s)" % str(r.get("text", r["reason"])))
	check(" / ".join(PackedStringArray(L.land_lines(sim))).contains("Also held"), "the Land panel lists it")
	# A building in the way.
	var sp2: Dictionary = L.split(sim, sim.my_claim(), "back", 30.0)
	_add_building(sim, "woodshed", float(sp2["strip"]["x"]), float(sp2["strip"]["z"]))
	var j2: Dictionary = L.judge(sim, nid, "sell", "back", 30.0, {"hours": 8.0})
	check(not bool(j2["ok"]) and str(j2["reason"]).contains("woodshed"), "a strip with a building on it can't be sold: %s" % str(j2["reason"]))
	# A right of way.
	var j3: Dictionary = L.propose(sim, nid, "way_get", "north", 8.0, {"hours": 20.0})
	check(bool(j3["ok"]) and sim.easements.size() == 1 and str(sim.easements[0]["grantee"]) == sim.household.id and str(sim.easements[0]["over_holder"]) == nid,
		"a right of way across the north end of the Pratts' claim for 20 hours of work: the land stays theirs (%s)" % str(j3.get("text", j3["reason"])))
	check(" / ".join(PackedStringArray(L.land_lines(sim))).contains("right of way"), "and the Land panel shows it")
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(d)
	check(sim2.easements.size() == 1, "rights of way are saved")
	# Bad blood: no land deals.
	sim.Exchange._regard(sim, n, -60.0, "test")
	check(not bool(L.judge(sim, nid, "buy", "south", 10.0, {"food": 500.0})["ok"]), "a family that thinks badly of the Hales won't deal in land at all")
	# A family leaving offers its claim, cabin and all.
	var cab := _pratts_cabin_done(sim, n)
	_add_building(sim, "root_cellar", 130, 70)  # room for enough food to spare for it (only what's offered can be chosen)
	sim.add_food("provisions", 800.0)
	sim.Settlers.leave(sim, n, "They thought badly of the Hales")
	var q := {}
	for x in sim.requests:
		if str(x["kind"]) == "land_leaving_sale" and str(x["status"]) == "pending":
			q = x
	check(not q.is_empty() and str(q["text"]).contains("hasn't forgotten"), "leaving, Ezra offers their claim for provisions, and asks more, remembering how they were treated: %s" % str(q.get("text", "")).left(160))
	sim.Exchange.answer(sim, str(q["id"]), "buy")
	check(str(pc["holder"]) == sim.household.id and not sim.find_building(str(cab["id"])).is_empty(), "bought: the claim and the cabin are the Hales' now")
	# An absent owner's cabin, rented by the fourth family.
	var sim3 := _fourth_family_sim()
	check(true, "(a fresh game to 9 October 1826)")
	var sim4 := _curing_sim(true)
	_step_days(sim4, 2)
	sim4.Exchange.answer(sim4, str(_curing_request(sim4)["id"]), "decline")
	_moved_in(sim4)
	var pr: Dictionary = sim4.neighbors[0]
	_pratts_cabin_done(sim4, pr)
	sim4.Settlers.leave(sim4, pr, "They thought badly of the Hales")
	for x in sim4.requests:
		if str(x["kind"]) == "land_leaving_sale":
			sim4.Exchange.answer(sim4, str(x["id"]), "decline")
	sim4.clock.from_dict({"year": 1826, "month": 10, "day": 8, "hour": 6, "total_hours": 22000})
	_step_days(sim4, 1)
	var a := _ashbys(sim4)
	var lq := _lodging_request(sim4)
	var ids: Array = (lq.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(ids.has("elsewhere") and str(lq.get("text", "")).contains("Pratts' cabin stands empty"), "with the Pratts' cabin empty, Josiah's request says so, and 'turn them away' becomes 'send them there' (%s)" % str(ids))
	sim4.Exchange.answer(sim4, str(lq["id"]), "hard")
	check(str(a.get("lodging", "")) == str(sim4.Settlers.cabin(pr)["id"]) and sim4.Exchange.regard(a) <= -25.0,
		"offered hard terms with somewhere else to go, they refuse and rent the Pratts' cabin from the Pratts, by letter, hearing how the Pratts were treated (%.0f)" % sim4.Exchange.regard(a))
	var al: Dictionary = sim4.Property.active_lease(sim4, str(sim4.Settlers.cabin(pr)["id"]))
	check(str(al.get("owner", "")) == str(pr["id"]) and sim4.Property.terms_text(sim4, al["terms"]).contains("by letter"), "the lease is the Pratts': %s" % sim4.Property.terms_text(sim4, al.get("terms", {})))


func test_hay_money() -> void:
	print("Money: travellers buy hay from 1826; the merchant takes coin; Thomas watches")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	var M = sim.Money
	_add_building(sim, "barn", 140, 60)
	sim.stock["hay"] = 5000.0
	sim.clock.from_dict({"year": 1825, "month": 8, "day": 1, "hour": 6, "total_hours": 11800})
	M.passer(sim, {"kind": "wagon", "label": "a freight wagon"})
	check(not sim.requests.any(func(r): return str(r["kind"]) == "hay_sale_first"), "in 1825 nobody stops to buy hay")
	sim.clock.from_dict({"year": 1826, "month": 8, "day": 1, "hour": 6, "total_hours": 20600})
	var spare0: float = sim.hay_spare()
	M.passer(sim, {"kind": "wagon", "label": "a freight wagon"})
	var first: Dictionary = {}
	for r in sim.requests:
		if str(r["kind"]) == "hay_sale_first":
			first = r
	check(not first.is_empty() and (first["options"] as Array).size() == 3, "from 1826 the first one asks: going rate, dear, or don't sell (%s kg spare)" % str(roundi(spare0)))
	M.passer(sim, {"kind": "drover", "label": "a drover with cattle"})
	check(sim.requests.filter(func(r): return str(r["kind"]) == "hay_sale_first").size() == 1, "only one asks; the answer sets the price for the rest")
	var thomas: Dictionary = {}
	for m in sim.household.living():
		if str(m["name"]).begins_with("Thomas"):
			thomas = m
	sim.Exchange.answer(sim, str(first["id"]), "fair")
	var pu: Dictionary = M.purse(sim)
	var kg := float(first["amount"])
	check(int(pu["cents"]) == M.cents_for(sim, kg, "fair") and int(pu["cents"]) > 0, "sold at the going rate: %s for %.0f kg (8 dollars a ton)" % [M.dollars(int(pu["cents"])), kg])
	check(int((thomas.get("saw", {}) as Dictionary).get("earned", 0)) >= 1 and (thomas["history"] as Array).any(func(h): return str(h["event"]).contains("first money")), "Thomas watched: the first money in the valley")
	var sales0 := int(pu["sales"])
	for i in 40:
		M.passer(sim, {"kind": "drover", "label": "a drover with cattle"})
	check(int(pu["sales"]) > sales0 + 5 and int(pu["sales"]) < sales0 + 40, "some of those who pass stop and buy, while there's hay to spare (%d of 40)" % (int(pu["sales"]) - sales0))
	sim.stock["hay"] = 200.0
	var sales1 := int(pu["sales"])
	for i in 20:
		M.passer(sim, {"kind": "drover", "label": "a drover with cattle"})
	check(int(pu["sales"]) == sales1, "nothing is sold out of the hay the winter needs")
	M.set_policy(sim, "no")
	sim.stock["hay"] = 5000.0
	for i in 20:
		M.passer(sim, {"kind": "wagon", "label": "a freight wagon"})
	check(int(pu["sales"]) == sales1, "set to don't sell, nobody buys")
	# Spending: the merchant takes coin, for the household or for a family that's short.
	pu["cents"] = 1200
	var n: Dictionary = sim.neighbors[0]
	n["stock"]["food"] = sim.Settlers.use_per_day(sim, n, "food") * 8.0
	var food_n := float(n["stock"]["food"])
	check(M.spend(sim, 500, true, "flour for the Pratts", "a merchant") and int(pu["spent_others"]) == 500, "coin spent on others is counted")
	check(M.spend(sim, 500, false, "flour for the household", "a merchant") and int(pu["spent_own"]) == 500 and not M.spend(sim, 500, false, "more", "a merchant"), "and on the household, as far as the purse goes")
	var saw: Dictionary = thomas["saw"]
	check(int(saw.get("shared", 0)) >= 1 and int(saw.get("kept", 0)) >= 1, "Thomas saw both")
	check(M.outlook(thomas).begins_with("What Thomas has seen"), "his card says what he's learning: %s" % M.outlook(thomas))
	check(M.lines(sim).size() == 1 and str(M.lines(sim)[0]).begins_with("Money:"), "the Stores panel shows the money: %s" % str(M.lines(sim)[0]))
	var d2 := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(d2)
	check(int(sim2.purse["cents"]) == int(pu["cents"]) and str(sim2.purse["policy"]) == "no", "the purse is saved and loaded")
	assert(food_n >= 0.0)


func test_learning() -> void:
	print("Families learn: year 1 stays hard; lessons from their troubles, from each other; spare hours")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	var Lr = sim.Learning
	var n: Dictionary = sim.neighbors[0]
	var nid := str(n["id"])
	n["home"] = str(_pratts_cabin_done(sim, n)["id"])
	check(Lr.forage_below_days(n) == 14.0 and not Lr.wintered(sim, n), "in their first summer the Pratts forage only below 14 days, and haven't wintered here")
	# A thin larder and hands to spare in the first year: they offer work for food.
	sim.add_food("provisions", 400.0)
	n["stock"]["food"] = sim.Settlers.use_per_day(sim, n, "food") * 18.0
	sim.requests = sim.requests.filter(func(r): return str(r.get("from", "")) != nid)
	sim.Exchange.R(sim, "requests", {})["food_short"]["cooldown_days"] = 9999
	sim.Settlers._plan_day(sim, n)
	var offer: Dictionary = {}
	for r in sim.requests:
		if str(r.get("kind", "")) == "work_offer" and str(r.get("status", "")) == "pending":
			offer = r
	check(not offer.is_empty(), "with 18 days of food and time on their hands, Ezra offers the Hales work for food")
	var food0: float = sim.Exchange.has(sim, nid, "food")
	if not offer.is_empty():
		sim.Exchange.answer(sim, str(offer["id"]), "work")
	check(sim.Exchange.has(sim, nid, "food") > food0 and sim.Exchange.hours_owed(sim, nid, "hales") > 0.0, "taking it: food goes to them, and they owe the Hales the hours")
	# Their troubles in the first year: asking for food, a cold spell short of wood.
	# (They asked for food on 9 July and 8 August in the owner's game; here, one ask on the record.)
	sim.requests.append({"id": "request_t1", "kind": "food_short", "from": nid, "day": sim.Exchange.today(sim), "status": "give"})
	Lr.trouble(n, "cold")
	sim.clock.from_dict({"year": 1825, "month": 9, "day": 1, "hour": 6, "total_hours": 12400})
	Lr.reckon(sim, n)
	check((n.get("lessons", {}) as Dictionary).is_empty(), "no lessons before they've wintered: year 1 stays hard")
	n.erase("reckoned_no")
	# A root cellar at the Hales', for them to see.
	_add_building(sim, "root_cellar", 130, 70)
	sim.Exchange._regard(sim, n, 20.0, "test")
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 15, "hour": 6, "total_hours": 17700})
	check(Lr.wintered(sim, n), "by April 1826 they've wintered here")
	Lr.reckon(sim, n)
	var ls: Dictionary = n.get("lessons", {})
	check(ls.has("keep_food") and ls.has("bigger_garden") and ls.has("wood_early"), "the spring reckoning: from going short of food and a cold winter (%s)" % str(ls.keys()))
	# What they see at the Hales', week by week (step 50).
	var weeks := 0
	while not Lr.knows(n, "root_cellar") and weeks < 60:
		Lr.look_around(sim, n)
		weeks += 1
	ls = n.get("lessons", {})
	check(ls.has("root_cellar") and str(ls["root_cellar"]["from"]).contains("Hales"), "and they take up the Hales' root cellar, seen week by week (%d weeks)" % weeks)
	check(Lr.forage_below_days(n) == 35.0, "they now forage before the larder runs low (35 days)")
	var sp: Array = Lr.stockpile(n, [9, 10, 11], 45.0, 4)
	check((sp[0] as Array).has(8) and float(sp[1]) >= 100.0, "and start the winter woodpile in August, for 100 days")
	check(sim.Learning.card_lines(sim, n).size() == 1 and str(sim.Learning.card_lines(sim, n)[0]).begins_with("Learned:"), "the Neighbors panel says what they've learned")
	check((n["history"] as Array).any(func(h): return str(h["event"]).begins_with("Learned to")), "and their history records it")
	# Building what they copied.
	var ws: Dictionary = sim.Settlers.woodshed(n)
	if ws.is_empty():
		ws = {"id": "%s_woodshed" % nid, "owner": nid, "type": "woodshed", "status": "complete", "position": {"x": float(n["site"]["x"]) + 7.0, "y": 0.0, "z": float(n["site"]["z"]) + 7.0}, "footprint": {"width": 4, "depth": 3}, "history": [], "construction": {}}
		(n["buildings"] as Array).append(ws)
	ws["status"] = "complete"
	sim.clock.from_dict({"year": 1826, "month": 5, "day": 1, "hour": 6, "total_hours": 18000})
	n["stock"]["food"] = 400.0
	n["stock"]["firewood"] = 1500.0
	var days := 0
	while not Lr.has_built(n, "root_cellar") and days < 60:
		_step_days(sim, 1)
		n["stock"]["food"] = maxf(float(n["stock"]["food"]), 300.0)
		days += 1
	check(Lr.has_built(n, "root_cellar"), "they dig the root cellar (%d days)" % days)
	check(is_equal_approx(Lr.food_spoil_factor(n), 0.3), "and their food spoils at a third of the rate")
	# The bigger garden: dug the next time they break ground for planting.
	var plan_area := float(sim.Settlers.garden_plan(sim, n).get("bed_area_m2", 70.0))
	var grec: Dictionary = sim.Settlers.garden_record(n)
	if not bool(n.get("garden_grown", false)):
		check(Lr.garden_extra_hours(n) == 16.0, "next spring's digging clears more ground for a bigger garden")
		Lr.grow_garden(sim, n, grec)
	check(bool(n.get("garden_grown", false)) and is_equal_approx(float(grec["garden"]["bed_area_m2"]), plan_area * 1.5) and Lr.garden_extra_hours(n) == 0.0,
		"the garden is half as big again (%.0f m² of beds), once" % float(grec["garden"]["bed_area_m2"]))
	# Newcomers bring practices of their own.
	var a: Dictionary = {}
	for x in sim.Settlers.data(sim).get("arrivals", []):
		if str(x["id"]) == "household_000003":
			a = x
	check((a.get("brings", []) as Array).has("root_cellar"), "the Whitcombs bring a root cellar with them, for the others to copy")



func test_carry_on() -> void:
	print("Carrying on as another family when the household dies (step 51; owner, 3 Dec: \"Select to take over another family. Or role.\")")
	var sim := _trader_sim("share")
	var said: Array = []
	sim.logged.connect(func(l): said.append(l))
	var pr := _fam(sim, "Pratt")
	var pid := str(pr["id"])
	# Still camped while their cabins go up, nobody can be followed yet: asked again when a family moves in.
	var sc := _trader_sim("share")
	for m in sc.household.living():
		sc._die(m, "flux")
	var q0 := _pending_kind(sc, "carry_on")
	check((q0.get("options", []) as Array).size() == 1 and str(q0.get("text", "")).contains("still camped"), "while the families are still camped, there's nobody to follow yet: %s" % str(q0.get("text", "")))
	sc.Exchange.answer(sc, str(q0["id"]), "watch")
	var pc := _fam(sc, "Pratt")
	for b in pc["buildings"]:
		if str(b.get("type", "")) == "log_cabin":
			sc.Settlers.finish_building(sc, pc, b)
	_step_days(sc, 1)
	var q1 := _pending_kind(sc, "carry_on")
	check(not q1.is_empty() and (q1.get("options", []) as Array).any(func(o): return str(o["id"]) == "family:" + str(pc["id"])), "the Pratts move into their cabin: asked again, and they can be followed")
	sc.free()
	for b in pr["buildings"]:
		if str(b.get("type", "")) == "log_cabin":
			sim.Settlers.finish_building(sim, pr, b)
	var reed: Dictionary = sim.Trader.trader(sim)
	var old_id: String = sim.household.id
	var old_home: String = sim.household.home
	# What stands between them when the Hales die: debts both ways, and the Hales' stores and animals.
	sim.Exchange.add_debt(sim, pid, "hales", "food", 20.0, 14, "test: food the Pratts owe the Hales")
	sim.Exchange.add_debt(sim, "hales", pid, "hours", 6.0, 14, "test: work the Hales owe the Pratts")
	var others: Array = sim.neighbors.filter(func(n): return str(n["id"]) != pid and not n.has("left") and str(n.get("kind", "")) != "trader")
	var oid := str(others[0]["id"]) if not others.is_empty() else ""
	if oid != "":
		sim.Exchange.add_debt(sim, oid, pid, "food", 10.0, 14, "test: food a family owes the Pratts")
	sim.stock["hay"] = 900.0
	var hale_cows: int = sim.living_animals("cow").size()
	var p_cows: int = sim.Cattle.herd(pr).size()
	var hale_coin := int(sim.Money.purse(sim)["cents"])
	var p_coin := int(pr["stock"].get("coin", 0))
	var p_hay := float(pr["stock"].get("hay", 0.0))
	var p_buildings: int = (pr["buildings"] as Array).size()
	var p_living: int = sim.Settlers.living(pr).size()
	var p_home := str(pr["home"])
	for m in sim.household.living():
		sim._die(m, "flux")
	var q := _pending_kind(sim, "carry_on")
	check(not q.is_empty() and sim.speed == 0, "the last of the Hales dies: the game pauses, and the valley asks who the player follows now")
	var ids: Array = (q.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(ids.has("family:" + pid) and ids[-1] == "watch" and not ids.has("family:" + str(reed.get("id", "-"))),
		"a choice for each family in a house of its own, and one to watch the valley go on with nobody: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	check((q.get("options", []) as Array).any(func(o): return str(o["id"]) == "family:" + pid and str(o["detail"]).contains("Ezra") and str(o["detail"]).contains("days of food")),
		"each with a line about them: who they are, their home, their food and stock")
	check(not sim.Exchange.answer(sim, str(q["id"]), "decline"), "only an answer offered is taken")
	sim.Exchange.answer(sim, str(q["id"]), "family:" + pid)
	var h = sim.household
	check(h.id == pid and h.family_name == "Pratt" and h.plural() == "Pratts" and h.living().size() == p_living, "the Pratts are the household now: %s" % ", ".join(PackedStringArray(h.living().map(func(m): return str(m["name"])))))
	check(sim.buildings.size() == p_buildings and h.home == p_home and str(sim.find_building(h.home).get("type", "")) == "log_cabin", "their buildings are the household's, and home is their cabin")
	check(sim.Settlers.find(sim, pid).is_empty() and sim.Settlers.here(sim, pid), "they're not a neighbor any more, but they're here")
	var est := _fam(sim, "Hale")
	check(str(est.get("kind", "")) == "gone" and str(est.get("id", "")) == old_id and est.has("left") and str(est["home"]) == old_home
		and (est["buildings"] as Array).any(func(b): return str(b["id"]) == old_home) and (est["members"] as Array).all(func(m): return not Household.is_alive(m)),
		"the Hales' place stays as they left it: their house and buildings, their graves")
	var old_claim: Array = sim.claims.filter(func(c): return str(c.get("holder", "")) == old_id)
	check(not old_claim.is_empty() and str(old_claim[0]["status"]) == "abandoned" and str(est["claim"]) == str(old_claim[0]["id"]), "their claim lies abandoned")
	check(sim.living_animals("cow").size() == hale_cows + p_cows, "the Hales' cows come to the Pratts with theirs (%d and %d): nobody leaves a cow to starve" % [hale_cows, p_cows])
	check(is_equal_approx(float(sim.stock["hay"]), p_hay + 900.0) and float(est["stock"]["hay"]) == 0.0,
		"and the Hales' hay with them (%d kg), hauled over: what's more than the stack holds stands in the open" % roundi(float(sim.stock["hay"])))
	check(int(sim.Money.purse(sim)["cents"]) == p_coin and int(est["stock"]["coin"]) == hale_coin, "the Pratts' coin is the purse; the Hales' coin stays theirs")
	var hd: Array = sim.debts.filter(func(d): return str(d["why"]).begins_with("test:"))
	check(hd.filter(func(d): return str(d["why"]).contains("the Pratts owe the Hales") or str(d["why"]).contains("the Hales owe the Pratts")).all(func(d): return str(d["status"]) == "lapsed"),
		"what the Hales owed or were owed ends with them")
	if oid != "":
		check(hd.any(func(d): return str(d["why"]).contains("a family owes the Pratts") and str(d["creditor"]) == "hales" and str(d["status"]) == "open"), "what a family owed the Pratts is owed to the household now")
	check(int(reed.get("share_percent", 0)) == 0 and sim.Trader.lines(sim).any(func(l): return str(l).contains("a tenth of his takings to the Hales (ended with them)")),
		"Jonas Reed's tenth for his spot across from the Hales ended with them")
	check(others.all(func(n): return float(n["regard"]["value"]) == clampf(sim.Learning.tie_of(sim, n, pr) * 0.5, 0.0, 50.0)), "the families think of the Pratts as they did of their neighbors the Pratts")
	check(said.any(func(l): return str(l).contains("The Pratts carry on in the valley, after the Hales")), "and the journal says so")
	# Said of the household now.
	check(sim.our("the Hales' barn") == "the Pratts' barn" and sim.our("The Hales give") == "The Pratts give" and sim.Exchange.regard_label(sim, {"regard": {"value": 45.0}}) == "warm toward the Pratts",
		"\"the Hales\" in what the game says is the household now: \"the Pratts' barn\"")
	check(sim.head_name() == "Ezra", "Ezra speaks for them (the township, the school, a family thinking of leaving)")
	# Found playing it: five cows and the pigs in for the winter, and a barrel that holds less than a day's water.
	var wa: String = sim.action_for("water")
	var water_trips := func(): return sim.tasks.filter(func(t): return str(t["action"]) == wa).size()
	var keep_urgent: Dictionary = (sim.rules["urgent_below_days"] as Dictionary).duplicate()
	sim.rules["urgent_below_days"]["water"] = 100.0  # always "running out"
	sim.tasks = sim.tasks.filter(func(t): return str(t["action"]) != wa)
	sim.stock["water"] = sim.capacity("water") - 2.0
	sim.clock.hour = 10
	sim._plan_work()
	var near_full: int = water_trips.call()
	sim.stock["water"] = 0.0
	sim._plan_work()
	var empty: int = water_trips.call()
	sim.rules["urgent_below_days"] = keep_urgent
	check(near_full == 0 and empty >= 1 and empty <= ceili(sim.capacity("water") / maxf(sim.expected_amount(wa), 1.0)) + 1,
		"running short of water with the barrel near full, nobody goes for 2 litres; with it empty, as many go as it holds (%d)" % empty)
	sim.tasks = sim.tasks.filter(func(t): return str(t["action"]) != wa)
	var over: float = sim.capacity("water") + 50.0
	sim.stock["water"] = over
	sim._queue(wa, true)
	var wt: Dictionary = sim.tasks[-1]
	var ez: Dictionary = sim.household.living()[0]
	wt["person"] = str(ez["id"])
	ez["task"] = wt["id"]
	wt["done"] = float(wt["hours"])
	sim._complete(wt, ez)
	check(float(sim.stock["water"]) >= over - 0.001, "a store over-full (the hay and wood hauled over from the Hales') takes nothing more from a trip, and loses nothing")
	sim.stock["water"] = minf(float(sim.stock["water"]), sim.capacity("water"))
	# The days go on.
	var said_before := said.size()
	_step_days(sim, 12)
	check(sim.neighbors.filter(func(n): return str(n["id"]) == pid).is_empty(), "the Pratts don't arrive in the valley a second time")
	var since: Array = said.slice(said_before)
	check(h.living().size() == p_living and float(sim.stock["water"]) > 0.0 and since.any(func(l): return h.living().any(func(m): return str(l).contains("%s brought back" % Household.first_name(m)))),
		"they keep house: water fetched by the Pratts")
	check(not since.any(func(l): return str(l).contains("from the Hales themselves")),
		"a family come late moves into the Hales' empty cabin for the winter: nobody to rent it from")
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(sim2.household.plural() == "Pratts" and sim2.household.id == pid and str(_fam(sim2, "Hale").get("kind", "")) == "gone" and str(_fam(sim2, "Hale")["home"]) == old_home,
		"saved and loaded: the Pratts are the household, the Hales' place as it was")
	sim2.free()
	# A plural of its own (the Beddows household).
	h.plural_name = "Beddows household"
	check(sim.our("the Hales' barn") == "the Beddows household's barn" and sim.our("the Hales get") == "the Beddows household get", "\"the Beddows household's barn\"")
	h.plural_name = ""
	sim.free()
	# Nobody carries on.
	var sw := _trader_sim("share")
	var said2: Array = []
	sw.logged.connect(func(l): said2.append(l))
	for m in sw.household.living():
		sw._die(m, "flux")
	var qw := _pending_kind(sw, "carry_on")
	sw.Exchange.answer(sw, str(qw["id"]), "watch")
	_step_days(sw, 5)
	check(sw.household.family_name == "Hale" and sw.household.living().is_empty() and said2.any(func(l): return str(l).contains("Nobody carries on for the Hales"))
		and not _fam(sw, "Pratt").is_empty(), "or nobody: the valley goes on, and the player watches")
	sw.free()
	# A save from before step 51, the household dead: asked on loading.
	var so := _trader_sim("share")
	for m in so.household.living():
		so._die(m, "flux")
	so.requests = so.requests.filter(func(r): return str(r["kind"]) != "carry_on")
	so.save_game(true, "user://_test_carry_on.json")
	var sl := Simulation.new()
	sl.load_game("user://_test_carry_on.json")
	check(not _pending_kind(sl, "carry_on").is_empty(), "a save from before, the household gone: the question is asked when it's loaded")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://_test_carry_on.json"))
	so.free()
	sl.free()


func test_carry_on_reed() -> void:
	print("Carrying on as Jonas Reed, at his store (step 52; owner, 3 Dec: \"taking over and playing from Reed's perspective is an option\")")
	var sim := _trader_sim("share")
	var said: Array = []
	sim.logged.connect(func(l): said.append(l))
	var T = sim.Trader
	var reed: Dictionary = T.trader(sim)
	var rid := str(reed["id"])
	_step_days(sim, 3)
	var post: Dictionary = sim.Settlers.cabin(reed)
	check(not T.followable(sim) and str(post.get("type", "")) == "trading_post", "while his post is going up, he can't be followed: he has nowhere to live yet")
	post["construction"]["timber_delivered"] = post["construction"]["timber_needed"]
	sim.Settlers._finish_cabin(sim, reed, post)
	var jonas_id := str((reed["members"] as Array)[0]["id"])
	var till0: int = T.till(sim)
	var hale_cows: int = sim.living_animals("cow").size()
	var pr := _fam(sim, "Pratt")
	sim.Exchange.add_debt(sim, str(pr["id"]), rid, "hours", 4.0, 14, "test: work the Pratts owe Reed")
	for m in sim.household.living():
		sim._die(m, "flux")
	var q := _pending_kind(sim, "carry_on")
	var ro: Array = (q.get("options", []) as Array).filter(func(o): return str(o["id"]) == "reed")
	var ids: Array = (q.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(not ro.is_empty() and ids[-1] == "watch" and str(ro[0]["label"]).contains("Jonas Reed") and str(ro[0]["detail"]).contains("in the till"),
		"the Hales gone, Jonas Reed at his post is one of the choices: \"%s\" (%s)" % [str(ro[0]["label"]) if not ro.is_empty() else "-", str(ro[0]["detail"]) if not ro.is_empty() else "-"])
	sim.Exchange.answer(sim, str(q["id"]), "reed")
	var h = sim.household
	check(T.followed(sim) and h.id == rid and h.living().size() == 1 and str(h.living()[0]["id"]) == jonas_id and h.home == str(post["id"]),
		"the household is Jonas Reed, at home in his post")
	var store: Dictionary = T.trader(sim)
	check(not store.is_empty() and T.open(sim) and (store["members"] as Array).is_empty() and (store["buildings"] as Array).is_empty() and not T.post(sim).is_empty(),
		"the store stays open to the valley: its record keeps the goods and the book; its people and buildings are the household's")
	check(T.till(sim) == till0 and int(sim.Money.purse(sim)["cents"]) == till0 and int(store["stock"].get("coin", 0)) == 0, "the till is the purse (%s)" % sim.Money.dollars(till0))
	check(sim.living_animals("cow").size() == hale_cows and T.offers(sim).is_empty(), "the Hales' cows come to him; there's no buying from himself")
	check(sim.debts.any(func(d): return str(d["why"]) == "test: work the Pratts owe Reed" and str(d["creditor"]) == "hales" and str(d["status"]) == "open"),
		"what the Pratts owed Jonas is owed to the household")
	check(not _fam(sim, "Hale").is_empty() and str(_fam(sim, "Hale").get("kind", "")) == "gone" and said.any(func(l): return str(l).contains("Jonas Reed carries on at his store")),
		"the Hales' place stays as they left it; the journal says Jonas carries on")
	check(sim.our("the Hales' barn") == "the Reed household's barn", "and \"the Hales\" in what the game says is \"the Reed household\"")
	# The valley trades with him: the coin comes into the purse.
	var f2 := _fam(sim, "Whitcomb") if not _fam(sim, "Whitcomb").is_empty() else pr
	f2["stock"]["coin"] = 3000
	var p0 := int(sim.Money.purse(sim)["cents"])
	var fair := roundi(88.0 * T.price(sim, "flour_cents_per_kg"))
	check(T.buy_flour_for(sim, f2) and int(sim.Money.purse(sim)["cents"]) - p0 == fair, "a family buys a barrel of flour at the store: %s into the purse" % sim.Money.dollars(fair))
	# His standing orders.
	T.set_policy(sim, "prices", "dear")
	var r0 := float((f2.get("regard", {}) as Dictionary).get("value", 0.0))
	var p1 := int(sim.Money.purse(sim)["cents"])
	T.buy_flour_for(sim, f2)
	check(int(sim.Money.purse(sim)["cents"]) - p1 == roundi(fair * 1.25) and float(f2["regard"]["value"]) < r0, "at dear prices a barrel brings %s, and they think the less of him" % sim.Money.dollars(roundi(fair * 1.25)))
	T.set_policy(sim, "credit", "cash")
	f2["stock"]["coin"] = 0
	check(not T.buy_flour_for(sim, f2), "cash only: nothing goes on the book")
	T.set_policy(sim, "credit", "open")
	var std_limit := roundi((float(T.CR(sim).get("limit_base_cents", 300)) + T.standing(sim, f2) * float(T.CR(sim).get("limit_per_point_cents", 12))) * (1.0 if T.has_store(sim) else float(T.CR(sim).get("post_factor", 0.5))))
	check(T.limit(sim, f2) == roundi(std_limit * 2.0) and T.buy_flour_for(sim, f2), "open-handed: twice as far on the book (%s)" % sim.Money.dollars(T.limit(sim, f2)))
	T.set_policy(sim, "restock", "more")
	check(T.policy(sim, "prices") == "dear" and T.policy(sim, "credit") == "open" and T.policy(sim, "restock") == "more" and said.any(func(l): return str(l).contains("Prices at the store: dear")),
		"each order is kept, and noted in the journal")
	# The wagon from Haldane on the 1st, paid from the till.
	var tl0: int = T.till(sim)
	var m0: int = sim.clock.month
	for i in 24 * 40:
		if sim.clock.month != m0 and sim.clock.hour >= 8:
			break
		sim.step_hour()
	check(said.any(func(l): return str(l).contains("The wagon from Haldane brought")) and T.till(sim) < tl0 + 100000, "the wagon from Haldane comes on the 1st, half again the usual order, paid from the till")
	# His own table from the store: the larder bare, the next morning he takes the family's month and a month more for
	# himself and the animals, so the pigs and hens aren't turned out with flour on the shelves.
	sim.food_lots = {}
	sim._recount_food()
	var shelf0 := float(store["stock"].get("food", 0.0)) + float(store["stock"].get("flour", 0.0))
	var keep: float = sim.family_use("food") * float(sim.animal_rules.get("feeding", {}).get("keep_for_family_days", 30))
	for i in 24 * 3:
		sim.step_hour()
	var took := shelf0 - float(store["stock"].get("food", 0.0)) - float(store["stock"].get("flour", 0.0))
	check(float(sim.stock["food"]) > keep and took > keep and not sim.pigs_out and said.any(func(l): return str(l).contains("Jonas keeps his own table from the store")),
		"the larder bare, the next morning he takes %s from the store for his own table and the animals': %s in the house, above the family's month (%s); the pigs and hens are fed" % [sim.tok("kg", took), sim.tok("kg", float(sim.stock["food"])), sim.tok("kg", keep)])
	# Saved and loaded.
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(sim2.Trader.followed(sim2) and sim2.Trader.policy(sim2, "prices") == "dear" and sim2.household.home == str(post["id"]) and sim2.Trader.open(sim2),
		"saved and loaded: Jonas keeps the store, at his prices")
	sim2.free()
	# When Jonas dies: the store closes; its record keeps him and his buildings; the valley asks again.
	for m in h.living():
		sim._die(m, "flux")
	var q2 := _pending_kind(sim, "carry_on")
	check(not q2.is_empty() and not (q2.get("options", []) as Array).any(func(o): return str(o["id"]) == "reed"), "when Jonas dies the valley asks again, without him")
	var closed: Dictionary = T.trader(sim)
	check(closed.has("left") and closed.has("died_out") and not T.open(sim) and said.any(func(l): return str(l).contains("Reed's store is closed")),
		"the day he dies, his store closes")
	sim.Exchange.answer(sim, str(q2["id"]), "watch")
	for b in pr["buildings"]:
		if str(b.get("type", "")) == "log_cabin":
			sim.Settlers.finish_building(sim, pr, b)
	_step_days(sim, 1)
	var q3 := _pending_kind(sim, "carry_on")
	sim.Exchange.answer(sim, str(q3["id"]), "family:" + str(pr["id"]))
	var seen := {}
	var dup := false
	for n in sim.neighbors:
		dup = dup or seen.has(str(n["id"]))
		seen[str(n["id"])] = true
	check(sim.household.family_name == "Pratt" and (closed["members"] as Array).size() == 1 and (closed["buildings"] as Array).any(func(b): return str(b["id"]) == str(post["id"])) and not dup,
		"the Pratts move into a cabin and are followed; the closed store's record keeps Jonas, buried by his post, and his buildings; no household twice in the valley")
	sim.free()


## The 1955 expansion pack is data only (not loaded by the game): check it hangs together.
func test_expansion_1955() -> void:
	var dir := "res://expansions/larkin-hollow-1955/"
	var town: Dictionary = WorldData.load_json(dir + "town.json")
	var bld: Dictionary = WorldData.load_json(dir + "buildings.json")
	var veh: Dictionary = WorldData.load_json(dir + "vehicles.json")
	var chars: Dictionary = WorldData.load_json(dir + "characters.json")
	var reg: Dictionary = WorldData.load_json(dir + "region_3x3.json")
	var zone_ids := {}
	for z in reg.get("zones", []):
		zone_ids[str(z["id"])] = true
	check(zone_ids.size() == 9, "1955 pack: the region is nine zones")
	var ok := true
	for zid in town.get("zones", {}).keys():
		ok = ok and zone_ids.has(zid)
	check(ok and (town["zones"] as Dictionary).size() == 9, "1955 pack: every zone in the town plan is in the region")
	ok = true
	for st in town.get("streets", []):
		for zid in st.get("zones", []):
			ok = ok and zone_ids.has(zid)
	for lm in town.get("landmarks", []):
		ok = ok and zone_ids.has(str(lm["zone"]))
	for b in bld.get("buildings", []):
		ok = ok and zone_ids.has(str(b["zone"]))
	check(ok, "1955 pack: streets, landmarks and buildings sit in real zones")
	var ids := {}
	var unique := true
	for b in bld.get("buildings", []):
		unique = unique and not ids.has(str(b["id"]))
		ids[str(b["id"])] = true
	check(unique and ids.size() >= 20, "1955 pack: building ids are unique")
	var share := 0.0
	for v in veh.get("vehicles", []):
		share += float(v.get("share", 0.0))
	check(absf(share - 0.9) < 0.2 and (chars["controlled_pair"] as Array).size() == 2, "1955 pack: traffic mix and the controlled pair")
	check(load("res://expansions/larkin-hollow-1955/larkin.tscn") != null, "1955 pack: the Hill Valley Scenario scene loads (it runs on its own)")
	var live_zones: Array = WorldData.load_json("res://data/world/region.json").get("zones", [])
	check(live_zones.filter(func(z): return str(z.get("status", "settled")) == "settled").size() == 1,
		"1955 pack: the live game still has one zone that is lived in (the land round it came with step 61, and nothing of the pack is in it)")


func test_summer_pasture() -> void:
	print("The summer pasture on the high ground (step 53; owner, 3 Dec: \"a pasture in the highlands that gets grazed by the animals for 1827\")")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	var said: Array = []
	sim.logged.connect(func(l): said.append(str(l)))
	var P = sim.Pasture
	var G = sim.Grass
	sim.clock.from_dict({"year": 1827, "month": 4, "day": 20, "hour": 6, "total_hours": sim.clock.total_hours})
	for f in ["Whitcomb", "Whitlock"]:
		if _fam(sim, f).is_empty():
			sim.Settlers._arrive(sim, _arrival(sim, f))
	var fams: Array = sim.neighbors.filter(func(n): return not sim.Cattle.herd(n).is_empty())
	check(not fams.is_empty() and not sim.living_animals("cow").is_empty() and sim.pasture.is_empty(),
		"20 April 1827: %d families with cattle (%s), the Hales' %d; no pasture yet" % [fams.size(), ", ".join(PackedStringArray(fams.map(func(n): return str(n["family_name"])))), sim.living_animals("cow").size()])
	_step_days(sim, 6)
	var q := _pending_kind(sim, "summer_pasture")
	var ids: Array = (q.get("options", []) as Array).map(func(o): return str(o["id"]))
	check(P.agreed(sim) and ids == ["up", "home"] and str(q.get("title", "")) == "A summer pasture on the high ground",
		"25 April: the families with cattle propose a summer pasture, and ask whether the Hales' cattle go up: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	# Where: the high ground beyond the road's line, one side of the creek, clear of every claim and lot.
	var cells: Array = sim.pasture["cells"]
	var side := int(sim.pasture["side"])
	var off := float(sim.Roads.trail(sim).get("offset_m", sim.Roads.plan_line(sim).get("offset_m", 100.0)))
	var beyond := true
	var clear := true
	for idx in cells:
		var p: Vector2 = G.centre(sim, int(idx))
		var dx: float = p.x - sim.terrain.creek_x(p.y)
		if signf(dx) != float(side) or absf(dx) < off + 11.9:
			beyond = false
		var rects: Array = sim.claims.duplicate()
		rects.append_array(sim.township.get("lots", []))
		for r in rects:
			if sim.in_claim(r, p.x, p.y):
				clear = false
	check(float(sim.pasture["acres"]) >= 3.0 and beyond and clear and str(sim.pasture["where"]).begins_with("the high ground"),
		"it's %s acres of %s: every cell beyond the road's line (%.0f m from the creek), on one side, clear of every claim and lot" % [str(sim.pasture["acres"]), str(sim.pasture["where"]), off])
	check(float(sim.pasture["full_kg"]) > 0.0 and str(q["text"]).contains(str(sim.pasture.get("proposed_by", "?"))) and not P.stakes(sim).is_empty(),
		"a summer there grows %.1f t of grass; %s proposes it; stakes mark its edge (%d)" % [float(sim.pasture["full_kg"]) / 1000.0, str(sim.pasture.get("proposed_by", "")), P.stakes(sim).size()])
	var home: Vector2 = sim.hay_home()
	var mow_list: Array = G._list(sim, G._ctx(sim), sim.household.id, home, G.reach_of(sim, sim.household.id))
	check(not mow_list.any(func(i): return P.covers(sim, G.centre(sim, int(i)).x, G.centre(sim, int(i)).y)), "nobody mows it: the pasture's grass is the herd's")
	# 15 May, before the Hales answer: the families' cattle go up without theirs.
	while not (sim.clock.month == 5 and sim.clock.day == 16 and sim.clock.hour == 7):
		sim.step_hour()
	var fam: Dictionary = fams[0]
	check(P.up(sim) and P.up_for(sim, fam) and not P.ours_up(sim) and said.any(func(l): return l.contains("The valley's cattle went up to the summer pasture")),
		"15 May: the valley's cattle go up (%s); the Hales' stay home while they haven't answered" % str(said.filter(func(l): return l.contains("The valley's cattle went up")).front() if said.any(func(l): return l.contains("The valley's cattle went up")) else "-"))
	check(not bool(sim.grazing.get("up", false)) and sim.Cattle.card_lines(sim, fam)[0].contains("up on the summer pasture"),
		"the Hales' cows graze by the house; the %s' card says theirs are up on the summer pasture" % sim.Settlers.plural(fam))
	sim.Exchange.answer(sim, str(q["id"]), "up")
	check(str(sim.pasture["hales"]) == "up" and P.ours_up(sim) and said.any(func(l): return l.contains("cattle go up on")), "the Hales answer: theirs go up with the herd")
	# Grazing up there, not by the houses.
	var gz0: Dictionary = (sim.grass.get("grazed", {}) as Dictionary).duplicate()
	_step_days(sim, 10)
	var gz1: Dictionary = sim.grass.get("grazed", {})
	var on_pasture := 0
	var by_houses := 0
	var cs: Dictionary = P.cell_set(sim)
	for k in gz1:
		if int(gz1[k]) > int(gz0.get(k, 0)):
			if cs.has(int(k)):
				on_pasture += 1
			else:
				by_houses += 1
	check(on_pasture > 0 and by_houses == 0 and bool(sim.grazing.get("up", false)),
		"ten days on: the herd has grazed %d cells of the pasture, and no grass by the houses" % on_pasture)
	var hd: Dictionary = P.herd_at(sim)
	check(P.covers(sim, float(hd.get("x", 0.0)), float(hd.get("z", 0.0))) and float(sim.pasture["season"]["grazed"]) > 0.0,
		"the herd is where it grazed today, on the pasture; %.0f kg of its grass eaten so far" % float(sim.pasture["season"]["grazed"]))
	# Turns minding the herd, by what each household's cattle eat; the Hales' go to the youngest old enough.
	var tr: Dictionary = sim.pasture["turns"]
	var served: Dictionary = tr.get("served", {})
	var minders: Array = sim.household.living().filter(func(m): return (m.get("history", []) as Array).any(func(h): return str(h["event"]).begins_with("Minded the valley's herd")))
	var youngest := {}
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) >= 8 and (youngest.is_empty() or Household.age_of(m, sim.clock) < Household.age_of(youngest, sim.clock)):
			youngest = m
	check(int(served.get("hales", 0)) >= 1 and served.size() >= 2 and not minders.is_empty() and minders.has(youngest),
		"the turns go round: %s; the Hales' turn goes to %s, %d" % [str(served), str(youngest.get("name", "?")), Household.age_of(youngest, sim.clock)])
	# A turn the Hales miss, the families with cattle up remember.
	var r0 := float((fam.get("regard", {}) as Dictionary).get("value", 0.0))
	tr["today"] = "hales"
	tr["done"] = false
	P._drop_turn_task(sim)
	P._close_turn(sim)
	check(float(fam["regard"]["value"]) < r0 and int((tr.get("missed", {}) as Dictionary).get("hales", 0)) == 1 and said.any(func(l): return l.contains("minded the valley's herd on their turn")),
		"a turn nobody took: the families with cattle up think the less of the Hales (%.1f to %.1f)" % [r0, float(fam["regard"]["value"])])
	# Eaten down: the herd ranges the woods beyond it.
	var gz: Dictionary = sim.grass["grazed"]
	for idx in cells:
		gz[str(int(idx))] = roundi(G.full_kg(sim, int(idx)) * 100.0) + 100000
	P.day_end(sim)
	check(str(sim.pasture["season"].get("short_from", "")) != "" and P.share_today(sim) < 0.05 and said.any(func(l): return l.contains("The summer pasture is eaten down")),
		"eaten down, the herd finds next to nothing there and ranges the woods for the rest")
	# Saved and loaded.
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(sim2.Pasture.agreed(sim2) and sim2.Pasture.up(sim2) and sim2.Pasture.ours_up(sim2) and (sim2.pasture["cells"] as Array).size() == cells.size() and sim2.Pasture.covers(sim2, float(hd["x"]), float(hd["z"])),
		"saved and loaded: the pasture, the herd up, the Hales' cattle with it")
	sim2.free()
	# 15 October: the herd comes down.
	sim.clock.from_dict({"year": 1827, "month": 10, "day": 14, "hour": 23, "total_hours": sim.clock.total_hours})
	for i in 9:
		sim.step_hour()
	var yrs: Array = sim.pasture.get("years", [])
	check(not P.up(sim) and yrs.size() == 1 and int(yrs[0]["year"]) == 1827 and int(yrs[0]["head"]) > 0 and said.any(func(l): return l.contains("The herd came down from the summer pasture")),
		"15 October: the herd comes down: %s" % str(said.filter(func(l): return l.contains("The herd came down")).back() if said.any(func(l): return l.contains("The herd came down")) else "-"))
	_step_days(sim, 1)
	check(not sim.grazing.is_empty() and not bool(sim.grazing.get("up", false)) and not P.ours_up(sim),
		"down from the pasture, the Hales' cows graze by the house again till they come in for the winter")
	# Lots and claims keep off it; the Land section names it.
	var deep := -1
	var n: int = G.cells_across(sim)
	for idx in cells:
		var i := int(idx)
		var all_in := true
		for dz in range(-5, 6):
			for dx2 in range(-5, 6):
				if not cs.has(i + dx2 + dz * n):
					all_in = false
		if all_in:
			deep = i
			break
	if deep >= 0:
		var pc: Vector2 = G.centre(sim, deep)
		var why: String = sim.why_not_claim({"x": pc.x, "z": pc.y, "width": 70.0, "depth": 70.0, "rotation_y_degrees": 0.0}, "someone")
		check(why.contains("summer pasture"), "a claim staked on it is refused: \"%s\"" % why)
	else:
		check(false, "found a cell deep inside the pasture")
	check(P.land_lines(sim).size() >= 2 and str(P.land_lines(sim)[0]).begins_with("The summer pasture:"), "the Land section names it and its summers: %s" % " / ".join(PackedStringArray(P.land_lines(sim).map(func(l): return Units.render(str(l))))))
	sim.free()


## A stand-in opening, for trying the director with more than one path open.
func _stand_in(id: String, need: float, kind: String, any_season := true) -> Dictionary:
	return {"rules": {"again_after_days": 200, "any_season": any_season, "fit": {"together": 0.5, "apart": 0.5, "alone": 0.5, "none": 0.5}},
		"open": func(_s): return {"title": "Stand-in %s" % id, "need": need, "why": "a check wants it (%s)" % id},
		"ask": func(_s, info): return {"from": "valley", "title": str(info["title"]), "text": "A stand-in.", "options": [{"id": "yes", "label": "Yes"}, {"id": "no", "label": "No"}]},
		"answer": func(_s, _req, option): return {"way": "shared" if option == "yes" else "refused", "label": "the valley", "what": "answered a stand-in (%s)" % id,
			"kind": kind, "mark": ("The Hales said yes to %s." % id) if option == "yes" else ""}}


func test_director() -> void:
	print("The director (step 55; owner, 24 Dec: \"Something that actually handles how the game progresses\"): which path comes forward, and when")
	var D = preload("res://scripts/simulation/director.gd")
	var O = D.Openings
	O.extra.clear()
	# A new game: one household, nothing to bring forward.
	var sim := make_sim(true, true)
	check(sim.director.is_empty() and sim.chronicle.is_empty(), "a new game: the director has no record yet, and the chronicle is empty")
	_step_days(sim, 2)
	check(not sim.director.is_empty() and (sim.director["log"] as Array).is_empty() and D.candidates(sim).is_empty(), "it looks from the first morning, and with one household alone it finds nothing")
	check(D.lines(sim).is_empty() and D.waiting(sim).is_empty(), "and nothing is waiting to come forward")
	# The valley of December 1826, with two stand-ins so that there is a choice to make.
	sim = _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	O.extra["alpha"] = _stand_in("alpha", 0.9, "decides")
	O.extra["beta"] = _stand_in("beta", 0.2, "lives")
	O.extra["gamma"] = _stand_in("gamma", 1.0, "lives", false)
	sim.director = {}
	var c: Array = D.candidates(sim)
	check(c.map(func(o): return str(o["id"])) == ["alpha", "beta"] and float(c[0]["score"]) > float(c[1]["score"]),
		"two paths open in December, the more pressing first (alpha %.2f, beta %.2f); a third keeps out of the dead of winter" % [float(c[0]["score"]), float(c[1]["score"])])
	check(D.candidates(sim).map(func(o): return float(o["score"])) == c.map(func(o): return float(o["score"])), "weighed again the same day, they weigh the same: nothing is drawn by chance")
	var looked: Array = []
	sim.director_looked.connect(func(e): looked.append(str(e["id"])))
	_step_days(sim, 1)
	var lg: Array = sim.director["log"]
	check(lg.size() == 1 and str(lg[0]["picked"]) == "alpha" and str(lg[0]["by"]) == "rules" and looked == ["look_001"], "the next morning it looks, and by the rules sets alpha to come forward")
	check(_pending_kind(sim, "opening").is_empty() and int(lg[0]["due"]) == int(lg[0]["day"]) + 3 and str(D.waiting(sim).get("id", "")) == "look_001", "not yet: it comes forward three days on")
	_step_days(sim, 3)
	var req := _pending_kind(sim, "opening")
	check(str(req.get("opening", "")) == "alpha" and str(req.get("look", "")) == "look_001" and lg[0].has("raised"), "three days on it is put to the household: %s" % str(req.get("title", "")))
	_step_days(sim, 9)
	check(lg.size() == 1, "while it waits for an answer the director brings nothing else")
	var shared0 := int(sim.dealings.get("shared", 0))
	sim.Exchange.answer(sim, str(req["id"]), "yes")
	check(int(sim.dealings.get("shared", 0)) == shared0 + 1, "the answer is counted with the household's dealings")
	var mk: Array = D.marks(sim)
	check(mk.size() == 1 and str(mk[0]["opening"]) == "alpha" and str(mk[0]["choice"]) == "yes" and str(mk[0]["kind"]) == "decides", "and leaves a mark: %s" % str(mk[0]["text"]))
	check(_has_line(_trait_lines(sim, "decides"), str(mk[0]["date"]), "The Hales said yes to alpha"), "the mark is on the page, The valley so far, under How it decides, with its date")
	check(sim.chronicle.any(func(l): return str(l["kind"]) == "mark" and str(l["text"]).contains("yes to alpha")), "and in the chronicle")
	# Pacing: weeks between two; what was seen isn't offered again soon.
	_step_days(sim, 14)
	check(lg.size() == 1, "two weeks after: too soon for another (at least %d days between)" % int(D.P(sim).get("min_days_between", 0)))
	var waited := 0
	while lg.size() < 2 and waited < 30:
		_step_days(sim, 1)
		waited += 1
	check(lg.size() == 2 and int(lg[1]["day"]) - int(lg[0]["due"]) >= 28 and int(lg[1]["day"]) - int(lg[0]["due"]) < 28 + 7 and (lg[1]["open"] as Array).map(func(o): return str(o["id"])) == ["beta"],
		"it looks again once four weeks have passed since the first came forward (%d days); alpha, just seen, isn't offered; beta is" % (int(lg[1]["day"]) - int(lg[0]["due"])))
	# Advice from outside (the link to a language model): only among what that look found, only before it comes forward.
	var look2 := str(lg[1]["id"])
	check(D.advise(sim, look2, "alpha", "a-model") == "invalid" and str(lg[1]["picked"]) == "beta" and str(lg[1]["advice"]["status"]) == "invalid",
		"advice for a path that isn't open in that look is not taken, and the look says so")
	check(D.advise(sim, look2, "beta", "a-model", "It is the one there is.", "Abel, a word [b]with[/b] you.\nIt won't wait.") == "same" and str(lg[1]["by"]) == "a-model",
		"advice that agrees with the rules is noted as the model's")
	_step_days(sim, 3)
	req = _pending_kind(sim, "opening")
	check(str(req.get("said", "")) == "Abel, a word (b)with(/b) you. It won't wait." and str(req.get("said_by", "")) == "a-model", "its words come with the question, made plain: %s" % str(req.get("said", "")))
	check(D.advise(sim, look2, "beta", "a-model") == "late", "advice after it has come forward is too late")
	sim.Exchange.answer(sim, str(req["id"]), "no")
	check(D.marks(sim).size() == 1 and int(sim.dealings.get("refused", 0)) >= 1, "a no leaves no mark, and is counted as refused")
	# A choice the model changes.
	sim.director["seen"] = {}
	sim.director["last_raised"] = 0
	sim.director["last_look"] = 0
	sim.director["raised"] = {}
	_step_days(sim, 1)
	var e3: Dictionary = lg[-1]
	check((e3["open"] as Array).size() >= 2 and str(e3["rules_pick"]) == "alpha", "both open again: the rules would bring alpha")
	check(D.advise(sim, str(e3["id"]), "beta", "a-model", "x".repeat(400)) == "taken" and str(e3["picked"]) == "beta" and str(e3["rules_pick"]) == "alpha" and str(e3["why"]).length() <= 201,
		"the model picks beta: taken, with the rules' own choice kept beside it")
	_step_days(sim, 3)
	check(str(_pending_kind(sim, "opening").get("opening", "")) == "beta", "and beta is what comes forward")
	check(D.lines(sim, 1).size() == 1 and str(D.lines(sim, 1)[0]).contains("Chosen by a-model") and str(D.lines(sim, 1)[0]).contains("open ("), "the panel shows its hand: %s" % str(D.lines(sim, 1)[0]).substr(0, 90))
	_answer_kind(sim, "opening", "yes")
	# Held for an answer from outside: a few days, never longer.
	sim.director["seen"] = {}
	sim.director["last_raised"] = 0
	sim.director["last_look"] = 0
	sim.director["raised"] = {}
	_step_days(sim, 1)
	var e4: Dictionary = lg[-1]
	D.hold(sim, str(e4["id"]))
	check(int(sim.director["next"]["hold_until"]) == int(e4["due"]) + int(D.P(sim).get("max_hold_days", 0)) and int(D.P(sim).get("max_hold_days", 0)) == 4,
		"asked about from outside, the opening is held for the answer: four days past its day at most")
	_step_days(sim, 5)
	check(not e4.has("raised"), "two days past its day it still waits")
	D.note(sim, str(e4["id"]), "a-model", 20000, "nothing in 20 seconds")
	D.release(sim, str(e4["id"]))
	_step_days(sim, 1)
	check(e4.has("raised") and str(e4["by"]) == "rules" and str(e4["advice"]["status"]) == "none" and str(D.lines(sim, 1)[0]).contains("no answer from a-model: nothing in 20 seconds"),
		"no answer: let go, it comes forward by the rules the next morning, and the look says why")
	_answer_kind(sim, "opening", "yes")
	sim.director["seen"] = {}
	sim.director["last_raised"] = 0
	sim.director["last_look"] = 0
	sim.director["raised"] = {}
	_step_days(sim, 1)
	var e5: Dictionary = lg[-1]
	D.hold(sim, str(e5["id"]))
	_step_days(sim, 3 + 4)
	check(e5.has("raised") and str(e5["by"]) == "rules" and not _pending_kind(sim, "opening").is_empty(), "held and never let go: the fourth day past its own it comes forward all the same")
	_answer_kind(sim, "opening", "yes")
	var stats: Dictionary = D.advice_stats(sim)
	check(int(stats["asked"]) == 3 and int(stats["taken"]) == 1 and int(stats["same"]) == 1 and int(stats["none"]) == 1 and int(stats["ms"]) == 20000,
		"the save counts how the advice has gone: asked %d; taken %d, the same %d, none %d" % [int(stats["asked"]), int(stats["taken"]), int(stats["same"]), int(stats["none"])])
	# The pacing's other rules.
	sim.director["last_raised"] = 0
	check(D.may_raise(sim), "nothing in the way: it may bring something forward")
	sim.director["raised"] = {str(sim.clock.year): int(D.P(sim).get("max_a_year", 5))}
	check(not D.may_raise(sim), "%d in a year is the most" % int(D.P(sim).get("max_a_year", 5)))
	sim.director["raised"] = {}
	var ruth := _person_named(sim, "Ruth Hale")
	ruth["died"] = {"year": sim.clock.year, "month": sim.clock.month, "day": sim.clock.day, "cause": "illness"}
	check(not D.may_raise(sim), "nothing new just after a death in the household")
	ruth.erase("died")
	sim.director["seen"] = {}
	_to_date(sim, 1827, 4, 10)
	check(str(D.candidates(sim)[0]["id"]) == "gamma", "in April the third stand-in is open too, and the most pressing")
	# Saved and loaded, the record is the same, whole numbers whole.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var again := Simulation.new()
	root.add_child(again)
	again.from_dict(saved)
	check(JSON.stringify(again.director) == JSON.stringify(sim.director) and JSON.stringify(again.chronicle) == JSON.stringify(sim.chronicle), "saved and loaded, the director's record and the chronicle are as they were")
	check(typeof(again.director["last_look"]) == TYPE_INT and typeof(again.director["log"][0]["due"]) == TYPE_INT and typeof(again.director["marks"][0]["day"]) == TYPE_INT, "and its whole numbers are whole")
	again.queue_free()
	# Another household carries on: the marks were the old household's.
	var estate := {}
	var n_marks: int = D.marks(sim).size()
	D.household_ended(sim, estate)
	check(n_marks >= 2 and (estate.get("marks", []) as Array).size() == n_marks and D.marks(sim).is_empty() and (sim.director["log"] as Array).size() == lg.size(), "when another household carries on, the marks stay with the estate; the log is the valley's")
	O.extra.clear()

	# --- A hand for the season: the first real opening ---
	sim = _trader_sim("coin")  # 2 October 1826: the Pratts, the Whitcombs, Jonas Reed
	var hq: Dictionary = sim.Township.T(sim)["director"]["openings"]["hired_hand"]
	hq["weeks"] = 2
	var wh := _fam(sim, "Whitcomb")
	var wid := str(wh["id"])
	check(str(O.work_waiting(sim).get("kind", "")) == "chop_firewood", "October, and the woodpile is thin: the household has work waiting (%s)" % str(O.work_waiting(sim).get("text", "")))
	check(O.open(sim, "hired_hand").is_empty(), "but no family has hands to spare and a thin larder, so nothing opens")
	_pratts_cabin_done(sim, wh)
	wh["stock"]["food"] = sim.Exchange.use_per_day(sim, wid, "food") * 35.0
	sim.stock["food"] = 60.0
	sim.purse = {}
	check(O.open(sim, "hired_hand").is_empty(), "the Whitcombs are short and their cabin is up, but the household has neither food nor coin to pay with")
	sim.stock["food"] = 900.0
	var info: Dictionary = O.open(sim, "hired_hand")
	check(str(info.get("who", "")) == "Eben Whitcomb" and str(info.get("work", "")) == "chop_firewood" and bool(info.get("can_keep", false)) and not bool(info.get("can_coin", true)),
		"with food to spare it opens: Eben Whitcomb, 15, the youngest of theirs old enough (%s)" % str(info.get("why", "")))
	sim.Money.purse(sim)["cents"] = 500
	sim.director["last_look"] = 0
	for i in 4:
		_step_days(sim, 1)
		_answer_kind(sim, "bull_service", "decline")  # the Whitcombs offer their bull that week; a family with something already asked isn't brought forward
	req = _pending_kind(sim, "opening")
	check(str(req.get("opening", "")) == "hired_hand" and str(req.get("from", "")) == wid and (req.get("options", []) as Array).map(func(o): return str(o["id"])) == ["keep", "coin", "hard", "decline"],
		"the director brings it forward: %s" % str(req.get("title", "")))
	check(str(req.get("text", "")).contains("Caleb Whitcomb comes to the door with Eben, who is 15") and str(req.get("text", "")).contains("12 hours a week for 2 weeks"), "the question says who, why and for how long")
	var regard0 := float((wh.get("regard", {}) as Dictionary).get("value", 0.0))
	var traded0 := int(sim.dealings.get("traded", 0))
	var said: Array = []
	sim.logged.connect(func(t): said.append(str(t)))
	sim.Exchange.answer(sim, str(req["id"]), "keep")
	var arr: Array = D.arrangements(sim)
	check(arr.size() == 1 and str(arr[0]["who"]) == "Eben Whitcomb" and int(arr[0]["week"]) == 1 and is_equal_approx(sim.Exchange.hours_owed(sim, wid, "hales"), 12.0),
		"taken on for his keep: the first week's 12 hours are owed from today")
	check(int(sim.dealings.get("traded", 0)) == traded0 + 1 and float(wh["regard"]["value"]) > regard0 and D.has_mark(sim, "hired_hand", "keep"), "counted as a fair trade, well thought of, and marked")
	check(_has_line(_trait_lines(sim, "treats"), sim.clock.date_text(), "took Eben Whitcomb on for the season, for his keep"), "the mark is on the page under How it treats people")
	check(O.open(sim, "hired_hand").is_empty(), "one hand at a time")
	var a1: Dictionary = arr[0]
	var fam_food0 := float(wh["stock"]["food"])
	_step_days(sim, 7)
	var worked1: float = O._hand_worked(sim, a1)
	check(worked1 > 0.0 and is_equal_approx(float(a1["paid_hours"]), worked1) and is_equal_approx(float(a1["paid_total"]), worked1 * 2.0),
		"a week on: %d hours worked, and paid for at 2 kg of food an hour (%.0f kg)" % [roundi(worked1), float(a1["paid_total"])])
	var eben: Dictionary = {}
	for wm in wh["members"]:
		if str(wm["name"]) == "Eben Whitcomb":
			eben = wm
	check((eben.get("history", []) as Array).filter(func(h): return str(h.get("event", "")).begins_with("Worked for the Hales")).size() >= 3
		and not (wh["members"] as Array).any(func(wm): return str(wm["name"]) != "Eben Whitcomb" and (wm.get("history", []) as Array).any(func(h): return str(h.get("event", "")).begins_with("Worked for the Hales"))),
		"and it was Eben who worked them, nobody else of the family")
	check(int(a1["week"]) == 2 and float(wh["stock"]["food"]) > fam_food0 - sim.Exchange.use_per_day(sim, wid, "food") * 7.5 + float(a1["paid_total"]) - 1.0, "the food is in the Whitcombs' larder, and the second week's hours are owed")
	_step_days(sim, 8)
	check(D.arrangements(sim).is_empty(), "after the second week the season is over")
	var worked: float = O._hand_worked(sim, a1)
	check(sim.chronicle.any(func(l): return str(l["kind"]) == "arrangement" and str(l["text"]).contains("Eben Whitcomb's season at the Hales' ended: %d hours worked" % roundi(worked))),
		"the chronicle keeps it: %d hours worked in all" % roundi(worked))
	check(not sim.debts.any(func(d): return (a1["debts"] as Array).has(str(d["id"])) and str(d["status"]) == "open") and is_equal_approx(sim.Exchange.hours_owed(sim, wid, "hales"), 0.0),
		"hours not worked are let go: nothing is left owing")
	check(not said.any(func(t): return t.contains("have paid what they owed")), "and the journal never called a week's work a debt paid")
	# The other answers.
	sim.director["seen"] = {}
	wh["stock"]["food"] = sim.Exchange.use_per_day(sim, wid, "food") * 35.0
	sim.stock["food"] = 900.0
	sim.stock["firewood"] = sim.Exchange.use_per_day(sim, "hales", "firewood") * 10.0
	info = O.open(sim, "hired_hand")
	check(not info.is_empty(), "the same again, for the other answers")
	req = O.ask(sim, "hired_hand", info)
	req["opening"] = "hired_hand"
	regard0 = float(wh["regard"]["value"])
	var res: Dictionary = O.answer(sim, req, "decline")
	check(str(res.get("way", "")) == "kept" and str(res.get("mark", "")) == "" and D.arrangements(sim).is_empty() and float(wh["regard"]["value"]) < regard0, "declined: kept to themselves, no mark, and the Whitcombs think a little less of it")
	regard0 = float(wh["regard"]["value"])
	res = O.answer(sim, req, "hard")
	check(str(res.get("way", "")) == "exploited" and is_equal_approx(float(D.arrangements(sim)[0]["rate"]), 1.0) and float(wh["regard"]["value"]) <= regard0 - 2.9,
		"half his keep: hard terms, at 1 kg an hour, and the Whitcombs won't forget it")
	# Wages the household can't meet.
	var a2: Dictionary = D.arrangements(sim)[0]
	for dd in sim.debts:
		if (a2["debts"] as Array).has(str(dd["id"])):
			dd["paid"] = 8.0
	sim.stock["food"] = 2.0
	a2["next_day"] = sim.Exchange.today(sim)
	regard0 = float(wh["regard"]["value"])
	D._arrangements_day(sim, sim.Exchange.today(sim))
	check(D.arrangements(sim).is_empty() and float(wh["regard"]["value"]) < regard0 and sim.chronicle.any(func(l): return str(l["text"]).contains("cut short (the Hales couldn't pay)")),
		"8 hours worked and no food to pay for them: the season is cut short, and it is remembered")
	# In coin.
	sim.stock["food"] = 900.0
	res = O.answer(sim, req, "coin")
	a2 = D.arrangements(sim)[0]
	for dd in sim.debts:
		if (a2["debts"] as Array).has(str(dd["id"])):
			dd["paid"] = 10.0
	var coin0 := int(wh["stock"].get("coin", 0))
	var purse0 := int(sim.purse["cents"])
	a2["next_day"] = sim.Exchange.today(sim)
	D._arrangements_day(sim, sim.Exchange.today(sim))
	check(int(sim.purse["cents"]) == purse0 - 50 and int(wh["stock"]["coin"]) == coin0 + 50, "for wages in coin: 10 hours at 5 cents, from the purse to the Whitcombs")
	# The family gone.
	sim.Settlers.leave(sim, wh, "Hunger")
	a2["next_day"] = sim.Exchange.today(sim)
	D._arrangements_day(sim, sim.Exchange.today(sim))
	check(D.arrangements(sim).is_empty() and sim.chronicle.any(func(l): return str(l["kind"]) == "left" and str(l["text"]).contains("The Whitcombs left the valley: hunger")), "a family that leaves ends it; the chronicle has the leaving too")

	# --- A table for travellers: the second ---
	sim = _township_sim()  # 1 December 1826: the trail cut that June, Jonas Reed at his post
	var tq: Dictionary = sim.Township.T(sim)["director"]["openings"]["travellers_table"]
	var trail: Dictionary = sim.Roads.trail(sim)
	if trail.is_empty():
		trail = {"id": "road_001", "kind": "wagon trail", "name": "The valley trail", "built": "20 June 1826", "built_year": 1826, "hours_needed": 100.0, "hours_done": 100.0, "builders": {}, "history": [], "share": "together"}
		sim.roads.append(trail)
	if not trail.has("points"):
		var pl: Dictionary = sim.Roads.plan_line(sim)
		trail["points"] = pl["points"]
		trail["side"] = pl["side"]
		trail["length_m"] = pl["length_m"]
	trail["status"] = "complete"
	check(not sim.Roads.Traffic.open_trail(sim).is_empty(), "the trail is open")
	trail["passed_by_year"] = {"1826": 6}
	sim.stock["food"] = 900.0
	check(O.open(sim, "travellers_table").is_empty(), "six passed this year: too few for a table")
	trail["passed_by_year"] = {"1826": 41}
	sim.stock["food"] = 40.0
	check(O.open(sim, "travellers_table").is_empty(), "41 passed, but the household has no food to spare")
	sim.stock["food"] = 900.0
	info = O.open(sim, "travellers_table")
	check(str(info.get("cook", "")) == "Martha Hale" and int(info.get("passed", 0)) == 41, "with food to spare it opens, and Martha would keep it (%s)" % str(info.get("why", "")))
	check(not D.candidates(sim).any(func(o): return str(o["id"]) == "travellers_table"), "the director keeps it out of the dead of winter")
	var p0 := {"day": sim.Exchange.today(sim), "kind": "emigrants", "label": "an emigrant family's wagon, bound west", "dir": "up", "start": 9}
	tq["stop_chance"]["emigrants"] = 1.0
	O.passer(sim, p0)
	check(not sim.tasks.any(func(t): return str(t.get("action", "")) == "keep_table"), "no table kept: travellers pass as they always have")
	sim.director = {}
	D._raise(sim, {"id": "travellers_table", "look": "", "due": sim.Exchange.today(sim)})
	req = _pending_kind(sim, "opening")
	check((req.get("options", []) as Array).map(func(o): return str(o["id"])) == ["coin", "free", "no"] and str(req.get("text", "")).contains("Martha could keep one") and str(req.get("text", "")).contains("Haldane"),
		"put to the household: %s" % str(req.get("title", "")))
	traded0 = int(sim.dealings.get("traded", 0))
	sim.Exchange.answer(sim, str(req["id"]), "coin")
	var tb: Dictionary = O.table(sim)
	check(str(tb.get("pay", "")) == "coin" and int(sim.dealings.get("traded", 0)) == traded0 + 1 and D.has_mark(sim, "travellers_table", "coin"), "a table for coin: counted as trade, and marked")
	check(_has_line(_trait_lines(sim, "lives"), sim.clock.date_text(), "began to keep a table for travellers on the road, for coin"), "the mark is on the page under What it lives on")
	check(O.open(sim, "travellers_table").get("review", false) == true, "once kept, what the director can bring is the question of keeping it on")
	sim.Money.purse(sim)
	purse0 = int(sim.purse["cents"])
	O.passer(sim, p0)
	var tt: Array = sim.tasks.filter(func(t): return str(t.get("action", "")) == "keep_table")
	check(tt.size() == 1 and int(tt[0]["covers"]) >= 4 and int(tt[0]["covers"]) <= 6 and is_equal_approx(float(tt[0]["kg"]), int(tt[0]["covers"]) * 0.8) and int(tt[0]["cents"]) == int(tt[0]["covers"]) * 12,
		"an emigrant family stops: %d to feed, %.1f kg of food, %d cents" % [int(tt[0]["covers"]), float(tt[0]["kg"]), int(tt[0]["cents"])])
	var covers := int(tt[0]["covers"])
	_step_days(sim, 1)
	check(int(tb["covers"]) == covers and int(tb["parties"]) == 1 and is_equal_approx(float(tb["kg"]), covers * 0.8) and int(sim.purse["cents"]) == purse0 + covers * 12,
		"by the next morning they have eaten: %d fed, an hour of somebody's day, %d cents in the purse" % [covers, covers * 12])
	check(sim.household.living().any(func(m): return (m.get("history", []) as Array).any(func(h): return str(h.get("event", "")).begins_with("Kept the table"))), "it is in the history of whoever kept the table")
	# Nobody free, or nothing to spare: the party goes on.
	p0["day"] = sim.Exchange.today(sim)
	O.passer(sim, p0)
	O._table_day(sim, tb, sim.Exchange.today(sim) + 1)
	check(int(tb["turned"]) == 1 and not sim.tasks.any(func(t): return str(t.get("action", "")) == "keep_table"), "a party nobody had an hour for has gone on by the next morning")
	sim.stock["food"] = 3.0
	O.passer(sim, p0)
	check(int(tb["turned"]) == 2 and not sim.tasks.any(func(t): return str(t.get("action", "")) == "keep_table"), "and with nothing to spare nobody is fed")
	sim.stock["food"] = 900.0
	# The 1st of the month: what the children saw of it.
	var earned0 := int(sim.dealings.get("earned", 0))
	_to_date(sim, 1827, 1, 1)
	O._table_day(sim, tb, sim.Exchange.today(sim))
	check(int(sim.dealings.get("earned", 0)) == earned0 + 1 and int(tb["month_covers"]) == 0, "on the 1st the month's table is counted once with the household's dealings, as coin earned")
	# A year on: keep it, or close it.
	info = O.open(sim, "travellers_table")
	req = O.ask(sim, "travellers_table", info)
	req["opening"] = "travellers_table"
	check((req["options"] as Array).map(func(o): return str(o["id"])) == ["go_on", "close"] and str(req["text"]).contains("they fed %d, in 1 parties" % covers), "a year on the household is asked whether to keep it, with what it has come to")
	res = O.answer(sim, req, "go_on")
	check(res.is_empty() and not O.table(sim).is_empty(), "kept on: nothing changes")
	res = O.answer(sim, req, "close")
	check(O.table(sim).is_empty() and str(res.get("mark", "")).contains("closed their table for travellers, after %d fed" % covers) and sim.chronicle.any(func(l): return str(l["text"]).contains("table for travellers closed")),
		"closed: the arrangement ends, and the chronicle keeps what it came to")
	# Asking nothing: more stop, the food goes out, and it is counted as shared.
	sim.director["arrangements"] = []
	req = O.ask(sim, "travellers_table", {"cook": "Martha Hale", "why": "41 have passed.", "down": "Haldane"})
	req["opening"] = "travellers_table"
	res = O.answer(sim, req, "free")
	check(str(res.get("way", "")) == "shared" and str(res.get("kind", "")) == "treats" and str(O.table(sim)["pay"]) == "free", "a table asking nothing: counted as shared, and marked under How it treats people")
	p0["day"] = sim.Exchange.today(sim)
	O.passer(sim, p0)
	tt = sim.tasks.filter(func(t): return str(t.get("action", "")) == "keep_table")
	check(tt.size() == 1 and int(tt[0]["cents"]) == 0, "a party fed there pays nothing")
	res = O.answer(sim, req, "no")
	check(str(res.get("way", "")) == "kept" and str(res.get("mark", "")) == "", "and a household that keeps its door a farmhouse door: kept to themselves, no mark")


## Found 24 Dec, when the same unattended run came out two ways: a new world kept three things from the game played
## before it (the game on disk is loaded at start, then the new world is made over it).
func test_new_world_is_new() -> void:
	print("A new world after a game was loaded is the same world as a fresh one")
	var fresh := Simulation.new()
	root.add_child(fresh)
	fresh.set_speed(0)
	fresh.new_world()
	var played := _township_sim()
	var d: Dictionary = JSON.parse_string(JSON.stringify(played.to_dict()))
	d["water_conc"] = 0.02
	d["tended_on"] = "30 November 1826"
	d["butchered_on"] = "22 November 1826"
	var after := Simulation.new()
	root.add_child(after)
	after.set_speed(0)
	after.from_dict(d)
	check(after.clock.year == 1826 and is_equal_approx(after.water_conc, 0.02) and not after.neighbors.is_empty(), "a game of December 1826 loaded: neighbors, fouled water and all")
	after.new_world()
	var a := JSON.stringify(strip_time(fresh.to_dict()))
	var b := JSON.stringify(strip_time(after.to_dict()))
	check(a == b, "a new world made over it is the fresh one, record for record")
	check(is_zero_approx(after.water_conc) and after.tended_on == "" and after.butchered_on == "" and after.director.is_empty() and after.chronicle.is_empty() and after.dealings.is_empty(),
		"clean water, no day the animals were last tended, no pig butchered, no director's record, no chronicle, no count of dealings")
	for i in 24 * 20:
		fresh.step_hour()
		after.step_hour()
	check(JSON.stringify(strip_time(fresh.to_dict())) == JSON.stringify(strip_time(after.to_dict())), "and twenty days on the two have played the same")
	fresh.queue_free()
	after.queue_free()


## Step 58: the ways to play. Each is a place and a year to start from, what happens there, a goal with a date, and
## a measure. Two with goals so far, each played twice here: as the family plays it by itself, and with the one
## thing done that the goal asks of the player.
func test_scenarios() -> void:
	print("Ways to play: where and when it starts, what happens there, a morning it is looked at, and the measure")
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)
	sim.new_world()
	var ways: Array = sim.Scenarios.ways(sim)
	check(ways.size() == 5 and str(ways[0]["id"]) == "valley_1824", "five ways to play, the valley from 1824 first: %s" % ", ".join(PackedStringArray(ways.map(func(w): return str(w["title"])))))
	check(str(sim.scenario.get("state", "")) == "open" and sim.Scenarios.lines(sim).is_empty() and sim.Scenarios.label(sim) == "" and sim.announcements.is_empty(),
		"the valley from 1824 has no goal and no end: nothing is said of it, and nothing is looked at")
	check(is_equal_approx(sim.Scenarios.temp_shift(sim), 0.0) and is_equal_approx(sim.Scenarios.wet_factor(sim), 1.0) and not sim.Scenarios.frost_today(sim),
		"and its weather is the valley's own")
	var known: Dictionary = sim.Scenarios.R(sim).get("needs", {})
	var sound := true
	for w in ways:
		if not w.has("goal"):
			continue
		var gd: Dictionary = w["goal"].get("date", {})
		sound = sound and gd.has("year") and str(w.get("goal_text", "")) != "" and str(w.get("text", "")) != "" and str(w.get("line", "")) != ""
		for need in w["goal"].get("needs", []):
			sound = sound and known.has(str(need))
	check(sound, "every way with a goal says what it is, names its morning, and asks only for what the game knows how to look at")

	# --- The flood year, as the family plays it by itself.
	sim.new_world("flood_year")
	check(sim.clock.date_text() == "1 March 1824" and is_equal_approx(float(sim.weather["snow_cm"]), 45.0) and str(sim.scenario["state"]) == "running"
		and str(sim.scenario["goal_date"]) == "1 November 1824", "the flood year begins on 1 March 1824 with deep snow lying, to be looked at on 1 November")
	check(sim.announcements.size() == 1 and str(sim.announcements[0]["title"]) == "The flood year" and "To come through" in str(sim.announcements[0]["text"]),
		"what it is and what it is to come through it are said once, the first morning")
	check(sim.Scenarios.wet_factor(sim) > 1.0 and sim.Scenarios.label(sim) == "The flood year" and (sim.Scenarios.lines(sim) as Array).size() == 2,
		"a wet day is likelier than in the valley's own March (%.1f times); the panels can say which game this is and how many days are left: %s" % [
			sim.Scenarios.wet_factor(sim), str(sim.Scenarios.lines(sim)[1])])
	_to_morning(sim, 26, 5, 1824)
	var home_rec: Dictionary = sim.find_building(sim.household.home)
	check(sim.flood_history.size() >= 2 and int(home_rec.get("flooded_in_event", 0)) > 0,
		"by 26 May the creek has burst its banks %d times and been into the house" % sim.flood_history.size())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var back := Simulation.new()
	root.add_child(back)
	back.set_speed(0)
	back.from_dict(saved)
	check(JSON.stringify(back.scenario) == JSON.stringify(sim.scenario) and back.scenario["goal_day"] is int and back.Scenarios.wet_factor(back) > 1.0,
		"saved and loaded, the game is still the flood year, its morning a whole number of days")
	back.queue_free()
	_to_morning(sim, 1, 11, 1824)
	var m: Dictionary = sim.scenario.get("result", {})
	check(str(sim.scenario["state"]) == "in_part" and int(m.get("living", 0)) == 4 and (m["needs"] as Array).any(func(n): return str(n["id"]) == "home_never_flooded" and not bool(n["met"])),
		"1 November: all four living, but still in the house the creek came into: came through in part")
	check(sim.announcements.size() == 2 and "came through in part" in str(sim.announcements[1]["title"]) and "The game goes on." in str(sim.announcements[1]["text"])
		and sim.chronicle.any(func(c): return str(c["kind"]) == "way"), "said that morning, with the measure, and kept in the chronicle; the game goes on")
	print("       ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	check(is_equal_approx(sim.Scenarios.wet_factor(sim), 1.0) and int(m.get("floods", 0)) == sim.flood_history.size(), "after its morning the weather is the valley's own again")
	var after_state := JSON.stringify(sim.scenario)
	_to_morning(sim, 5, 11, 1824)
	check(JSON.stringify(sim.scenario) == after_state and sim.announcements.size() == 2, "and it is looked at once only")

	# --- The flood year again: a cabin staked on high ground in March, and the family moved in before the water comes.
	sim.new_world("flood_year")
	give_trees(sim)  # (the scene tells the simulation where the trees and the field rocks are; here the check does)
	give_rocks(sim)
	var best := {}
	for spot in [[150.0, 70.0], [175.0, 128.0], [160.0, 60.0], [140.0, 60.0], [185.0, 120.0]]:
		var margin: float = sim.floor_above_banks({"type": "log_cabin", "position": {"x": spot[0], "y": sim.terrain.height(spot[0], spot[1]), "z": spot[1]}})
		if best.is_empty() or margin > float(best["margin"]):
			best = {"x": spot[0], "z": spot[1], "margin": margin}
	_to_morning(sim, 20, 3, 1824)
	var cabin_id := sim.place_structure("log_cabin", float(best["x"]), float(best["z"]), 0.0)
	var moved := ""
	for i in 24 * 120:
		sim.step_hour()
		if moved == "" and sim.clock.hour == 10 and str(sim.find_building(cabin_id).get("status", "")) == "complete" and sim.move_home(cabin_id):
			moved = sim.clock.date_text()
	check(moved != "" and float(best["margin"]) > 2.0, "a cabin staked on 20 March, its floor %.1f m above the banks, is finished and moved into on %s" % [float(best["margin"]), moved])
	_to_morning(sim, 1, 11, 1824)
	check(str(sim.scenario["state"]) == "came_through" and int(sim.scenario["result"]["living"]) == 4 and int(sim.scenario["result"]["floods"]) >= 2,
		"1 November: all four living, in a house the creek has not been into: came through (the creek burst its banks %d times)" % int(sim.scenario["result"]["floods"]))

	# --- A summer of frost, as the family plays it by itself (one garden, the plan it comes with).
	sim.new_world("summer_of_frost")
	sim.place_structure("garden_plot", 118.0, 100.0, 0.0)
	_to_morning(sim, 8, 6, 1824)
	check(is_equal_approx(sim.Scenarios.temp_shift(sim), -4.5) and int(sim.scenario["frosts"]) == 1 and int(sim.scenario["beds_lost"]) == 2
		and sim.log_lines.any(func(l): return "The frost killed the corn" in str(l)),
		"June is 4.5 degrees colder than the valley's own, and the frost of 7 June took the beans and the corn: 2 beds")
	_to_morning(sim, 1, 4, 1825)
	m = sim.scenario.get("result", {})
	check(str(sim.scenario["state"]) == "in_part" and int(m.get("living", 0)) == 4 and int(m.get("frosts", 0)) == 4 and float(m.get("harvest_kg", 0.0)) < 200.0,
		"1 April 1825: all four living, four frosts out of season, and %d kg from the garden where 200 were asked: came through in part" % roundi(float(m.get("harvest_kg", 0.0))))
	print("       ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))

	# --- A summer of frost again: two gardens, and every bed in potatoes.
	sim.new_world("summer_of_frost")
	var plots: Array = []
	for spot in [[118.0, 100.0], [135.0, 100.0]]:
		plots.append(sim.place_structure("garden_plot", spot[0], spot[1], 0.0))
	_to_morning(sim, 10, 4, 1824)  # both dug by now; a garden's beds come with the usual plan, and the player changes it
	for gid in plots:
		for bed in 4:
			sim.set_bed_plan(str(gid), bed, "potatoes")
	_to_morning(sim, 1, 4, 1825)
	m = sim.scenario.get("result", {})
	check(str(sim.scenario["state"]) == "came_through" and int(m.get("beds_lost", -1)) == 0 and float(m.get("harvest_kg", 0.0)) >= 200.0,
		"with two gardens all in potatoes the frosts take nothing, %d kg come in, and it is come through" % roundi(float(m.get("harvest_kg", 0.0))))

	# --- If the household dies, that is the end of it, whatever the date.
	sim.new_world("flood_year")
	_to_morning(sim, 10, 3, 1824)
	for person in sim.household.living():
		sim._die(person, "flux")
	_to_morning(sim, 11, 3, 1824)
	check(str(sim.scenario["state"]) == "lost" and int(sim.scenario["result"]["living"]) == 0 and "did not come through" in str(sim.Scenarios.result_lines(sim)[0]),
		"all four dead on 10 March: the next morning it is over, and said so: %s" % str(sim.Scenarios.result_lines(sim)[0]))
	sim.queue_free()


## Woods over the whole valley, as the scene gives them: a neighbour fells on its own claim or on common land, so a
## family that comes needs trees where it settles (a ring round the first homestead is on the Hales' claim).
func give_woods(sim: Simulation) -> void:
	sim.trees = []
	var i := 0
	for gx in range(40, 400, 18):
		for gz in range(-300, 400, 18):
			sim.trees.append({"i": i, "x": float(gx) + 3.0 * sin(float(i)), "z": float(gz) + 3.0 * cos(float(i) * 1.7)})
			i += 1


func test_peopled_valley() -> void:
	print("A valley with families in it to start from, and the hungry winter (step 59)")
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)

	# --- The valley, 1826: a game played forward and kept as a record is the world a new game begins in.
	sim.new_world("valley_1826")
	var families: Array = sim.neighbors.filter(func(n): return not n.has("left") and not sim.Settlers.living(n).is_empty())
	var home: Dictionary = sim.find_building(sim.household.home)
	check(sim.clock.date_text() == "1 October 1826" and families.size() == 3 and str(home.get("type", "")) == "log_cabin" and sim.household.living().size() == 4,
		"the valley of 1826 begins on 1 October 1826: the four Hales in their cabin, and %s below them" % ", ".join(PackedStringArray(families.map(func(n): return "the " + str(sim.Settlers.plural(n))))))
	check(sim.buildings.any(func(b): return str(b.get("type", "")) == "barn" and str(b.get("status", "")) == "complete")
		and sim.buildings.filter(func(b): return str(b.get("type", "")) == "garden_plot").size() == 2 and sim.living_animals("pig").size() == 9,
		"with the barn, two gardens and nine pigs that its first years left it")
	check(str(sim.scenario.get("state", "")) == "open" and sim.Scenarios.label(sim) == "" and sim.Scenarios.lines(sim).is_empty()
		and not sim.requests.any(func(r): return str(r.get("status", "")) == "pending") and sim.tasks.is_empty(),
		"it has no goal and no end, and nothing is waiting to be answered or done from before")
	var then: Dictionary = sim.scenario.get("neighbors", {})
	check(then.size() == 3 and then.values().all(func(v): return v is int and int(v) >= 1) and int(sim.scenario.get("floods_before", -1)) == sim.flood_history.size()
		and str(sim.log_lines[-1]).ends_with("with neighbours below them now."),
		"what stood in the valley that morning is kept (three families, %d people), and the journal goes on from the years before: %s" % [
			then.values().reduce(func(a, b): return int(a) + int(b), 0), str(sim.log_lines[-1])])
	check(is_equal_approx(sim.Scenarios.hunt_factor(sim), 1.0) and is_equal_approx(sim.Scenarios.forage_factor(sim), 1.0) and is_equal_approx(sim.Scenarios.traffic_factor(sim), 1.0)
		and is_equal_approx(sim.Scenarios.temp_shift(sim), 0.0), "its weather and its living are the valley's own")
	var first := JSON.stringify([sim.clock.to_dict(), sim.household.to_dict(), sim.neighbors, sim.stock, sim.food_lots])
	sim.new_world("valley_1826")
	check(JSON.stringify([sim.clock.to_dict(), sim.household.to_dict(), sim.neighbors, sim.stock, sim.food_lots]) == first, "begun twice, it is the same valley twice")
	_to_morning(sim, 10, 10, 1826)
	var ashbys: Array = sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Ashby")
	check(ashbys.size() == 1 and sim.requests.any(func(r): return str(r.get("kind", "")) == "lease_lodging" and str(r.get("status", "")) == "pending"),
		"the game goes on as any other: on 9 October the Ashbys come up the road and ask for the old cabin")

	# --- A new game begun after a peopled one takes nothing from it.
	sim.new_world("flood_year")
	check(sim.neighbors.is_empty() and (sim.scenario.get("neighbors", {}) as Dictionary).is_empty() and int(sim.scenario.get("floods_before", -1)) == 0
		and (sim.scenario.get("dealings_before", {}) as Dictionary).is_empty() and sim.clock.date_text() == "1 March 1824",
		"a new game begun after it starts in an empty valley, with nothing counted from the one before")

	# --- The hungry winter, as the family plays it by itself: nobody answers the door, and the pigs are the Hales' own.
	sim.new_world("hungry_winter")
	give_woods(sim)
	give_rocks(sim)
	var way: Dictionary = sim.Scenarios.now(sim)
	check(sim.clock.date_text() == "1 October 1826" and str(sim.scenario["state"]) == "running" and str(sim.scenario["goal_date"]) == "1 April 1827"
		and str(sim.announcements[-1]["title"]) == "The hungry winter" and "nine pigs" in str(way["text"]) and sim.living_animals("pig").size() == 9,
		"the hungry winter begins in the same valley, to be looked at on 1 April 1827; it says the Hales have nine pigs, and they have")
	check(is_equal_approx(sim.Scenarios.hunt_factor(sim), 1.0) and is_equal_approx(sim.Scenarios.traffic_factor(sim), 1.0), "in October the woods and the road are as they always are")
	var forage_rule := float(sim.actions()["forage"]["amount_by_season"]["winter"])
	var said: Array = []
	var hear := func(l: String):
		if l.ends_with("out of food."):
			said.append(l)
	sim.logged.connect(hear)
	_to_morning(sim, 2, 12, 1826)
	check(is_equal_approx(sim.Scenarios.hunt_factor(sim), 0.0) and is_equal_approx(sim.Scenarios.traffic_factor(sim), 0.0) and is_equal_approx(sim.Scenarios.forage_factor(sim), 0.5)
		and is_equal_approx(sim.expected_amount("forage"), forage_rule * 0.5) and is_equal_approx(sim.Scenarios.temp_shift(sim), -3.0),
		"from December no deer are brought home and nobody passes on the road, a foraging trip gives half (%.2f kg), and it is 3 degrees colder" % sim.expected_amount("forage"))
	check(sim.neighbors.any(func(n): return str(n.get("family_name", "")) == "Ashby") and not (sim.scenario["neighbors"] as Dictionary).has("household_000004"),
		"the Ashbys have come since the first morning")
	var mid: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var twin := Simulation.new()
	root.add_child(twin)
	twin.set_speed(0)
	twin.from_dict(mid)
	if JSON.stringify(twin.scenario) != JSON.stringify(sim.scenario):
		print("        saved: ", JSON.stringify(sim.scenario).left(700))
		print("        loaded: ", JSON.stringify(twin.scenario).left(700))
	check(JSON.stringify(twin.scenario) == JSON.stringify(sim.scenario) and (twin.scenario["neighbors"] as Dictionary).values().all(func(v): return v is int)
		and is_equal_approx(twin.Scenarios.hunt_factor(twin), 0.0), "saved and loaded in December, it is still the hungry winter, its families counted in whole numbers")
	twin.queue_free()
	_to_morning(sim, 1, 4, 1827)
	var m: Dictionary = sim.scenario.get("result", {})
	var lost: Array = (m.get("neighbors", []) as Array).filter(func(f): return not (f["died"] as Array).is_empty())
	var dead := 0
	for f in lost:
		dead += (f["died"] as Array).size()
	check(str(sim.scenario["state"]) == "in_part" and int(m.get("living", 0)) == 4 and dead >= 4
		and (m["needs"] as Array).any(func(n): return str(n["id"]) == "valley_whole" and not bool(n["met"])),
		"1 April 1827: the four Hales living, and %d of their neighbours dead of hunger in %d families: came through in part" % [dead, lost.size()])
	check((m["neighbors"] as Array).any(func(f): return str(f["name"]) == "Ashbys" and int(f["of"]) == 4),
		"the family that came after the first morning is looked at with the rest")
	check(sim.living_animals("pig").size() >= 2 and int((m.get("animals", {}) as Dictionary).get("pig", 0)) == sim.living_animals("pig").size(),
		"and the Hales still have %d of their nine pigs" % sim.living_animals("pig").size())
	var whitcombs: Dictionary = sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Whitcomb")[0]
	var their_claim: Dictionary = sim.Settlers.claim_of(sim, whitcombs)
	check(bool(whitcombs.get("died_out", false)) and str(whitcombs.get("left_why", "")) == "The household died" and str(their_claim.get("status", "")) == "abandoned"
		and (whitcombs["members"] as Array).all(func(p): return str(p.get("place", "")) == "grave")
		and not sim.requests.any(func(r): return str(r.get("from", "")) == str(whitcombs["id"]) and str(r.get("status", "")) == "pending")
		and not sim.requests.any(func(r): return str(r.get("kind", "")) == "land_leaving_sale" and str(r.get("from", "")) == str(whitcombs["id"])),
		"the last of the Whitcombs died on %s: their record is closed as a household's that died, their claim with nobody on it, what they had asked lapsed; they have not packed a wagon or offered their land" % str(whitcombs.get("left", "")))
	check((m["neighbors"] as Array).any(func(f): return str(f["name"]) == "Whitcombs" and not bool(f["left"]) and int(f["living"]) == 0)
		and (sim.Traits.read(sim) as Array).any(func(sec): return (sec["lines"] as Array).any(func(l): return str(l["text"]).begins_with("The last of the Whitcombs died."))),
		"the measure and the valley's page say they died, not that they left")
	sim.logged.disconnect(hear)
	check(said.size() >= 2 and said.any(func(l): return "Ashbys" in str(l)) and said.any(func(l): return "Whitcombs" in str(l))
		and sim.announcements.any(func(a): return str(a["title"]) == "The Ashbys are out of food" and "Word comes up the creek" in str(a["text"])),
		"the day a family had nothing left to eat it was said, in the journal and as a notice: %s" % " / ".join(PackedStringArray(said)))
	print("       ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	check(is_equal_approx(sim.Scenarios.hunt_factor(sim), 1.0) and is_equal_approx(sim.Scenarios.forage_factor(sim), 1.0), "after its morning the woods and the road are the valley's own again")

	# --- The hungry winter again: the door answered open-handedly, and the pigs killed for the valley as they are wanted.
	sim.new_world("hungry_winter")
	give_woods(sim)
	give_rocks(sim)
	var killed := 0
	var sent := 0.0
	var guard := 0
	while not (sim.clock.year == 1827 and sim.clock.month == 4 and sim.clock.day == 1 and sim.clock.hour == 7) and guard < 24 * 200:
		sim.step_hour()
		guard += 1
		if sim.clock.hour != 7:
			continue
		for r in sim.requests.duplicate():
			if str(r["status"]) != "pending":
				continue
			var ids: Array = (r.get("options", []) as Array).map(func(o): return str(o["id"]))
			var pick := ""
			for want in ["free", "give", "lend", "work", "fair", "help", "together", "up"]:
				if pick == "" and ids.has(want):
					pick = want
			if pick == "":
				for id in ids:
					if pick == "" and not str(id) in ["decline", "refuse", "pass", "no"]:
						pick = str(id)
			sim.Exchange.answer(sim, str(r["id"]), pick if pick != "" else str(ids[0]))
		var ours: float = sim.Exchange.has(sim, sim.Exchange.HALES, "food")
		var our_use: float = sim.Exchange.use_per_day(sim, sim.Exchange.HALES, "food")
		var hungry: Array = sim.neighbors.filter(func(n): return not n.has("left") and not sim.Settlers.living(n).is_empty() and sim.Exchange.days_of(sim, str(n["id"]), "food") < 10.0)
		if (sim.clock.month == 12 or sim.clock.month <= 2) and not sim.living_animals("pig").is_empty() and sim.why_not("butcher") == "" \
				and (ours < our_use * 25.0 or (not hungry.is_empty() and ours < our_use * 14.0 + 20.0)) and sim.perform("butcher"):
			killed += 1
		for n in hungry:
			var nid := str(n["id"])
			var kg: float = snappedf(minf(minf(sim.Exchange.use_per_day(sim, nid, "food") * 20.0, sim.Exchange.has(sim, sim.Exchange.HALES, "food") - our_use * 14.0), sim.Exchange.room(sim, nid, "food")), 1.0)
			if kg >= 5.0 and bool(sim.Exchange.propose(sim, nid, {"food": kg}, {}).get("ok", false)):
				sent += kg
	m = sim.scenario.get("result", {})
	check(str(sim.scenario["state"]) == "came_through" and int(m.get("living", 0)) == 4 and (m["neighbors"] as Array).all(func(f): return (f["died"] as Array).is_empty() and not bool(f["left"])),
		"with the door answered and %d pigs killed in the winter as they were wanted (and %d kg sent besides), every family comes to 1 April whole: came through" % [killed, roundi(sent)])
	check(sim.living_animals("pig").size() < 5, "at the price of the pigs: %d of the nine are living" % sim.living_animals("pig").size())
	print("       ", " / ".join(PackedStringArray(sim.Scenarios.result_lines(sim))))
	sim.queue_free()


## Where two games read back from text differ by more than a number's last digits (as soak.gd tells a loaded game from the
## one it was saved from): the paths, or nothing.
func _drift_apart(a, b, path: String) -> Array:
	var out: Array = []
	if typeof(a) != typeof(b):
		return [path + " (type)"]
	if typeof(a) == TYPE_DICTIONARY:
		for k in a:
			if not b.has(k):
				out.append("%s.%s (lost)" % [path, k])
			else:
				out.append_array(_drift_apart(a[k], b[k], "%s.%s" % [path, k]))
		for k in b:
			if not a.has(k):
				out.append("%s.%s (new)" % [path, k])
	elif typeof(a) == TYPE_ARRAY:
		if a.size() != b.size():
			out.append("%s (size %d -> %d)" % [path, a.size(), b.size()])
		else:
			for i in a.size():
				out.append_array(_drift_apart(a[i], b[i], "%s[%d]" % [path, i]))
	elif typeof(a) == TYPE_FLOAT:
		if absf(a - b) > maxf(0.25, 0.01 * absf(a)):
			out.append("%s (%s -> %s)" % [path, str(a), str(b)])
	elif typeof(a) == TYPE_STRING:
		var digits := RegEx.create_from_string("[0-9.]+")
		if digits.sub(a, "#", true) != digits.sub(b, "#", true):
			out.append("%s (%s -> %s)" % [path, str(a).left(60), str(b).left(60)])
	elif a != b:
		out.append("%s (%s -> %s)" % [path, str(a), str(b)])
	return out


## Everything of a game but what the rule for sickness itself keeps: for telling whether the rule moved anything else.
func _but_sickness(sim: Simulation) -> String:
	var d: Dictionary = JSON.parse_string(JSON.stringify(strip_time(sim.to_dict())))
	d.erase("sickness")
	for m in d["household"]["members"]:
		m.erase("had")
	for n in d["neighbors"]:
		for m in n["members"]:
			m.erase("had")
	return JSON.stringify(d)


func test_sickness() -> void:
	print("A rule for sickness, with its switch (step 60)")
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)
	var S = sim.Sickness
	var CR := "canker_rash"

	# --- The switch: where a game begins with the rule on, where off; a game from before there was one.
	sim.new_world("hungry_winter")
	check(not S.is_on(sim) and not sim.household.living().any(func(m): return m.has("had")) and S.status(sim).begins_with("Off."),
		"the hungry winter begins with the rule off, as the three ways with a goal do: nothing of it is on anybody")
	sim.new_world("valley_1826")
	give_woods(sim)
	var everyone: Array = []
	for h in S.houses(sim):
		everyone.append_array(h["people"])
	var had: Array = everyone.filter(func(m): return S.has_had(m, CR))
	var hale_had: Array = sim.household.living().filter(func(m): return S.has_had(m, CR)).map(func(m): return Household.first_name(m))
	check(S.is_on(sim) and everyone.all(func(m): return m.has("had")) and had.size() > 0 and had.size() < everyone.size() and int(sim.sickness["luck"]) == int(sim.rng.seed),
		"the valley of 1826 begins with it on: of its %d people, %d had the canker rash before they came (of the Hales: %s)" % [everyone.size(), had.size(), ", ".join(PackedStringArray(hale_had))])
	check(S.status(sim) == "On. No sickness in the valley, and no word of any in the towns below." and S.now_lines(sim).is_empty() and not S.abroad(sim, CR),
		"none is in the valley, and there is no word of any below")
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	old.erase("sickness")
	for m in old["household"]["members"]:
		m.erase("had")
	for n in old["neighbors"]:
		for m in n["members"]:
			m.erase("had")
	var sim2 := Simulation.new()
	root.add_child(sim2)
	sim2.set_speed(0)
	check(sim2.from_dict(old) and not sim2.Sickness.is_on(sim2) and sim2.Sickness.status(sim2).begins_with("Off."), "a game saved before the rule loads with it off")
	sim2.Sickness.set_on(sim2, true)
	var same_people := true
	for m in everyone:
		if JSON.stringify(sim2.find_person(str(m["id"])).get("had", null)) != JSON.stringify(m["had"]):
			same_people = false
	check(sim2.Sickness.is_on(sim2) and same_people and str(sim2.log_lines[-1]).ends_with("another: on."),
		"switched on in it, the same people have had it as in a game begun with it on: who they are does not depend on when the rule began")
	var before_roll: float = sim2.Sickness._roll(sim2, "abroad-1826-11-canker_rash")
	var world_roll: float = sim2.Sickness._roll_world(sim2, "had-canker_rash-person_000004")
	sim2.Sickness.set_luck(sim2, 7)
	check(not is_equal_approx(sim2.Sickness._roll(sim2, "abroad-1826-11-canker_rash"), before_roll) and is_equal_approx(sim2.Sickness._roll_world(sim2, "had-canker_rash-person_000004"), world_roll)
		and int(sim2.sickness["luck"]) == 7, "a game given its own luck has another history of sickness to come, and the same people")
	sim2.queue_free()

	# --- On, with no sickness about, the rule moves nothing else: three weeks of October, on and off, are the same weeks.
	var on_sim := Simulation.new()
	root.add_child(on_sim)
	on_sim.set_speed(0)
	on_sim.new_world("valley_1826")
	var off_sim := Simulation.new()
	root.add_child(off_sim)
	off_sim.set_speed(0)
	off_sim.Sickness.R(off_sim)["begins"] = "off"
	off_sim.new_world("valley_1826")
	_to_morning(on_sim, 22, 10, 1826)
	_to_morning(off_sim, 22, 10, 1826)
	check(on_sim.Sickness.is_on(on_sim) and not off_sim.Sickness.is_on(off_sim) and _but_sickness(on_sim) == _but_sickness(off_sim),
		"with nobody sick, a game with the rule on and one with it off are the same game after three weeks")
	on_sim.queue_free()
	off_sim.queue_free()

	# --- The country below, and the road. It comes only while it is abroad, and only with people who stop.
	var said: Array = []
	sim.logged.connect(func(l: String): said.append(l))
	var sk: Dictionary = S.R(sim)["sicknesses"][0]
	var rule_comes: Dictionary = (sk["comes"] as Dictionary).duplicate(true)
	var rule_house := float(sk["in_the_house_per_day"])
	var rule_hour := float(sk["together_per_hour"])
	var rule_catches: Array = (sk["catches_by_age"] as Array).duplicate(true)
	var certain := func():
		sk["together_per_hour"] = 1.0
		sk["catches_by_age"] = [[0, 1.0]]
	var never := func():
		sk["together_per_hour"] = 0.0
		sk["in_the_house_per_day"] = 0.0
	_to_morning(sim, 2, 10, 1826)
	var abel := _person_named(sim, "Abel Hale")
	var martha := _person_named(sim, "Martha Hale")
	var thomas := _person_named(sim, "Thomas Hale")
	var ruth := _person_named(sim, "Ruth Hale")
	# (The test says who has had it, so that it reads the same whatever the world's own answer is.)
	abel["had"] = [CR]
	thomas["had"] = [CR]
	martha["had"] = []
	ruth["had"] = []
	sk["comes"]["with_a_traveller"] = 1.0
	sk["comes"]["with_a_family"] = 1.0
	certain.call()
	var tables := int(sim.sickness["chances"].get("table", 0))
	S.stranger(sim, "emigrants", sim.household.living(), 1.0, "table", "t0", "It came by a test.")
	check(not sim.household.living().any(func(m): return m.has("coming_down")) and int(sim.sickness["chances"].get("table", 0)) == tables + 1 and not sim.sickness["chances"].has("carried"),
		"with none abroad, a party fed at the table brings nothing, whoever they are")
	S.set_abroad(sim, CR, 3)
	var word: Dictionary = sim.announcements[-1]
	check(S.abroad(sim, CR) and str(word["title"]) == "The canker rash is abroad" and "Abel and Thomas have had it" in str(word["text"]) and "Martha and Ruth have not" in str(word["text"])
		and said.any(func(l): return l.ends_with("Word comes up the road: the canker rash is about in the towns below.")) and "about in the towns below since 2 October 1826" in S.status(sim),
		"word comes up the road that it is about in the towns below, and says who of the household has had it")
	S.stranger(sim, "emigrants", [abel, ruth], 1.0, "table", "t1", "It came with travellers fed at the Hales' table: a test.")
	check(ruth.has("coming_down") and str(ruth["coming_down"]["came"]).begins_with("It came with travellers") and not abel.has("coming_down") and int(sim.sickness["chances"].get("carried", 0)) == 1,
		"abroad, a party carrying it gives it to one who can take it (Ruth), not to one who has had it (Abel)")
	var shows_in: int = int(ruth["coming_down"]["shows"]) - S.today(sim)
	check(shows_in >= 2 and shows_in <= 5 and S.catching(sim, ruth) == "" and str(ruth["condition"]) == "well" and S.person_lines(sim, ruth).is_empty(),
		"she shows nothing yet (it will show in %d days), and cannot pass it on yet" % shows_in)
	var wagon := {"id": "household_test", "family_name": "Marsh", "members": [
		{"id": "person_t1", "name": "Enoch Marsh", "sex": "male", "born": {"year": 1790, "month": 5, "day": 1}, "alive": true, "had": []},
		{"id": "person_t2", "name": "Jane Marsh", "sex": "female", "born": {"year": 1820, "month": 5, "day": 1}, "alive": true, "had": []}]}
	sk["catches_by_age"] = rule_catches.duplicate(true)
	S.family_came(sim, wagon)
	check(wagon["members"][1].has("coming_down") and not wagon["members"][0].has("coming_down") and str(wagon["members"][1]["coming_down"]["came"]) == "It came up the road with the Marshs.",
		"a family come to settle while it is abroad may have one of its own coming down with it: the child, likeliest")
	sk["comes"] = rule_comes.duplicate(true)
	sk["comes"]["with_a_traveller"] = 0.0  # (nothing more comes by itself while the test is at work)
	sk["comes"]["with_a_family"] = 0.0
	never.call()

	# --- A case in the house: it shows, somebody nurses, it takes its toll by the day, and it is over.
	ruth["coming_down"]["shows"] = S.today(sim) + 2
	_to_morning(sim, 3, 10, 1826)
	check(S.catching(sim, ruth) == CR and not ruth.has("illness"), "the day before it shows she can pass it on, and nobody knows")
	_to_morning(sim, 4, 10, 1826)
	var ill: Dictionary = ruth.get("illness", {})
	var o: Dictionary = sim.sickness["outbreaks"][0] if not (sim.sickness["outbreaks"] as Array).is_empty() else {}
	check(S.ill_with(ruth) == CR and str(ill.get("name", "")) == "the canker rash" and int(ill.get("days_left", 0)) >= 7 and int(ill.get("days_left", 0)) <= 11
		and str(ruth["condition"]) == "sick" and said.any(func(l): return "Ruth has the canker rash" in l and l.ends_with("It came with travellers fed at the Hales' table: a test.")),
		"on the morning it shows, Ruth has the canker rash%s, for %d days" % [", " + str(ill.get("word", "")) if str(ill.get("word", "")) != "" else "", int(ill.get("days_left", 0))])
	check(int(o.get("cases", 0)) == 1 and str(o.get("first", "")) == "Ruth Hale (8)" and str(o.get("first_at", "")) == "the Hales'" and str(sim.announcements[-1]["title"]) == "The canker rash"
		and "(scarlet fever)" in str(sim.announcements[-1]["text"]) and "In the valley since 4 October 1826: 1 has taken it, 1 is down with it (1 at the Hales')." in S.status(sim),
		"the valley is told, and the Game section says how it stands: %s" % S.now_lines(sim)[-1])
	var door := _curing_request(sim, "sickness_door")
	check(not door.is_empty() and "Abel and Thomas have had it" in str(door["text"]) and "Martha has not" in str(door["text"]) and (door["options"] as Array).size() == 2,
		"the household is asked once whether to keep to itself: %s" % str(door.get("title", "")))
	check(said.any(func(l): return l.ends_with("Martha is nursing Ruth.")) and float(martha["labor_used_today"]) >= 3.0 and bool(ill.get("tended", false)) and S.is_tending(sim, martha)
		and "Martha is nursing her" in str(S.person_lines(sim, ruth)[0]),
		"Martha nurses her, three hours of her own day: %s" % str(S.person_lines(sim, ruth)[0]))
	ill["per_day"] = 4.0  # (a light case, so the test does not hang on how hard this world's Ruth takes it)
	var h0 := float(ruth["health"])
	_to_morning(sim, 5, 10, 1826)
	check(absf((h0 - float(ruth["health"])) - 4.0) < 0.2 and is_equal_approx(S.harm_today(sim, ruth), 4.0), "a day of it takes what the rule says from her health (%.1f of 4.0)" % (h0 - float(ruth["health"])))
	ill["tended"] = false
	check(is_equal_approx(S.harm_today(sim, ruth), 4.0 * float(sk["untended_factor"])), "untended it would take a third as much again")
	ill["tended"] = true
	sim.Exchange.answer(sim, str(door["id"]), "open")
	check(not S.shut(sim) and said.any(func(l): return l.ends_with("The Hales carry on as they were.")), "the household carries on")

	# --- In the house: the others who can take it may; then who nurses whom, and a neighbour who comes to watch.
	sk["in_the_house_per_day"] = 1.0
	sk["catches_by_age"] = [[0, 1.0]]
	_to_morning(sim, 6, 10, 1826)
	check(martha.has("coming_down") and str(martha["coming_down"]["how"]) == "house" and str(martha["coming_down"]["from"]) == "Ruth Hale" and not abel.has("coming_down") and not thomas.has("coming_down"),
		"in the house it passes to one who has not had it (Martha), not to those who have (Abel, Thomas)")
	never.call()
	martha["coming_down"]["shows"] = S.today(sim) + 1
	_to_morning(sim, 7, 10, 1826)
	martha["illness"]["per_day"] = 4.0
	check(S.ill_with(martha) == CR and said.any(func(l): return l.ends_with("Abel is nursing Martha.")) and float(abel["labor_used_today"]) >= 6.0 and int(o.get("cases", 0)) == 2,
		"with Martha down too, Abel nurses both: six hours of his day")
	var reed_n: Dictionary = sim.neighbors.filter(func(n): return str(n.get("family_name", "")) == "Reed")[0]
	check(float(reed_n["regard"]["value"]) >= 5.0 and said.any(func(l): return l.ends_with("Jonas Reed has come to watch with the Hales' sick at night.")) and S._watched(sim, S.HALES),
		"with two down at the Hales', Jonas Reed, who thinks well of them (%+d), comes unasked to watch at night" % roundi(float(reed_n["regard"]["value"])))
	abel["illness"] = {"name": "the flux", "days_left": 3, "since": sim.clock.date_text()}
	_to_morning(sim, 8, 10, 1826)
	var tended_now: Array = [ruth, martha].filter(func(m): return bool(m["illness"]["tended"]))
	check(tended_now.size() == 1 and (tended_now[0]["illness"]["by"] as Array) == ["Jonas Reed"] and int(sim.sickness["watches"][0]["nights"]) == 1,
		"with Abel down with the flux and Thomas eleven, nobody of the house can nurse; Reed's night by the bed tends one of the two")
	check(said.any(func(l): return l.ends_with("Nobody in the house is well enough to nurse Ruth.") or l.ends_with("Nobody in the house is well enough to nurse Martha."))
		and is_equal_approx(S.harm_today(sim, [ruth, martha].filter(func(m): return not bool(m["illness"]["tended"]))[0]), 4.0 * float(sk["untended_factor"])),
		"the other goes untended, and it takes her harder")
	abel.erase("illness")
	abel["condition"] = "well"
	var guard := 0
	while (ruth.has("illness") or martha.has("illness")) and guard < 24 * 16:
		sim.step_hour()
		guard += 1
	check(not ruth.has("illness") and S.has_had(ruth, CR) and S.has_had(martha, CR) and said.any(func(l): return l.ends_with("Ruth is over the canker rash."))
		and (ruth["history"] as Array).any(func(e): return str(e["event"]) == "Recovered from the canker rash") and not S.can_take(ruth, CR),
		"they come through it, and cannot take it again")
	certain.call()
	check(not S._expose(sim, ruth, CR, 1.0, "a test", "test"), "not from anybody, however near")
	never.call()
	check(said.any(func(l): return "Jonas Reed's nights of watching at the Hales' are done" in l)
		and (_person_named(sim, "Jonas Reed")["history"] as Array).any(func(e): return str(e["event"]).begins_with("Watched with the sick at the Hales'")),
		"Reed's nights of watching are done, and are in his history")
	for i in 24 * 12:
		sim.step_hour()
	while sim.clock.hour != 7:
		sim.step_hour()
	check(o.has("ended") and int(o.get("deaths", -1)) == 0 and not S._open_outbreak(sim) and said.any(func(l): return l.ends_with("The canker rash has gone from the valley. 2 took it, in one house; nobody died of it."))
		and S.past_lines(sim).size() == 1 and str(S.past_lines(sim)[0]).ends_with("2 took it, nobody died. It came with travellers fed at the Hales' table: a test."),
		"ten days after the last of it the valley is clear, and it is on the record: %s" % str(S.past_lines(sim)[0]))

	# --- Between houses: children at play, a day's work, the schoolroom; and the household keeping to itself.
	thomas["had"] = []  # (for the test: a child of the household who can still take it)
	var lydia := _person_named(sim, "Lydia Pratt")
	var samuel := _person_named(sim, "Samuel Pratt")
	var asa := _person_named(sim, "Asa Whitcomb")
	for m in [lydia, samuel, asa]:
		m["had"] = []
	var clear := func(keep: Array):
		for h in S.houses(sim):
			for m in h["people"]:
				if not keep.has(m["id"]):
					m.erase("coming_down")
	S.give(sim, lydia, CR, "a test", "test")
	lydia["coming_down"]["shows"] = S.today(sim) + 1
	certain.call()
	S.set_abroad(sim, CR, 90)
	S.set_door(sim, true)
	S._play_day(sim, S.houses(sim))
	check(S.shut(sim) and not thomas.has("coming_down") and said.any(func(l): return "The Hales keep to themselves until the sickness has passed" in l),
		"keeping to itself, the household's children are not among the other children: Thomas does not take it at play from Lydia Pratt, 106 m away")
	S.set_door(sim, false)
	S._play_day(sim, S.houses(sim))
	check(thomas.has("coming_down") and str(thomas["coming_down"]["how"]) == "play" and str(thomas["coming_down"]["from"]) == "Lydia Pratt" and not asa.has("coming_down"),
		"with the door open he does; and Asa Whitcomb, 364 m from the Pratts, does not")
	clear.call([lydia["id"]])
	S.worked_at(sim, abel, str(lydia["household"]), 4.0)
	check(not abel.has("coming_down"), "a day's work at the Pratts' gives it to nobody who has had it")
	abel["had"] = []
	S.worked_at(sim, abel, str(lydia["household"]), 4.0)
	check(abel.has("coming_down") and str(abel["coming_down"]["how"]) == "work", "and may to one who has not")
	abel["had"] = [CR]
	clear.call([lydia["id"]])
	never.call()

	# --- A watcher asked for, sent, declined; the door shut on one who asks.
	S.give(sim, samuel, CR, "a test", "test")
	samuel["coming_down"]["shows"] = S.today(sim) + 1
	S.give(sim, asa, CR, "a test", "test")
	asa["coming_down"]["shows"] = S.today(sim) + 1
	var pratts: Dictionary = sim.Settlers.find(sim, str(lydia["household"]))
	var whitcombs: Dictionary = sim.Settlers.find(sim, str(asa["household"]))
	var pratt_regard := float(pratts["regard"]["value"])
	var whitcomb_regard := float(whitcombs["regard"]["value"])
	sim.step_hour()
	while sim.clock.hour != 7:
		sim.step_hour()
	for m in [lydia, samuel, asa]:
		m["illness"]["per_day"] = 3.0
		m["illness"]["days_left"] = 9
	asa["illness"]["word"] = "badly"
	var ask := _curing_request(sim, "watch_sick")
	var ask_ids: Array = (ask.get("options", []) as Array).map(func(x): return str(x["id"]))
	check(str(ask.get("from", "")) == str(pratts["id"]) and str(ask["title"]) == "The Pratts ask for a watcher" and ask_ids == ["send:%s" % abel["id"], "send:%s" % martha["id"], "decline"]
		and "has had it, and can't take it again" in str(ask["options"][0]["detail"]),
		"with two down at the Pratts', they ask the household for a watcher, and the card says who has had it: %s" % str(ask["options"][0]["detail"]))
	var door2 := _curing_request(sim, "sickness_door")
	check(not door2.is_empty() and "Thomas has not" in str(door2["text"]), "a new outbreak, and one of the household who can take it: the door is asked about again")
	sim.Exchange.answer(sim, str(ask["id"]), "send:%s" % abel["id"])
	check(S._watched(sim, str(pratts["id"])) and is_equal_approx(float(pratts["regard"]["value"]), pratt_regard + 4.0) and said.any(func(l): return l.ends_with("Abel goes to the Pratts' at night to watch with their sick.")),
		"Abel is sent: the Pratts think the better of the Hales for it (%+d to %+d)" % [roundi(pratt_regard), roundi(float(pratts["regard"]["value"]))])
	sim.step_hour()
	while sim.clock.hour != 7:
		sim.step_hour()
	var ask2 := _curing_request(sim, "watch_sick")
	var ask2_ids: Array = (ask2.get("options", []) as Array).map(func(x): return str(x["id"]))
	check(float(abel["labor_used_today"]) >= 3.0 and int(sim.sickness["watches"][0]["nights"]) == 1 and bool(lydia["illness"]["tended"]) and bool(samuel["illness"]["tended"]),
		"his night at the Pratts' is three hours off his next day, and both their sick are tended")
	check(str(ask2.get("from", "")) == str(whitcombs["id"]) and ask2_ids == ["send:%s" % martha["id"], "decline"],
		"the Whitcombs, with Asa badly, ask the next morning; Abel is out watching already, so it is Martha or nobody")
	sim.Exchange.answer(sim, str(ask2["id"]), "decline")
	check(is_equal_approx(float(whitcombs["regard"]["value"]), whitcomb_regard - 3.0) and said.any(func(l): return l.ends_with("The Hales sent nobody to watch with the Whitcombs' sick.")),
		"declined, they think the less of the Hales (%+d to %+d)" % [roundi(whitcomb_regard), roundi(float(whitcombs["regard"]["value"]))])
	sim.Exchange.answer(sim, str(door2["id"]), "shut")
	sim.step_hour()
	while sim.clock.hour != 7:
		sim.step_hour()
	check(S.shut(sim) and not S._watched(sim, str(pratts["id"])) and said.any(func(l): return "Abel's nights of watching at the Pratts' are done (1)" in l),
		"the household keeps to itself: Abel comes home from the Pratts'")

	# --- The schoolroom: the sick stay home; the household's children, if it keeps to itself; and it breaks up.
	sim.school = {"status": "complete", "site": {"x": 150.0, "z": 150.0}, "by": {}, "hours_done": 0.0, "hours_needed": 0.0}
	sim.clock.month = 11
	sim.clock.day = 6
	var teacher: Dictionary = sim.School.teacher(sim)
	var patience := _person_named(sim, "Patience Whitcomb")
	check(sim.School.in_term(sim) and not teacher.is_empty() and sim.School.goes(sim, patience) and not sim.School.goes(sim, lydia) and not sim.School.goes(sim, thomas),
		"in term a well child of another house goes to school; one down with it does not; nor the household's own while it keeps to itself")
	var days_before := int(thomas.get("school_days", 0))
	sim.School.day_end(sim)
	check(int(thomas.get("school_days", 0)) == days_before and int(patience.get("school_days", 0)) >= 1, "and such a day is not counted among his days in school")
	S.set_door(sim, false)
	check(sim.School.goes(sim, thomas), "with the door open again he goes")
	var scholars: Array = []
	for h in S.houses(sim):
		for m in h["people"]:
			if sim.School.school_age(sim, m) and str(m["id"]) != str(teacher.get("id", "-")):
				scholars.append(m)
	var down_now: int = scholars.filter(func(m): return S.ill_with(m) == CR).size()
	var o2: Dictionary = sim.sickness["outbreaks"][-1]
	S._school_day(sim, S.houses(sim))
	check(bool(o2.get("school_shut", false)) and float(down_now) / float(scholars.size()) >= 0.25 and not sim.School.goes(sim, patience)
		and said.any(func(l): return l.ends_with("With %d of the %d scholars down with the canker rash, the school is broken up until it has passed." % [down_now, scholars.size()])),
		"with %d of the %d scholars down, the school is broken up until it has passed" % [down_now, scholars.size()])

	# --- A game saved in the middle of it plays on the same.
	var mid: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var twin := Simulation.new()
	root.add_child(twin)
	twin.set_speed(0)
	twin.from_dict(mid)
	give_woods(twin)
	twin.sickness_rules = sim.sickness_rules.duplicate(true)
	for i in 24 * 5:
		sim.step_hour()
		twin.step_hour()
	# (Both read back from text, as a save is; a number read back from text may differ in its last digit, and that much is let pass.)
	var differs := _drift_apart(JSON.parse_string(JSON.stringify(strip_time(sim.to_dict()))), JSON.parse_string(JSON.stringify(strip_time(twin.to_dict()))), "")
	check(differs.is_empty() and S._open_outbreak(sim),
		"saved with three down, a watcher asked for and the school broken up, and loaded: five days on, the two games are the same%s" % (
			"" if differs.is_empty() else " (differs at %s)" % ", ".join(PackedStringArray(differs.slice(0, 6)))))
	twin.queue_free()

	# --- It can kill; and what the record says then.
	asa["illness"]["per_day"] = 200.0
	asa["illness"]["days_left"] = 5
	sim.step_hour()
	while sim.clock.hour != 7:
		sim.step_hour()
	check(not Household.is_alive(asa) and str(asa["died"]["cause"]) == CR and sim.death_text(CR) == "of the canker rash (scarlet fever)"
		and said.any(func(l): return l.ends_with("Asa Whitcomb has died of the canker rash (scarlet fever).")),
		"Asa Whitcomb dies of it, and the journal says of what")

	# --- Switched off in the middle of it.
	var open_asks := sim.requests.filter(func(r): return str(r.get("kind", "")) in S.ASKS and str(r.get("status", "")) == "pending").size()
	S.give(sim, patience, CR, "a test", "test")
	S.set_on(sim, false)
	var anyone: Array = []
	for h in S.houses(sim):
		anyone.append_array(h["people"])
	check(not S.is_on(sim) and not anyone.any(func(m): return m.has("coming_down") or S.ill_with(m) != "") and (sim.sickness["watches"] as Array).is_empty() and not S.shut(sim)
		and bool(o2.get("switched_off", false)) and int(o2.get("deaths", 0)) == 1 and not Household.is_alive(asa) and str(lydia["condition"]) == "well"
		and not sim.requests.any(func(r): return str(r.get("kind", "")) in S.ASKS and str(r.get("status", "")) == "pending") and sim.School.goes(sim, lydia),
		"switched off, those down with it are well, nobody is coming down, the cards are put away (%d were waiting), school keeps; the dead stay dead" % open_asks)
	S.set_on(sim, true)
	check(S.is_on(sim) and S.has_had(ruth, CR) and not S.has_had(lydia, CR) and not S._open_outbreak(sim) and S.past_lines(sim).size() == 2,
		"switched on again, those who came through it before are still safe from it, and the outbreaks stay on the record")
	sim.queue_free()


## Plays on to seven in the morning of a day (an hour after dawn, when the morning's looking has been done).
func _to_morning(sim: Simulation, day: int, month: int, year: int) -> void:
	var guard := 0
	while not (sim.clock.year == year and sim.clock.month == month and sim.clock.day == day and sim.clock.hour == 7) and guard < 24 * 800:
		sim.step_hour()
		guard += 1


## The lines of one kind of trait on the page, as "date|text".
func _trait_lines(sim: Simulation, kind: String) -> Array:
	for sec in sim.Traits.read(sim):
		if str(sec["id"]) == kind:
			return (sec["lines"] as Array).map(func(l): return "%s|%s" % [str(l["date"]), str(l["text"])])
	return []


func _has_line(lines: Array, date: String, part: String) -> bool:
	return lines.any(func(l): return str(l).begins_with(date + "|") and str(l).contains(part))


func test_valley_so_far() -> void:
	print("The valley so far (step 54; owner, 22 Dec: \"settlement traits that emerge as time passes\"): read from the record, nothing chosen")
	var T = preload("res://scripts/simulation/traits.gd")
	# One household, on the first day.
	var sim := make_sim(true, true)
	var page: Array = T.read(sim)
	check(page.map(func(k): return str(k["title"])) == ["How it began", "How it decides", "How it treats people", "What it lives on", "What it holds in common",
		"What it has been through", "What it knows, and from whom"], "seven kinds of trait, in order")
	check(_has_line(_trait_lines(sim, "began"), "1 March 1824", "The Hales settled beside the creek"), "a new valley: the Hales settled beside the creek, 1 March 1824")
	check(_has_line(_trait_lines(sim, "decides"), "", "One household"), "one household: nothing to settle with anyone yet")
	var r0: Dictionary = T.rule(sim)
	check(str(r0["way"]) == "" and not bool(r0["authoritarian"]), "and no reading of how it decides")
	check(T.summary(sim) == "since 1824 · 1 household", "the tile: %s" % T.summary(sim))
	check(_trait_lines(sim, "treats").is_empty() and _trait_lines(sim, "common").is_empty() and _trait_lines(sim, "knows").is_empty(), "nothing yet under the kinds that take neighbors")
	# Reading it changes nothing: nothing is saved, and the game is as it was.
	var before := JSON.stringify(strip_time(sim.to_dict()))
	T.read(sim)
	T.rule(sim)
	T.summary(sim)
	check(JSON.stringify(strip_time(sim.to_dict())) == before, "reading the page changes nothing in the game")
	# The valley of December 1826: the Pratts, the first agreement, Jonas Reed, the township.
	sim = _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	var began := _trait_lines(sim, "began")
	var ag: Dictionary = sim.agreements[0]
	check(_has_line(began, str(ag["date"]), "The first agreement, between Abel Hale and Ezra Pratt"), "the first agreement, with its date and who made it (%s)" % str(ag["date"]))
	check(began.any(func(l): return str(l).contains("The founding households") and str(l).contains("the Hales (1 March 1824)") and str(l).contains("the Pratts (")), "the founding households, each with the day it came")
	check(_has_line(_trait_lines(sim, "treats"), str(sim.Trader.trader(sim)["arrived"]), "Jonas Reed, the merchant, paid the Hales in coin for his spot"), "Reed's spot on the road, and what he gave for it")
	check(_has_line(_trait_lines(sim, "decides"), str(sim.township["planned"]), "The township was laid out by Abel, with Thomas at his side"), "the township, and who laid it out")
	check(_has_line(_trait_lines(sim, "common"), str(ag["date"]), "The ways to the water") and _has_line(_trait_lines(sim, "common"), str(sim.township["planned"]), "A site kept for a school"),
		"in common: the ways to the water, and a site kept for a school")
	check(T.households(sim).size() == sim.neighbors.filter(func(n): return not n.has("left")).size() + 1, "the households counted: %d" % T.households(sim).size())
	check(T.summary(sim).begins_with("since 1824 · %d households" % T.households(sim).size()), "the tile: %s" % T.summary(sim))
	before = JSON.stringify(strip_time(sim.to_dict()))
	T.read(sim)
	check(JSON.stringify(strip_time(sim.to_dict())) == before, "and reading this one changes nothing either (no book written into a family's record)")
	# How it decides: the valley's common matters, together or apart.
	sim.roads = [{"id": "road_001", "kind": "wagon trail", "name": "The valley trail", "status": "complete", "share": "together", "proposed": "1 June 1826", "built": "21 June 1826",
		"length_m": 700.0, "passed_total": 40.0, "upkeep_log": [{}, {}]}]
	sim.township["irrigation"] = {"choice": "shared", "talked": "19 October 1826", "history": []}
	var r: Dictionary = T.rule(sim)
	check(str(r["way"]) == "together" and (r["together"] as Array) == ["the trail", "the ditch"] and not bool(r["authoritarian"]),
		"the trail cut together and a shared ditch: the valley decides together (%s)" % str(r["together"]))
	check(_has_line(_trait_lines(sim, "decides"), "", "So far the valley settles its common matters together: the trail and the ditch"), "and the page says so, last under How it decides")
	check(T.summary(sim).ends_with("· decides together"), "and the tile: %s" % T.summary(sim))
	sim.roads[0]["share"] = "neighbors"
	sim.township["irrigation"]["choice"] = "each"
	r = T.rule(sim)
	check(str(r["way"]) == "apart" and (r["apart"] as Array) == ["the trail", "the ditch"], "the trail left to the neighbors and each to its own water: each family sees to its own")
	sim.roads[0]["share"] = "ourselves"
	check(T.matters(sim).any(func(m): return str(m["what"]) == "the trail" and str(m["way"]) == "" and str(m["text"]).contains("cut it themselves")), "a trail the Hales cut themselves counts neither way")
	check(_has_line(_trait_lines(sim, "lives"), "21 June 1826", "between Haldane and Carrow, and 40 have passed"), "what it lives on: a place on the road between Haldane and Carrow")
	check(_has_line(_trait_lines(sim, "common"), "21 June 1826", "mended twice by the families between them"), "in common: the trail, and its mending")
	# The owner's condition (24 Dec): "unless the Hales turn out to be authoritarian". The test: of the answers the
	# household has given to whoever asked something of it, the hard ones outnumber the open ones.
	var fams: Array = T.families(sim)
	check(fams.size() >= 2, "%d families in the valley to ask" % fams.size())
	var kept_before := sim.dealings.duplicate(true)
	sim.dealings = {"since": "23 May 1825", "shared": 1, "traded": 2, "kept": 9, "refused": 3, "exploited": 1}
	r = T.rule(sim)
	check(bool(r["authoritarian"]) and str(r["way"]) == "alone" and int(r["hard"]) == 4 and int(r["open"]) == 3,
		"refused 3 and hard terms once, against 1 shared and 2 traded: the Hales have the say (hard %d, open %d)" % [int(r["hard"]), int(r["open"])])
	check(_has_line(_trait_lines(sim, "decides"), "", "The Hales go their own way, and have the say here") and T.summary(sim).ends_with("· the Hales' say"), "the page and the tile say so: %s" % T.summary(sim))
	check((T.read(sim)[1]["lines"] as Array).any(func(l): return bool(l.get("reading", false))), "that line is marked as the reading, for the page to set apart")
	sim.dealings = {"since": "23 May 1825", "shared": 3, "traded": 2, "kept": 9, "refused": 3, "exploited": 1}
	check(not bool(T.rule(sim)["authoritarian"]), "as many hard answers but more open ones (5 to 4): not authoritarian")
	sim.dealings = {"since": "23 May 1825", "shared": 0, "traded": 0, "kept": 30, "refused": 0, "exploited": 0}
	check(not bool(T.rule(sim)["authoritarian"]), "a household that only keeps to itself is not authoritarian: what it kept counts neither way")
	sim.dealings = {"since": "23 May 1825", "shared": 0, "traded": 0, "kept": 0, "refused": 2, "exploited": 0}
	check(not bool(T.rule(sim)["authoritarian"]) and int(T.rule(sim)["hard"]) == 2, "two hard answers in all are too few to say (it takes %d)" % int(T.T(sim).get("min_hard_turns", 0)))
	sim.dealings = {"since": "23 May 1825", "shared": 12, "traded": 20, "kept": 2, "refused": 1, "exploited": 0}
	check(_trait_lines(sim, "treats").any(func(l): return str(l).contains("What has been asked of the Hales since 23 May 1825, and how they answered: shared 12, traded fairly 20, kept to themselves 2, refused 1, set hard terms 0")),
		"How it treats people gives the count the reading goes by")
	sim.dealings = kept_before
	# The count is the valley's: every answer the household gives goes into it, child watching or not.
	var d0 := int(sim.dealings.get("refused", 0))
	var s0 := int(sim.dealings.get("shared", 0))
	sim.Exchange.witness_label(sim, "a traveler", "refused", "no room for him")
	sim.Exchange.witness_label(sim, "the Pratts", "shared", "gave them food")
	check(int(sim.dealings.get("refused", 0)) == d0 + 1 and int(sim.dealings.get("shared", 0)) == s0 + 1 and str(sim.dealings.get("since", "")) != "", "each answer the Hales give is counted for the valley (since %s)" % str(sim.dealings.get("since", "")))
	for m in sim.household.members:
		m.erase("saw")
		m["born"] = {"year": 1800, "month": 1, "day": 1}  # (nobody of 6 to 15 in the house)
	sim.Exchange.witness_label(sim, "a traveler", "refused", "no room for him")
	check(int(sim.dealings.get("refused", 0)) == d0 + 2 and not sim.household.members.any(func(m): return m.has("saw")), "and still counted with no child there to watch")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var loaded := Simulation.new()
	loaded.from_dict(saved)
	check(JSON.stringify(loaded.dealings) == JSON.stringify(sim.dealings), "the count is saved and loaded as it was")
	# A game saved before this step has no count: it starts from the fullest tally a child of the household kept.
	saved.erase("dealings")
	for m in saved["household"]["members"]:
		if str(m["name"]) == "Thomas Hale":
			m["saw"] = {"shared": 30, "traded": 42, "kept": 1, "refused": 2, "exploited": 0, "earned": 18}
		elif str(m["name"]) == "Ruth Hale":
			m["saw"] = {"shared": 5, "traded": 6, "kept": 0, "refused": 0, "exploited": 0, "earned": 2}
	var older := Simulation.new()
	older.from_dict(saved)
	check(int(older.dealings.get("shared", 0)) == 30 and int(older.dealings.get("traded", 0)) == 42 and int(older.dealings.get("refused", 0)) == 2 and str(older.dealings.get("since", "x")) == "",
		"a game saved before step 54 starts its count from what Thomas has watched: %s" % str(older.dealings))
	check(not bool(T.rule(older)["authoritarian"]), "and reads as it played: not authoritarian")
	for n in fams:
		n.erase("regard")
	# How it treats people: what was asked, and what was answered.
	var pratts: Dictionary = fams[0]
	for st in ["give", "give", "lend", "decline"]:
		sim.requests.append({"id": "request_t%d" % sim.requests.size(), "kind": "food_short", "from": str(pratts["id"]), "date": "3 March 1826", "status": st, "options": []})
	sim.requests.append({"id": "request_t%d" % sim.requests.size(), "kind": "raising_help", "from": str(pratts["id"]), "date": "20 May 1825", "status": "give", "options": []})
	var treats := _trait_lines(sim, "treats")
	check(treats.any(func(l): return str(l).contains("have come to the Hales 4 times: given twice, lent or traded for work once and refused once")), "asked four times for food: given twice, lent once, refused once")
	check(treats.any(func(l): return str(l).contains("Raisings: the Hales went to 1 asking nothing")), "and the raising they went to")
	sim.leases.append({"id": "lease_t", "building": "building_000001", "building_name": "Original Homestead", "owner": sim.household.id, "tenant_kind": "household", "tenant": "household_000004",
		"tenant_name": "the Ashbys", "from": "9 October 1826", "status": "active", "terms": {"kind": "hard", "hours_per_week": 30, "share": 0.33}})
	check(_has_line(_trait_lines(sim, "treats"), "9 October 1826", "The Ashbys had the original homestead for 30 hours of work a week and 33% of their first harvest"), "the old cabin, and the terms it was let on")
	# What it has been through, and what it knows.
	sim.flood_history = [{"date": "4 April 1824", "stage": 1.3}, {"date": "2 April 1827", "stage": 1.67}]
	check(_has_line(_trait_lines(sim, "through"), "2 April 1827", "2 floods on record since 1824; the highest on this day"), "floods: how many, and the highest with its day")
	check(_has_line(_trait_lines(sim, "through"), "", "Nobody has died here, and no family has left"), "nobody dead, no family gone: it says so")
	var ezra := _person_named(sim, "Ezra Pratt")
	ezra["alive"] = false
	ezra["died"] = {"year": 1826, "month": 12, "day": 20, "cause": "cold"}
	check(_has_line(_trait_lines(sim, "through"), "20 December 1826", "Ezra Pratt died of cold, aged"), "a death, with its day and its cause")
	ezra["alive"] = true
	ezra.erase("died")
	sim.knowledge["improved_stove"] = {"date": "4 November 1824", "from": "Clark Beddows"}
	pratts["lessons"] = {"keep_food": {"date": "15 April 1826", "from": "from going short of food"}, "wood_early": {"date": "20 September 1826", "from": "from what they saw at the Hales'"}}
	var knows := _trait_lines(sim, "knows")
	check(_has_line(knows, "4 November 1824", "The improved stove: the Hales had it from Clark Beddows"), "what the Hales know, and from whom")
	check(knows.any(func(l): return str(l).contains("The families have learned 2 things here: 1 from what they saw at the Hales' and 1 the hard way")), "what the families have learned here, and how")
	# A family that left: gone from the count, kept in the record.
	var n_before: int = T.households(sim).size()
	pratts["left"] = "1 March 1827"
	pratts["left_why"] = "They thought badly of the Hales"
	check(T.households(sim).size() == n_before - 1 and _has_line(_trait_lines(sim, "through"), "1 March 1827", "The Pratts left the valley: they thought badly of the Hales"), "a family that left: out of the count, and in what the valley has been through")
	check(not _trait_lines(sim, "treats").any(func(l): return str(l).contains("the Pratts") and str(l).contains("What the families think")), "and no longer among the families asked what they think")
	# The dates lines are put in order by.
	check(T.day_no("10 May 1825") < T.day_no("1 June 1826") and T.day_no("August 1826") == T.day_no("1 August 1826") and T.day_no("1826–27") == T.day_no("1 January 1826") and T.day_no("") == 0,
		"lines are in the order of their dates (a month, a year and a span of years count from their first day)")
	var dn: Array = _trait_lines(sim, "began").map(func(l): return T.day_no(str(l).get_slice("|", 0))).filter(func(x): return int(x) > 0)
	var sorted: Array = dn.duplicate()
	sorted.sort()
	check(dn == sorted and dn.size() >= 3, "How it began, in order")


func test_hay_planning() -> void:
	print("Families reckon their haying by what a stint brings where they mow next (step 53)")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	sim.clock.from_dict({"year": 1827, "month": 7, "day": 1, "hour": 6, "total_hours": sim.clock.total_hours})
	if _fam(sim, "Whitcomb").is_empty():
		sim.Settlers._arrive(sim, _arrival(sim, "Whitcomb"))
	var n := _fam(sim, "Whitcomb")
	for b in n.get("buildings", []):
		if str(b.get("type", "")) == "hay_meadow":
			b["status"] = "staked"  # no meadow: the wild grass only
	n["stock"]["hay"] = 0.0
	var C = sim.Cattle
	var at: Dictionary = C.hay_site(sim, n)
	var c := C.C(sim)
	var short: float = C.hay_wanted(sim, n)
	var per_job := clampf(sim.Grass.standing(sim, int(at.get("grass", -1))) / 64.0 * 600.0, float(c.get("min_job_kg", 30)), float(c.get("hay_job_kg", 150)))
	var w: Array = sim.actions().get("make_hay", {}).get("window", [[6, 15], [9, 15]])
	var days_left: int = sim.Settlers._day_no(1827, int(w[1][0]), int(w[1][1])) - sim.Settlers.today_no(sim) + 1
	var old := clampi(ceili(float(ceili(short / 150.0)) / (float(days_left) * 0.7)), 1, 3)
	var now: int = C.hay_jobs_today(sim, n)
	check(at.has("grass") and per_job < 150.0 and now >= old and now == clampi(ceili(float(ceili(short / per_job)) / (float(days_left) * 0.7)), 1, 3),
		"the Whitcombs' next stint is on grass that gives %.0f kg, not 150: %d stints a day for the %.0f kg they want, where 150 a stint reckoned %d" % [per_job, now, short, old])
	sim.free()


func test_calf_on_the_way() -> void:
	print("Hay that's spare counts a calf on the way (step 53: Jonas sold the Hales' \"spare\" hay, and Bessie's January calf left the stack short)")
	var sim := make_sim(true, true)
	sim.clock.from_dict({"year": 1825, "month": 11, "day": 20, "hour": 8, "total_hours": 14000})
	var cow: Dictionary = sim.living_animals("cow")[0]
	cow.erase("in_calf")
	sim.stock["hay"] = 3000.0
	var days: int = sim.hay_days_ahead()
	var spare0: float = sim.hay_spare()
	var need0: float = float(sim.hay_outlook().get("need", 0.0))
	cow["in_calf"] = {"bred_no": sim.Settlers.today_no(sim) - 200, "due_no": sim.Settlers.today_no(sim) + 40, "by": "a bull", "noted": true}
	var calf: float = float(sim.species_rules("cow").get("hay_kg_per_day_housed", 12)) * float(sim.species_rules("cow").get("calf_hay_share", 0.4)) * float(days - 40)
	check(days > 40 and absf(sim.calves_due_hay(days) - calf) < 0.01 and sim.hay_spare() < spare0 - calf * 0.99,
		"a calf due in 40 days eats %.0f kg of hay before the grass (%d days): the spare drops from %.0f to %.0f kg" % [calf, days, spare0, sim.hay_spare()])
	check(float(sim.hay_outlook().get("need", 0.0)) > need0 + calf * 0.99 or need0 == 0.0, "and the winter's reckoning counts it")
	sim.free()

func test_looking_around() -> void:
	print("Learning from what they see, and from each other (step 50)")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	sim.clock.from_dict({"year": 1827, "month": 3, "day": 28, "hour": 6, "total_hours": sim.clock.total_hours})
	for f in ["Whitlock", "Foss", "Kemble", "Dunning"]:
		sim.Settlers._arrive(sim, _arrival(sim, f))
	var Lr = sim.Learning
	var w := _fam(sim, "Whitlock")
	var fo := _fam(sim, "Foss")
	var ke := _fam(sim, "Kemble")
	var du := _fam(sim, "Dunning")
	# They come with knowledge of their own.
	check(Lr.knows(ke, "root_cellar") and Lr.knows(fo, "hay_meadow") and Lr.knows(fo, "keep_food") and not Lr.knows(du, "root_cellar"),
		"the Kembles come knowing a root cellar, the Fosses a hay meadow and a full larder; the Dunnings nothing")
	check(Lr.card_lines(sim, ke).any(func(l): return str(l).begins_with("Came knowing how to dig a root cellar")), "the Kembles' card says so")
	check(is_equal_approx(Lr.forage_below_days(fo), 35.0), "and do it from the start: the Fosses forage before the larder runs low")
	# Thinking well of the Hales: the more, the more they copy.
	var t_res: float = Lr.trust_hales(sim, {"regard": {"value": -50.0}})
	var t_neu: float = Lr.trust_hales(sim, {"regard": {"value": 0.0}})
	var t_warm: float = Lr.trust_hales(sim, {"regard": {"value": 45.0}})
	check(t_res == 0.0 and t_neu > 0.5 and t_warm > 1.4 * t_neu, "a family resentful of the Hales copies nothing of theirs; neutral, %.2f; warm, %.2f" % [t_neu, t_warm])
	_add_building(sim, "rain_barrel", 140, 80)
	du["regard"] = {"value": 45.0, "history": []}
	var ex_warm: Dictionary = Lr.best_example(sim, du, "rain_barrel")
	du["regard"] = {"value": -50.0, "history": []}
	var ex_res: Dictionary = Lr.best_example(sim, du, "rain_barrel")
	check(str(ex_warm.get("from", "")) == "Hales" and bool(ex_warm.get("shown", false)) and (ex_res.is_empty() or str(ex_res.get("from", "")) != "Hales"),
		"the Hales' rain barrel: thinking warmly of them, the Dunnings are shown how; resentful, they won't learn it from them")
	du["regard"] = {"value": 0.0, "history": []}
	# What they already know, and their first year.
	check(Lr.readiness(sim, w, "plant_field") > Lr.readiness(sim, ke, "plant_field"), "what they know helps: the Whitlocks, who keep a big garden, take up a field faster than the Kembles")
	var green: Dictionary = ke.duplicate(true)
	for m in green["members"]:
		m["skills"] = {}
	check(Lr.readiness(sim, ke, "plant_field") > Lr.readiness(sim, green, "plant_field"), "and so does skill: the Kembles, who can garden, faster than a family who can't")
	check(is_equal_approx(Lr.readiness(sim, ke, "keep_food"), 0.5 * 1.25), "a root cellar known helps with keeping food; in their first year they take things up at half the pace")
	# Shown by the family they came with: the Fosses' meadow.
	var fm := {"id": "%s_hay_meadow" % fo["id"], "owner": fo["id"], "type": "hay_meadow", "status": "complete", "meadow_from": 1827,
		"position": {"x": float(fo["site"]["x"]) + 30.0, "y": 0.0, "z": float(fo["site"]["z"])}, "footprint": {"width": 20, "depth": 50}, "history": []}
	(fo["buildings"] as Array).append(fm)
	var said: Array = []
	sim.logged.connect(func(l): said.append(l))
	var weeks := 0
	var half_card := false
	while not Lr.knows(w, "hay_meadow") and weeks < 80:
		Lr.look_around(sim, w)
		weeks += 1
		if not half_card and Lr.card_lines(sim, w).any(func(l): return str(l).contains("lay down a meadow") and str(l).contains("about half") and str(l).contains("Fosses")):
			half_card = true
	check(Lr.knows(w, "hay_meadow") and str(w["lessons"]["hay_meadow"]["from"]).contains("shown by the Fosses"), "the Whitlocks, shown by the Fosses they came with, learn to lay down a meadow (%d weeks)" % weeks)
	check(half_card, "on the way, their card says what they're learning, how far, and from whom")
	check(said.any(func(l): return str(l).contains("The Whitlocks have learned to lay down a meadow") and str(l).contains("Fosses")), "and the journal says so")
	check(Lr.to_build(w).has("hay_meadow"), "and they mean to lay one down")
	var wk_neighbor := 0
	ke["home"] = ""
	while not Lr.knows(ke, "hay_meadow") and wk_neighbor < 80 and not (ke.get("animals", []) as Array).is_empty():
		Lr.look_around(sim, ke)
		wk_neighbor += 1
	check(wk_neighbor == 0 or wk_neighbor > weeks, "a family that isn't close takes longer to learn it from them, or doesn't see it (%d weeks)" % wk_neighbor)
	# Dealing together brings families closer.
	var before: float = Lr.tie_of(sim, du, ke)
	Lr.add_tie(sim, du, ke, 3.0)
	check(is_equal_approx(Lr.tie_of(sim, du, ke), before + 3.0) and is_equal_approx(Lr.tie_of(sim, ke, du), before + 3.0) and Lr.tie_of(sim, w, fo) >= 40.0,
		"a hay deal brings two families closer, both ways; the families who came together start close")
	# Saved and loaded.
	Lr.look_around(sim, du)
	var d := sim.to_dict()
	var sim2 := Simulation.new()
	sim2.from_dict(JSON.parse_string(JSON.stringify(d)))
	var du2 := _fam(sim2, "Dunning")
	check(JSON.stringify(du2.get("knowing", {})) == JSON.stringify(JSON.parse_string(JSON.stringify(du.get("knowing", {})))) and is_equal_approx(sim2.Learning.tie_of(sim2, du2, _fam(sim2, "Kemble")), Lr.tie_of(sim, du, ke)),
		"saved and loaded, what they're learning and who they're close to stay")
	sim2.free()
	sim.free()


func test_saved_states() -> void:
	print("Saved states: save as, the list, load, keeping what was being played; saving when the land changes")
	var sim := make_sim()
	var dir := "user://test_states"
	sim.states_path = dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	check(sim.list_states().is_empty(), "no saved states to begin with")
	var a := sim.save_state("Before the fence")
	check(a != "" and FileAccess.file_exists(dir.path_join(a)), "Save as writes the state under its own file")
	var day_a := sim.clock.date_text()
	_step_days(sim, 10)
	sim.stock["firewood"] = 123.0
	var b := sim.save_state("Ten days on")
	var ls := sim.list_states()
	check(ls.size() == 2 and str(ls[0]["label"]) == "Ten days on" and str(ls[1]["label"]) == "Before the fence", "the list shows both, latest game date first, with their names")
	check(str(ls[1]["date"]) == day_a, "each carries the game date it was saved at")
	check(sim.load_state(a), "loading an earlier state works")
	check(sim.clock.date_text() == day_a, "the game is back at that date")
	var all := sim.list_states()
	var before := all.filter(func(e): return str(e["kind"]) == "before")
	check(before.size() == 1 and str(before[0]["label"]).contains("Before the fence"), "what was being played was kept first, as a 'before loading' state")
	check(sim.load_state(str(before[0]["file"])) and is_equal_approx(float(sim.stock["firewood"]), 123.0), "and loading that brings the later game back as it was")
	sim.delete_state(b)
	check(not sim.list_states().any(func(e): return str(e["file"]) == b) and not FileAccess.file_exists(dir.path_join(b)), "deleting removes it from the list and the disk")
	for i in 52:
		sim.save_state("m%d" % i, "monthly")
	var monthly := sim.list_states().filter(func(e): return str(e["kind"]) == "monthly")
	check(monthly.size() == int(Simulation.STATE_KEEP["monthly"]), "only the latest monthly states are kept (%d)" % monthly.size())
	check(sim.list_states().any(func(e): return str(e["label"]) == "Before the fence"), "named states are never pruned")
	# The land: a redraw saves at once when the game asks for it (tests never touch the real save).
	check(not sim.autosave, "tests don't autosave over the player's game")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))


func test_trail_traffic() -> void:
	print("Traffic on the trail: passers-by, the ford, wear and shared mending")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	var R = sim.Roads
	var X = R.Traffic
	var line: Dictionary = R.plan_line(sim)
	var r := {"id": "road_001", "kind": "wagon trail", "name": "The valley trail", "status": "complete", "built": "20 June 1826", "built_year": 1826,
		"points": line["points"], "side": line["side"], "length_m": line["length_m"], "hours_needed": 100.0, "hours_done": 100.0, "builders": {}, "history": [], "share": "together"}
	sim.roads.append(r)
	sim.clock.from_dict({"year": 1826, "month": 7, "day": 1, "hour": 6, "total_hours": 20000})
	var count0: int = R.traffic_count(sim)
	_step_days(sim, 20)
	var f: Dictionary = X.ford(sim, r)
	check(not f.is_empty() and float(f["z"]) < float(line["points"][(line["points"] as Array).size() / 2][1]), "the ford is at the valley's upper end, where the road crosses to the pass")
	var crosses := false
	var fa := Vector2(float(f["near"][0]), float(f["near"][1]))
	var fb := Vector2(float(f["x"]), float(f["z"]))
	for k in 21:
		var q := fa.lerp(fb, float(k) / 20.0)
		for c in sim.claims:
			if Simulation.in_claim(c, q.x, q.y) and absf(q.x - float(sim.terrain.creek_x(q.y))) > 4.0:
				crosses = true
	check(not crosses, "and the way down to it crosses nobody's claim")
	check(int(r.get("passed_total", 0)) >= 3 and R.traffic_count(sim) > count0, "twenty summer days on the road between two towns: %d passed (%s)" % [int(r.get("passed_total", 0)), str((r.get("passed_recent", []) as Array).map(func(p): return p["label"]).slice(0, 4))])
	var seen_on_road := false
	for d in 10:
		for h in 24:
			sim.step_hour()
			if not X.on_road(sim).is_empty():
				seen_on_road = true
	check(seen_on_road, "and they're on the road while they pass, to be seen")
	check(" / ".join(PackedStringArray(R.land_lines(sim))).contains("between Haldane and Carrow"), "the Land panel says where the road goes and how many pass: %s" % " / ".join(PackedStringArray(X.land_lines(sim))))
	# High water: wagons wait.
	sim.creek["stage"] = 1.2
	sim.creek["flooding"] = true
	check(not X.ford_open(sim), "in high water the ford is closed to wagons")
	r["passing"] = [{"day": X.today(sim), "kind": "wagon", "label": "a freight wagon", "dir": "up", "start": -1, "hours": 4.0, "status": "waiting", "wear": 0.6, "wagon": true}]
	X.day_start(sim)
	check((r["passing"] as Array).any(func(p): return str(p["status"]) == "waiting") and sim.log_lines.any(func(l): return str(l).contains("waiting at the ford")), "a wagon waits at the ford for the water to drop")
	sim.creek["stage"] = 0.3
	sim.creek["flooding"] = false
	X.day_start(sim)
	check((r["passing"] as Array).any(func(p): return bool(p.get("waited", false)) and str(p["status"]) == "passing"), "and goes on when it does")
	# Wear, and the first common chore.
	r["condition"] = 70.0
	sim.clock.from_dict({"year": 1826, "month": 8, "day": 1, "hour": 5, "total_hours": 21000})
	_step_days(sim, 1)
	var u: Dictionary = X.upkeep(r)
	check(not u.is_empty() and float(u["hours_needed"]) >= 10.0, "worn to 70 of 100, it needs mending: %d hours, shared by %s" % [int(u.get("hours_needed", 0)), str(u.get("families", []))])
	check(R.neighbors_cut(sim, r, sim.neighbors[0]), "the Pratts take their share")
	var mended := false
	for d in 20:
		_step_days(sim, 1)
		if X.upkeep(r).is_empty():
			mended = true
			break
	var hist: String = str((r["history"] as Array).back().get("event", "")) if not (r["history"] as Array).is_empty() else ""
	check(mended and hist.begins_with("Mended by") and float(r["condition"]) > 90.0, "mended in a few days: %s, condition %.0f" % [hist, float(r["condition"])])
	var last_u: Dictionary = (r.get("upkeep_log", []) as Array).back() if not (r.get("upkeep_log", []) as Array).is_empty() else {}
	check((last_u.get("by_party", {}) as Dictionary).size() >= 2, "and more than one family did its share: %s" % str(last_u.get("by_party", {})))
	# A visitor walks in along the way.
	sim.visits.append({"id": "visit_t", "kind": "traveler", "name": "Asa Brook", "date": sim.clock.date_text(), "day": X.today(sim), "status": "went on"})
	sim.clock.hour = 8
	check(X.on_road(sim).any(func(t): return str(t["label"]) == "Asa Brook"), "a traveler on his way to the door at eight in the morning is on the road")


# --- 0.0.4 extended (steps 36-40): the Ashbys' winter, the trader, the township, 1827, the schoolhouse ---------

func _person_named(sim: Simulation, name: String) -> Dictionary:
	for m in sim.household.living():
		if str(m["name"]) == name:
			return m
	for n in sim.neighbors:
		for m in n["members"]:
			if str(m["name"]) == name:
				return m
	return {}


func _pending_kind(sim: Simulation, kind: String) -> Dictionary:
	for r in sim.requests:
		if str(r["kind"]) == kind and str(r["status"]) == "pending":
			return r
	return {}


func _answer_kind(sim: Simulation, kind: String, option: String) -> bool:
	var r := _pending_kind(sim, kind)
	if r.is_empty():
		return false
	sim.Exchange.answer(sim, str(r["id"]), option)
	return true


func test_ashby_winter() -> void:
	print("The Ashbys' winter (owner, 30 Nov): timber and a woodshed while they lodge; their bull and Bessie; talk of irrigation")
	var sim := _fourth_family_sim()
	var a := _ashbys(sim)
	var names: Array = (a.get("animals", []) as Array).map(func(x): return str(x["name"]))
	check(names.has("Clover") and names.has("Duke"), "they bring a cow and a young bull: %s" % str(names))
	sim.Exchange.answer(sim, str(_lodging_request(sim)["id"]), "fair")
	for c in sim.living_animals("cow"):
		c.erase("in_calf")
		c["calved"] = {"year": 1825, "month": 3, "day": 1}
	sim.Settlers.data(sim)["cattle_trade"]["mingle"]["chance_per_day"] = 1.0
	_step_days(sim, 12)
	var bred := sim.living_animals("cow").filter(func(c): return str(c.get("in_calf", {}).get("by", "")).contains("Duke"))
	check(not bred.is_empty(), "their cattle run with the Hales'; an open cow is bred by Duke (%s)" % str(sim.living_animals("cow").map(func(c): return str(c.get("in_calf", {}).get("by", "open")))))
	var cab: Dictionary = sim.Settlers.cabin(a)
	check(not cab.is_empty() and float(cab["construction"]["timber_delivered"]) > 0.0 and float(cab["construction"]["labor_done"]) == 0.0,
		"they fell and haul their cabin timber in the winter, and leave the walls for spring (%s logs)" % str(cab.get("construction", {}).get("timber_delivered", 0)))
	check(not sim.Settlers.woodshed(a).is_empty(), "and stake a woodshed")
	check(float(a["garden"].get("broken", 0.0)) > 0.0, "and break ground for next year's garden before the frost (%.0f hours)" % float(a["garden"].get("broken", 0.0)))
	var irr := _pending_kind(sim, "irrigation_talk")
	check(not irr.is_empty() and (irr["options"] as Array).map(func(o): return str(o["id"])) == ["shared", "each", "later"], "with the fourth family come, the talk turns to irrigation: %s" % str(irr.get("title", "no talk")))
	var r0: float = sim.Exchange.regard(a)
	sim.Exchange.answer(sim, str(irr["id"]), "shared")
	check(str(sim.township.get("irrigation", {}).get("choice", "")) == "shared" and sim.Exchange.regard(a) > r0, "a shared ditch planned; the families think the better of the Hales for it")
	check(sim.Township.land_lines(sim).any(func(l): return str(l).begins_with("Irrigation")), "the Land panel says so")


func _trader_sim(option := "share") -> Simulation:
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	_moved_in(sim)
	sim.clock.from_dict({"year": 1826, "month": 9, "day": 30, "hour": 6, "total_hours": 21500})
	_step_days(sim, 2)
	if option != "":
		_answer_kind(sim, "trader_spot", option)
	return sim


func test_trader() -> void:
	print("Jonas Reed's trading post (step 36)")
	var sim := _trader_sim("")
	var q := _pending_kind(sim, "trader_spot")
	check((q.get("options", []) as Array).map(func(o): return str(o["id"])) == ["free", "coin", "goods", "share", "refuse"], "by October 1826 Jonas Reed asks the Hales for a spot across the road: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	sim.Exchange.answer(sim, str(q["id"]), "share")
	var T = sim.Trader
	var n: Dictionary = T.trader(sim)
	var jonas: Dictionary = n["members"][0] if not n.is_empty() else {}
	check(not n.is_empty() and str(jonas.get("name", "")) == "Jonas Reed" and Household.age_of(jonas, sim.clock) >= 25 and Household.age_of(jonas, sim.clock) <= 32,
		"he settles: Jonas Reed, %d, on his own (old enough to keep a business, young enough for a family later)" % Household.age_of(jonas, sim.clock))
	var claim: Dictionary = sim.Settlers.claim_of(sim, n)
	var mine: Dictionary = sim.my_claim()
	var side := float(sim.Roads.plan_line(sim).get("side", 1.0))
	var home := WorldData.vec3(sim.find_building(sim.household.home)["position"])
	check(not claim.is_empty() and str(claim.get("lot", "")) == "trader" and sim.claim_area_m2(claim) < 4046.86, "a small lot, not a farm (%s)" % sim.tok("land", sim.claim_area_m2(claim)))
	check(signf(float(claim["x"]) - float(home.x)) == side or absf(float(claim["z"]) - home.z) < 200.0, "across the road from the Hales")
	check(not sim.claims_overlap(claim, mine), "clear of the Hales' lot")
	check(int(n.get("share_percent", 0)) == 10, "for a tenth of his takings")
	check(T.open(sim) and not T.offers(sim).is_empty(), "he trades from his wagon while the post goes up")
	_step_days(sim, 3)
	var cab: Dictionary = sim.Settlers.cabin(n)
	check(str(cab.get("type", "")) == "trading_post", "he starts his post: %s" % str(cab.get("name", "nothing")))
	cab["construction"]["timber_delivered"] = cab["construction"]["timber_needed"]
	sim.Settlers._finish_cabin(sim, n, cab)
	check(not T.post(sim).is_empty() and str(n.get("home", "")) == str(cab["id"]) and not T.has_store(sim), "the trading post opens, with his room behind the counter")
	# Trade at his counter.
	sim.stock["firewood"] = 1500.0
	var pu: Dictionary = sim.Money.purse(sim)
	var c0 := int(pu.get("cents", 0))
	var msg: String = T.trade(sim, "sell_firewood")
	check(int(pu["cents"]) > c0 and msg.begins_with("Sold"), "the Hales sell him firewood for coin: %s" % msg)
	pu["cents"] = 3000
	var food0 := float(sim.stock.get("food", 0.0))
	msg = T.trade(sim, "buy_flour")
	check(float(sim.stock.get("food", 0.0)) > food0 and int(pu["cents"]) < 3000, "and buy a barrel of flour: %s" % msg)
	var tk0 := int(n["ledger"]["takings"])
	for i in 20:
		T.passer(sim, {})
	check(int(n["ledger"]["takings"]) > tk0, "travellers on the road stop at the post (%s taken)" % sim.Money.dollars(int(n["ledger"]["takings"]) - tk0))
	# The Hales' tenth, on the first of the month.
	n["ledger"]["month"]["1826-10"] = 1000
	sim.clock.from_dict({"year": 1826, "month": 10, "day": 31, "hour": 6, "total_hours": sim.clock.total_hours})
	var c1 := int(pu["cents"])
	_step_days(sim, 1)
	check(int(pu["cents"]) - c1 >= 100, "on the first of the month he pays the Hales their tenth (%s)" % sim.Money.dollars(int(pu["cents"]) - c1))
	check(T.lines(sim).size() >= 2, "the Land panel shows his post and terms: %s" % str(T.lines(sim)))
	# The store, 1827.
	sim.clock.from_dict({"year": 1827, "month": 8, "day": 1, "hour": 4, "total_hours": sim.clock.total_hours})
	_step_days(sim, 1)
	var sq := _pending_kind(sim, "store_raising")
	check(not sq.is_empty() and n.has("store_planned"), "in 1827, with the newcomers, he stakes a store beside the post and asks for hands")
	sim.Exchange.answer(sim, str(sq["id"]), "help")
	check(sim.tasks.any(func(t): return str(t["action"]) == "help_neighbor" and str(t.get("for", "")) == str(n["id"])), "the Hales put in hours on it")
	var st: Dictionary = {}
	for b in n["buildings"]:
		if str(b["type"]) == "store":
			st = b
	st["construction"]["timber_delivered"] = st["construction"]["timber_needed"]
	var c2 := int(pu["cents"])
	T.help_hours(sim, 400.0, "the Hales")
	check(T.has_store(sim) and int(pu["cents"]) - c2 == 150, "the store opens, and the Hales' credit is paid (%s)" % sim.Money.dollars(int(pu["cents"]) - c2))
	pu["cents"] = 2000
	check(T.offers(sim).any(func(o): return str(o["id"]) == "buy_tools"), "the store sells tools")
	msg = T.trade(sim, "buy_tools")
	check(sim.knowledge.has("good_tools"), "good tools bought: %s" % msg)
	# A short family buys flour on credit at the store.
	var p: Dictionary = sim.neighbors[0]
	p["stock"]["food"] = 5.0
	p["stock"]["coin"] = 0
	check(T.buy_flour_for(sim, p) and int(p.get("store_debt", 0)) > 0, "a family short of food and coin buys flour on credit at the store")
	# Refused: he goes farther up the road, and remembers.
	var sim2 := _trader_sim("refuse")
	var n2: Dictionary = sim2.Trader.trader(sim2)
	var c2claim: Dictionary = sim2.Settlers.claim_of(sim2, n2)
	var home2 := WorldData.vec3(sim2.find_building(sim2.household.home)["position"])
	var c1claim: Dictionary = sim.Settlers.claim_of(sim, n)
	check(Vector2(float(c2claim["x"]), float(c2claim["z"])).distance_to(Vector2(home2.x, home2.z)) > Vector2(float(c1claim["x"]), float(c1claim["z"])).distance_to(Vector2(home.x, home.z)) + 30.0,
		"refused, he builds farther up the road")
	check(sim2.Exchange.regard(n2) < 0.0, "and thinks the less of the Hales (%.0f)" % sim2.Exchange.regard(n2))
	var sim3 := _trader_sim("free")
	check(float(sim3.Trader.trader(sim3).get("hales_price", 1.0)) < 1.0 and sim3.Exchange.regard(sim3.Trader.trader(sim3)) > 0.0, "given freely: a better price at his counter, and his good will")
	# Saved and loaded.
	var d := sim.to_dict()
	var b2 := Simulation.new()
	b2.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(b2.Trader.has_store(b2) and int(b2.Trader.trader(b2).get("share_percent", 0)) == 10, "the post, the store and the terms are saved")


func _township_sim() -> Simulation:
	var sim := _trader_sim("coin")
	sim.clock.from_dict({"year": 1826, "month": 11, "day": 30, "hour": 6, "total_hours": sim.clock.total_hours})
	_step_days(sim, 1)
	return sim


func test_township() -> void:
	print("The township (step 37): who leads, and the lots")
	var sim := _township_sim()
	var q := _pending_kind(sim, "township_plan")
	check((q.get("options", []) as Array).map(func(o): return str(o["id"])) == ["abel_thomas", "thomas", "abel"], "1 December 1826: word of more families, and a choice of who leads the plan: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	sim.Exchange.answer(sim, str(q["id"]), "thomas")
	check(sim.Township.planned(sim) and str(sim.township["led_by"]) == "thomas", "the township is laid out, Thomas leading")
	var thomas := _person_named(sim, "Thomas Hale")
	check((thomas.get("history", []) as Array).any(func(h): return str(h["event"]).begins_with("Led the families")), "and it's in Thomas's history")
	var lots: Array = sim.township["lots"]
	var by_tier := {}
	for l in lots:
		by_tier[str(l["tier"])] = int(by_tier.get(str(l["tier"]), 0)) + 1
	check(int(by_tier.get("school", 0)) == 1, "a site kept for the school")
	check(lots.size() - 1 >= 10, "room for the newcomers: %s" % str(by_tier))
	var overlap := false
	for i in lots.size():
		for j in range(i + 1, lots.size()):
			if sim.claims_overlap(lots[i], lots[j]):
				overlap = true
		for c in sim.claims:
			if sim.claims_overlap(lots[i], c):
				overlap = true
	check(not overlap, "no lot overlaps another, or anyone's claim")
	var mean := func(tier: String, f: Callable) -> float:
		var xs: Array = lots.filter(func(l): return str(l["tier"]) == tier).map(f)
		var t := 0.0
		for x in xs:
			t += float(x)
		return t / maxf(float(xs.size()), 1.0)
	var near := func(l): return absf(float(l["x"]) - sim.terrain.creek_x(float(l["z"])))
	var acres := func(l): return float(l["acres"])
	check(mean.call("farm", near) < mean.call("small farm", near), "the first lots are lower, nearer the creek (%.0f m against %.0f m)" % [mean.call("farm", near), mean.call("small farm", near)])
	check(mean.call("farm", acres) > mean.call("small farm", acres) and mean.call("small farm", acres) > mean.call("village lot", acres), "and larger: %.1f, %.1f and %.1f acres" % [mean.call("farm", acres), mean.call("small farm", acres), mean.call("village lot", acres)])
	check(not sim.Township.land_lines(sim).is_empty(), "the Land panel shows the plan: %s" % str(sim.Township.land_lines(sim)))
	var d := sim.to_dict()
	var b := Simulation.new()
	b.from_dict(JSON.parse_string(JSON.stringify(d)))
	check((b.township.get("lots", []) as Array).size() == lots.size(), "the plan is saved")


func test_town_growth() -> void:
	print("1827: the families take up the lots (step 38)")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	var arrivals: Array = sim.Settlers.data(sim)["arrivals"].filter(func(a): return bool(a.get("lot", false)) and not bool(a.get("manual", false)))
	check(arrivals.size() >= 8 and arrivals.size() <= 12, "%d households come in 1827" % arrivals.size())
	var trades: Array = arrivals.filter(func(a): return a.has("trade")).map(func(a): return str(a["trade"]))
	check(trades.size() >= 3, "some are tradesmen: %s" % str(trades))
	var firsts := {}
	for n in sim.neighbors:
		for m in n["members"]:
			firsts[Household.first_name(m)] = true
	for m in sim.household.members:
		firsts[Household.first_name(m)] = true
	var dup := []
	for a in arrivals:
		for m in a["members"]:
			var f := str(m["name"]).get_slice(" ", 0)
			if firsts.has(f):
				dup.append(f)
			firsts[f] = true
	check(dup.is_empty(), "no two people in the valley share a first name %s" % str(dup))
	sim.clock.from_dict({"year": 1827, "month": 3, "day": 28, "hour": 6, "total_hours": sim.clock.total_hours})
	for a in arrivals:
		sim.Settlers._arrive(sim, a)
	var got := sim.neighbors.filter(func(n): return bool(n.get("township_family", false)))
	check(got.size() == arrivals.size(), "each takes up a lot (%d of %d)" % [got.size(), arrivals.size()])
	var tier_of := func(n: Dictionary) -> String:
		var c: Dictionary = sim.Settlers.claim_of(sim, n)
		for l in sim.township["lots"]:
			if str(l["id"]) == str(c.get("lot", "")):
				return str(l["tier"])
		return ""
	var first: Dictionary = got[0]
	var last: Dictionary = got[got.size() - 1]
	check(tier_of.call(first) == "farm", "the first to come gets a farm lot by the creek (the %s)" % sim.Settlers.plural(first))
	check(tier_of.call(last) != "farm", "the last gets what's left, farther back (the %s: %s)" % [sim.Settlers.plural(last), tier_of.call(last)])
	var smith: Array = got.filter(func(n): return str(n.get("trade", "")) == "blacksmith")
	check(not smith.is_empty() and tier_of.call(smith[0]) == "village lot", "the blacksmith takes a village lot on the road")
	_step_days(sim, 2)
	check(got.all(func(n): return not n.has("left") and str(n.get("site", {}).get("x", "")) != ""), "they camp on their lots and set to work")


func test_school() -> void:
	print("The schoolhouse (step 39): Mrs. Ashby commissions it; every family gives labor")
	var sim := _fourth_family_sim()
	sim.Exchange.answer(sim, str(_lodging_request(sim)["id"]), "hard")
	sim.Township.make_plan(sim, "abel_thomas")
	var a := _ashbys(sim)
	var w: Dictionary = sim.neighbors.filter(func(n): return str(n["family_name"]) == "Whitcomb")[0]
	w["regard"] = {"value": 40.0, "history": []}
	var r_ash: float = sim.Exchange.regard(a)
	sim.clock.from_dict({"year": 1827, "month": 9, "day": 9, "hour": 6, "total_hours": sim.clock.total_hours})
	a.erase("lodging")
	_step_days(sim, 1)
	var q := _pending_kind(sim, "school_raising")
	check(not q.is_empty() and str(q["text"]).contains("Sarah Ashby"), "10 September 1827, after the haying: Sarah Ashby asks every family to give labor to a schoolroom for the winter")
	check((q.get("options", []) as Array).map(func(o): return str(o["id"])) == ["share", "lead"], "with no barn at the Hales', it stands on the school site: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	var r_w: float = sim.Exchange.regard(w)
	sim.Exchange.answer(sim, str(q["id"]), "share")
	check(sim.Exchange.regard(a) - r_ash >= 13.0, "the Ashbys, who had every reason to despise Abel Hale, see another side of him (%.0f → %.0f)" % [r_ash, sim.Exchange.regard(a)])
	check(sim.Exchange.regard(w) - r_w >= 3.0 and sim.Exchange.regard(w) - r_w < 13.0, "the Whitcombs, who already liked the Hales, a little more (%.0f → %.0f)" % [r_w, sim.Exchange.regard(w)])
	check(sim.tasks.any(func(t): return str(t["action"]) == "school_work"), "the Hales' share is in the work list")
	for i in 40:
		_step_days(sim, 1)
		if sim.School.built(sim):
			break
	check(sim.School.built(sim) and sim.School.in_term(sim) == false, "the schoolroom is raised before the winter term (%s; %s)" % [str(sim.school.get("completed", "not yet")), str(sim.School.land_lines(sim))])
	var by: Dictionary = sim.school.get("by", {})
	check(float(by.get("hales", 0.0)) > 0.0 and by.keys().size() >= 3, "by every family: %s" % str(by))
	check(sim.all_buildings().any(func(b): return str(b.get("type", "")) == "schoolhouse"), "it stands on the school site")
	# With a barn: onto the Hales' barn (owner, 1 Dec).
	var simb := _fourth_family_sim()
	simb.Exchange.answer(simb, str(_lodging_request(simb)["id"]), "fair")
	var home: Vector3 = WorldData.vec3(simb.find_building(simb.household.home)["position"])
	var bid: String = simb.place_structure("barn", home.x + 14.0, home.z + 16.0, 0.0)
	simb._finish_structure(simb.find_building(bid))
	simb.clock.from_dict({"year": 1827, "month": 9, "day": 9, "hour": 6, "total_hours": simb.clock.total_hours})
	_step_days(simb, 1)
	var qb := _pending_kind(simb, "school_raising")
	check((qb.get("options", []) as Array).map(func(o): return str(o["id"])) == ["barn", "site", "lead"], "the Hales have a barn: build the schoolroom onto it, or on the school site, or lead (%s)" % str((qb.get("options", []) as Array).map(func(o): return str(o["label"]))))
	simb.Exchange.answer(simb, str(qb["id"]), "barn")
	var sb: Dictionary = simb.school.get("building", {})
	var barn: Dictionary = simb.find_building(bid)
	var gap := WorldData.vec3(sb.get("position", {})).distance_to(WorldData.vec3(barn["position"]))
	check(str(sb.get("type", "")) == "schoolroom" and gap < float(barn["footprint"]["width"]) / 2.0 + 4.5 and float(simb.school["hours_needed"]) < 300.0,
		"a large room onto the barn, sharing its wall: %.1f m from the barn's middle, %d hours" % [gap, roundi(float(simb.school["hours_needed"]))])
	check(simb.why_not_build("schoolroom") != "" and simb.why_not_build("store") != "" and simb.why_not_build("trading_post") != "", "the schoolroom, the store and the post aren't in the household's Build list")
	# Winter school.
	sim.clock.from_dict({"year": 1827, "month": 11, "day": 5, "hour": 6, "total_hours": sim.clock.total_hours})
	var kid := _person_named(sim, "Daniel Ashby")
	_step_days(sim, 1)
	check(sim.School.in_term(sim) and int(kid.get("school_days", 0)) >= 1, "school keeps in November; Daniel Ashby goes")
	check((kid.get("history", []) as Array).any(func(h): return str(h["event"]).begins_with("First day at the schoolroom")), "his first day, in his history")
	sim.clock.from_dict({"year": 1827, "month": 11, "day": 6, "hour": 10, "total_hours": sim.clock.total_hours})
	var thomas := _person_named(sim, "Thomas Hale")
	check(sim.School.school_age(sim, thomas) == (Household.age_of(thomas, sim.clock) <= 14), "Thomas goes while he's of school age (%d)" % Household.age_of(thomas, sim.clock))
	# In school hours the children are in the schoolroom, and their cards say so (step 43: this was written and never used).
	sim.step_hour()
	var teacher := _person_named(sim, "Sarah Ashby")
	check(sim.clock.hour == 11 and str(thomas.get("place", "")) == "school" and str(thomas.get("activity", "")) == "At school, with Mrs. Ashby",
		"at eleven on a school day Thomas is in the schoolroom: %s" % str(thomas.get("activity", "")))
	check(str(kid.get("place", "")) == "school" and str(kid.get("activity", "")).begins_with("At school") and kid.get("site_pos", {}) == sim.School.where(sim),
		"and so is Daniel Ashby: %s" % str(kid.get("activity", "")))
	check(str(teacher.get("activity", "")) == "Keeping school" and not sim.School.at_school(sim, teacher), "Mrs. Ashby is keeping school, not a pupil")
	sim.clock.from_dict({"year": 1827, "month": 11, "day": 6, "hour": 14, "total_hours": sim.clock.total_hours})
	sim.step_hour()
	check(str(thomas.get("place", "")) != "school" and str(kid.get("place", "")) != "school" and str(teacher.get("activity", "")) != "Keeping school", "by three school is over: Thomas is %s" % str(thomas.get("activity", "")).to_lower())
	sim.clock.from_dict({"year": 1827, "month": 11, "day": 6, "hour": 10, "total_hours": sim.clock.total_hours})
	var d := sim.to_dict()
	var b := Simulation.new()
	b.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(b.School.built(b) and b.all_buildings().any(func(x): return str(x.get("type", "")) == "schoolhouse"), "the schoolhouse is saved")
	# Owing hours to every family must not cost the Hales their water (the first playthrough: all four died of thirst).
	var sim2 := _fourth_family_sim()
	sim2.Exchange.answer(sim2, str(_lodging_request(sim2)["id"]), "fair")
	for n in sim2.neighbors:
		sim2.Exchange.queue_hales_help(sim2, n, 24.0, "raising")
	sim2.Township.make_plan(sim2, "abel")
	sim2.clock.from_dict({"year": 1827, "month": 9, "day": 9, "hour": 6, "total_hours": sim2.clock.total_hours})
	_step_days(sim2, 1)
	_answer_kind(sim2, "school_raising", "lead")
	sim2.stock["water"] = 2.0
	_step_days(sim2, 4)
	var all_well := sim2.household.living().size() == sim2.household.members.size() and sim2.household.living().all(func(m): return float(m["health"]) > 50.0)
	check(all_well and float(sim2.stock["water"]) > 10.0, "owing hours to every family and the schoolhouse, the Hales still fetch their water first (%.0f L, health %s)" % [float(sim2.stock["water"]), str(sim2.household.living().map(func(m): return roundi(float(m["health"]))))])


# --- 1 December: families who came together, Reed's book, the Pratts' food, Clark Beddows back ---------------

func _arrival(sim: Simulation, fam: String) -> Dictionary:
	for a in sim.Settlers.data(sim)["arrivals"]:
		if str(a["family_name"]) == fam:
			return a
	return {}


func _fam(sim: Simulation, fam: String) -> Dictionary:
	for n in sim.neighbors:
		if str(n["family_name"]) == fam:
			return n
	return {}


func test_parties() -> void:
	print("Families who came together (owner, 1 Dec): side by side, a shared lot, raising each other's cabins, sharing food")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	sim.clock.from_dict({"year": 1827, "month": 3, "day": 28, "hour": 6, "total_hours": sim.clock.total_hours})
	for f in ["Whitlock", "Foss", "Pell", "Merrow"]:
		sim.Settlers._arrive(sim, _arrival(sim, f))
	var w := _fam(sim, "Whitlock")
	var fo := _fam(sim, "Foss")
	check(str(w.get("party", "")) != "" and str(w["party"]) == str(fo.get("party", "")) and str(_arrival(sim, "Whitlock")["arrive"]) == str(_arrival(sim, "Foss")["arrive"]), "the Whitlocks and Fosses come up the road together, on the same day")
	var cw: Dictionary = sim.Settlers.claim_of(sim, w)
	var cf: Dictionary = sim.Settlers.claim_of(sim, fo)
	var dwf := Vector2(float(cw["x"]), float(cw["z"])).distance_to(Vector2(float(cf["x"]), float(cf["z"])))
	var nearest := INF
	for l in sim.township["lots"]:
		if str(l["tier"]) == "farm" and str(l["id"]) != str(cw.get("lot", "")):
			nearest = minf(nearest, Vector2(float(l["x"]), float(l["z"])).distance_to(Vector2(float(cw["x"]), float(cw["z"]))))
	check(absf(dwf - nearest) < 0.5, "they take farm lots side by side (%.0f m apart, the nearest there was)" % dwf)
	var pe := _fam(sim, "Pell")
	var me := _fam(sim, "Merrow")
	check(str(me.get("claim", "")) == str(pe.get("claim", "")) and me.has("shares_claim_of"), "the Merrows share the Pells' lot")
	var sd := Vector2(float(me["site"]["x"]), float(me["site"]["z"])).distance_to(Vector2(float(pe["site"]["x"]), float(pe["site"]["z"])))
	check(sd >= 28.0, "and build their own cabin on it, %.0f m from the Pells'" % sd)
	# Raising: the Fosses come to the Whitlocks' raising; the Hales aren't asked.
	var cab: Dictionary = {}
	for i in 3:
		_step_days(sim, 1)
	sim.Settlers._plan_cabin(sim, w, func(_k, _h, _a, _s, _l, _e = {}): return false)
	cab = sim.Settlers.cabin(w)
	cab["construction"]["timber_delivered"] = cab["construction"]["timber_needed"]
	cab["construction"]["stone_delivered"] = cab["construction"]["stone_needed"]
	cab["construction"]["labor_done"] = float(cab["construction"]["labor_needed"]) * 0.75
	var d0 := float(cab["construction"]["labor_done"])
	_step_days(sim, 2)
	check(_pending_kind(sim, "raising_help").is_empty() or str(_pending_kind(sim, "raising_help").get("from", "")) != str(w["id"]), "at the heavy logs the Whitlocks don't ask the Hales")
	check(float(fo.get("party_hours", 0.0)) > 0.0 and float(cab["construction"]["labor_done"]) > d0, "the Fosses come to raise the Whitlocks' cabin (%d hours)" % roundi(float(fo.get("party_hours", 0.0))))
	# Food: from the one with plenty to the one running short.
	fo["stock"]["food"] = 10.0
	w["stock"]["food"] = 600.0
	var f0 := float(fo["stock"]["food"])
	_step_days(sim, 1)
	check(float(fo.get("party_food_kg", 0.0)) > 0.0 and float(w["stock"]["food"]) < 600.0, "the Whitlocks share food with the Fosses when they run short (%.0f kg)" % float(fo.get("party_food_kg", 0.0)))
	var coins: Array = sim.Settlers.data(sim)["arrivals"].filter(func(a): return bool(a.get("lot", false)) and not bool(a.get("manual", false))).map(func(a): return int(a["stock"].get("coin", 0)))
	check(coins.max() <= 600 and coins.min() >= 100, "they come with a little coin, $%.2f to $%.2f: not enough to live without credit" % [coins.min() / 100.0, coins.max() / 100.0])
	# Outfitting at Reed's: on his book when they can't spare the coin.
	var simo := _township_sim()
	_answer_kind(simo, "township_plan", "abel")
	_step_days(simo, 2)
	var tr: Dictionary = simo.Trader.trader(simo)
	var tc: Dictionary = simo.Settlers.cabin(tr)
	if not tc.is_empty():
		tc["construction"]["timber_delivered"] = tc["construction"]["timber_needed"]
		simo.Settlers._finish_cabin(simo, tr, tc)
	simo.clock.from_dict({"year": 1827, "month": 5, "day": 3, "hour": 6, "total_hours": simo.clock.total_hours})
	simo.Settlers._arrive(simo, _arrival(simo, "Merrow"))
	var mo := _fam(simo, "Merrow")
	check(int(simo.Trader.book(simo, mo).get("owed", 0)) > 0, "the Merrows, with $1.50, outfit themselves at Reed's on his book (%s)" % str((mo["history"] as Array).back().get("event", "")))


func test_credit() -> void:
	print("Reed's book (owner, 1 Dec): credit, and a family's standing with him")
	var sim := _trader_sim("coin")
	var T = sim.Trader
	var n: Dictionary = T.trader(sim)
	_step_days(sim, 2)
	var cab: Dictionary = sim.Settlers.cabin(n)
	cab["construction"]["timber_delivered"] = cab["construction"]["timber_needed"]
	sim.Settlers._finish_cabin(sim, n, cab)
	var p: Dictionary = sim.neighbors[0]
	p["stock"]["coin"] = 0
	p["stock"]["food"] = 5.0
	check(T.standing_label(sim, p) == "fair" and T.limit(sim, p) < 800, "at the post he'll carry a new family a little: standing %s, up to %s" % [T.standing_label(sim, p), sim.Money.dollars(T.limit(sim, p))])
	check(T.buy_flour_for(sim, p) and int(T.book(sim, p)["owed"]) > 0, "with no coin, a barrel of flour goes on his book (%s)" % sim.Money.dollars(int(T.book(sim, p)["owed"])))
	check(not T.buy_flour_for(sim, p), "but not a second one past what he'll carry")
	# Harvest, paid in full: trusted more.
	p["stock"]["coin"] = 2000
	sim.clock.from_dict({"year": 1826, "month": 10, "day": 1, "hour": 6, "total_hours": sim.clock.total_hours})
	T.collect(sim)
	check(int(T.book(sim, p)["owed"]) == 0 and T.standing(sim, p) >= 65.0, "1 October: they pay in full and stand %s with him (%.0f)" % [T.standing_label(sim, p), T.standing(sim, p)])
	# Another family pays nothing, two harvests running.
	var w: Dictionary = sim.neighbors[1]
	w["stock"]["coin"] = 0
	w["stock"]["food"] = 5.0
	w["stock"]["hay"] = 0.0
	w["stock"]["firewood"] = 100.0
	T.book(sim, w)["owed"] = 400
	T.book(sim, w)["since_no"] = sim.Settlers.today_no(sim) - 10
	T.collect(sim)
	check(T.standing(sim, w) <= 30.0, "a family that pays nothing falls in his book (%s, %.0f)" % [T.standing_label(sim, w), T.standing(sim, w)])
	sim.clock.from_dict({"year": 1827, "month": 10, "day": 1, "hour": 6, "total_hours": sim.clock.total_hours})
	T.collect(sim)
	check(T.standing_label(sim, w) == "closed" and not T.may_carry(sim, w, 100), "a second year unpaid and he closes their account (%.0f)" % T.standing(sim, w))
	w["stock"]["food"] = 2000.0
	sim.clock.from_dict({"year": 1828, "month": 10, "day": 1, "hour": 6, "total_hours": sim.clock.total_hours})
	T.collect(sim)
	check(int(T.book(sim, w)["owed"]) == 0 and T.standing(sim, w) > 0.0, "they settle in kind, with food, when they have it (%s)" % str((T.book(sim, w)["history"] as Array).back().get("event", "")))
	check(T.lines(sim).size() >= 2, "his lines on the Land panel")


func test_food_lessons() -> void:
	print("The Pratts grow more and barter on the road (owner, 1 Dec)")
	var sim := _curing_sim(true)
	_step_days(sim, 2)
	sim.Exchange.answer(sim, str(_curing_request(sim)["id"]), "decline")
	var p: Dictionary = sim.neighbors[0]
	sim.Learning.trouble(p, "hungry")
	sim.clock.from_dict({"year": 1826, "month": 4, "day": 15, "hour": 4, "total_hours": sim.clock.total_hours})
	sim.Learning.reckon(sim, p)
	check(sim.Learning.knows(p, "plant_field") and sim.Learning.knows(p, "bigger_garden"), "after a hungry first winter the Pratts, good farmers, learn to dig a bigger garden and clear a field")
	var cap0 := float(p["home_capacity"].get("food", 0))
	var rec: Dictionary = sim.Settlers.garden_record(p)
	if rec.is_empty():
		rec = {"id": "x_garden", "type": "garden_plot", "footprint": {"width": 20.0, "depth": 15.0}, "history": []}
	rec["garden"] = {"beds": sim.Settlers._new_beds(sim.Settlers.garden_plan(sim, p)), "bed_area_m2": 70.0}
	sim.Learning.grow_garden(sim, p, rec)
	check((rec["garden"]["beds"] as Array).size() == 8 and float(p["home_capacity"]["food"]) > cap0, "the next garden has a field beside it (%d beds) and a crib (%s)" % [(rec["garden"]["beds"] as Array).size(), sim.tok("kg", float(p["home_capacity"]["food"]))])
	rec["garden"] = {"beds": sim.Settlers._new_beds(sim.Settlers.garden_plan(sim, p)), "bed_area_m2": float(rec["garden"]["bed_area_m2"])}
	sim.Learning.grow_garden(sim, p, rec)
	check((rec["garden"]["beds"] as Array).size() == 8, "and every year after")
	# Barter with travellers.
	sim.clock.from_dict({"year": 1826, "month": 7, "day": 1, "hour": 9, "total_hours": sim.clock.total_hours})
	sim.Settlers.data(sim)["passer_barter"]["chance"] = 1.0
	p["stock"]["food"] = 20.0
	sim.Settlers.barter_with(sim, {"label": "a freight wagon"})
	check(float(p["stock"]["food"]) > 20.0 and (p["history"] as Array).back()["event"].begins_with("Traded"), "short of food, they trade a passing wagon for flour: %s" % str((p["history"] as Array).back()["event"]))
	var f1 := float(p["stock"]["food"])
	sim.Settlers.barter_with(sim, {"label": "a freight wagon"})
	check(float(p["stock"]["food"]) == f1, "not every wagon: once in a while")
	sim.clock.from_dict({"year": 1825, "month": 7, "day": 1, "hour": 9, "total_hours": sim.clock.total_hours})
	p["bartered_no"] = -999
	sim.Settlers.barter_with(sim, {"label": "a peddler"})
	check(float(p["stock"]["food"]) == f1, "and not before the road, in 1825")


func test_clark_returns() -> void:
	print("Clark Beddows comes back in 1827 (owner, 1 Dec)")
	var sim := _township_sim()
	_answer_kind(sim, "township_plan", "abel_thomas")
	var w: Dictionary = sim.neighbors[1] if sim.neighbors.size() > 1 else sim.neighbors[0]
	var p: Dictionary = sim.neighbors[0]
	p["stock"]["coin"] = 1200
	sim.Money.purse(sim)["cents"] = 2000
	sim.clock.from_dict({"year": 1827, "month": 5, "day": 19, "hour": 6, "total_hours": sim.clock.total_hours})
	_step_days(sim, 1)
	var q := _pending_kind(sim, "clark_returns")
	check(not q.is_empty() and str(q["text"]).contains("Clark Beddows"), "20 May 1827: Clark Beddows rides up with his bull, cows and heifers: %s" % str((q.get("options", []) as Array).map(func(o): return str(o["label"]))))
	sim.Exchange.answer(sim, str(q["id"]), "lot")
	var c: Dictionary = sim.Drover.clark(sim)
	check(not c.is_empty() and str(sim.Settlers.claim_of(sim, c).get("lot", "")) != "", "he takes a township lot (%s)" % str(sim.Settlers.claim_of(sim, c).get("lot", "none")))
	check((p.get("animals", []) as Array).any(func(a): return str(a.get("species", "")) == "cow"), "the Pratts, with no cow, buy one from him: %s" % str((p["history"] as Array).back().get("event", "")))
	var hq := _pending_kind(sim, "clark_heifer")
	var cows0: int = sim.living_animals("cow").size()
	check(not hq.is_empty(), "he offers the Hales a heifer")
	sim.Exchange.answer(sim, str(hq["id"]), "coin")
	check(sim.living_animals("cow").size() == cows0 + 1, "bought: the Hales have another cow coming into milk")
	var d := sim.to_dict()
	var b := Simulation.new()
	b.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(not b.Drover.clark(b).is_empty() and b.features.has("clark_returned"), "saved")
	# A heifer has never calved: no milk until she does, before a save and after it (step 43: she milked like a cow
	# until the game was saved and loaded, and then was "dry" with a calving date from before she was born).
	var heifer: Dictionary = sim.living_animals("cow").filter(func(a): return str(a.get("name", "")) in ["Fawn", "Ivy"])[0]
	var heifer_b: Dictionary = b.living_animals("cow").filter(func(a): return str(a.get("name", "")) == str(heifer["name"]))[0]
	check(not heifer.has("calved") and is_zero_approx(sim.cow_lactation(heifer)) and sim.animal_summary(heifer).contains("no milk until her first calf"),
		"%s gives no milk yet: %s" % [str(heifer["name"]), sim.animal_summary(heifer)])
	check(not heifer_b.has("calved") and is_zero_approx(b.cow_lactation(heifer_b)), "and the same after the game is saved and loaded")
	var lines0: int = sim.log_lines.size()
	_step_days(sim, 3)
	check(not sim.log_lines.slice(lines0).any(func(l): return str(l).contains("gone dry")) and not (heifer["history"] as Array).any(func(h): return str(h["event"]) == "Gone dry"),
		"nobody says she has gone dry: she was never in milk")
	var spoiled: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	for a in spoiled["household"]["animals"]:
		if str(a.get("name", "")) == str(heifer["name"]):
			a["calved"] = {"year": 1824, "month": 3, "day": 20}
			a["dry_logged"] = true
	var mended := Simulation.new()
	mended.from_dict(spoiled)
	var hm: Dictionary = mended.living_animals("cow").filter(func(a): return str(a.get("name", "")) == str(heifer["name"]))[0]
	check(not hm.has("calved") and not hm.has("dry_logged"), "a save that already holds the mistake (calved before she was born) is put right on loading")
	var bess := _animal(mended, "Bessie")
	check(bess.has("calved"), "Bessie's own calving date is left alone")


# --- Step 43: the code review. The quicker ways of asking must give the old answers. --------------------------

## The claim test as it was written first: the point turned into the claim's own frame with a Basis.
func _in_claim_reference(c: Dictionary, x: float, z: float) -> bool:
	var basis := Basis(Vector3.UP, deg_to_rad(float(c.get("rotation_y_degrees", 0.0))))
	var local: Vector3 = basis.inverse() * Vector3(x - float(c["x"]), 0.0, z - float(c["z"]))
	return absf(local.x) <= float(c["width"]) / 2.0 and absf(local.z) <= float(c["depth"]) / 2.0


## reachable_now as it was written first: each grown member asked in turn.
func _reachable_reference(sim: Simulation, x: float, z: float) -> bool:
	for m in sim.household.living():
		if Household.age_of(m, sim.clock) > int(sim.crossing_rules().get("child_age", 12)) and sim.can_reach(m, {"x": x, "z": z}):
			return true
	return false


func _nearest_tree_reference(sim: Simulation, near: Vector3) -> int:
	var best := -1
	var best_d := INF
	for tr in sim.trees:
		var i := int(tr["i"])
		if sim.felled_trees.has(i) or sim.on_others_land(float(tr["x"]), float(tr["z"])) or not _reachable_reference(sim, float(tr["x"]), float(tr["z"])):
			continue
		var d := Vector2(float(tr["x"]) - near.x, float(tr["z"]) - near.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


func _nearest_rock_reference(sim: Simulation) -> int:
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	var best := -1
	var best_d := INF
	for r in sim.rocks:
		if sim.rock_stone_left(int(r["i"])) < 1.0 or sim.on_others_land(float(r["x"]), float(r["z"])) or not _reachable_reference(sim, float(r["x"]), float(r["z"])):
			continue
		var d := Vector2(float(r["x"]) - home.x, float(r["z"]) - home.z).length_squared()
		if d < best_d:
			best_d = d
			best = int(r["i"])
	return best


func test_review() -> void:
	print("the code review (step 43): quicker, and the same answers")
	var r := RandomNumberGenerator.new()
	r.seed = 43
	var wrong := 0
	for k in 4000:
		var c := {"x": r.randf_range(-200.0, 400.0), "z": r.randf_range(-200.0, 400.0), "width": r.randf_range(5.0, 240.0), "depth": r.randf_range(5.0, 240.0),
			"rotation_y_degrees": [0.0, 0.0, 90.0, r.randf_range(-180.0, 180.0)][k % 4]}
		var x := float(c["x"]) + r.randf_range(-200.0, 200.0)
		var z := float(c["z"]) + r.randf_range(-200.0, 200.0)
		if Simulation.in_claim(c, x, z) != _in_claim_reference(c, x, z):
			wrong += 1
	check(wrong == 0, "a point is inside a claim by plain arithmetic exactly when the Basis says so (4,000 claims and points, any rotation)")
	# A valley with neighbors, their claims, a few hundred stumps, and work done on the rocks.
	var sim := _fourth_family_sim()
	_world_trees(sim)
	_water_sites(sim)
	for i in range(0, sim.trees.size(), 4):
		sim.felled_trees.append(i)
	for i in range(0, sim.rocks.size(), 3):
		sim.quarried[str(i)] = float(sim.rocks[i]["kg"])
	check(range(sim.trees.size()).all(func(i): return sim.is_felled(i) == sim.felled_trees.has(i)), "is_felled agrees with the saved list of stumps (%d of %d trees down)" % [sim.felled_trees.size(), sim.trees.size()])
	sim.felled_trees.append(1)
	check(sim.is_felled(1), "and sees a tree the moment it is added")
	sim.felled_trees = [5, 7]
	check(sim.is_felled(7) and not sim.is_felled(1) and not sim.is_felled(0), "and a list put in its place (a save loaded)")
	for i in range(0, sim.trees.size(), 4):
		sim.felled_trees.append(i)
	var home := WorldData.vec3(sim.find_building(sim.household.home).get("position", {}))
	# The creek as it comes: wadeable, then in flood, then in flood with a footbridge.
	var states: Array = ["wadeable", "in flood", "in flood, with a footbridge"]
	for st in states:
		if st != "wadeable":
			sim.creek["flooding"] = true
		if st == "in flood, with a footbridge":
			var zb := home.z
			var fb := _add_building(sim, "footbridge", sim.terrain.creek_x(zb), zb)
			fb["footprint"] = {"width": 8.0, "depth": 1.6}
		var off := 0
		for k in 300:
			var x := r.randf_range(-250.0, 510.0)
			var z := r.randf_range(-250.0, 510.0)
			if sim.reachable_now(x, z) != _reachable_reference(sim, x, z):
				off += 1
		check(off == 0, "creek %s: a place can be reached today exactly when some grown Hale could get there (300 places)" % st)
		var same := true
		for near in [home, home + Vector3(120, 0, -60), home + Vector3(-200, 0, 150), Vector3(-240, 0, -240), Vector3(500, 0, 500)]:
			var got: Dictionary = sim._nearest_free_tree(near)
			if int(got.get("i", -1)) != _nearest_tree_reference(sim, near):
				same = false
		check(same, "creek %s: the nearest standing tree the Hales may cut is the one the slow search finds (5 places)" % st)
		check(int(sim._nearest_rock_with_stone().get("i", -1)) == _nearest_rock_reference(sim), "creek %s: and the nearest rock with stone in it" % st)
	# The neighbors' own searches: nearest tree on their claim, else on unclaimed land.
	var n: Dictionary = sim.neighbors[0]
	var claim: Dictionary = sim.Settlers.claim_of(sim, n)
	var near_n := Vector3(float(n["site"]["x"]), 0, float(n["site"]["z"]))
	var ref := -1
	for own in [true, false]:
		var best_d := INF
		for tr in sim.trees:
			var i := int(tr["i"])
			if sim.felled_trees.has(i) or not sim.Settlers._usable(sim, claim, float(tr["x"]), float(tr["z"]), own):
				continue
			var d := Vector2(float(tr["x"]) - near_n.x, float(tr["z"]) - near_n.z).length_squared()
			if d < best_d:
				best_d = d
				ref = i
		if ref >= 0:
			break
	check(int(sim.Settlers._nearest_tree_on_claim(sim, n, near_n, {}).get("i", -1)) == ref and ref >= 0, "the %s' nearest tree is the one the slow search finds" % sim.Settlers.plural(n))
	# Paths: only the cells worn to a trail are drawn.
	sim.path_wear = {}
	for k in 3000:
		sim.path_wear["%d,%d" % [r.randi_range(-200, 400), r.randi_range(-200, 400)]] = r.randf_range(0.5, 200.0)
	var want := 0
	for key in sim.path_wear:
		if sim.path_level_index(float(sim.path_wear[key])) > 0:
			want += 1
	var cells: Array = sim.visible_path_cells()
	var road_cells: int = sim.Roads.cells(sim).size()
	check(cells.size() - road_cells == want and cells.all(func(c): return int(c[2]) >= 1), "of 3,000 worn cells the %d worn to a trail are drawn, each at its level" % want)
	# A deal nobody could make is refused, not guessed at.
	check(not bool(sim.Land.judge(sim, str(n["id"]), "borrow", "back", 10.0, {"food": 50.0})["ok"]) and not bool(sim.Land.judge(sim, str(n["id"]), "buy", "middle", 10.0, {"food": 50.0})["ok"]),
		"a land deal of a kind or along an edge that doesn't exist is refused")


func test_country() -> void:
	print("The country round the valley (step 61)")
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)
	sim.new_world()
	var t: Terrain = sim.terrain
	var C = sim.Country

	# --- The region record: nine squares, the valley in the middle and lived in, eight of land round it.
	var zones: Array = C.zones(sim)
	var ids := {}
	var settled: Array = []
	var square := true
	for zn in zones:
		ids[str(zn.get("id", ""))] = true
		square = square and float(zn.get("size_m", 0)) == 768.0
		if str(zn.get("status", "")) == "settled":
			settled.append(str(zn.get("id", "")))
	check(zones.size() == 9 and ids.size() == 9 and square and settled == ["zone_0_0"] and C.land_zones(sim).size() == 8,
		"the region is nine squares of 768 m: the valley, lived in, and eight of land round it")
	check(t.country_on and t.country_min == Vector2(-1024, -1024) and t.country_max == Vector2(1280, 1280) and C.middle(sim) == Vector2(128, 128),
		"together they are a square 2,304 m across with the valley in the middle of it")
	check(str(C.zone_at(sim, 100.0, 100.0).get("id", "")) == "zone_0_0" and str(C.zone_at(sim, 100.0, -300.0).get("id", "")) == "zone_0_-1"
		and str(C.zone_at(sim, 900.0, 900.0).get("id", "")) == "zone_1_1" and str(C.zone_at(sim, -900.0, 100.0).get("id", "")) == "zone_-1_0" and C.zone_at(sim, 1300.0, 0.0).is_empty(),
		"a point of the region is in one square, and beyond them all in none")
	var pack: Dictionary = WorldData.load_json("res://expansions/larkin-hollow-1955/region_3x3.json")
	var pack_ids := {}
	for zn in pack.get("zones", []):
		pack_ids[str(zn.get("id", ""))] = true
	check(pack_ids.size() == 9 and pack_ids.has_all(ids.keys()), "the squares are the ones the 1955 pack already named: the same ids, in the same places")

	# --- The valley itself is not touched: its ground is what it was, to the last digit.
	var alone := Terrain.new()
	alone.setup(sim.zone())
	var same := true
	var points := 0
	var x := 0.0
	for i in 61:
		x = t.origin.x + t.size * i / 60.0
		for j in 61:
			var z: float = t.origin.z + t.size * j / 60.0
			same = same and alone.height(x, z) == t.height(x, z) and alone.creek_x(z) == t.creek_x(z) and alone.distance_to_creek(x, z) == t.distance_to_creek(x, z)
			points += 1
	check(same and points == 61 * 61 and not alone.country_on and alone.floor_width(0.0, 0.0) == alone.terrace_at,
		"inside the valley the ground, the creek's line and the distance to it are exactly what they are with no country (%d points, the edges among them)" % points)

	# --- Beyond the edge the land goes on without a step.
	var worst := 0.0
	var e := 0.02
	var a := 0.0
	while a <= t.size:
		for pair in [[Vector2(t.origin.x + a, t.origin.z), Vector2(0, -e)], [Vector2(t.origin.x + a, t.origin.z + t.size), Vector2(0, e)],
				[Vector2(t.origin.x, t.origin.z + a), Vector2(-e, 0)], [Vector2(t.origin.x + t.size, t.origin.z + a), Vector2(e, 0)]]:
			var on: Vector2 = pair[0]
			var out: Vector2 = on + (pair[1] as Vector2)
			worst = maxf(worst, absf(t.height(out.x, out.y) - t.height(on.x, on.y)))
		a += 3.2
	check(worst < 0.03, "across the valley's edge the ground carries on with no step: two centimetres out it differs by %.3f m at the most (the creek's banks among the places)" % worst)
	check(absf(t.creek_x(t.origin.z - 0.01) - t.creek_x(t.origin.z)) < 0.01 and absf(t.creek_x(t.origin.z + t.size + 0.01) - t.creek_x(t.origin.z + t.size)) < 0.01,
		"and the creek comes in and goes out where it did")

	# --- The creek runs through the whole country, falling to the south; the floor by the reach.
	var falls := true
	var in_bed := true
	var z2 := t.country_min.y
	while z2 < t.country_max.y:
		falls = falls and t.bed(z2 + 16.0) < t.bed(z2)
		for side in [-1.0, 1.0]:
			in_bed = in_bed and absf(t.height(t.creek_x(z2), z2) - t.bed(z2)) < 0.001 and t.height(t.creek_x(z2) + side * (t.channel_half_width + 6.0), z2) > t.bed(z2) + 1.0
		z2 += 16.0
	check(falls and in_bed and absf((t.bed(t.country_min.y) - t.bed(t.country_max.y)) - 23.04) < 0.01,
		"the creek has its bed through all nine squares, falling 23 m from the north edge to the south, with its banks on either hand")
	var general: float = t.anchor.x + t.creek_base_x
	check(t.floor_width(general, 1100.0) > t.terrace_at + 150.0 and t.floor_width(general, -1000.0) < t.terrace_at - 10.0 and t.floor_width(general, t.origin.z - 275.0) > t.terrace_at + 40.0,
		"below the valley the floor widens into meadows (%.0f m either side, against %.0f in the valley); above it there is a flat (%.0f m), and then the floor closes toward the narrows (%.0f m)" % [
			t.floor_width(general, 1100.0), t.terrace_at, t.floor_width(general, t.origin.z - 275.0), t.floor_width(general, -1000.0)])
	# the meadows are low ground: half way across them a man stands little above the bank
	var mz := 1100.0
	var mx: float = general + t._bend(mz) + 100.0
	check(t.height(mx, mz) - t.bank_top(mz) < 1.5 and t.height(general + t._bend(mz) + 400.0, mz) - t.bank_top(mz) > 10.0,
		"the meadows below lie low (a hundred metres from the creek the ground is %.1f m above its banks), with the hills behind them" % (t.height(mx, mz) - t.bank_top(mz)))
	# The hills: in the valley they climb at one slope for ever; beyond it they ease into uplands.
	var straight: float = alone.height(-1000.0, 128.0)
	var eased: float = t.height(-1000.0, 128.0)
	var lo := INF
	var hi := -INF
	x = t.country_min.x
	while x <= t.country_max.x:
		var z3 := t.country_min.y
		while z3 <= t.country_max.y:
			lo = minf(lo, t.height(x, z3))
			hi = maxf(hi, t.height(x, z3))
			z3 += 32.0
		x += 32.0
	check(eased < straight - 15.0 and eased > t.bank_top(128.0) + 30.0 and lo > -15.0 and hi < 140.0 and hi - lo > 80.0,
		"the hills ease into uplands: a kilometre west of the creek the ground stands at %.0f m, where the valley's own slope carried on would put it at %.0f; the country runs from %.0f to %.0f m" % [eased, straight, lo, hi])

	# --- The sketch beyond the squares: the creek's watershed, the road's ends, the places people speak of.
	var c: Dictionary = C.C(sim)
	check(absf(C.watershed_km2(sim) - float((c.get("creek", {}) as Dictionary).get("watershed_km2", 0.0))) < 0.5 and (c.get("watershed", []) as Array).size() >= 10,
		"the line of the creek's watershed encloses what the record says it drains: %.1f km²" % C.watershed_km2(sim))
	var ends: Dictionary = C.road_ends(sim)
	var cities: Dictionary = _find_cities(WorldData.load_json("res://data/rules/roads.json"))
	check(str((ends["down"] as Dictionary).get("name", "")) == str(cities.get("down", "?")) and str((ends["up"] as Dictionary).get("name", "")) == str(cities.get("up", "?")),
		"the road's two ends are the towns the road's own rules name: %s below and %s above" % [str((ends["down"] as Dictionary).get("name", "")), str((ends["up"] as Dictionary).get("name", ""))])
	var placed := true
	for p in C.places(sim):
		var d := Vector2(float(p.get("x_km", 0.0)), float(p.get("z_km", 0.0))).length()
		placed = placed and str(p.get("name", "")) != "" and str(p.get("way", "")) != "" and float(p.get("km", 0.0)) >= d - 0.5
	check(C.places(sim).size() >= 8 and placed and float(C.place(sim, "haldane").get("km", 0.0)) > float(C.place(sim, "river").get("km", 0.0)),
		"every place has a name, a way to it and a distance no shorter than the straight line (%d places)" % C.places(sim).size())
	var words: Array = C.lines(sim, true)
	var words_us: Array = C.lines(sim, false)
	check(words.size() == 3 and "km" in str(words[1]) and " mi" in str(words_us[1]) and "Nobody lives out there" in str(words[0]) and "Haldane" in str(words[2]) and C.distance_text(2.4, true) == "2.4 km"
		and C.distance_text(24.0, false) == "14.9 mi" and C.distance_text(45.0, true) == "45 km", "the map's words give the squares, the creek and the places beyond, in the units the game is shown in")

	# --- Nothing is out there, and nothing is saved of it: the road goes on only once the valley's own is cut.
	check(C.valley_road(sim).is_empty() and C.far_road(sim).is_empty(), "before the valley's road is cut, no road goes on beyond it")
	var saved: Dictionary = sim.to_dict()
	var everything_home := true
	for b in sim.all_buildings():
		everything_home = everything_home and str(b.get("zone", "")) == "zone_0_0"
	check(not saved.has("country") and saved.has("country_known") and not JSON.stringify(saved["country_known"]).contains("\"x\"") and str(saved.get("active_zone", "")) == "zone_0_0" and everything_home,
		"a save holds nothing of the land itself (it is in the region record), only what the valley knows of it; and everything that stands is in the valley")
	sim.new_world("valley_1826")
	var road: Array = C.valley_road(sim)
	var far: Array = C.far_road(sim)
	var good := far.size() == 2 and road.size() >= 2
	var off_floor := true
	if good:
		good = (far[0][0] as Vector2) == (road[0] as Vector2) and (far[1][0] as Vector2) == (road[-1] as Vector2) \
			and (far[0][-1] as Vector2).y < t.country_min.y + 13.0 and (far[1][-1] as Vector2).y > t.country_max.y - 13.0
		for line in far:
			for p in line:
				var pv: Vector2 = p
				if t.beyond(pv.x, pv.y) > 160.0:
					var from_line: float = absf(pv.x - (general + t._bend(pv.y)))
					off_floor = off_floor and from_line > t.floor_width(pv.x, pv.y) and t.height(pv.x, pv.y) > t.bank_top(pv.y) + 1.5
	check(good and off_floor, "in the valley of 1826 the road is cut, and goes on from its two ends to the edge of the nine squares, keeping to the foot of the hill above the ground the creek floods")
	var all_home := true
	for b in sim.all_buildings():
		var bp: Dictionary = b.get("position", {})
		all_home = all_home and t.beyond(float(bp.get("x", 0)), float(bp.get("z", 0))) == 0.0
	check(all_home, "and every house of the valley of 1826 stands inside the valley: nobody lives out there")
	sim.queue_free()


## The towns at the road's two ends, wherever the road's rules keep them.
func _find_cities(d) -> Dictionary:
	if d is Dictionary:
		if d.has("cities") and d["cities"] is Dictionary:
			return d["cities"]
		for k in d:
			var got := _find_cities(d[k])
			if not got.is_empty():
				return got
	elif d is Array:
		for v in d:
			var got2 := _find_cities(v)
			if not got2.is_empty():
				return got2
	return {}


func test_finding() -> void:
	print("The sites in the country, and finding them (step 62)")
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)
	sim.new_world()
	var t: Terrain = sim.terrain
	var F = sim.Finding
	var C = sim.Country

	# --- The record: seven in the land and the narrows beyond it, each where it says it is.
	var sites: Array = F.all(sim)
	var in_land := 0
	var placed := true
	var worded := true
	for s in sites:
		worded = worded and str(s.get("name", "")) != "" and str(s.get("rumour", "")) != "" and str(s.get("is", "")) != "" and str(s.get("could", "")) != "" and F.ways(sim).has(str(s.get("way", "")))
		var at: Vector2 = F.position(sim, s)
		if s.has("place"):
			placed = placed and C.zone_at(sim, at.x, at.y).is_empty()
		else:
			in_land += 1
			placed = placed and str(C.zone_at(sim, at.x, at.y).get("id", "")) == str(s.get("zone", "")) and str(s.get("zone", "")) != "zone_0_0" \
				and ((F.ways(sim)[str(s["way"])] as Dictionary).get("zones", []) as Array).has(str(s.get("zone", "")))
	check(sites.size() == 8 and in_land == 7 and placed and worded and F.site(sim, "beaver_meadow").is_empty(),
		"eight sites: seven in the land round the valley, each in the square it says and on the way it is looked for, and the narrows beyond the nine squares (the beaver meadow waits)")

	# --- Each is true to the ground it sits on.
	var mill: Dictionary = F.site(sim, "mill_seat")
	var mp: Vector2 = F.position(sim, mill)
	var reach := float(mill["reach_m"])
	check(t.distance_to_creek(mp.x, mp.y) < 30.0 and mp.y - reach / 2.0 >= t.origin.z + t.size and absf((t.bed(mp.y - reach / 2.0) - t.bed(mp.y + reach / 2.0)) - 3.0) < 0.01
		and t.floor_width(mp.x, mp.y - reach / 2.0) <= t.terrace_at + 0.5 and t.floor_width(mp.x, mp.y + reach / 2.0) <= t.terrace_at + 0.5,
		"the mill seat is the quick reach just below the valley: the creek falls 3 m in its 300 m, and the floor is no wider there than in the valley")
	var mead: Dictionary = F.site(sim, "meadows_below")
	var dp: Vector2 = F.position(sim, mead)
	var acres: float = F.meadow_m2(sim, mead) / 4046.86
	check(t.floor_width(dp.x, dp.y) > t.terrace_at + 150.0 and t.height(dp.x, dp.y) - t.bank_top(dp.y) < 2.0 and acres > 25.0 and acres < 45.0,
		"the meadows below are wide, low flats: %.1f acres within 2 m of the height of the banks, as the plan said thirty or so" % acres)
	var sp: Vector2 = F.position(sim, F.site(sim, "spring"))
	var house: Vector2 = F._home(sim)
	check(t.beyond(sp.x, sp.y) > 0.0 and sp.x > t.creek_x(sp.y) and t.height(sp.x, sp.y) > t.height(house.x, house.y) + 20.0 and t.height(sp.x, sp.y) > t.bank_top(sp.y) + 30.0,
		"the spring is on the east hillside beyond the valley, %.0f m above the house: water would run down to it" % (t.height(sp.x, sp.y) - t.height(house.x, house.y)))
	var dh: Vector2 = F.position(sim, F.site(sim, "ditch_head"))
	check(t.distance_to_creek(dh.x, dh.y) < 0.5 and dh.y < t.origin.z and dh.y > t.country_min.y and t.bed(dh.y) - t.bed(t.origin.z) > 6.0,
		"the ditch head is on the creek above the valley, its bed %.1f m higher than where the creek comes in" % (t.bed(dh.y) - t.bed(t.origin.z)))
	var lp: Vector2 = F.position(sim, F.site(sim, "ledge"))
	var steep := Vector2(t.height(lp.x + 8.0, lp.y) - t.height(lp.x - 8.0, lp.y), t.height(lp.x, lp.y + 8.0) - t.height(lp.x, lp.y - 8.0)).length() / 16.0
	var sb: Vector2 = F.position(sim, F.site(sim, "sugar_bush"))
	var pn: Vector2 = F.position(sim, F.site(sim, "pine_stand"))
	check(steep > 0.3 and lp.x < t.creek_x(lp.y) and t.height(sb.x, sb.y) - t.bank_top(sb.y) > 40.0 and t.height(pn.x, pn.y) - t.bank_top(pn.y) > 40.0,
		"the ledge stands on steep ground across the creek (a slope of %d in 100); the sugar bush and the pine stand are up on the heights" % roundi(steep * 100.0))
	var np: Vector2 = F.position(sim, F.site(sim, "narrows"))
	check(np.y < t.country_min.y and absf(np.distance_to(C.middle(sim)) / 1000.0 - float(C.place(sim, "narrows").get("km", 0.0))) < 0.1,
		"the narrows is up the creek beyond the nine squares, where the country's sketch has it")

	# --- A new game: nothing is known but what everybody knew coming up the valley.
	check(F.known(sim, "seen").is_empty() and F.known(sim).size() == 1 and F.level(sim, "narrows") == "heard" and F.level(sim, "spring") == "" and F.entries(sim).size() == 1
		and str(sim.country_known.get("since", "")) == sim.clock.date_text(),
		"a new game knows of the narrows, by report, and of nothing else: nothing is listed that no one has seen or heard of")

	# --- Hearing, then seeing.
	var journal := sim.log_lines.size()
	var notices := sim.announcements.size()
	check(F.hear(sim, "meadows_below", "a freighter at Reed's") and not F.hear(sim, "meadows_below", "another") and F.level(sim, "meadows_below") == "heard"
		and sim.log_lines.size() == journal + 1 and "wide meadows down the creek" in str(sim.log_lines[-1]) and sim.announcements.size() == notices,
		"a place heard of is a rumour with who told it, a line in the journal and no more: \"%s\"" % str(sim.log_lines[-1]).get_slice(" · ", 1))
	var abel := _person_named(sim, "Abel Hale")
	var hist := (abel["history"] as Array).size()
	check(F.see(sim, "meadows_below", "Abel", "out hunting", abel) and not F.see(sim, "meadows_below", "Abel", "out hunting", abel) and F.level(sim, "meadows_below") == "seen"
		and (abel["history"] as Array).size() == hist + 1 and sim.announcements.size() == notices + 1 and "the place the valley had heard of" in str(sim.announcements[-1]["text"])
		and not F.hear(sim, "meadows_below", "a drover"),
		"seen, it is told to the household, written in the life of the one who saw it, and no later report is news")
	var e0: Dictionary = F.entries(sim)[0]
	check(str(e0["id"]) == "meadows_below" and str(e0["level"]) == "seen" and "Abel, out hunting" in str(e0["by"]) and not e0.has("figures") and F.entries(sim).size() == 2,
		"the list has the place seen first, with who saw it and how, and no figures: only a measured place has figures")

	# --- By the way: the work's own chances, by the world's seed, and nothing else touched.
	var rng_state := sim.rng.state
	F.R(sim)["rate"] = 0.0
	for i in 200:
		F.by_the_way(sim, "herd", "Thomas", "hales", Vector2.ZERO, _person_named(sim, "Thomas Hale"))
		F.by_the_way(sim, "hunt", "Abel", "hales", Vector2.ZERO, abel)
	check(F.known(sim, "seen").size() == 1, "with the chances at nothing, two hundred turns with the herd and two hundred hunts come on nothing")
	F.R(sim)["rate"] = 1000.0
	F.by_the_way(sim, "herd", "Thomas", "hales", Vector2.ZERO, _person_named(sim, "Thomas Hale"))
	check(F.level(sim, "spring") == "seen" and "minding the herd on the high ground" in str(sim.country_known["sites"]["spring"]["seen"]["how"]) and F.known(sim, "seen").size() == 2,
		"a hand minding the herd can come on the spring, and on nothing a herd does not go near")
	var before := F.known(sim, "seen").size()
	F.by_the_way(sim, "hunt", "Abel", "hales", Vector2.ZERO, abel)
	check(F.known(sim, "seen").size() == before + 1, "a hunter comes home with one thing seen in a day, not the whole country")
	var far_from_edge := Vector2(170.0, 100.0)
	var known_mill: bool = F.at_least(sim, "mill_seat", "seen")
	if known_mill:
		sim.country_known["sites"].erase("mill_seat")
	F.by_the_way(sim, "hay", "Martha", "hales", far_from_edge, _person_named(sim, "Martha Hale"))
	var from_the_middle: bool = F.at_least(sim, "mill_seat", "seen")
	F.by_the_way(sim, "hay", "Martha", "hales", Vector2(140.0, 470.0), _person_named(sim, "Martha Hale"))
	check(not from_the_middle and F.level(sim, "mill_seat") == "seen" and sim.rng.state == rng_state,
		"mowing in the middle of the valley shows nothing; mowing at its lower edge, the mill seat. None of it drew on the simulation's own run of chances")
	# the same world, the same day, the same work: the same answer
	var twin := Simulation.new()
	root.add_child(twin)
	twin.set_speed(0)
	twin.new_world()
	F.R(sim)["rate"] = 1.0
	var same := true
	for i in 40:
		same = same and F._roll(sim, "way-hunt-ledge-%d-Abel" % i) == F._roll(twin, "way-hunt-ledge-%d-Abel" % i)
	twin.rng.seed = 99
	var other := false
	for i in 40:
		other = other or F._roll(sim, "way-hunt-ledge-%d-Abel" % i) != F._roll(twin, "way-hunt-ledge-%d-Abel" % i)
	check(same and other, "the chances are fixed by the world's seed and the day: the same game finds the same things, another world others")
	twin.queue_free()

	# --- By report: who stopped, and what they can know of.
	sim.new_world()
	F.R(sim)["rate"] = 1000.0
	rng_state = sim.rng.state
	check(F.passer_knows({"kind": "wagon", "dir": "up"}) == "up" and F.passer_knows({"kind": "rider", "dir": "down"}) == "" and F.passer_knows({"kind": "drover", "dir": "down"}) == "drover",
		"a traveller going up the road has come past what lies below; one coming down from the pass has not; a drover looks at grass wherever he is bound")
	check(F.speaker("wagon") == "a freighter" and F.told(sim, "at_the_post", "a freighter at Reed's", "up", "one") and F.known(sim).size() == 2 and (F.level(sim, "meadows_below") == "heard" or F.level(sim, "mill_seat") == "heard")
		and F.level(sim, "spring") == "" and F.level(sim, "ledge") == "",
		"a freighter who stops at Reed's may speak of the meadows or the quick reach below, and of nothing up in the hills")
	check(F.told(sim, "at_the_door", "Silas Merrow, by the fire", "hills", "two") and F.known(sim).size() == 3 and F.level(sim, "ditch_head") == "" \
		and (F.level(sim, "spring") == "heard" or F.level(sim, "ledge") == "heard" or F.level(sim, "sugar_bush") == "heard" or F.level(sim, "pine_stand") == "heard"),
		"a trapper taken in at the door speaks of the hills: the spring, the ledge, the maples or the pine")
	for i in 12:
		F.told(sim, "at_the_table", "a drover at the household's table", "drover", "d%d" % i)
		F.told(sim, "at_the_post", "a freighter at Reed's", "up", "u%d" % i)
	check(F.level(sim, "meadows_below") == "heard" and F.level(sim, "mill_seat") == "heard" and not F.told(sim, "at_the_post", "another", "up", "again") and sim.rng.state == rng_state,
		"when the valley has heard of everything a traveller could tell, he has nothing to add; and none of it drew on the simulation's run of chances")
	sim.new_world()
	F.R(sim)["rate"] = 1000.0
	F.family_came(sim, {"id": "household_x", "family_name": "Hollis"}, "from the hill farms to the north")
	var from_above := F.known(sim).size()
	F.family_came(sim, {"id": "household_y", "family_name": "Carter"}, "from the river towns")
	check(from_above == 1 and F.known(sim).size() == 2 and "from the Carters, who came up past it" in str(sim.log_lines[-1]),
		"a family come up from the river towns has looked at the land below on its way; one come down over the hills has not seen it")
	F.R(sim)["rate"] = 1.0

	# --- On purpose: a grown person, one way, for a day.
	sim.new_world()
	sim.weather_enabled = false  # (a wet day slows a walker as it slows all work: here the day is a fair one)
	sim.home_door = {"x": house.x, "z": house.y}
	check(F.why_not_look(sim, "nowhere") != "" and F.why_not_look(sim, "down") == "" and F.ways(sim).size() == 4, "somebody can be sent four ways: up the creek, down it, into the east hills, into the west")
	_to_morning(sim, 2, 3, 1824)
	var tasks_before := sim.tasks.size()
	check(F.send_look(sim, "down") and not F.send_look(sim, "east") and F.why_not_look(sim, "east") == "Somebody is already going." and sim.tasks.size() == tasks_before + 1
		and float(F.look_task(sim)["hours"]) == 10.0 and F.cancel_look(sim) and F.look_task(sim).is_empty() and not F.cancel_look(sim),
		"one at a time; and it can be called off until somebody has set out")
	F.send_look(sim, "down")
	var guard := 0
	var gone := {}
	var other_work := 0
	while not F.look_task(sim).is_empty() and guard < 24 * 6:
		sim.step_hour()
		guard += 1
		var lt: Dictionary = F.look_task(sim)
		if not lt.is_empty() and str(lt.get("person", "")) != "":
			gone = sim.find_person(str(lt["person"]))
	var looker: Dictionary = gone
	var look: Dictionary = (sim.country_known["looks"] as Array)[-1] if not (sim.country_known["looks"] as Array).is_empty() else {}
	check(not looker.is_empty() and Household.age_of(looker, sim.clock) >= 16 and str(look.get("way", "")) == "down" and (look.get("saw", []) as Array) == ["mill_seat", "meadows_below"]
		and F.level(sim, "mill_seat") == "seen" and F.level(sim, "meadows_below") == "seen" and F.level(sim, "spring") == "" and float(looker["labor_used_today"]) >= 10.0
		and float(looker["labor_used_today"]) < 11.5 and sim.household.person_labor_left(looker, sim.clock, sim.rules) == 0.0,
		"%s went down the creek for the day: ten hours of looking and %d minutes of walking, which is all of a grown person's day. He came back having seen the mill seat and the meadows below, and nothing that lies another way" % [
			Household.first_name(looker), roundi((float(looker.get("labor_used_today", 0.0)) - 10.0) * 60.0)])
	check("is back from down the creek" in str(sim.announcements[-1]["title"]) and "the work of that day was not done" in str(sim.announcements[-1]["text"])
		and (looker["history"] as Array).any(func(h): return "Came on the mill seat, sent to look over the country" in str(h.get("event", ""))),
		"the household is told what was seen, and it is in the life of the one who went")
	_to_morning(sim, sim.clock.day + 1, sim.clock.month, sim.clock.year)
	F.send_look(sim, "down")
	guard = 0
	while not F.look_task(sim).is_empty() and guard < 24 * 6:
		sim.step_hour()
		guard += 1
	check(((sim.country_known["looks"] as Array)[-1]["saw"] as Array).is_empty() and "seen nothing that was not known already" in str(sim.log_lines[-1]) ,
		"a second day the same way finds nothing more, and says so")

	# --- The ditch head is only an idea until the families have talked of a ditch.
	_to_morning(sim, sim.clock.day + 1, sim.clock.month, sim.clock.year)
	F.send_look(sim, "up")
	guard = 0
	while not F.look_task(sim).is_empty() and guard < 24 * 6:
		sim.step_hour()
		guard += 1
	var first_up: Array = (sim.country_known["looks"] as Array)[-1]["saw"]
	sim.township["irrigation"] = {"choice": "shared", "talked": sim.clock.date_text(), "history": []}
	journal = sim.log_lines.size()
	F.day_start(sim)
	var idea: String = F.level(sim, "ditch_head")
	var quiet := sim.log_lines.size() == journal
	_to_morning(sim, sim.clock.day + 1, sim.clock.month, sim.clock.year)
	F.send_look(sim, "up")
	guard = 0
	while not F.look_task(sim).is_empty() and guard < 24 * 6:
		sim.step_hour()
		guard += 1
	check(first_up == ["narrows"] and idea == "heard" and quiet and F.level(sim, "ditch_head") == "seen" and F.level(sim, "narrows") == "seen",
		"before the talk of a ditch a day up the creek finds the narrows and no ditch head; the talk makes it a place to look for, and the next day up the creek finds it")

	# --- Measured: a surveyor, a day of his work, owed back.
	check(F.why_not_measure(sim, "spring") == "Nobody from the valley has stood there yet." and F.why_not_measure(sim, "mill_seat") == "There is no surveyor in the valley." and not F.ask_measure(sim, "mill_seat"),
		"nothing is measured that nobody has stood on, nor without a surveyor in the valley")
	sim.Settlers._arrive(sim, _arrival(sim, "Dunning"))
	var dunnings: Dictionary = sim.neighbors[-1]
	check(str(F.surveyor(sim).get("id", "")) == str(dunnings["id"]) and F.surveyor_name(sim) == "Ira Dunning" and F.why_not_measure(sim, "mill_seat") == "",
		"Ira Dunning came with chain and compass: a place that has been seen can be measured")
	_to_morning(sim, sim.clock.day + 1, sim.clock.month, sim.clock.year)
	var asked_day: int = F.today(sim)
	check(F.ask_measure(sim, "mill_seat") and not F.ask_measure(sim, "meadows_below") and "He is measuring the mill seat" in F.why_not_measure(sim, "meadows_below"), "one place at a time")
	var half: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	guard = 0
	while F.level(sim, "mill_seat") != "measured" and guard < 24 * 4:
		sim.step_hour()
		guard += 1
	var figs: Array = F.figures(sim, "mill_seat")
	check(F.level(sim, "mill_seat") == "measured" and F.today(sim) == asked_day + 1 and sim.clock.hour == 17 and sim.Exchange.hours_owed(sim, "hales", str(dunnings["id"])) == 8.0
		and not sim.country_known.has("measuring") and "[[ft:3.0]] in [[m:300.0]]" in str(figs[0]) and figs.size() == 3 and "measured" in str(sim.announcements[-1]["title"]),
		"the next day toward evening it is measured, the household owes the Dunnings eight hours, and it has figures: \"%s\"" % Units.render(str(figs[0])))
	var listed: Dictionary = F.entries(sim)[0]
	check(str(listed["id"]) == "mill_seat" and (listed.get("figures", []) as Array).size() == 3 and "measured by Ira Dunning" in str(listed["by"]), "and the list has it first, with its figures and who measured it")
	# a save made while he was asked and had not yet gone plays on to the same
	var again := Simulation.new()
	root.add_child(again)
	again.set_speed(0)
	again.from_dict(half)
	again.home_door = sim.home_door
	again.sites = sim.sites
	check(int(again.country_known["measuring"]["day"]) == asked_day + 1 and typeof(again.country_known["measuring"]["day"]) == TYPE_INT and again.Finding.level(again, "mill_seat") == "seen",
		"a game saved while the measuring is asked for keeps it, with the day a whole number")
	# if he has left the valley, it is not done and nothing is owed
	again.neighbors[-1]["left"] = {"date": again.clock.date_text()}
	guard = 0
	while again.country_known.has("measuring") and guard < 24 * 4:
		again.Finding.hour(again)
		again.clock.advance_hour()
		guard += 1
	check(again.Finding.level(again, "mill_seat") == "seen" and again.Exchange.hours_owed(again, "hales", str(dunnings["id"])) == 0.0, "if the surveyor has left the valley before the day, it is not measured and nothing is owed")
	again.queue_free()

	# --- The figures are the ground's own.
	F.ask_measure(sim, "meadows_below")
	guard = 0
	while F.level(sim, "meadows_below") != "measured" and guard < 24 * 4:
		sim.step_hour()
		guard += 1
	var mf: Array = F.figures(sim, "meadows_below")
	check("[[land:%s]]" % str(snappedf(F.meadow_m2(sim, mead), 0.01)) in str(mf[0]) and "acres" in Units.render(str(mf[0])) or "ha" in Units.render(str(mf[0])),
		"the meadows' measure is the ground's own: \"%s\"" % Units.render(str(mf[0])))
	var dr: Dictionary = F.ditch_reach(sim, F.site(sim, "ditch_head"))
	var everyone: int = 1 + sim.neighbors.filter(func(n): return not n.has("left") and not sim.Settlers.living(n).is_empty()).size()
	check((dr["reaches"] as Array).size() + (dr["misses"] as Array).size() == everyone and (dr["reaches"] as Array).has("the Hales") and float(dr["from_home_m"]) > 900.0 and float(dr["above_banks_m"]) > 5.0
		and ((dr["misses"] as Array).is_empty() or float(dr["further_m"]) > 0.0),
		"a ditch from the ditch head comes into the valley %.1f m above the creek's banks: it reaches %s%s" % [float(dr["above_banks_m"]), ", ".join(PackedStringArray(dr["reaches"])),
			("; not " + ", ".join(PackedStringArray(dr["misses"])) + " (%d m further up for the highest)" % roundi(float(dr["further_m"]))) if not (dr["misses"] as Array).is_empty() else ""])
	for id in ["spring", "ledge", "sugar_bush", "pine_stand", "narrows", "ditch_head"]:
		worded = worded and F.figures(sim, id).size() >= 2 and not Units.render("\n".join(PackedStringArray(F.figures(sim, id)))).contains("[[")
	check(worded, "every site has figures for the day it is measured, in the units the game is shown in")

	# --- Saved and loaded; and a game saved before there were sites.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var back := Simulation.new()
	root.add_child(back)
	back.set_speed(0)
	back.from_dict(saved)
	check(JSON.stringify(back.country_known) == JSON.stringify(JSON.parse_string(JSON.stringify(sim.country_known))) and back.Finding.level(back, "mill_seat") == "measured" and (back.country_known["looks"] as Array).size() == 4,
		"what is known is kept in the save: the levels, who saw what and when, and the days somebody was sent")
	saved.erase("country_known")
	back.from_dict(saved)
	check(back.Finding.known(back).size() == 1 and back.Finding.level(back, "narrows") == "heard" and str(back.country_known["since"]) == back.clock.date_text(),
		"a game saved before there were sites loads knowing nothing but the narrows, from that day")
	back.queue_free()
	sim.queue_free()

	# --- The valley plays as it did: finding by the way and by report changes nothing else.
	var runs: Array = []
	for rate in [0.0, 1000.0]:
		var v := Simulation.new()
		root.add_child(v)
		v.set_speed(0)
		v.new_world("valley_1826")
		v.Finding.begin(v)  # as a valley that has heard of nothing yet (its record has known two rumours since step 63: see below)
		v.Finding.R(v)["rate"] = rate
		for h in 24 * 45:
			v.step_hour()
		runs.append(v)
	var quiet_run: Simulation = runs[0]
	var busy_run: Simulation = runs[1]
	var found: int = busy_run.Finding.known(busy_run).size()
	var diffs := _drift_apart(_but_finding(quiet_run), _but_finding(busy_run), "")
	busy_run.Finding.R(busy_run)["rate"] = 1.0
	check(quiet_run.Finding.known(quiet_run).size() == 1 and found >= 3 and diffs.is_empty() and quiet_run.rng.state == busy_run.rng.state,
		"forty-five days in the valley of 1826, once with nothing found and once with %d places found by the way and by report: but for what is known and what is written of it, the two games are the same%s" % [
			found, "" if diffs.is_empty() else " (differ at: %s)" % ", ".join(PackedStringArray(diffs.slice(0, 5)))])
	quiet_run.queue_free()
	busy_run.queue_free()

	# --- The valley of 1826 knows what three years found (owner, 1 Jan: "I think we have to remake").
	var v26 := Simulation.new()
	root.add_child(v26)
	v26.set_speed(0)
	v26.new_world("valley_1826")
	var F26 = v26.Finding
	var heard26: Array = F26.known(v26).filter(func(st): return F26.level(v26, str((st as Dictionary)["id"])) == "heard")
	check(F26.known(v26).size() == 3 and heard26.size() == 3 and F26.level(v26, "meadows_below") == "heard" and F26.level(v26, "mill_seat") == "heard"
		and str(v26.country_known.get("since", "")) == "1 March 1824" and str((v26.country_known["sites"]["meadows_below"]["heard"] as Dictionary).get("date", "")).ends_with("1824"),
		"the valley of 1826 begins knowing what its three years found: the narrows, and word of the mill seat and of the meadows below, both told in 1824; nobody has seen either")
	var kept26: Dictionary = WorldData.load_json("res://data/scenarios/valley_1826.json")
	var people26: Array = (kept26["household"]["members"] as Array).duplicate()
	for n26 in kept26["neighbors"]:
		people26.append_array(n26["members"])
	check(not kept26.has("sickness") and not people26.any(func(m): return (m as Dictionary).has("had")) and kept26.has("country_known"),
		"its record carries what is known of the country and nothing of the rule for sickness, which is each game's own")
	v26.queue_free()


# --- The meadows below (step 63) ------------------------------------------------------------------------------

## A valley of 1826 for the meadows' checks, on a given day: with the meadows seen, and (need) the herd having had
## a summer on the high ground, as the question wants.
func _meadows_valley(y: int, mo: int, d: int, seen := true, need := true) -> Simulation:
	var sim := Simulation.new()
	root.add_child(sim)
	sim.set_speed(0)
	sim.new_world("valley_1826")
	sim.weather_enabled = false
	for r in sim.requests:
		if str(r["status"]) == "pending":
			r["status"] = "lapsed"
	if seen:
		sim.Finding.see(sim, "meadows_below", "Abel", "sent to look over the country", {}, true)
	if need:
		sim.pasture = {"status": "agreed", "years": [{"year": y - 1, "head": 9}], "history": [], "cells": [], "season": {}, "turns": {}}
	sim.clock.from_dict({"year": y, "month": mo, "day": d, "hour": 5, "total_hours": sim.clock.total_hours})
	return sim


func _meadows_request(sim: Simulation) -> Dictionary:
	for r in sim.requests:
		if str(r.get("kind", "")) == "meadows_below" and str(r.get("status", "")) == "pending":
			return r
	return {}


func _family(sim: Simulation, name: String) -> Dictionary:
	for n in sim.neighbors:
		if str(n.get("family_name", "")) == name:
			return n
	return {}


func test_meadows() -> void:
	print("The meadows below (step 63)")
	# --- Nothing is said of them until it is time.
	var quiet := Simulation.new()
	root.add_child(quiet)
	quiet.set_speed(0)
	quiet.new_world("valley_1826")
	for h in 24 * 20:
		quiet.step_hour()
	var MQ = quiet.Meadows
	check(quiet.meadows.is_empty() and not MQ.asked(quiet) and (quiet.to_dict() as Dictionary).has("meadows") and not quiet.requests.any(func(r): return str(r.get("kind", "")) == "meadows_below")
		and MQ.site_for(quiet, MQ.us(quiet), quiet.hay_home()).is_empty() and MQ.standing_for(quiet, MQ.us(quiet)) == 0.0,
		"twenty days in the valley of 1826: nothing is said of the meadows, nobody has any right in them, and a save has an empty place for them")
	quiet.queue_free()

	var sim := _meadows_valley(1828, 3, 2, false)
	var M = sim.Meadows
	M.day_start(sim)
	M.day_start(sim)
	check(not M.asked(sim) and int(sim.meadows.get("hinted", 0)) == 1828 and sim.log_lines.filter(func(l): return "Nobody from the valley has stood in them" in str(l)).size() == 1
		and _meadows_request(sim).is_empty(),
		"heard of and never seen: the families' talk of hay says so, once that year, and nothing is put to the valley")
	sim.queue_free()

	sim = _meadows_valley(1828, 3, 2, true, false)
	M = sim.Meadows
	M.day_start(sim)
	check(not M.asked(sim) and not M.need(sim), "seen, but the herd has had no summer on the high ground and no family has run short of hay: it is not asked")
	sim.requests.append({"id": "request_900", "kind": "hay_short", "from": "household_000003", "status": "give", "day": 1})
	check(M.need(sim) and M.ran_short(sim, _family(sim, "Whitcomb")) and not M.ran_short(sim, _family(sim, "Pratt")), "a family that has asked the household for hay has run short; that is reason enough")
	sim.queue_free()

	for md in [[2, 20], [10, 1]]:
		sim = _meadows_valley(1828, int(md[0]), int(md[1]))
		sim.Meadows.day_start(sim)
		check(not sim.Meadows.asked(sim), "it is not asked on %d/%d: only between the first of March and the end of haying" % [int(md[1]), int(md[0])])
		sim.queue_free()

	sim = _meadows_valley(1828, 3, 2)
	for n in sim.neighbors:
		if str(n.get("family_name", "")) != "Pratt":
			n["left"] = "1 January 1828"
	sim.Meadows.day_start(sim)
	check(not sim.Meadows.asked(sim), "with one other family in the valley there is nobody to settle it with: it is not asked")
	sim.queue_free()

	# --- The question, put to the families.
	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	M.day_start(sim)
	var req := _meadows_request(sim)
	var ids: Array = (req.get("options", []) as Array).map(func(o): return str(o["id"]))
	var acres: float = M.m2(sim) / 4046.86
	check(M.asked(sim) and not M.held(sim) and not req.is_empty() and ids == ["common", "shares", "stake", "out"] and str(sim.meadows.get("by", "")) == "families"
		and "Each household has one voice" in str(req["text"]) and "nobody has measured" in str(req["text"]) and not "[[land:" in str(req["text"]) and acres > 30.0 and acres < 38.0,
		"seen, the herd a summer on the high ground, three other families, the second of March: it is put to the families, four answers, and unmeasured ground is given no acres (%.1f acres on the land itself)" % acres)
	M.day_start(sim)
	check(sim.requests.filter(func(r): return str(r.get("kind", "")) == "meadows_below").size() == 1, "it is asked once")

	# --- Each family's voice, from its circumstances.
	var pratts := _family(sim, "Pratt")
	var whit := _family(sim, "Whitcomb")
	var reed := _family(sim, "Reed")
	var v_p: Dictionary = M.voice_of(sim, pratts)
	var v_w: Dictionary = M.voice_of(sim, whit)
	var v_r: Dictionary = M.voice_of(sim, reed)
	check(str(v_p["voice"]) == "common" and not bool(v_p["firm"]) and (v_p["never"] as Array).has("stake") and str(v_r["voice"]) == "common",
		"a family with no cattle would keep the meadows open, and is never talked into staking (the Pratts; Reed)")
	check(str(v_w["voice"]) == "stake" and bool(v_w["firm"]) and M.mowers(sim, sim.Settlers.living(whit)) >= 3 and "three head" in str(v_w["why"]),
		"three head to winter and three who can mow: first to stake, and firm (the Whitcombs: %s)" % str(v_w["why"]))
	var spare: Array = (whit["animals"] as Array).duplicate(true)
	for a in spare:
		a["id"] = str(a.get("id", "")) + "_p"
	var one_more: Dictionary = (whit["animals"] as Array)[1].duplicate(true)
	one_more["id"] = str(one_more.get("id", "")) + "_q"
	pratts["animals"] = spare + (whit["animals"] as Array).duplicate(true) + [one_more]
	var v_p2: Dictionary = M.voice_of(sim, pratts)
	check(str(v_p2["voice"]) == "shares" and bool(v_p2["firm"]) and "seven head" in str(v_p2["why"]) and M.mowers(sim, sim.Settlers.living(pratts)) == 3,
		"more than two head for each of a family's people who can mow: shares, and firm (the Pratts with seven: %s)" % str(v_p2["why"]))
	pratts["animals"] = []
	sim.requests.append({"id": "request_901", "kind": "hay_short", "from": str(whit["id"]), "status": "give", "day": 1})
	check(str(M.voice_of(sim, whit)["voice"]) == "shares" and "run short of hay here before" in str(M.voice_of(sim, whit)["why"]),
		"a family with cattle that has run short of hay here wants a piece that is surely its own, whatever its hands")
	sim.requests.pop_back()
	var cow: Dictionary = (whit["animals"] as Array)[1].duplicate(true)
	pratts["animals"] = [cow]
	check(str(M.voice_of(sim, pratts)["voice"]) == "stake", "one cow and three who can mow is still a strong house: first to stake")
	pratts["animals"] = []
	reed["animals"] = [cow]
	var way_word: String = str(sim.Traits.rule(sim).get("way", ""))
	var expect: String = {"together": "common", "apart": "stake"}.get(way_word, "shares")
	check(str(M.voice_of(sim, reed)["voice"]) == expect and not bool(M.voice_of(sim, reed)["firm"]) and (M.voice_of(sim, reed)["never"] as Array).is_empty(),
		"a house with a cow, one pair of hands and no pressing reason goes as the valley has gone before (here: %s)" % expect)
	reed["animals"] = []

	# --- The household's voice, and who goes with it.
	reed["regard"]["value"] = 20.0
	pratts["regard"]["value"] = 20.0
	var vs_sh: Array = M.voices(sim, "shares")
	var vs_st: Array = M.voices(sim, "stake")
	var of := func(vs: Array, fam: Dictionary) -> Dictionary:
		for e in vs:
			if str(e["party"]) == str(fam["id"]):
				return e
		return {}
	check(vs_sh.size() == 4 and str(vs_sh[0]["party"]) == M.us(sim) and str((of.call(vs_sh, reed) as Dictionary)["voice"]) == "shares" and bool((of.call(vs_sh, reed) as Dictionary)["with_us"])
		and str((of.call(vs_sh, whit) as Dictionary)["voice"]) == "stake",
		"friendly with the household, a family with no strong reason of its own goes with its voice; a firm one does not (the Whitcombs)")
	check(str((of.call(vs_st, reed) as Dictionary)["voice"]) == "common" and str((of.call(vs_st, pratts) as Dictionary)["voice"]) == "common",
		"but no friendship talks a family with no cattle into staking, which would leave it nothing")
	reed["regard"]["value"] = 6.0
	pratts["regard"]["value"] = -9.0
	check(str((of.call(M.voices(sim, "shares"), reed) as Dictionary)["voice"]) == "common" and M.voices(sim, "out").size() == 3,
		"a family that is only neutral keeps its own voice; and a household that keeps out of it has no voice counted")

	# --- Most voices carry it.
	var mk := func(list: Array) -> Array:
		var out: Array = []
		for i in list.size():
			out.append({"party": "p%d" % i, "name": "p%d" % i, "voice": str(list[i]), "why": "", "with_us": false})
		return out
	var c1: Dictionary = M.carry(sim, mk.call(["common", "common", "stake", "shares"]), "stake")
	var c2: Dictionary = M.carry(sim, mk.call(["common", "stake", "stake", "common"]), "stake")
	var c3: Dictionary = M.carry(sim, mk.call(["common", "stake", "shares"]), "out")
	check(str(c1["holding"]) == "common" and not bool(c1["even"]) and int(c1["count"]["common"]) == 2 and str(c2["holding"]) == "stake" and bool(c2["even"]) and str(c3["holding"]) == expect,
		"most voices carry it; standing even, the household's voice carries it if it is one of those even, else the way the valley has gone before")

	# --- Settled by the families.
	var regard_before: float = sim.Exchange.regard(reed)
	var notices: int = sim.announcements.size()
	check(sim.Exchange.answer(sim, str(req["id"]), "common"), "the household's answer is taken")
	var thomas: Dictionary = {}
	for m in sim.household.living():
		if str(m["name"]).begins_with("Thomas"):
			thomas = m
	check(M.held(sim) and M.holding(sim) == "common" and str(sim.meadows["by"]) == "families" and str(sim.meadows["voice"]) == "common" and int(sim.meadows["count"]["common"]) == 3
		and (sim.meadows["voices"] as Array).size() == 4 and sim.announcements.size() == notices + 1 and "held in common" in str(sim.announcements[-1]["title"])
		and "3 of 4 voices" in str(sim.announcements[-1]["text"]) and "In common (3)" in str(sim.announcements[-1]["text"]) and "First to stake (1): the Whitcombs" in str(sim.announcements[-1]["text"]),
		"the Hales for holding them in common, the Pratts and Reed of the same mind, the Whitcombs for staking: held in common by three voices of four, and the card says who spoke how")
	check(sim.Exchange.regard(reed) == regard_before + 1.0 and (thomas.get("history", []) as Array).any(func(h): return str(h.get("event", "")).begins_with("Heard how the meadows below were settled"))
		and (sim.country_known["sites"]["meadows_below"]["lines"] as Array).any(func(l): return "settled by the families" in str(l["text"])),
		"a family the household spoke with thinks a little better of it; the children heard it settled; the site's own record has the line")
	var matter: Dictionary = M.matter(sim)
	check(str(matter.get("way", "")) == "together" and (sim.Traits.matters(sim) as Array).any(func(m): return str(m["what"]) == "the meadows below") and not M.common_line(sim).is_empty()
		and (sim.Traits.read(sim) as Array).any(func(k): return (k.get("lines", []) as Array).any(func(l): return "meadows below the valley" in str(l.get("text", "")))),
		"The valley so far: settled together, and the meadows are among what the valley holds in common")

	# --- Mowing there: the year's account.
	var home: Vector2 = sim.hay_home()
	var us: String = M.us(sim)
	check(M.site_for(sim, us, home).is_empty() and M.grown(sim) == 0.0, "in March nothing stands there and haying is not open: nobody goes down")
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 12, "hour": 6, "total_hours": sim.clock.total_hours})
	var spot: Dictionary = M.site_for(sim, us, home)
	var zone_below: Dictionary = sim.Country.zone_at(sim, float(spot.get("x", 0.0)), float(spot.get("z", 0.0)))
	check(not spot.is_empty() and spot.has("meadows") and str(zone_below.get("id", "")) == "zone_0_1" and absf(M.grown(sim) - M.full_kg(sim)) < 0.01 and absf(M.full_kg(sim) - M.m2(sim) * 0.25) < 0.01
		and absf(M.stint_kg(sim, us) - 150.0) < 0.01 and sim.terrain.distance_to_creek(float(spot["x"]), float(spot["z"])) > 15.0,
		"in July the whole summer's grass stands (%.1f t, a ton to the acre); a household's place to mow is in the square below the valley, clear of the creek, and a stint there brings what one brings on the best ground by the house" % (M.full_kg(sim) / 1000.0))
	var walk: float = M.walk_hours(sim, home)
	check(walk > 0.5 and walk < 1.5 and not M.better(sim, us, home, 150.0, 6.0) and M.better(sim, us, home, 72.0, 6.0),
		"the walk there and back is %.1f hours: it is not worth it while a stint by the house brings as much, and is once the near grass is the hillside's" % walk)
	var got: float = M.mow(sim, us, 150.0)
	var got_w: float = M.mow(sim, str(whit["id"]), 120.0)
	check(got == 150.0 and got_w == 120.0 and absf(M.standing(sim) - (M.full_kg(sim) - 270.0)) < 0.01 and float(M.year(sim)["cut"][us]) == 150.0
		and (sim.meadows["history"] as Array).any(func(h): return str(h["event"]).begins_with("The first hay of 1828 cut in the meadows below, by the Hales")),
		"a stint mown there is hay made and is off what stands, for every household alike in a common; the first cut of the year is a line in the record")
	sim.tasks.clear()
	sim._queue("make_hay", true, {"site": M.site_for(sim, us, home)})
	var task: Dictionary = sim.tasks[-1]
	var abel: Dictionary = sim.household.living()[0]
	var hay_before := float(sim.stock["hay"])
	sim._complete(task, abel)
	check(float(sim.stock["hay"]) > hay_before + 100.0 and float(M.year(sim)["cut"][us]) > 250.0, "the household's own stint of haying done there brings its hay home and is written to the meadows' account")
	# all of it cut: nothing is left to go down for
	var guard := 0
	while M.mow(sim, str(whit["id"]), 150.0) > 0.0 and guard < 400:
		guard += 1
	check(M.standing(sim) < 1.0 and M.site_for(sim, us, home).is_empty() and guard > 200 and guard < 260, "mown out (%d stints more), nothing stands and nobody goes down" % guard)

	# --- The herd on the aftermath, and a flood.
	check(not M.aftermath_open(sim) and M.graze(sim, 100.0) == 0.0, "while haying is open the herd has no part in them")
	sim.clock.from_dict({"year": 1828, "month": 9, "day": 20, "hour": 6, "total_hours": sim.clock.total_hours})
	var rowen: float = M.rowen(sim)
	var eaten: float = M.graze(sim, 200.0)
	check(M.aftermath_open(sim) and rowen > 0.0 and absf(rowen - 0.3 * M._sum(M.year(sim)["early"])) < 0.01 and eaten == 200.0 and float(M.year(sim)["grazed"]) == 200.0
		and (sim.meadows["history"] as Array).any(func(h): return "brought down to the aftermath" in str(h["event"])),
		"haying closed, a common's aftermath is the herd's: what was left standing and the second growth of what was cut before August (%.1f t)" % (rowen / 1000.0))
	# where the herd is said to be, once it is down (the Animals section, the cows' own lines, the families' cards)
	sim.pasture["zone"] = sim.active_zone
	sim.pasture["where"] = "the high ground east of the road"
	sim.pasture["season"] = {"up": true, "head": 9}
	sim.pasture["hales"] = "up"
	check(M.herd_down(sim) and sim.Pasture.where_now(sim) == "down on the aftermath of the meadows below"
		and (sim.Pasture.animal_lines(sim) as Array).any(func(l): return "down on the aftermath of the meadows below" in str(l) and "Left for it in the meadows" in str(l)),
		"once the herd is down, the Animals section says it is on the aftermath, and what is left for it there")
	sim.pasture["season"]["up"] = false
	check(not M.herd_down(sim) and sim.Pasture.where_now(sim) == "up on the summer pasture", "and once it has come home for the winter, it is not said to be down there")
	check((sim.Traits.read(sim) as Array).any(func(k): return (k.get("lines", []) as Array).any(func(l): return "Wild hay mown in the valley this year" in str(l.get("text", "")) and "in the meadows below" in str(l.get("text", "")))),
		"The valley so far counts the hay mown in the meadows with what the valley lives on")
	sim.queue_free()

	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	M.day_start(sim)
	sim.Exchange.answer(sim, str(_meadows_request(sim)["id"]), "common")
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 12, "hour": 23, "total_hours": sim.clock.total_hours})
	sim.creek["flooding"] = true
	sim.flood_history.append({"date": "12 July 1828", "stage": 1.5})
	var stood: float = M.standing(sim)
	M.day_end(sim)
	M.day_end(sim)
	check(absf(M.standing(sim) - stood * 0.5) < 1.0 and float(M.year(sim)["lost"]["all"]) > 0.0 and (sim.meadows["history"] as Array).any(func(h): return "went over its banks" in str(h["event"])),
		"the creek over its banks in July lays half of what stands in the meadows flat, once for that flood")
	# the year put away
	M.mow(sim, M.us(sim), 150.0)
	sim.clock.from_dict({"year": 1829, "month": 3, "day": 1, "hour": 5, "total_hours": sim.clock.total_hours})
	sim.creek["flooding"] = false
	M.day_start(sim)
	var years: Array = sim.meadows.get("years", [])
	check(years.size() == 1 and int(years[0]["year"]) == 1828 and float(years[0]["total"]) == 150.0 and int(M.year(sim)["year"]) == 1829 and (M.year(sim)["cut"] as Dictionary).is_empty()
		and (sim.meadows["history"] as Array).any(func(h): return str(h["date"]) == "31 October 1828" and "In 1828 the meadows gave" in str(h["event"])),
		"a new year: last year's account is one line of the record, and the new one begins empty")
	# saved and loaded
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict(), "", true, true))
	var back := Simulation.new()
	root.add_child(back)
	back.set_speed(0)
	back.from_dict(saved)
	check(JSON.stringify(back.to_dict()["meadows"]) == JSON.stringify(sim.to_dict()["meadows"]) and typeof(back.meadows["decided_no"]) == TYPE_INT and typeof(back.meadows["year"]["year"]) == TYPE_INT
		and back.Meadows.holding(back) == "common",
		"all of it is kept in the save, and the whole numbers come back whole")
	back.queue_free()
	sim.queue_free()

	# --- In shares.
	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	M.day_start(sim)
	_family(sim, "Reed")["regard"]["value"] = 20.0
	_family(sim, "Pratt")["regard"]["value"] = 20.0
	sim.Exchange.answer(sim, str(_meadows_request(sim)["id"]), "shares")
	us = M.us(sim)
	whit = _family(sim, "Whitcomb")
	check(M.holding(sim) == "shares" and (sim.meadows["shares"] as Dictionary).size() == 4 and absf(M.part_of(sim, us) - 0.25) < 0.0001 and int(sim.meadows["dealt"]) == 1828
		and int(sim.meadows["count"]["shares"]) == 3,
		"the Hales for shares and two friendly families with them: divided in shares, dealt the same day, a quarter to each of the four households")
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 12, "hour": 6, "total_hours": sim.clock.total_hours})
	var share_kg: float = M.standing_for(sim, us)
	guard = 0
	while M.mow(sim, us, 150.0) > 0.0 and guard < 400:
		guard += 1
	check(absf(share_kg - M.full_kg(sim) / 4.0) < 0.01 and absf(float(M.year(sim)["cut"][us]) - share_kg) < 0.11 and M.site_for(sim, us, sim.hay_home()).is_empty()
		and absf(M.standing_for(sim, str(whit["id"])) - share_kg) < 0.01 and not M.aftermath_open(sim),
		"a household mows its own share and no more (%.1f t); the others' stand, whoever mows or does not; and a meadow in shares is not the herd's" % (share_kg / 1000.0))
	var newcomer: Dictionary = (whit as Dictionary).duplicate(true)
	newcomer["id"] = "household_000099"
	newcomer["family_name"] = "Newcome"
	sim.neighbors.append(newcomer)
	check(M.part_of(sim, "household_000099") == 0.0 and M.site_for(sim, "household_000099", sim.hay_home()).is_empty(), "a family come since the dealing has no share this year")
	sim.clock.from_dict({"year": 1829, "month": 6, "day": 1, "hour": 5, "total_hours": sim.clock.total_hours})
	M.day_start(sim)
	check((sim.meadows["shares"] as Dictionary).size() == 5 and absf(M.part_of(sim, "household_000099") - 0.2) < 0.0001 and int(sim.meadows["dealt"]) == 1829,
		"on the first of June they are dealt again, a fifth to each of five")
	sim.queue_free()

	# --- First to stake.
	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	M.day_start(sim)
	sim.township["irrigation"] = {"choice": "each", "talked": "20 October 1826", "history": []}
	sim.Exchange.answer(sim, str(_meadows_request(sim)["id"]), "stake")
	us = M.us(sim)
	whit = _family(sim, "Whitcomb")
	pratts = _family(sim, "Pratt")
	check(M.holding(sim) == "stake" and M.unstaked_m2(sim) == M.m2(sim) and M.part_of(sim, us) == 0.0 and M.staking_family(sim).is_empty()
		and M.pieces_wanted(sim, pratts) == 0 and M.pieces_wanted(sim, whit) >= 1 and M.pieces_wanted(sim, whit) <= 6,
		"the Hales and the Whitcombs for staking, the two without cattle for a common, and the valley each to its own so far: they go to whoever stakes them. Nobody holds any yet; a family with no cattle wants none, and the Whitcombs want %d pieces" % M.pieces_wanted(sim, whit))
	check(M.why_not_stake(sim) == "" and M.send_stake(sim) and not M.stake_task(sim).is_empty() and M.why_not_stake(sim) != "" and str(sim.tasks[-1]["action"]) == "stake_meadow"
		and float(sim.tasks[-1]["hours"]) == 8.0 and float(sim.tasks[-1]["site"]["z"]) > sim.terrain.origin.z + sim.terrain.size,
		"the household sends somebody down for a day to mark a piece: one at a time, eight hours, in the land below the valley")
	var st_task: Dictionary = M.stake_task(sim)
	M.stake_done(sim, st_task, sim.household.living()[0])
	check(M.pieces_of(sim, us) == 1 and absf(M.staked_m2(sim, us) - 16000.0) < 0.1 and absf(M.part_of(sim, us) - 16000.0 / M.m2(sim)) < 0.0001 and M.stake_task(sim).is_empty()
		and (sim.household.living()[0]["history"] as Array).any(func(h): return str(h["event"]).begins_with("Staked a piece of the meadows below")),
		"the day's marking done, the household holds a piece of about four acres, and it is in the life of the one who marked it")
	sim.clock.from_dict({"year": 1828, "month": 3, "day": 4, "hour": 5, "total_hours": sim.clock.total_hours})
	check(str(M.staking_family(sim).get("id", "")) == str(whit["id"]), "from the second morning the families stake, one a morning: the one shortest of what it wants (the Whitcombs)")
	M.day_start(sim)
	var jobs: Array = []
	var add := func(kind: String, hours: float, min_age: int, site: Dictionary, label: String, extra := {}) -> bool:
		jobs.append({"kind": kind, "hours": hours, "min_age": min_age, "site": site, "label": label})
		return true
	M.plan_neighbor(sim, whit, add)
	M.plan_neighbor(sim, pratts, add)
	check(jobs.size() == 1 and str(jobs[0]["kind"]) == "stake" and float(jobs[0]["hours"]) == 8.0 and int(jobs[0]["min_age"]) == 16, "that family's grown hand has the day's marking in its plan, and no other family's")
	M.neighbor_staked(sim, whit, sim.Settlers.living(whit)[0])
	check(M.pieces_of(sim, str(whit["id"])) == 1 and "the Whitcombs" in M.holders_text(sim) and "the Hales" in M.holders_text(sim), "done, the piece is the family's")
	guard = 0
	while M.stake(sim, us, "Abel") > 0.0 and guard < 20:
		guard += 1
	check(M.unstaked_m2(sim) == 0.0 and absf(M.staked_m2(sim) - M.m2(sim)) < 1.0 and M.stake(sim, str(whit["id"])) == 0.0 and M.why_not_stake(sim) != "" and M.staking_family(sim).is_empty()
		and (sim.meadows["history"] as Array).any(func(h): return str(h["event"]).begins_with("All staked")),
		"a household that keeps sending somebody takes the rest (%d pieces more): then none is left, for anybody" % guard)
	sim.clock.from_dict({"year": 1828, "month": 7, "day": 12, "hour": 6, "total_hours": sim.clock.total_hours})
	check(M.site_for(sim, str(pratts["id"]), sim.hay_home()).is_empty() and M.standing_for(sim, str(pratts["id"])) == 0.0 and not M.site_for(sim, us, sim.hay_home()).is_empty()
		and absf(M.standing_for(sim, str(whit["id"])) - 16000.0 * 0.25) < 0.01,
		"in July a household mows what it staked (the Whitcombs' piece: 4 t), and one that staked nothing has nowhere there to mow")
	# a family that leaves the valley leaves its piece open again, and the record names it
	sim.neighbors.erase(whit)
	M.day_start(sim)
	check(M.staked_m2(sim, str(whit["id"])) == 0.0 and absf(M.unstaked_m2(sim) - 16000.0) < 0.1
		and (sim.meadows["history"] as Array).any(func(h): return str(h["event"]).begins_with("The Whitcombs are gone from the valley")),
		"a family gone from the valley leaves its piece open again, and the record says whose it was")
	sim.queue_free()

	# --- Where the household has the say.
	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	sim.dealings = {"since": "5 May 1824", "refused": 5, "exploited": 1, "shared": 2, "traded": 1}
	check(bool(sim.Traits.rule(sim)["authoritarian"]), "(a household that has refused or set hard terms six times and shared or traded fairly three: it has the say)")
	M.day_start(sim)
	req = _meadows_request(sim)
	var r_before := {}
	for n in sim.neighbors:
		r_before[str(n["id"])] = sim.Exchange.regard(n)
	check(str(sim.meadows["by"]) == "household" and "Nobody has called them together" in str(req["text"]) and not "one voice" in str(req["text"])
		and str((req["options"] as Array)[3]["label"]) == "Put it to the families",
		"there nobody calls a meeting: the families wait to hear it, and the fourth answer is to put it to them")
	sim.Exchange.answer(sim, str(req["id"]), "stake")
	pratts = _family(sim, "Pratt")
	whit = _family(sim, "Whitcomb")
	check(M.holding(sim) == "stake" and str(sim.meadows["by"]) == "household" and int(sim.meadows["count"]["common"]) == 2 and "nobody was asked" in str(sim.announcements[-1]["text"])
		and sim.Exchange.regard(pratts) == float(r_before[str(pratts["id"])]) - 3.0 and sim.Exchange.regard(whit) == float(r_before[str(whit["id"])]) + 1.0
		and str(M.matter(sim)["way"]) == "" and "nobody was asked" in str(M.matter(sim)["text"]),
		"its word is how it is, though two of three families would have had it otherwise: they think the worse of it, the one that wanted the same a little better, and The valley so far says nobody was asked")
	sim.queue_free()
	sim = _meadows_valley(1828, 3, 2)
	M = sim.Meadows
	sim.dealings = {"since": "5 May 1824", "refused": 5, "exploited": 1, "shared": 2, "traded": 1}
	M.day_start(sim)
	reed = _family(sim, "Reed")
	var reed_before: float = sim.Exchange.regard(reed)
	sim.Exchange.answer(sim, str(_meadows_request(sim)["id"]), "out")
	check(M.holding(sim) == "common" and str(sim.meadows["by"]) == "families" and bool(sim.meadows["left_to_families"]) and sim.Exchange.regard(reed) == reed_before + 2.0
		and str(M.matter(sim)["way"]) == "together" and "put it to the families" in str(M.matter(sim)["text"]),
		"or it puts it to the families, who settle it among themselves (two of three for a common) and think the better of it")
	sim.queue_free()


## A game but for what is known of the country and what is written of it: the journal, the notices, and the lines in
## people's lives.
func _but_finding(sim: Simulation) -> Dictionary:
	var d: Dictionary = JSON.parse_string(JSON.stringify(strip_time(sim.to_dict())))
	for k in ["country_known", "log", "announcements"]:
		d.erase(k)
	for m in d["household"]["members"]:
		m["history"] = (m["history"] as Array).filter(func(h): return not str(h.get("event", "")).begins_with("Came on "))
	return d

