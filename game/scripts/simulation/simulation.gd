extends Node
## The simulation core: clock, household and its people, stockpile, work and
## save/load. Pure data and rules. It knows nothing about meshes or UI; the
## world scene and the HUD read from it and listen to its signals.
##
## Each game hour:
##   1. the clock advances
##   2. the household draws water, food and firewood from the stores
##   3. each person's water, food and health respond to whether they got them
##   4. people at work make progress; finished work is delivered
##   5. the household plans routine work to keep its stores at the levels the
##      player asked for (priorities), and waiting work is handed to whoever
##      is free and able
##   6. everyone's activity is updated (asleep, working, eating, playing...)

signal changed
signal logged(text: String)
signal world_loaded
signal day_started
signal person_died(person_id: String)
signal tree_felled(tree_index: int)
## A rock was quarried (remaining: 0..1 of its stone left).
signal rock_quarried(rock_index: int, remaining: float)
## Buildings were added, removed or progressed (the world redraws them).
signal world_changed
## Footpaths changed (worn in, or grown over a little): the world redraws them.
signal paths_changed
## Something the player should see now (a family arriving, a first agreement).
signal announced(title: String, text: String)
## A neighbour asks the Hales for something (see exchange.gd); the panel shows the choices.
signal request_made(request: Dictionary)
## The director has looked and set an opening to come forward (step 55): for whoever would advise it from outside.
signal director_looked(look: Dictionary)

const Clock = preload("res://scripts/simulation/clock.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")

const FORMAT_VERSION := 2
const RULES_PATH := "res://data/rules/survival.json"
const STRUCTURES_PATH := "res://data/rules/structures.json"
const CROPS_PATH := "res://data/rules/crops.json"
const WEATHER_PATH := "res://data/rules/weather.json"
const CREEK_PATH := "res://data/rules/creek.json"
const ANIMALS_PATH := "res://data/rules/animals.json"
const LAND_PATH := "res://data/rules/land.json"
const WATER_PATH := "res://data/rules/water.json"
const Settlers = preload("res://scripts/simulation/settlers.gd")
const Exchange = preload("res://scripts/simulation/exchange.gd")
const Visitors = preload("res://scripts/simulation/visitors.gd")
const Roads = preload("res://scripts/simulation/roads.gd")
const Ways = preload("res://scripts/simulation/ways.gd")
const Property = preload("res://scripts/simulation/property.gd")
const Cattle = preload("res://scripts/simulation/cattle.gd")
const Land = preload("res://scripts/simulation/land.gd")
const Learning = preload("res://scripts/simulation/learning.gd")
const Money = preload("res://scripts/simulation/money.gd")
const Township = preload("res://scripts/simulation/township.gd")
const Trader = preload("res://scripts/simulation/trader.gd")
const School = preload("res://scripts/simulation/school.gd")
const Drover = preload("res://scripts/simulation/drover.gd")
const Terrain = preload("res://scripts/simulation/terrain.gd")
const Grass = preload("res://scripts/simulation/grass.gd")
const Succession = preload("res://scripts/simulation/succession.gd")
const Pasture = preload("res://scripts/simulation/pasture.gd")
const Traits = preload("res://scripts/simulation/traits.gd")
const Director = preload("res://scripts/simulation/director.gd")
const Scenarios = preload("res://scripts/simulation/scenarios.gd")
const Sickness = preload("res://scripts/simulation/sickness.gd")
const Country = preload("res://scripts/simulation/country.gd")
const Finding = preload("res://scripts/simulation/finding.gd")
const Meadows = preload("res://scripts/simulation/meadows.gd")
const HOUSEHOLD_PATH := "res://data/world/household_000001.json"
const BUILDING_PATHS := ["res://data/world/building_000001.json"]
const REGION_PATH := "res://data/world/region.json"
const SAVE_FILE := "settlement_save.json"
const RESOURCES := ["water", "food", "firewood", "stone", "hay", "salt"]
## Unit of each store (metric). Text the simulation writes carries quantities
## as tokens (see tok()) so the display can show metric or US units.
const UNITS := {"water": "L", "food": "kg", "firewood": "kg", "stone": "kg", "hay": "kg", "salt": "kg"}
const SHORTAGE_TEXT := {
	"water": "The water barrel is empty.",
	"food": "The food store is empty. The family goes hungry.",
	"firewood": "The woodpile is gone. No fire tonight.",
	"hay": "The hay is gone. The cow goes hungry.",
	"salt": "The salt is gone.",
}
const DEATH_CAUSE_TEXT := {"thirst": "of thirst", "hunger": "of hunger", "cold": "of cold", "flux": "of the flux (dysentery)", "": "of illness"}
## Real seconds per game hour, for speeds 0 (paused) to 4.
## 1 slow (a day takes 2 min), 2 normal (24 s), 3 fast (6 s), 4 fastest (1.2 s).
const SECONDS_PER_HOUR := [0.0, 5.0, 1.0, 0.25, 0.05]
const SPEED_NAMES := ["Paused", "Slow", "Normal", "Fast", "Fastest"]
const DEFAULT_SPEED := 2
const MAX_STEPS_PER_FRAME := 48
const LOG_LIMIT := 200

var rules: Dictionary = {}
var clock: Clock
var household: Household
var stock: Dictionary = {}
var buildings: Array = []
var tasks: Array = []
## Standing orders: resource -> {"enabled": bool, "days": float}.
var priorities: Dictionary = {}
## The region (data/world/region.json): its zones, each with an origin and
## size. All positions in records are region coordinates (metres); each
## record says which zone it's in. Only the active zone is simulated in full.
var region: Dictionary = {}
var active_zone := "zone_0_0"
## Felled trees in zones other than the active one (zone id -> indices).
var felled_elsewhere: Dictionary = {}
## Structure types the household can build (data/rules/structures.json).
var structure_types: Dictionary = {}
## Crops, frost dates, garden settings and food kinds (data/rules/crops.json).
var crops_data: Dictionary = {}
## The shape of the land in the active zone (shared with the world).
var terrain: Terrain
## Creek rules (data/rules/creek.json) and today's state:
## {"flow", "stage", "quick_mm", "frozen", "cold_days", "warm_days", "flooding", "peak"}
var creek_rules: Dictionary = {}
var creek: Dictionary = {}
## Where the family shelters while the house is flooded ({} when it isn't).
var refuge: Dictionary = {}
## Floods remembered: [{"date", "stage"}] — the valley's flood marks.
var flood_history: Array = []
## Land claims: one per household, a rectangle in region coordinates.
var claims: Array = []
var land_rules: Dictionary = {}
## Water quality: rules, how fouled the household's stored water is, and
## short-lived pulses (a flooded privy).
var water_rules: Dictionary = {}
var water_conc := 0.0
var water_pulses: Array = []
## Neighbour households (see settlers.gd), the valley's agreements, and the
## announcements shown so far.
var neighbors: Array = []
var agreements: Array = []
var announcements: Array = []
var settler_data: Dictionary = {}
var settler_pending: Dictionary = {}
## Exchange between households (exchange.gd): its rules, every transfer
## (ledger), what's owed (debts), and neighbours' requests.
var exchange_rules: Dictionary = {}
var ledger: Array = []
var debts: Array = []
var requests: Array = []
## What the household has learned from others: {"curing": {"from", "date"}}.
var knowledge: Dictionary = {}
## Spoiled food and kitchen scraps, for the pigs (kg); what they don't need goes to compost.
var scraps_kg := 0.0
## Spoiled meat, not fit for pigs: buried, not fed or composted (kg, running total).
var spoiled_buried_kg := 0.0
## Visitors: each visit's record (who, when, what was agreed, where they stayed). Saved.
var visits: Array = []
## The household's project queue: building ids in the order the player wants them done.
var project_order: Array = []
## Roads cut by the households (the valley trail first): see roads.gd.
var roads: Array = []
## Paths, lanes and trails the player plots (step 47): see ways.gd.
var ways: Array = []
## Worked out from the ways when needed (walking pace per cell, the lines to route along); not saved.
var way_cache: Dictionary = {}
## This year's cutting of the wild grass (step 49): see grass.gd.
var grass: Dictionary = {}
## What the ground grows and who holds it, worked out from the trees, buildings and claims; not saved.
var grass_cache: Dictionary = {}
## Yesterday's grazing for the Animals section: {"want", "found"} (kg, as hay); not saved.
var grazing: Dictionary = {}
## The founding households, and leases of buildings: see property.gd.
var founding: Array = []
var leases: Array = []
var easements: Array = []  # rights of way across claims (step 30)
var purse: Dictionary = {}  # the Hales' money: coin from hay sold on the road (step 35)
var town_rules: Dictionary = {}  # data/rules/town.json, loaded on first use
var township: Dictionary = {}  # the lots laid out in the winter of 1826 (step 37)
var school: Dictionary = {}  # the schoolhouse Sarah Ashby commissions (step 39)
var pasture: Dictionary = {}  # the summer pasture on the high ground (step 53): see pasture.gd
## How the household has answered whoever asked something of it, counted from the first of them (step 54):
## {"since", "shared", "traded", "kept", "refused", "exploited", "earned"}. The same answers the children watch
## (Exchange.witness_label, step 20), kept for the valley whether or not a child is there to see. The valley so far
## reads it (traits.gd): it is what "the Hales turn out to be" is judged by. A new household starts its own (step 51).
var dealings: Dictionary = {}
## The director (step 55; director.gd): the log of its looks, the household's marks (the road the family took) and the
## arrangements it is bound to. And the valley's chronicle: the few lines a year that never fall off the journal.
var director: Dictionary = {}
var chronicle: Array = []
## The way this game is being played (step 58; scripts/simulation/scenarios.gd): which, since when, the morning it is
## to be looked at, and how it went. {} in a game from before step 58: the plain valley.
var scenario: Dictionary = {}
var scenario_rules: Dictionary = {}  # data/rules/scenarios.json, loaded on first use
## Sickness that passes from person to person (step 60; sickness.gd): the switch ("on"), whether the household is
## keeping to itself ("door"), the outbreaks, who is watching where. Empty in a game saved before the rule: off.
var sickness: Dictionary = {}
var sickness_rules: Dictionary = {}  # data/rules/sickness.json, loaded on first use
## What the valley knows of the country round it (step 62): which of its sites have been heard of, seen or
## measured, and who looked. See finding.gd. The land itself is in the region record, not here.
var country_known: Dictionary = {}
## The meadows below the valley (step 63): whose they are, how that was settled, and the year's account of what
## they grew and who cut it. See meadows.gd. Empty until there is something to say of them.
var meadows: Dictionary = {}
## Features the game was started with (a save from before a feature existed lacks its key).
var features: Dictionary = {}
## The compost heap: {"fresh_kg", "ready_kg"}. Ready compost raises a bed's yield.
var compost: Dictionary = {"fresh_kg": 0.0, "ready_kg": 0.0}
## Livestock rules (data/rules/animals.json).
var animal_rules: Dictionary = {}
## The day the animals were last tended ("" if not yet).
var tended_on := ""
var butchered_on := ""
## The day the household last went out hunting on its own account (one hunter a day in winter, step 45).
var hunted_on := ""
## Food short: the pigs are turned out to root for what they can find and the hens get nothing from the store (step 45).
var pigs_out := false
## The water barrel too low for the animals as well as the family: the family drinks first (step 45).
var animals_thirsty := false
var _no_salt_logged := false
## Climate and weather rules (data/rules/weather.json).
var weather_rules: Dictionary = {}
## Today's weather: {"type", "temp_c", "precip_mm", "snow_cm", "anomaly"}.
var weather: Dictionary = {}
## Tests switch weather off to get the same day every time.
var weather_enabled := true
var weather_rng := RandomNumberGenerator.new()
## Rain caught from the roof today (L).
var rain_caught_today := 0.0
## Footpath wear by ground cell ("i,j" -> wear). Saved: the land remembers.
var path_wear: Dictionary = {}
## Routes that have become real paths, by name ("the creek" -> date).
var named_routes: Dictionary = {}
## The spot each kind of work usually happens at (resource -> site). Saved.
var habit_sites: Dictionary = {}
## Where people leave the house (set by the world; not saved).
var home_door: Dictionary = {}
## Walking today, and what it would have taken over open ground (hours).
var walked_today := 0.0
var walk_saved_today := 0.0
## Food on hand by kind (kg). stock["food"] is always their total.
## Each kind spoils at its own rate; the household eats what spoils fastest first.
var food_lots: Dictionary = {}
## Indices of trees cut down (saved: the land remembers).
var felled_trees: Array = []
var _felled_lookup: Dictionary = {}  # the same trees, for is_felled(); rebuilt whenever the list changes
var _felled_seen: Array = []
var _felled_count := -1
## Field rocks the world offers for stone: Array of {"i", "x", "z", "kg"}.
## Set by the world; not saved. What's been taken is saved (quarried).
var rocks: Array = []
## Stone taken from each rock in the active zone (index -> kg).
var quarried: Dictionary = {}
var quarried_elsewhere: Dictionary = {}
## Standing trees the world offers for timber: Array of {"i", "x", "z"}.
## Set by the world; not saved.
var trees: Array = []
var log_lines: Array = []
var shortages: Dictionary = {}
var speed := DEFAULT_SPEED
var rng := RandomNumberGenerator.new()
## Where work happens, by resource: Array of {"x", "z"}. Set by the world
## (it knows where the creek and trees are). Not saved; the world rebuilds it.
var sites: Dictionary = {}

var _next_task_id := 1
var _accum := 0.0
var _fraction := 0.0
var _resume_speed := DEFAULT_SPEED
var _suffering_logged := false
var _silence_logged := false


# --- Setup -----------------------------------------------------------------

func _ensure_rules() -> void:
	if rules.is_empty():
		rules = WorldData.load_json(RULES_PATH)
	if structure_types.is_empty():
		structure_types = WorldData.load_json(STRUCTURES_PATH)
	if crops_data.is_empty():
		crops_data = WorldData.load_json(CROPS_PATH)
	if weather_rules.is_empty():
		weather_rules = WorldData.load_json(WEATHER_PATH)
	if region.is_empty():
		region = WorldData.load_json(REGION_PATH)
		var zones: Array = region.get("zones", [])
		if not zones.is_empty():
			active_zone = str(zones[0]["id"])
	if creek_rules.is_empty():
		creek_rules = WorldData.load_json(CREEK_PATH)
	if animal_rules.is_empty():
		animal_rules = WorldData.load_json(ANIMALS_PATH)
	if land_rules.is_empty():
		land_rules = WorldData.load_json(LAND_PATH)
	if water_rules.is_empty():
		water_rules = WorldData.load_json(WATER_PATH)
	if terrain == null:
		terrain = Terrain.new()
		terrain.setup(zone())
		terrain.setup_country(region)  # the land round the valley (step 61): nothing inside the valley changes


## A new game. way_id: which way to play (data/rules/scenarios.json); "" is the valley from 1824, as it has been.
func new_world(way_id := "") -> void:
	_ensure_rules()
	var way: Dictionary = Scenarios.way(self, way_id if way_id != "" else Scenarios.PLAIN)
	# A way to play may start from a valley that has already been lived in (step 59): a game played forward and kept
	# as a record (data/scenarios/). Then that game is the world, and the way begins in it.
	var record_path := str((way.get("start", {}) as Dictionary).get("record", ""))
	if record_path != "":
		var kept: Dictionary = WorldData.load_json(record_path)
		if not kept.is_empty() and from_dict(kept):
			requests = requests.filter(func(r): return str(r.get("status", "")) != "pending")
			scenario = Scenarios.fresh(self, way)
			Scenarios.begin(self, way)
			Scenarios.take_stock(self)
			Sickness.begin(self, way)  # the rule for sickness, on or off as the way says (step 60; the record has none of it)
			log_event(str(way.get("opening", "%s, %d." % [clock.season().capitalize(), clock.year])))
			world_loaded.emit()
			changed.emit()
			Scenarios.announce_start(self, way)
			return
		push_error("The record a way to play starts from could not be read: %s" % record_path)
		way = Scenarios.way(self, Scenarios.PLAIN)  # (the plain valley, rather than this way in an empty one)
	clock = Clock.new()
	var begins: Dictionary = Scenarios.start_date(self, way)
	clock.from_dict(begins if not begins.is_empty() else rules.get("start_date", {}))
	var hh: Dictionary = WorldData.load_json(HOUSEHOLD_PATH)
	household = Household.new()
	household.from_dict(hh)
	var start_stock: Dictionary = hh.get("stockpile", {})
	stock = {}
	for r in RESOURCES:
		stock[r] = float(start_stock.get(r, 0))
	food_lots = {"forage": float(stock["food"])}
	_bring_animals()
	buildings = []
	for p in BUILDING_PATHS:
		buildings.append(WorldData.load_json(p))
	tasks = []
	felled_trees = []
	quarried = {}
	path_wear = {}
	named_routes = {}
	habit_sites = {}
	walked_today = 0.0
	walk_saved_today = 0.0
	weather_enabled = true
	weather_rng.seed = int(weather_rules.get("random_seed", 4242))
	weather = {}
	scenario = Scenarios.fresh(self, way)  # before the first day's weather, which is already the way's own
	_new_weather_day(true)
	creek = {}
	flood_history = []
	_creek_day(true)
	_settle_buildings()
	claims = []
	_ensure_claims(false)
	neighbors = []
	agreements = []
	announcements = []
	settler_pending = {}
	ledger = []
	debts = []
	requests = []
	knowledge = {}
	scraps_kg = 0.0
	visits = []
	project_order = []
	roads = []
	ways = []
	way_cache = {}
	grass = {}
	grass_cache = {}
	founding = []
	leases = []
	easements = []
	purse = {}
	township = {}
	school = {}
	pasture = {}
	meadows = {}
	dealings = {}
	director = {}
	chronicle = []
	Scenarios.begin(self, way)  # what this way's wagon carried, the snow lying, who is on the road behind
	Scenarios.take_stock(self)  # (the valley as it begins: nobody in it yet but the household)
	# Three that a new world kept from the game played before it (found 24 Dec, when the same unattended run came out
	# two ways): how foul the water was, and the days the animals were last tended and a pig last butchered.
	water_conc = 0.0
	tended_on = ""
	butchered_on = ""
	features = {"visitors": true}
	compost = {"fresh_kg": 0.0, "ready_kg": 0.0}
	priorities = (rules.get("priorities_default", {}) as Dictionary).duplicate(true)
	_next_task_id = 1
	rng.seed = int(rules.get("random_seed", 1824))
	Sickness.begin(self, way)  # the rule for sickness, on or off as the way says (step 60); after the seed, which its chances go by
	Finding.begin(self)  # nothing is known of the country round the valley but what everybody knew coming up it (step 62)
	log_lines = []
	shortages = {}
	hunted_on = ""
	pigs_out = false
	animals_thirsty = false
	_suffering_logged = false
	_silence_logged = false
	_accum = 0.0
	for m in household.members:
		_add_birth_history(m)
		Household.add_history(m, clock.date_text(), "Settled at the homestead beside the creek")
	_update_activities()
	log_event(str(way.get("opening", "Spring, %d. The %s family settles beside the creek." % [clock.year, household.family_name])))
	world_loaded.emit()
	changed.emit()
	Scenarios.announce_start(self, way)


func _add_birth_history(m: Dictionary) -> void:
	var born: Dictionary = m.get("born", {})
	if born.is_empty():
		return
	Household.add_history(m, Clock.format_date(int(born["year"]), int(born["month"]), int(born["day"])), "Born")


func schedule() -> Dictionary:
	return rules.get("schedule", {})


# --- Time ------------------------------------------------------------------

func _process(delta: float) -> void:
	if clock == null or speed <= 0:
		return
	var sph: float = SECONDS_PER_HOUR[speed]
	_accum += delta
	var steps := 0
	while _accum >= sph and steps < MAX_STEPS_PER_FRAME and speed > 0:
		_accum -= sph
		step_hour()
		steps += 1
	if steps >= MAX_STEPS_PER_FRAME:
		_accum = 0.0
	_fraction = clampf(_accum / sph, 0.0, 1.0)


## How far through the current hour we are (0..1), for smooth visuals.
func hour_fraction() -> float:
	return _fraction


func set_speed(s: int) -> void:
	speed = clampi(s, 0, SECONDS_PER_HOUR.size() - 1)
	if speed > 0:
		_resume_speed = speed
	changed.emit()


func toggle_pause() -> void:
	set_speed(_resume_speed if speed == 0 else 0)


func step_hour() -> void:
	var crossed: Dictionary = clock.advance_hour()
	var is_dawn := clock.hour == int(schedule().get("wake_hour", 6))
	if is_dawn:
		for m in household.members:
			m["labor_used_today"] = 0.0
		walked_today = 0.0
		walk_saved_today = 0.0
		rain_caught_today = 0.0
	if crossed["day"]:
		_new_weather_day(false)
		_creek_day(false)
	_consume_hour()
	_catch_rain()
	_update_health()
	_work_hour()
	_plan_work()
	_assign_tasks()
	_update_activities()
	_garden_hour()
	if is_dawn:
		Pasture.day_start(self)  # before the families plan their day: whose turn it is to mind the herd (step 53)
		Sickness.day_start(self)  # and who is down this morning, who nurses them, who was up watching (step 60)
		Finding.day_start(self)  # what the valley knows of the country: it touches nothing else (step 62)
		Meadows.day_start(self)  # the meadows below: the question when it is time, the year's dealing, who stakes today (step 63)
		Settlers.day_start(self)
		Exchange.day_start(self)
		Visitors.day_start(self)
		Roads.day_start(self)
		Money.month_start(self)
		Trader.day_start(self)
		Township.day_start(self)
		School.day_start(self)
		Drover.day_start(self)
		Property.day_start(self)
		Succession.day_start(self)
		Director.day_start(self)  # last: it looks at the valley as the morning leaves it (step 55)
		Scenarios.day_start(self)  # and then the way to play: is this the morning it is looked at? (step 58)
		_hay_warning_day()
	Settlers.hour(self)
	Finding.hour(self)  # a site the surveyor was asked to measure is measured toward evening on its day (step 62)
	if crossed["day"]:
		Pasture.day_end(self)  # the herd on the high ground grazes before the cattle by the houses (step 53)
		Meadows.day_end(self)  # a flood over the meadows below in the hay season (step 63)
		Settlers.day_end(self)
		School.day_end(self)
		_check_birthdays()
		_garden_day()
		_animals_day()
		_compost_day()
		_water_day()
		_paths_day()
	if crossed["season"]:
		log_event("%s has begun." % clock.season().capitalize())
	changed.emit()
	if is_dawn:
		day_started.emit()


func _check_birthdays() -> void:
	for m in household.living():
		var born: Dictionary = m.get("born", {})
		if int(born.get("month", 0)) == clock.month and int(born.get("day", 0)) == clock.day:
			log_event("%s turns %d." % [Household.first_name(m), Household.age_of(m, clock)])


func is_work_hour(h: int) -> bool:
	var s := schedule()
	return h >= int(s.get("wake_hour", 6)) and h < int(s.get("work_end_hour", 20))


func is_sleep_hour(h: int) -> bool:
	var s := schedule()
	return h >= int(s.get("sleep_hour", 21)) or h < int(s.get("wake_hour", 6))


# --- Needs and health --------------------------------------------------------

## How much of a resource the household uses per day right now.
func daily_use(resource: String) -> float:
	if resource == "hay":
		return animal_hay_need()
	if resource == "stone" or resource == "salt":
		return 0.0
	if resource == "firewood":
		if household.living().is_empty():
			return 0.0
		# An improved stove (Clark Beddows's knowledge) burns less wood for the same warmth.
		var saving := clampf(building_effect("firewood_saving"), 0.0, 0.6)
		if weather_enabled and weather.has("temp_c"):
			var ft: Dictionary = weather_rules.get("firewood_by_temperature", {})
			return (float(ft.get("base_kg", 4.0)) + float(ft.get("kg_per_degree_below", 1.0)) \
				* maxf(0.0, float(ft.get("comfort_c", 15.0)) - float(weather["temp_c"]))) * (1.0 - saving)
		var by_season: Dictionary = rules.get("firewood_per_household_per_day", {})
		return float(by_season.get(clock.season(), 0)) * (1.0 - saving)
	var per_person: Dictionary = rules.get("consumption_per_person_per_day", {})
	var people := float(per_person.get(resource, 0)) * household.consumption_weight(clock, rules)
	if resource == "water":
		return people + animal_water_need()
	if resource == "food":
		return people + animal_feed_need()
	return people


## What the family itself eats or drinks in a day, leaving out the animals.
func family_use(resource: String) -> float:
	var per_person: Dictionary = rules.get("consumption_per_person_per_day", {})
	return float(per_person.get(resource, 0)) * household.consumption_weight(clock, rules)


## A store about to run out (rules: urgent_below_days): its work comes before everything else, the household's
## routine and what the player asked for alike, and whoever can stand goes (step 45: with seven trips of foraging
## waiting, nobody fetched water, and the Hales died of thirst on 23 January 1826). Food is reckoned on what the
## family itself eats; water and firewood on everything they go to (the animals drink from the same barrel).
func urgent_need(resource: String) -> bool:
	if resource == "" or household.living().is_empty():
		return false
	var u: Dictionary = rules.get("urgent_below_days", {})
	if not u.has(resource):
		return false
	if resource == "firewood" and not _cold_now():
		return false  # a summer's cooking fire can wait
	var use := family_use("food") if resource == "food" else daily_use(resource)
	return use > 0.0 and float(stock.get(resource, 0.0)) < use * float(u[resource])


func _cold_now() -> bool:
	if weather_enabled and weather.has("temp_c"):
		return float(weather["temp_c"]) < 5.0
	return clock.season() == "winter"


## Which need a piece of work meets: water, food (foraging, hunting, butchering) or firewood.
func need_of(action_id: String) -> String:
	var res := str(actions().get(action_id, {}).get("resource", ""))
	match res:
		"water", "food", "firewood":
			return res
		"game", "meat":
			return "food" if action_id in ["hunt", "butcher"] else ""
	return ""


# --- Hay meadows (step 48) ------------------------------------------------------------
# The owner, 3 Dec, on hay for 1827: "All options." A meadow sown with timothy and clover cuts half as much again
# for the work as the wild grass by the creek, up to what its ground gives in a summer.

func meadow_rules() -> Dictionary:
	return structure_types.get("hay_meadow", {}).get("effects", {}).get("hay_meadow", {})


## The year a meadow finished today first cuts: this summer if it's laid down before the haying starts.
func meadow_from_year() -> int:
	var w: Array = actions().get("make_hay", {}).get("window", [[6, 15], [9, 15]])
	var before := clock.month < int(w[0][0]) or (clock.month == int(w[0][0]) and clock.day < int(w[0][1]))
	return clock.year if before else clock.year + 1


## What a meadow cuts in a summer, by its ground.
func meadow_season_kg(b: Dictionary) -> float:
	var fp := meadow_fp(b)
	return float(fp["width"]) * float(fp["depth"]) * float(meadow_rules().get("kg_per_m2", 0.4))


## A meadow's footprint: its own, or the type's.
func meadow_fp(b: Dictionary) -> Dictionary:
	var fp: Dictionary = b.get("footprint", structure_types.get("hay_meadow", {}).get("footprint", {}))
	return {"width": float(fp.get("width", 20)), "depth": float(fp.get("depth", 80))}


## Hay still to cut from a meadow this summer (0 before it's established, or once it's mown).
func meadow_room(b: Dictionary) -> float:
	if b.is_empty() or str(b.get("status", "")) != "complete" or clock.year < int(b.get("meadow_from", clock.year)):
		return 0.0
	var cut := float(b.get("meadow_cut", 0.0)) if int(b.get("meadow_year", 0)) == clock.year else 0.0
	return maxf(meadow_season_kg(b) - cut, 0.0)


## Haying on a meadow: what the work would have got from the wild grass, half as much again, while the meadow
## lasts; past that, the rest of the work goes on the wild grass. Counts it against the meadow's summer.
func meadow_yield(b: Dictionary, wild_kg: float) -> float:
	var room := meadow_room(b)
	if room <= 0.0:
		return wild_kg
	var f := float(meadow_rules().get("yield_factor", 1.5))
	var full := wild_kg * f
	var from_meadow := minf(full, room)
	if int(b.get("meadow_year", 0)) != clock.year:
		b["meadow_year"] = clock.year
		b["meadow_cut"] = 0.0
	b["meadow_cut"] = float(b["meadow_cut"]) + from_meadow
	return from_meadow + (full - from_meadow) / f


## Where the household's haying is reckoned from: the door of the house (step 49).
func hay_home() -> Vector2:
	if not home_door.is_empty():
		return Vector2(float(home_door["x"]), float(home_door["z"]))
	var h := find_building(str(household.home)) if household else {}
	if not h.is_empty():
		return Vector2(float(h["position"]["x"]), float(h["position"]["z"]) + 3.2)
	return Vector2(128.0, 128.0)


## Is there hay to make: a meadow with hay to cut, or standing grass in reach (step 49)?
func hay_ground_left() -> bool:
	return not meadow_to_cut().is_empty() or not Grass.site(self, household.id, hay_home(), reachable_now).is_empty() \
		or not Meadows.site_for(self, str(household.id), hay_home()).is_empty()  # (and the meadows below, where the household may mow: step 63)


## What a stint of mowing would bring a household at a spot on the valley's own grass: what stands on the patch
## round it that the stint would mow (reckoned as the mowing itself goes, and nothing cut), and no more than a stint
## makes.
func stint_here(at: Dictionary, party := "") -> float:
	var g: Dictionary = animal_rules.get("grass", {})
	if not at.has("grass"):
		return float(g.get("stint_kg", 150.0))
	return Grass.mow(self, party if party != "" else str(household.id), at, float(g.get("stint_kg", 150.0)), true)


## Once a summer: the grass in reach is all cut.
func _note_no_grass() -> void:
	if int(grass.get("noted", 0)) == clock.year or growth_of_grass() <= 0.0:
		return
	grass["noted"] = clock.year
	var r := Grass.in_reach(self, household.id, hay_home())
	log_event("The grass within reach of the house is cut for this summer (%s made from it). More hay must come from a meadow, a neighbor or Reed's stack." % tok("kg", float(r["cut"])))


func growth_of_grass() -> float:
	return Grass.growth(self)


## The household's meadow with hay to cut this summer, or {}.
func meadow_to_cut() -> Dictionary:
	for b in buildings:
		if str(b.get("type", "")) == "hay_meadow" and meadow_room(b) > 1.0:
			return b
	return {}


## Somewhere in a meadow to mow: the next stretch along it as it's cut.
func meadow_spot(b: Dictionary) -> Dictionary:
	var fp := meadow_fp(b)
	var c := WorldData.vec3(b.get("position", {}))
	var share := 1.0 - meadow_room(b) / maxf(meadow_season_kg(b), 1.0)
	var lx := (rng.randf() - 0.5) * float(fp["width"]) * 0.8
	var lz := (share - 0.5) * float(fp["depth"]) * 0.9
	var th := deg_to_rad(float(b.get("rotation_y_degrees", 0.0)))
	return {"x": snappedf(c.x + lx * cos(th) + lz * sin(th), 0.1), "z": snappedf(c.z - lx * sin(th) + lz * cos(th), 0.1), "meadow": str(b["id"])}


## The meadows to draw, April to October: tiles of standing grass and of stubble, in the order they're mown.
## [x, z, level] (8 standing, 9 mown).
func meadow_cells() -> Array:
	var out: Array = []
	if clock.month < 4 or clock.month > 10:
		return out
	var all: Array = buildings.filter(func(b): return str(b.get("type", "")) == "hay_meadow" and str(b.get("status", "")) == "complete")
	for n in neighbors:
		all.append_array((n.get("buildings", []) as Array).filter(func(b): return str(b.get("type", "")) == "hay_meadow" and str(b.get("status", "")) == "complete"))
	for b in all:
		var fp := meadow_fp(b)
		var w := float(fp["width"])
		var d := float(fp["depth"])
		var c := WorldData.vec3(b.get("position", {}))
		var th := deg_to_rad(float(b.get("rotation_y_degrees", 0.0)))
		var cut := float(b.get("meadow_cut", 0.0)) if int(b.get("meadow_year", 0)) == clock.year else 0.0
		var share := clampf(cut / maxf(meadow_season_kg(b), 1.0), 0.0, 1.0)
		var step := 2.4
		var nx := maxi(floori(w / step), 1)
		var nz := maxi(floori(d / step), 1)
		var mown := roundi(nx * nz * share)
		var k := 0
		for iz in nz:
			for ix in nx:
				var lx := -w / 2.0 + step * (ix + 0.5)
				var lz := -d / 2.0 + step * (iz + 0.5)
				out.append([c.x + lx * cos(th) + lz * sin(th), c.z - lx * sin(th) + lz * cos(th), 9 if k < mown else 8])
				k += 1
	return out


## Firewood at the winter burn, all year: what the gauge shows, so a summer's slow burn doesn't read as
## years of wood (owner, 3 Dec: "always show the winter burn rate so that I don't think I have 5 years of
## firewood"). Other stores: days at today's use.
func gauge_days(resource: String) -> float:
	if resource != "firewood":
		return days_of_supply(resource)
	var use := winter_firewood_use()
	return INF if use <= 0.0 else float(stock["firewood"]) / use


## A winter day's firewood: the coldest months' mean temperature (or the winter rate), less the stove's saving.
func winter_firewood_use() -> float:
	if household.living().is_empty():
		return 0.0
	var saving := clampf(building_effect("firewood_saving"), 0.0, 0.6)
	if weather_enabled:
		var means: Array = weather_rules.get("monthly_mean_temp_c", [])
		var cold := 0.0
		if means.size() == 12:
			cold = (float(means[11]) + float(means[0]) + float(means[1])) / 3.0
		var ft: Dictionary = weather_rules.get("firewood_by_temperature", {})
		return (float(ft.get("base_kg", 4.0)) + float(ft.get("kg_per_degree_below", 1.0)) * maxf(0.0, float(ft.get("comfort_c", 15.0)) - cold)) * (1.0 - saving)
	return float(rules.get("firewood_per_household_per_day", {}).get("winter", 25)) * (1.0 - saving)


func days_of_supply(resource: String) -> float:
	var use := daily_use(resource)
	if use <= 0.0:
		return INF
	return float(stock[resource]) / use


## Base storage plus whatever finished buildings add (a woodshed, say).
func capacity(resource: String) -> float:
	var caps: Dictionary = rules.get("storage_capacity", {})
	var total := float(caps.get(resource, 0))
	for b in buildings:
		if str(b.get("status", "complete")) != "complete":
			continue
		var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
		var extra: Dictionary = t.get("effects", {}).get("storage_capacity", {})
		total += float(extra.get(resource, 0))
	return total


func _consume_hour() -> void:
	var season := clock.season()
	var wb: Dictionary = rules.get("wellbeing", {})
	var shortage_pen: Dictionary = wb.get("shortage_penalty_per_hour", {})
	var cold_pen: Dictionary = wb.get("cold_penalty_per_hour", {})
	var penalty := 0.0
	_sync_food_lots()
	for r in RESOURCES:
		var need := daily_use(r) / 24.0
		var have := float(stock[r])
		var is_short := need > 0.0 and have < need
		if r == "food":
			# The pigs and hens eat scraps and spoiled food first (owner, 29 Nov).
			var from_scraps := minf(scraps_kg, animal_feed_need() / 24.0)
			scraps_kg -= from_scraps
			need -= from_scraps
			is_short = need > 0.0 and have < need
			var eaten := minf(need, have)
			_take_food(eaten)
			# Peelings, whey and leavings from what the family eats.
			var people_h := maxf(daily_use("food") - animal_feed_need(), 0.0) / 24.0
			scraps_kg += minf(eaten, people_h) * float(compost_rules().get("kitchen_scraps_share", 0.08))
		elif r == "water":
			# The family drinks first; the animals have what's left (step 45).
			var people := family_use("water") / 24.0
			var drunk := minf(people, have)
			var to_animals := minf(maxf(need - people, 0.0), have - drunk)
			stock[r] = maxf(have - drunk - to_animals, 0.0)
			is_short = people > 0.0 and have < people
			var animals_short := need - people > 0.001 and to_animals < need - people - 0.001
			if animals_short and not animals_thirsty and not is_short and not household.living().is_empty():
				log_event("The water's too low for the animals as well: the family drinks first.")
			animals_thirsty = animals_short
		else:
			stock[r] = maxf(have - need, 0.0)
		if is_short:
			if r == "firewood":
				penalty += float(cold_pen.get(season, 0))
			else:
				penalty += float(shortage_pen.get(r, 0))
			if not shortages.get(r, false):
				log_event(SHORTAGE_TEXT[r] if r != "hay" or cows_word() == "the cow" else "The hay is gone. The cows go hungry.")
		shortages[r] = is_short

	_spoil_hour()
	if penalty > 0.0:
		household.wellbeing = maxf(household.wellbeing - penalty, 0.0)
	else:
		household.wellbeing = minf(household.wellbeing + float(wb.get("recovery_per_hour", 0.1)), 100.0)
	if household.wellbeing < 30.0 and not _suffering_logged and not household.living().is_empty():
		log_event("The %s family is suffering." % household.family_name)
		_suffering_logged = true
	elif household.wellbeing > 50.0:
		_suffering_logged = false


func vulnerability(m: Dictionary) -> float:
	var n: Dictionary = rules.get("needs", {})
	var age := Household.age_of(m, clock)
	if age < int(n.get("vulnerable_under_age", 8)) or age >= int(n.get("vulnerable_from_age", 60)):
		return float(n.get("vulnerability_factor", 1.5))
	return 1.0


func is_cold_now() -> bool:
	var cold_pen: Dictionary = rules.get("wellbeing", {}).get("cold_penalty_per_hour", {})
	var night := clock.hour >= 18 or clock.hour < 8
	if weather_enabled and weather.has("temp_c"):
		var cn: Dictionary = weather_rules.get("cold_night", {})
		return shortages.get("firewood", false) and night and float(weather["temp_c"]) < float(cn.get("below_c", 10.0))
	return shortages.get("firewood", false) and night and float(cold_pen.get(clock.season(), 0)) > 0.0


func _update_health() -> void:
	var n: Dictionary = rules.get("needs", {})
	var loss_table: Dictionary = n.get("health_loss_per_hour", {})
	var cold_pen: Dictionary = rules.get("wellbeing", {}).get("cold_penalty_per_hour", {})
	var cold := is_cold_now()
	var sick_below := float(n.get("sick_below_health", 40))
	for m in household.living():
		var v := vulnerability(m)
		var hyd := float(m["hydration"])
		var nour := float(m["nourishment"])
		if shortages.get("water", false):
			hyd -= float(n.get("hydration_drain_per_hour", 2.0))
		else:
			hyd += float(n.get("hydration_recover_per_hour", 10.0))
		if shortages.get("food", false):
			nour -= float(n.get("nourishment_drain_per_hour", 0.4))
		else:
			nour += float(n.get("nourishment_recover_per_hour", 2.0))
		hyd = clampf(hyd, 0.0, 100.0)
		nour = clampf(nour, 0.0, 100.0)
		m["hydration"] = hyd
		m["nourishment"] = nour

		var harms := {}
		if hyd <= 0.0:
			harms["thirst"] = float(loss_table.get("thirst", 3.0)) * v
		if nour <= 0.0:
			harms["hunger"] = float(loss_table.get("hunger", 0.4)) * v
		if cold:
			if weather_enabled and weather.has("temp_c"):
				var cn: Dictionary = weather_rules.get("cold_night", {})
				harms["cold"] = float(cn.get("health_loss_per_degree_hour", 0.04)) \
					* (float(cn.get("below_c", 10.0)) - float(weather["temp_c"])) * v
			else:
				harms["cold"] = float(cold_pen.get(clock.season(), 0)) * v
		if Sickness.ill_with(m) != "":
			harms[Sickness.ill_with(m)] = Sickness.harm_today(self, m) / 24.0  # a sickness taken from somebody (step 60)
		elif m.has("illness"):
			harms["flux"] = float(water_rules.get("illness", {}).get("health_loss_per_hour", 0.35)) * v
		var health := float(m["health"])
		if not harms.is_empty():
			var worst := ""
			var total := 0.0
			for cause in harms:
				total += float(harms[cause])
				if worst == "" or float(harms[cause]) > float(harms[worst]):
					worst = cause
			health -= total
			m["last_harm"] = worst
		elif hyd > 50.0 and nour > 50.0:
			health += float(n.get("health_recover_per_hour", 0.3))
		health = clampf(health, 0.0, 100.0)
		m["health"] = health

		if health <= 0.0:
			_die(m, str(m.get("last_harm", "")))
			continue

		var old: String = m["condition"]
		var cond := "well"
		if health < sick_below or m.has("illness"):
			cond = "sick"
		elif hyd < 30.0:
			cond = "thirsty"
		elif nour < 30.0:
			cond = "hungry"
		elif cold:
			cond = "cold"
		m["condition"] = cond
		if cond == "sick" and old != "sick" and not m.has("illness"):
			log_event("%s has fallen ill." % Household.first_name(m))
			Household.add_history(m, clock.date_text(), "Fell ill (%s)" % str(m.get("last_harm", "")))
		elif old == "sick" and cond != "sick":
			log_event("%s is recovering." % Household.first_name(m))
			Household.add_history(m, clock.date_text(), "Recovered")


## "of hunger", "of the flux (dysentery)", "of the canker rash (scarlet fever)": what a death of this cause is called.
func death_text(cause: String) -> String:
	if DEATH_CAUSE_TEXT.has(cause):
		return str(DEATH_CAUSE_TEXT[cause])
	var t: String = Sickness.death_text(self, cause)
	return t if t != "" else "of illness"


func _die(m: Dictionary, cause: String) -> void:
	m["alive"] = false
	m["health"] = 0.0
	m["condition"] = "dead"
	m["died"] = {"year": clock.year, "month": clock.month, "day": clock.day, "cause": cause}
	var cause_text: String = death_text(cause)
	Household.add_history(m, clock.date_text(), "Died %s" % cause_text)
	var task := task_of(m)
	if not task.is_empty():
		task["person"] = ""
		task["done"] = 0.0
	m["task"] = 0
	log_event("%s has died %s, aged %d." % [m.get("name", "?"), cause_text, Household.age_of(m, clock)])
	Director.chronicle(self, "death", "%s died %s, aged %d." % [m.get("name", "?"), cause_text, Household.age_of(m, clock)])
	person_died.emit(str(m.get("id", "")))
	if household.living().is_empty() and not _silence_logged:
		_silence_logged = true
		log_event("The %s homestead falls silent." % household.family_name)
		set_speed(0)
		Succession.offer(self)  # who the valley follows now (step 51)


# --- Work ------------------------------------------------------------------

func actions() -> Dictionary:
	return rules.get("actions", {})


## The typical amount an action yields right now (before skill and chance).
func expected_amount(action_id: String) -> float:
	var action: Dictionary = actions().get(action_id, {})
	if action.has("amount_by_season"):
		var by_season: Dictionary = action["amount_by_season"]
		# (A way to play may make the woods and the creek give less to everyone: step 59.)
		return float(by_season.get(clock.season(), 0)) * (Scenarios.forage_factor(self) if action_id == "forage" else 1.0)
	return float(action.get("amount", 0))


func pending_amount(resource: String) -> float:
	var total := 0.0
	for t in tasks:
		var action: Dictionary = actions().get(t["action"], {})
		if action.get("resource", "") == resource:
			total += expected_amount(t["action"])
	return total


func can_do(m: Dictionary, action_id: String) -> bool:
	var action: Dictionary = actions().get(action_id, {})
	return Household.is_alive(m) and Household.age_of(m, clock) >= int(action.get("min_age", 0))


## Empty string if the work can be asked for, otherwise the reason it can't.
func why_not(action_id: String) -> String:
	var action: Dictionary = actions().get(action_id, {})
	if action.is_empty():
		return "Unknown work."
	# Work lent or owed to others doesn't count against it (step 46: two days lent to the Pratts filled the list).
	var own := tasks.filter(func(t): return not str(t.get("action", "")) in ["help_neighbor", "school_work", "mind_herd", "keep_table"]).size()
	if own >= int(rules.get("max_queued_tasks", 8)) and not urgent_need(need_of(action_id)):
		return "Enough work is already waiting."  # but a store about to run out can always be asked for (step 45)
	if action_id == "butcher":
		if tasks.any(func(t): return t["action"] == "butcher" and t["person"] == ""):
			return "A pig is already waiting to be butchered."
		if pig_to_butcher("asked").is_empty():
			return "No pig to butcher."
	var anyone := false
	for m in household.members:
		if can_do(m, action_id):
			anyone = true
	if not anyone:
		return "No one in the household can do this."
	if not action_available(action_id):
		if action.has("window") and not _in_window(action["window"]):
			var w: Array = action["window"]
			return "Only between %s and %s." % [Clock.format_date(clock.year, int(w[0][0]), int(w[0][1])).trim_suffix(" %d" % clock.year),
				Clock.format_date(clock.year, int(w[1][0]), int(w[1][1])).trim_suffix(" %d" % clock.year)]
		return "Not in this weather."
	var r: String = action["resource"]
	if r == "stone" and _nearest_rock_with_stone().is_empty():
		return "No stone left in the rocks nearby."
	if stock.has(r) and float(stock[r]) + pending_amount(r) >= capacity(r):
		return "The %s store will be full." % r
	return ""


## Asks the household to do some work. Someone free and able takes it now
## (in working hours) or first thing in the morning.
func perform(action_id: String) -> bool:
	var reason := why_not(action_id)
	if reason != "":
		log_event(reason)
		changed.emit()
		return false
	if action_id == "butcher":
		var pig := pig_to_butcher("asked")
		_queue("butcher", false, {"animal": str(pig["id"]), "hours": float(animal_rules.get("butchering", {}).get("hours_per_pig", 6)), "site": _animal_site()})
	else:
		_queue(action_id, false)
	_assign_tasks()
	_update_activities()
	changed.emit()
	return true


## Drops the extra trips that were asked for and that nobody has started (the Work section's button, step 45).
func clear_waiting_asked() -> int:
	var before := tasks.size()
	tasks = tasks.filter(func(t): return t.get("routine", false) or t["person"] != "" \
		or not bool(actions().get(str(t["action"]), {}).get("manual", true)))
	changed.emit()
	return before - tasks.size()


func waiting_asked_count() -> int:
	return tasks.filter(func(t): return not t.get("routine", false) and t["person"] == "" \
		and bool(actions().get(str(t["action"]), {}).get("manual", true))).size()


func _queue(action_id: String, routine: bool, extra := {}) -> void:
	var action: Dictionary = actions()[action_id]
	var task := {
		"id": _next_task_id,
		"action": action_id,
		"person": "",
		"done": 0.0,
		"hours": float(action["hours"]),
		"site": _pick_site(str(action["resource"])),
		"routine": routine,
	}
	task.merge(extra, true)
	tasks.append(task)
	_next_task_id += 1


# --- Priorities ----------------------------------------------------------------

## The first action that produces a resource.
func action_for(resource: String) -> String:
	for id in actions():
		if actions()[id].get("resource", "") == resource:
			return id
	return ""


## Daily use the household plans around. In autumn it plans firewood for
## winter, so the woodpile is built up before the cold arrives.
func planning_use(resource: String) -> float:
	if resource == "hay":
		return animal_hay_need(true)
	if resource == "firewood" and clock.season() == "autumn" and not household.living().is_empty():
		var by_season: Dictionary = rules.get("firewood_per_household_per_day", {})
		return maxf(daily_use(resource), float(by_season.get("winter", 0)))
	return daily_use(resource)


## A priority set this high means "all there's room for" (the last hay step).
const PRIORITY_FILL_DAYS := 100000.0


## The amount the household tries to keep on hand.
func priority_target(resource: String) -> float:
	var p: Dictionary = priorities.get(resource, {})
	if not p.get("enabled", false):
		return 0.0
	return minf(float(p.get("days", 0)) * planning_use(resource), capacity(resource))


func set_priority(resource: String, enabled: bool, days: float) -> void:
	priorities[resource] = {"enabled": enabled, "days": maxf(days, 0.0)}
	if not enabled:
		# Drop routine work for it that nobody has started.
		tasks = tasks.filter(func(t): return not (t.get("routine", false) and t["person"] == ""
			and actions().get(t["action"], {}).get("resource", "") == resource))
	_plan_work()
	_assign_tasks()
	_update_activities()
	changed.emit()


## Day step up/down through the allowed values (1, 2, 3, 5, 7, 10 ...).
func step_priority_days(resource: String, direction: int) -> void:
	var steps: Array = rules.get("priority_day_steps_" + resource, rules.get("priority_day_steps", [1, 2, 3, 5, 7, 14, 30]))
	var p: Dictionary = priorities.get(resource, {"enabled": true, "days": 2})
	var current := float(p.get("days", 2))
	var i := 0
	while i < steps.size() - 1 and float(steps[i]) < current:
		i += 1
	if direction > 0 and float(steps[i]) <= current:
		i = mini(i + 1, steps.size() - 1)
	elif direction < 0:
		i = maxi(i - 1, 0)
	set_priority(resource, bool(p.get("enabled", true)), float(steps[i]))


## Queues routine work when a store is below its target and someone is free
## to do it. Runs every working hour.
func _plan_work() -> void:
	if not is_work_hour(clock.hour) or household.living().is_empty():
		return
	var max_routine := int(rules.get("max_routine_tasks", 4))
	var order: Array = RESOURCES.duplicate()
	if hay_wanted():
		order.erase("hay")
		order.insert(1, "hay")  # after water, before food and firewood
	for r in order:
		var action_id := action_for(r)
		var per_trip := expected_amount(action_id) if action_id != "" else 0.0
		if per_trip <= 0.0 or not action_available(action_id):
			continue
		var urgent := urgent_need(r)
		var deficit := priority_target(r) - (_on_hand_for_planning(r) + pending_amount(r))
		# No trips for a store with no room left: in summer the family plans on its fresh food, so with food ordered
		# for 270 days both adults foraged all day into a full store, and nobody made hay (owner, 2 Dec).
		var room := capacity(r) - float(stock[r]) - pending_amount(r)
		if room < per_trip * 0.25:
			# No room worth the trip: with the hay stack full, Abel spent six hours a day bringing back 2 kg. Urgent or
			# not: with five cows and the pigs in for the winter and a barrel that holds less than a day, the Pratts went
			# for water 51 times in a day, most of them bringing back nothing (step 51).
			continue
		if r == "hay" and deficit > 0.0 and not hay_ground_left():
			_note_no_grass()
			continue  # the grass in reach is all cut (step 49)
		deficit = minf(deficit, room)
		if r == "food" and _eats_fresh_now():
			# Outside winter the household eats fresh and keeps the long-keeping stores for winter, but it gathers only
			# a week of fresh food ahead, not the whole standing order of it (owner, 2 Dec: "They keep gathering food
			# even though they're above the threshold by a couple hundred days": with 270 days ordered, both adults
			# foraged all day).
			var fresh_days := float(garden_settings().get("fresh_food_days", 7.0))
			deficit = minf(deficit, daily_use("food") * fresh_days - (float(food_lots.get("forage", 0.0)) + pending_amount("food")))
		if urgent:
			# Running out: at least a day's worth, whatever the standing order says (step 45), as far as there's room.
			deficit = minf(maxf(deficit, daily_use(r) * 1.5 - (float(stock[r]) + pending_amount(r))), room)
		if r == "food" and deficit > 0.0:
			deficit -= _plan_hunt(urgent)
		# Work already waiting holds people back from a routine trip, but not from a store that's running out: then
		# whoever's free goes, past the cap on routine work (step 45: seven trips of foraging waiting kept anyone from
		# fetching water, and the Hales died of thirst).
		var free := _free_people_for(action_id, urgent) - (0 if urgent else _waiting_count((0 if hay_wanted() else 2) if action_id == "make_hay" else 0))
		while deficit > 0.0 and free > 0 and (urgent or _routine_count() < max_routine):
			_queue(action_id, true)
			deficit -= per_trip
			free -= 1
	_plan_animals()
	_plan_garden()
	_plan_construction()
	_plan_trail()
	_plan_ways()


## In winter a day's hunting brings in more than a day's foraging (a deer is 25 kg, and the woods give 1.5 kg for
## four hours' looking): when food is below what the household aims to keep, one of them goes out hunting each
## day (step 45), if there's room for a deer. Returns the food it's expected to bring.
func _plan_hunt(urgent: bool) -> float:
	var h: Dictionary = animal_rules.get("hunting", {})
	var hunt: Dictionary = actions().get("hunt", {})
	var forage: Dictionary = actions().get("forage", {})
	if hunt.is_empty() or forage.is_empty():
		return 0.0
	if not urgent and capacity("food") - float(stock["food"]) < float(h.get("deer_meat_kg", 25)):
		return 0.0  # no room for a deer: the larder's near full
	var per_hunt := float(h.get("chance_by_season", {}).get(clock.season(), 0.3)) * float(h.get("deer_meat_kg", 25)) * Scenarios.hunt_factor(self)
	if per_hunt / float(hunt["hours"]) <= expected_amount("forage") / float(forage["hours"]):
		return 0.0  # foraging pays better in this season
	if hunted_on == clock.date_text() or tasks.any(func(t): return t["action"] == "hunt") or _free_people_for("hunt", urgent) <= 0:
		return 0.0
	hunted_on = clock.date_text()
	_queue("hunt", true)
	return per_hunt


## Outside winter the household keeps itself in fresh food and leaves the
## long-keeping garden stores alone, so they're still there when winter comes.
func _on_hand_for_planning(resource: String) -> float:
	if resource == "food" and _eats_fresh_now():
		return float(food_lots.get("forage", 0.0))
	return float(stock[resource])


func _eats_fresh_now() -> bool:
	return clock.season() != "winter" and bool(garden_settings().get("eat_fresh_outside_winter", true))


func _free_people_for(action_id: String, urgent := false) -> int:
	var hours := float(actions()[action_id]["hours"])
	var n := 0
	for m in household.living():
		if int(m["task"]) == 0 and (m["condition"] != "sick" or urgent) and can_do(m, action_id) \
				and (urgent or household.person_labor_left(m, clock, rules) >= hours):
			n += 1
	return n


## Jobs nobody has taken yet; with max_rank, only those that come before (or with) a
## job of that rank (so waiting building work doesn't stop sowing being planned).
func _waiting_count(max_rank := 99) -> int:
	# What the Hales owe others waits on their own work (step 39), so it doesn't hold their own work back either
	# (step 45: eight jobs owed to neighbours, waiting, kept anyone from making hay).
	return tasks.filter(func(t): return t["person"] == "" and task_rank(t) <= max_rank \
		and not str(t.get("action", "")) in ["help_neighbor", "school_work", "mind_herd", "keep_table"]).size()


func _routine_count() -> int:
	return tasks.filter(func(t): return t.get("routine", false)).size()


## Mostly the usual spot for this kind of work (that's how paths form),
## sometimes somewhere new. The first usual spot is the nearest one.
## The 12 standing trees nearest home that aren't on another family's land.
func _firewood_trees_off_others_land() -> Array:
	var home := WorldData.vec3(find_building(household.home).get("position", {})) if household else Vector3.ZERO
	# Nearest first, and stop at twelve: the questions about land and the creek are asked of a few dozen trees,
	# not of every tree in the valley.
	var by_distance: Array = []
	for tr in trees:
		by_distance.append([Vector2(float(tr["x"]) - home.x, float(tr["z"]) - home.z).length_squared(), int(tr["i"]), tr])
	by_distance.sort()
	var out: Array = []
	for e in by_distance:
		var tr: Dictionary = e[2]
		if is_felled(int(tr["i"])) or on_others_land(float(tr["x"]), float(tr["z"])) or not reachable_now(float(tr["x"]), float(tr["z"])):
			continue
		out.append({"x": float(tr["x"]) + 1.3, "z": float(tr["z"])})
		if out.size() >= 12:
			break
	return out


func _pick_site(resource: String) -> Dictionary:
	if resource == "hay":
		# A meadow with hay still to cut this summer is mown first (step 48); then the nearest standing grass (step 49).
		var mb := meadow_to_cut()
		if not mb.is_empty():
			return meadow_spot(mb)
		var near := Grass.site(self, household.id, hay_home(), reachable_now)
		# The meadows below (step 63), where the household may mow there: when nothing stands in reach of the house,
		# or a stint down there, less the walk, would bring more than one on the nearest grass here.
		var below := Meadows.site_for(self, str(household.id), hay_home())
		if not below.is_empty() and (near.is_empty() or Meadows.better(self, str(household.id), hay_home(), stint_here(near), float(actions().get("make_hay", {}).get("hours", 6)))):
			return below
		return near
	if resource == "water":
		var w := water_source(true)
		if not w.is_empty():
			return w
	if resource == "stone":
		var rock := _nearest_rock_with_stone()
		return {} if rock.is_empty() else {"x": float(rock["x"]), "z": float(rock["z"]), "rock": int(rock["i"])}
	var list: Array = sites.get(resource, [])
	# Only sites the household can get to today (the creek may be in the way).
	list = list.filter(func(st): return reachable_now(float(st["x"]), float(st["z"])))
	if habit_sites.has(resource) and not reachable_now(float(habit_sites[resource]["x"]), float(habit_sites[resource]["z"])):
		return {} if list.is_empty() else (list[0] as Dictionary).duplicate()
	if resource == "firewood":
		list = list.filter(func(st): return not on_others_land(float(st["x"]), float(st["z"])))
		if habit_sites.has("firewood") and on_others_land(float(habit_sites["firewood"]["x"]), float(habit_sites["firewood"]["z"])):
			habit_sites.erase("firewood")
		if list.is_empty():
			list = _firewood_trees_off_others_land()
	if list.is_empty():
		return {}
	var habit_chance := float(path_rules().get("habit_chance", 0.85))
	if not (path_rules().get("habitual", []) as Array).has(resource):
		return (list[rng.randi_range(0, list.size() - 1)] as Dictionary).duplicate()
	if habit_sites.has(resource) and rng.randf() < habit_chance:
		return (habit_sites[resource] as Dictionary).duplicate()
	var pick: Dictionary
	if not habit_sites.has(resource) and not home_door.is_empty():
		var best_d := INF
		for site in list:
			var d := Vector2(float(site["x"]) - float(home_door["x"]), float(site["z"]) - float(home_door["z"])).length()
			if d < best_d:
				best_d = d
				pick = site
		habit_sites[resource] = pick.duplicate()
	else:
		pick = list[rng.randi_range(0, list.size() - 1)]
	return pick.duplicate()


func task_of(m: Dictionary) -> Dictionary:
	var tid := int(m.get("task", 0))
	if tid == 0:
		return {}
	for t in tasks:
		if int(t["id"]) == tid:
			return t
	return {}


func work_rate(m: Dictionary) -> float:
	var rates: Dictionary = rules.get("needs", {}).get("work_rate", {})
	return float(rates.get(m.get("condition", "well"), 1.0))


## Progress for the hour that just passed.
func _work_hour() -> void:
	var prev_hour := (clock.hour + 23) % 24
	if not is_work_hour(prev_hour):
		return
	var gain := float(rules.get("skill_gain_per_hour", 0.005))
	for m in household.living():
		var task := task_of(m)
		if task.is_empty() or site_flooded(task):
			continue
		var rate := work_rate(m) * weather_work_rate()
		if knowledge.has("good_tools") and str(task["action"]) in ["fell_timber", "build", "chop_firewood"]:
			rate *= float(Trader.R(self).get("store", {}).get("tools_rate", 1.1))  # good tools from Reed's store (step 40)
		if task["action"] == "fetch_water" and bool(creek.get("frozen", false)):
			rate *= float(creek_rules.get("ice_work_rate", 0.7))
		task["done"] = float(task["done"]) + rate
		m["labor_used_today"] = float(m["labor_used_today"]) + 1.0
		var skills: Dictionary = m["skills"]
		skills[task["action"]] = minf(float(skills.get(task["action"], 0.0)) + gain, 1.0)
		if float(task["done"]) >= float(task["hours"]):
			_complete(task, m)


func _complete(task: Dictionary, m: Dictionary) -> void:
	var action: Dictionary = actions()[task["action"]]
	_walk(m, task, action)
	match str(action.get("kind", "gather")):
		"fell":
			_complete_felling(task, m)
			return
		"build":
			_complete_building_work(task, m)
			return
		"garden":
			_complete_garden_work(task, m)
			return
		"quarry":
			_complete_quarrying(task, m)
			return
		"survey":
			_complete_marking(task, m)
			return
		"thatch":
			_complete_thatching(task, m)
			return
		"school":
			tasks.erase(task)
			m["task"] = 0
			School.add_hours(self, float(task["hours"]), "hales", Household.first_name(m))
			if not (m.get("history", []) as Array).any(func(h): return str(h.get("event", "")).begins_with("Worked on the school")):
				Household.add_history(m, clock.date_text(), "Worked on the schoolroom with the other families")
			return
		"trail":
			_complete_trail_work(task, m)
			return
		"way":
			_complete_way_work(task, m)
			return
		"animals":
			_complete_tending(task, m)
			return
		"butcher":
			_complete_butchering(task, m)
			return
		"salting":
			_complete_salting(task, m)
			return
		"smoking":
			_complete_smoking(task, m)
			return
		"hunt":
			_complete_hunt(task, m)
			return
		"look":
			Finding.look_done(self, task, m)  # a day spent looking over the country one way (step 62)
			return
		"stake":
			Meadows.stake_done(self, task, m)  # a day spent marking a piece of the meadows below (step 63)
			return
		"help":
			tasks.erase(task)
			m["task"] = 0
			Exchange.hales_help_done(self, task, m)
			return
		"herd":
			tasks.erase(task)
			m["task"] = 0
			Pasture.turn_done(self, Pasture.HALES, m)  # the household's turn minding the valley's herd (step 53)
			return
		"table":
			tasks.erase(task)
			m["task"] = 0
			Director.Openings.table_served(self, task, m)  # a party of travellers fed at the household's table (step 55)
			return
	var r: String = action["resource"]
	var amount := expected_amount(task["action"])
	var variation := float(action.get("variation", 0.0))
	if variation > 0.0:
		amount *= rng.randf_range(1.0 - variation, 1.0 + variation)
	if action.get("skill_affects", false):
		amount *= 0.75 + 0.5 * Household.skill(m, task["action"])
	if r == "hay" and str(task.get("site", {}).get("meadow", "")) != "":
		amount = meadow_yield(find_building(str(task["site"]["meadow"])), amount)
	elif r == "hay" and task.get("site", {}).has("meadows"):
		amount = Meadows.mow(self, str(household.id), amount)  # in the meadows below: what stands there for the household (step 63)
	elif r == "hay" and task.get("site", {}).has("grass"):
		amount = Grass.mow(self, household.id, task["site"], amount)  # what the ground around it has standing (step 49)
	if r == "hay" and task.get("site", {}).has("x") and not task.get("site", {}).has("meadows"):
		# Mowing at the valley's edge, a mower may see what lies beyond it (step 62: its own chances, nothing else touched).
		Finding.by_the_way(self, "hay", Household.first_name(m), Exchange.HALES, Vector2(float(task["site"]["x"]), float(task["site"]["z"])), m)
	amount = snappedf(amount, 0.1)
	var gained := 0.0
	if r == "food":
		gained = add_food("forage", amount)
	else:
		gained = minf(amount, maxf(capacity(r) - float(stock[r]), 0.0))  # (never less than nothing: a store can be over-full, step 51)
		if r == "water":
			_mix_water(gained, source_conc_at(task.get("site", {})))
		stock[r] = float(stock[r]) + gained
	tasks.erase(task)
	m["task"] = 0
	log_event("%s brought back %s of %s." % [Household.first_name(m), tok(UNITS[r], gained), r])


## Hands waiting work to people who are free, able and awake.
## Which work comes first when hands are short: what you asked for and keeping
## everyone fed, watered and warm; then the animals; then the season's farm
## work (sowing, weeding, harvest, haying, butchering), which won't wait;
## then building, which can.
func task_rank(task: Dictionary) -> int:
	# A store about to run out comes first, water before anything (step 45).
	var need := need_of(str(task.get("action", "")))
	if need != "" and urgent_need(need):
		return -2 if need == "water" else -1
	if str(task.get("action", "")) in ["help_neighbor", "school_work"]:
		return 2  # what the Hales owe others waits on their own water, food and animals (step 39: with every family raising, they died of thirst)
	if str(task.get("action", "")) in ["mind_herd", "keep_table"]:
		return 1  # the household's turn with the valley's herd: with the animals' work (step 53); and travellers waiting at the table (step 55)
	if not bool(task.get("routine", false)):
		return 0
	if _is_construction_task(task):
		return 3
	var kind := str(actions().get(str(task["action"]), {}).get("kind", ""))
	match kind:
		"animals":
			return 1
		"butcher":
			# A six-hour job. Ranked with the garden it never fitted in a day after the water and the foraging: queued on
			# 15 November 1825, it was still waiting when the Hales died, and ten pigs ate their winter food (step 45).
			return 0
		"garden", "salting", "smoking":
			return 2
	if str(task["action"]) == "make_hay":
		return 0 if hay_wanted() else 2
	return 0


## In the haying window, while the stack won't see the cattle through the winter ahead or is below the standing
## order, haying comes with the day's
## own needs, before the routine foraging and woodcutting, as on any farm in July (owner, 2 Dec: "Why aren't my hay
## stores growing?": with food and firewood ordered for 270 days and eight jobs owed to neighbours waiting, nobody
## had made hay all July 1826).
func hay_wanted() -> bool:
	if animal_hay_need(true) <= 0.0 or not _in_window(actions().get("make_hay", {}).get("window", [])):
		return false
	# Short for the winter, or below what the standing order asks for: make hay while the sun shines. (Haying was
	# ranked behind the routine work, and a six-hour job never fitted the hours left after the morning's foraging.)
	return hay_spare() <= 0.0 or float(stock["hay"]) + pending_amount("hay") < priority_target("hay")


func _assign_tasks() -> void:
	if not is_work_hour(clock.hour):
		return
	var order := tasks.filter(func(t): return t["person"] == "")
	order.sort_custom(func(a, b): return task_rank(a) < task_rank(b) or (task_rank(a) == task_rank(b) and int(a["id"]) < int(b["id"])))
	for task in order:
		if task["person"] != "":
			continue
		if site_flooded(task) or not action_available(str(task["action"])):
			continue
		if str(task["action"]) == "help_neighbor" and Sickness.shut(self):
			continue  # the household is keeping to itself until the sickness has passed: work sent out waits (step 60)
		var best: Dictionary = {}
		# Urgent work (water about to run out) goes to whoever can stand, sick or tired (step 45).
		var urgent := task_rank(task) < 0
		# Light work a child can do goes to the youngest who can (step 53: minding the herd, as children did).
		var young := bool(actions().get(str(task["action"]), {}).get("prefer_young", false))
		for m in household.living():
			if int(m["task"]) != 0 or (m["condition"] == "sick" and not urgent) or not can_do(m, task["action"]):
				continue
			if School.school_not_over(self, m):
				continue  # at school this morning (step 39)
			if household.person_labor_left(m, clock, rules) < float(task["hours"]) and not urgent:
				continue
			if not can_reach(m, task.get("site", {})):
				continue  # the creek is in the way
			if best.is_empty() or (Household.age_of(m, clock) < Household.age_of(best, clock) if young else Household.skill(m, task["action"]) > Household.skill(best, task["action"])):
				best = m
		if not best.is_empty():
			task["person"] = str(best["id"])
			best["task"] = int(task["id"])
		elif _blocked_by_creek(task) and _creek_wait_logged != clock.date_text():
			_creek_wait_logged = clock.date_text()
			log_event("Work across the creek waits: %s." % why_cannot_ford({"born": {"year": clock.year - 30, "month": 1, "day": 1}}))


# --- Construction ------------------------------------------------------------

func find_building(building_id: String) -> Dictionary:
	for b in buildings:
		if str(b.get("id", "")) == building_id:
			return b
	return {}


## A building of any household (the Hales' or a neighbour's), for cards.
func find_any_building(building_id: String) -> Dictionary:
	var b := find_building(building_id)
	if not b.is_empty():
		return b
	for n in neighbors:
		for nb in n.get("buildings", []):
			if str(nb.get("id", "")) == building_id:
				return nb
	if school.has("building") and str(school["building"].get("id", "")) == building_id:
		return school["building"]
	return {}


func _next_building_id() -> String:
	var n := 0
	for b in buildings:
		n = maxi(n, str(b.get("id", "building_0")).get_slice("_", 1).to_int())
	return "building_%06d" % (n + 1)


func count_structures(type_id: String) -> int:
	return buildings.filter(func(b): return str(b.get("type", "")) == type_id).size()


## Empty if another of this type can be built, otherwise why not.
func why_not_build(type_id: String) -> String:
	var t: Dictionary = structure_types.get(type_id, {})
	if bool(t.get("others_only", false)):
		return "Not one the household builds."
	if t.has("max_count") and count_structures(type_id) >= int(t["max_count"]):
		return "Already built (one per house)." if int(t["max_count"]) == 1 else "Already %d, the most there's call for." % int(t["max_count"])
	if t.has("available_from_year") and clock.year < int(t["available_from_year"]):
		return our(str(t.get("locked_reason", "Not until %d." % int(t["available_from_year"]))))
	var need := str(t.get("requires_knowledge", ""))
	if need != "" and not knowledge.has(need):
		return our(str(t.get("locked_reason", "The %s don't know how to build this yet." % household.plural())))
	return ""


## What the slope under a site asks of a building: {} on level-enough ground; {"why"} when
## it's too steep; else {"fall", "stone", "hours"} for stone piers under the low side.
func slope_need(type_id: String, x: float, z: float, rotation_deg: float, w := 0.0, d := 0.0) -> Dictionary:
	var t: Dictionary = structure_types.get(type_id, {})
	var sr: Dictionary = land_rules.get("slope", {})
	var fp: Dictionary = t.get("footprint", {})
	if w <= 0.0:
		w = float(fp.get("width", 4))
	if d <= 0.0:
		d = float(fp.get("depth", 4))
	var fall := float(terrain.ground_under(Vector3(x, 0.0, z), w, d, rotation_deg)["range"])
	var plain := float(t.get("max_fall_m", sr.get("max_fall_m", 1.0)))  # a hay meadow needn't be level (step 48)
	if fall <= plain:
		return {}
	var framed: bool = float(t.get("timber_logs", 0)) > 0.0 and not bool(t.get("spans_creek", false)) and str(t.get("attach", "")) == ""
	var most := float(sr.get("max_fall_with_piers_m", 1.5)) if framed else plain
	if type_id == "" or fall > most:
		return {"why": "Too steep here (the ground falls %s across it)" % tok("ft", fall), "fall": fall}
	var extra := (fall - plain) * w * d
	return {"fall": fall, "stone": snappedf(extra * float(sr.get("pier_stone_kg_per_m2_per_m", 50)), 10.0),
		"hours": snappedf(extra * float(sr.get("pier_hours_per_m2_per_m", 1.0)), 1.0)}


## Stakes out a new structure. The household builds it over the coming days.
func place_structure(type_id: String, x: float, z: float, rotation_deg: float) -> String:
	var t: Dictionary = structure_types.get(type_id, {})
	if t.is_empty() or why_not_build(type_id) != "":
		return ""
	var span := 0.0
	if bool(t.get("spans_creek", false)):
		var fs := footbridge_site(x, z)
		if fs.has("why"):
			return ""
		x = float(fs["x"])
		z = float(fs["z"])
		rotation_deg = float(fs["rot"])
		span = float(fs["span"])
	var id := _next_building_id()
	var record := {
		"id": id,
		"zone": active_zone,
		"name": str(t["label"]),
		"type": type_id,
		"status": "under_construction",
		"position": {"x": snappedf(x, 0.1), "y": 0.0, "z": snappedf(z, 0.1)},
		"rotation_y_degrees": snappedf(rotation_deg, 0.1),
		"footprint": (t.get("footprint", {}) as Dictionary).duplicate(),
		"construction": {
			"labor_needed": float(t.get("labor_hours", 0)) + float(t.get("hours_per_tree", 0)) * trees_on(x, z, rotation_deg, t.get("footprint", {})).size() * (1.0 if bool(t.get("clears_trees", false)) else 0.0),
			"labor_done": 0.0,
			"timber_needed": float(t.get("timber_logs", 0)),
			"timber_delivered": 0.0,
			"stone_needed": float(t.get("stone_kg", 0)),
			"stone_delivered": 0.0,
			"builders": [],
			"started": clock.date_text(),
		},
		"history": [{"date": clock.date_text(), "event": "Staked out"}],
	}
	if span > 0.0:
		record["footprint"]["width"] = span
		# The deck sits a little above the bank tops, on log sills dug into each bank.
		record["position"]["y"] = snappedf(terrain.bank_top(z) + float(crossing_rules().get("bridge_deck_above_banks_m", 0.3)), 0.01)
	else:
		var sl := slope_need(type_id, x, z, rotation_deg)
		if sl.has("stone") and not sl.has("why"):
			var c: Dictionary = record["construction"]
			c["stone_needed"] = float(c["stone_needed"]) + float(sl["stone"])
			c["labor_needed"] = float(c["labor_needed"]) + float(sl["hours"])
			record["piers"] = {"fall_m": snappedf(float(sl["fall"]), 0.01), "stone_kg": float(sl["stone"]), "hours": float(sl["hours"])}
			record["history"] = [{"date": clock.date_text(), "event": "Staked out on sloping ground, to stand on stone piers"}]
		_settle(record)
	buildings.append(record)
	project_order.append(id)
	log_event("%s staked out. Work begins when hands are free." % t["label"])
	_plan_work()
	_assign_tasks()
	_update_activities()
	world_changed.emit()
	changed.emit()
	return id


## Shown to the player now (a pop-up), and kept as a record.
func announce(title: String, text: String) -> void:
	title = owns(title)
	text = owns(text)
	announcements.append({"date": clock.date_text(), "title": title, "text": text})
	announced.emit(title, text)


## "the Beddows household's", not "the Beddows household'": a family's name in the plural that doesn't end in s takes
## 's (written "%s'" for the Hales, the Pratts; step 51, when such a family can be the household).
static func owns(text: String) -> String:
	if not "household'" in text:
		return text
	for after in [" ", ".", ",", ";", ":", ")"]:
		text = text.replace("household'" + after, "household's" + after)
	return text


## Any person in the valley: the Hales or a neighbour.
func find_person(person_id: String) -> Dictionary:
	var m := household.find(person_id)
	if not m.is_empty():
		return m
	for n in neighbors:
		for p in n["members"]:
			if str(p["id"]) == person_id:
				return p
	return {}


func household_name_of(person: Dictionary) -> String:
	var hid := str(person.get("household", household.id))
	if hid == household.id:
		return household.family_name
	return str(Settlers.find(self, hid).get("family_name", "?"))


## The Hales' buildings and every neighbour's.
func all_buildings() -> Array:
	var out: Array = buildings.duplicate()
	for n in neighbors:
		out.append_array(n["buildings"])
	if school.has("building"):
		out.append(school["building"])
	return out


## Sets a record's height from the ground under it.
func settle_record(b: Dictionary) -> void:
	_settle(b)


## Firewood a household burns today (weather or season).
func firewood_use_today() -> float:
	if weather_enabled and weather.has("temp_c"):
		var ft: Dictionary = weather_rules.get("firewood_by_temperature", {})
		return float(ft.get("base_kg", 4.0)) + float(ft.get("kg_per_degree_below", 1.0)) \
			* maxf(0.0, float(ft.get("comfort_c", 15.0)) - float(weather["temp_c"]))
	var by_season: Dictionary = rules.get("firewood_per_household_per_day", {})
	return float(by_season.get(clock.season(), 0))


## Wet ground: on a day of rain and the day after, out of the frost and the snow, the paths and the grass are mud
## and slow everyone down; a stone walk stays dry (step 47).
func muddy() -> bool:
	if not weather_enabled:
		return false
	if float(weather.get("temp_c", 10.0)) <= 0.5 or float(weather.get("snow_cm", 0.0)) > 1.0:
		return false
	return (float(weather.get("precip_mm", 0.0)) > 0.5 and not str(weather.get("type", "")).ends_with("snow")) or bool(weather.get("was_wet", false))


## Wears the ground along a route (for trips that aren't the Hales' own tasks).
func wear_between(a: Vector2, b: Vector2, passes: int) -> void:
	var wear_per := float(path_rules().get("wear_per_pass", 1.0)) * passes
	var seen := {}
	for c in _route_cells(a, b):
		var key: String = c[0]
		if not seen.has(key):
			seen[key] = true
			path_wear[key] = float(path_wear.get(key, 0.0)) + wear_per


## Is this a finished house nobody lives in?
func is_house(b: Dictionary) -> bool:
	var t := str(b.get("type", ""))
	return t == "residential" or str(structure_types.get(t, {}).get("type", "")) == "residential"


func why_not_move(building_id: String) -> String:
	var b := find_building(building_id)
	if b.is_empty() or not is_house(b):
		return "Not a house."
	if building_id == household.home:
		return "The %s already live here." % household.plural()
	if str(b.get("status", "complete")) != "complete":
		return "It isn't finished yet."
	if household.living().size() > int(b.get("occupancy_capacity", 4)):
		return "Not enough room."
	if bool(creek.get("flooding", false)) and site_flooded({"action": "", "site": b.get("position", {})}):
		return "It's under water."
	return ""


## The household moves into another house. The old one stays, empty.
func move_home(building_id: String) -> bool:
	if why_not_move(building_id) != "":
		return false
	var old := find_building(household.home)
	var b := find_building(building_id)
	household.home = building_id
	var when := clock.date_text()
	b["history"].append({"date": when, "event": "The %s household moved in" % household.family_name})
	if not old.is_empty():
		old["history"].append({"date": when, "event": "The %s household moved out (to the %s)" % [household.family_name, str(b["name"]).to_lower()]})
	for m in household.living():
		Household.add_history(m, when, "Moved into the %s" % str(b["name"]).to_lower())
	var margin := floor_above_banks(b)
	log_event("The %s have moved into the %s (flood risk %s)." % [household.plural(), str(b["name"]).to_lower(), flood_risk_label(margin)])
	refuge = {}
	_update_activities()
	world_changed.emit()
	changed.emit()
	return true


## Abandons a structure that isn't finished yet.
func cancel_structure(building_id: String) -> bool:
	var b := find_building(building_id)
	if b.is_empty() or str(b.get("status", "")) == "complete":
		return false
	for t in tasks.duplicate():
		if str(t.get("building", "")) == building_id:
			_drop_task(t)
	buildings.erase(b)
	log_event("Work on the %s is abandoned." % str(b["name"]).to_lower())
	_update_activities()
	world_changed.emit()
	changed.emit()
	return true


func _drop_task(t: Dictionary) -> void:
	if str(t["person"]) != "":
		var m := household.find(str(t["person"]))
		if not m.is_empty():
			m["task"] = 0
	tasks.erase(t)


## 0..1. Gathering timber counts for the first part, building for the rest.
func construction_progress(b: Dictionary) -> float:
	if str(b.get("status", "complete")) == "complete":
		return 1.0
	var c: Dictionary = b.get("construction", {})
	var labor_needed := maxf(float(c.get("labor_needed", 1)), 1.0)
	var timber_needed := float(c.get("timber_needed", 0))
	var build_part := float(c.get("labor_done", 0)) / labor_needed
	if timber_needed <= 0.0 and float(c.get("stone_needed", 0)) <= 0.0:
		return clampf(build_part, 0.0, 1.0)
	if timber_needed <= 0.0:
		timber_needed = 1.0
	var timber_part := float(c.get("timber_delivered", 0)) / timber_needed
	var stone_needed := float(c.get("stone_needed", 0))
	if stone_needed > 0.0:
		var stone_part := float(c.get("stone_delivered", 0)) / stone_needed
		return clampf(0.2 * timber_part + 0.2 * stone_part + 0.6 * build_part, 0.0, 1.0)
	return clampf(0.3 * timber_part + 0.7 * build_part, 0.0, 1.0)


func construction_phase(b: Dictionary) -> String:
	var c: Dictionary = b.get("construction", {})
	if float(c.get("timber_delivered", 0)) < float(c.get("timber_needed", 0)):
		return "gathering timber"
	if float(c.get("stone_delivered", 0)) < float(c.get("stone_needed", 0)):
		return "gathering stone"
	var ph := build_phase(b)
	if not ph.is_empty():
		return str(ph["label"]).to_lower()
	return "building"


## For buildings built in stages (the log cabin): the stage the work is in now.
func build_phase(b: Dictionary) -> Dictionary:
	var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
	var phases: Array = t.get("phases", [])
	if phases.is_empty():
		return {}
	var c: Dictionary = b.get("construction", {})
	var done := float(c.get("labor_done", 0)) / maxf(float(c.get("labor_needed", 1)), 1.0)
	for ph in phases:
		if done < float(ph["until"]):
			return ph
	return phases[-1]


# --- The project queue (Early-Game Expansion §21) ---------------------------------------
# Every building staked out and not yet finished is a project. The household works on
# them in the player's order, after the day's needs; a project can be set aside (its
# materials stay where they are) and taken up again. Staking a project creates nothing:
# timber, stone and hours still have to be found.

## The household's unfinished buildings, in queue order (set-aside ones too, unless active_only).
func projects(active_only := false) -> Array:
	var open: Array = buildings.filter(func(b): return str(b.get("status", "complete")) == "under_construction")
	var ordered: Array = []
	for id in project_order:
		for b in open:
			if str(b["id"]) == str(id) and not ordered.has(b):
				ordered.append(b)
	for b in open:
		if not ordered.has(b):
			ordered.append(b)
	if active_only:
		ordered = ordered.filter(func(b): return not bool(b.get("suspended", false)))
	return ordered


# --- Hay for the winter ---------------------------------------------------------------
# Owner, 29 Nov: Bessie starved in March 1825 with the stack empty. The Hay priority
# couldn't be set back above 90 days, and nothing said the stack wouldn't last.

## Days the cows are kept in and fed hay in a winter: from the end of grazing (5 Nov)
## to the spring grass (20 Apr).
func winter_feed_days() -> int:
	var gw: Array = species_rules("cow").get("grazing_window", [[4, 20], [11, 5]])
	var start := Clock.julian_day_number(2001, int(gw[1][0]), int(gw[1][1]))
	var grass := Clock.julian_day_number(2002, int(gw[0][0]), int(gw[0][1]))
	return grass - start


## Where the hay is: under the barn roof first, then the stack by the house, then the ricks.
## With a barn the house stack's share goes in the loft too (as before ricks existed).
func hay_split() -> Dictionary:
	var hay := float(stock.get("hay", 0.0))
	var base := float(rules.get("storage_capacity", {}).get("hay", 2500))
	var roof_cap := 0.0
	var rick_cap := 0.0
	for b in buildings:
		if str(b.get("status", "complete")) != "complete":
			continue
		var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
		var extra := float(t.get("effects", {}).get("storage_capacity", {}).get("hay", 0))
		if float(t.get("effects", {}).get("hay_under_roof", 0)) > 0.0:
			roof_cap += extra
		else:
			rick_cap += extra
	if roof_cap > 0.0:
		roof_cap += base
		base = 0.0
	var roof := minf(hay, roof_cap)
	var stack := minf(hay - roof, base)
	var ricks := maxf(hay - roof - stack, 0.0)
	# Thatched ricks fill before plain ones (the hay keeps better there).
	var loads := rick_loads(ricks)
	var thatched := 0.0
	for b in buildings:
		if loads.has(str(b["id"])) and rick_thatched(b):
			thatched += float(loads[str(b["id"])])
	return {"roof": roof, "stack": stack, "ricks": ricks, "rick_capacity": rick_cap,
		"roof_capacity": roof_cap, "stack_capacity": base, "ricks_thatched": thatched, "ricks_plain": ricks - thatched}


## The finished hay ricks, thatched ones first.
func hay_ricks() -> Array:
	var out: Array = buildings.filter(func(b): return str(b.get("type", "")) == "hay_rick" and str(b.get("status", "complete")) == "complete")
	out.sort_custom(func(a, b2): return rick_thatched(a) and not rick_thatched(b2))
	return out


## How the hay in the ricks is shared out: each rick's kg, by building id (thatched ones fill first).
func rick_loads(in_ricks := -1.0) -> Dictionary:
	if in_ricks < 0.0:
		in_ricks = float(hay_split()["ricks"])
	var out := {}
	for b in hay_ricks():
		var cap := float(structure_types.get("hay_rick", {}).get("effects", {}).get("storage_capacity", {}).get("hay", 2500))
		var put := minf(in_ricks, cap)
		out[str(b["id"])] = put
		in_ricks -= put
	return out


## A rick thatched within the last few years.
func rick_thatched(b: Dictionary) -> bool:
	if not b.has("thatched_year"):
		return false
	return clock.year - int(b["thatched_year"]) < int(animal_rules.get("hay", {}).get("thatch_lasts_years", 3))


## Empty if this rick can be thatched now, otherwise why not.
func why_not_thatch(b: Dictionary) -> String:
	if str(b.get("type", "")) != "hay_rick" or str(b.get("status", "complete")) != "complete":
		return "Only a finished hay rick can be thatched."
	if rick_thatched(b):
		return "Thatched in %d; it lasts about %d years." % [int(b["thatched_year"]), int(animal_rules.get("hay", {}).get("thatch_lasts_years", 3))]
	if tasks.any(func(t): return t["action"] == "thatch_rick" and str(t.get("building", "")) == str(b["id"])):
		return "Already on the list."
	if not clock.month in (animal_rules.get("hay", {}).get("thatch_months", [4, 5, 6, 7, 8, 9, 10, 11]) as Array).map(func(x): return int(x)):
		return "Not in winter: the rushes and long grass for thatch are under the snow."
	return ""


## Thatch a rick: a day's work cutting rushes and long grass and laying them on its top.
func request_thatch(building_id: String) -> bool:
	var b := find_building(building_id)
	if b.is_empty() or why_not_thatch(b) != "":
		return false
	var p := WorldData.vec3(b["position"])
	_queue("thatch_rick", false, {"building": building_id, "site": {"x": p.x + 2.0, "z": p.z}})
	_assign_tasks()
	_update_activities()
	changed.emit()
	return true


func _complete_thatching(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var b := find_building(str(task.get("building", "")))
	if b.is_empty():
		return
	b["thatched_year"] = clock.year
	b["thatched"] = clock.date_text()
	(b["history"] as Array).append({"date": clock.date_text(), "event": "Thatched by %s" % Household.first_name(m)})
	Household.add_history(m, clock.date_text(), "Thatched a hay rick")
	log_event("%s thatched a hay rick: the hay in it keeps much better now." % Household.first_name(m))
	world_changed.emit()


## Days the cattle are still to be fed hay before the next grass: the rest of this winter
## if they're in, otherwise the whole of the coming one.
func hay_days_ahead() -> int:
	var gw: Array = species_rules("cow").get("grazing_window", [[4, 20], [11, 5]])
	if _in_window(gw):
		return winter_feed_days()
	return Visitors.days_to_grass(self)


## Hay the Hales could part with: what's in the stack beyond the winter ahead (with a margin), counting the calves
## due before the grass.
func hay_spare() -> float:
	var margin := float(animal_rules.get("neighbor_cattle", {}).get("spare_margin", 1.05))
	var days := hay_days_ahead()
	return maxf(float(stock.get("hay", 0.0)) - (animal_hay_need(true) * days + calves_due_hay(days)) * (1.0 + Cattle.spoil_allowance(self)) * margin, 0.0)


## Hay for the calves due in the next days, from the day each is born (a calf eats calf_hay_share of a cow's ration).
## Step 53: Jonas Reed sold the Hales' "spare" hay in November, and Bessie's January calf left the stack six days short.
func calves_due_hay(days: int) -> float:
	var t := Settlers.today_no(self)
	var per := float(species_rules("cow").get("hay_kg_per_day_housed", 12)) * float(species_rules("cow").get("calf_hay_share", 0.4))
	var total := 0.0
	for a in living_animals("cow"):
		var ic: Dictionary = a.get("in_calf", {})
		if ic.is_empty():
			continue
		var left := t + days - maxi(int(ic.get("due_no", 0)), t)
		if left > 0:
			total += per * float(left)
	return total


## From September to the grass: how much hay the winter still needs, what's in the stack,
## and how many days short it falls (0 if it will last).
func hay_outlook() -> Dictionary:
	var need_day: float = animal_hay_need(true)
	if need_day <= 0.0:
		return {}
	# Not in the first spring: the family has only just come, with the hay they brought
	# (owner: "why should I be worried about hay when I just started the game?").
	if clock.year == int(rules.get("start_date", {}).get("year", 1824)) and clock.month < 9:
		return {}
	# The winter that counts is the one in front of the cow: the rest of this one while she's
	# in (1 April 1825 is 19 days from the grass, not a whole winter; owner, 29 Nov), or from
	# September the whole of the coming one. No warning from the grass to September.
	var gw: Array = species_rules("cow").get("grazing_window", [[4, 20], [11, 5]])
	var at_grass := _in_window(gw)
	if at_grass and clock.month < 9:
		return {}
	var days := winter_feed_days() if at_grass else Visitors.days_to_grass(self)
	if days <= 0:
		return {}
	var need := need_day * days + calves_due_hay(days)  # and the calves due before the grass (step 53)
	var have := float(stock.get("hay", 0.0))
	return {"need": need, "have": have, "days": days, "short_days": maxi(ceili((need - have) / (need / float(days))), 0)}


func _hay_warning_day() -> void:
	var o := hay_outlook()
	if o.is_empty() or int(o["short_days"]) <= 0:
		return
	var key := "hay_warned_%d" % (clock.year if clock.month >= 9 else clock.year - 1)
	var text := "The hay won't last the winter: %s in the stack, and %s about %s to the spring grass, %d days short." % [
		tok("kg", float(o["have"])), "the cow needs" if cows_word() == "the cow" else cows_word() + " need", tok("kg", float(o["need"])), int(o["short_days"])]
	if capacity("hay") - float(stock.get("hay", 0.0)) < 100.0:
		text += " The stack is full: a hay rick or a barn would keep more."
	elif (action_available("make_hay") or _in_window(actions().get("make_hay", {}).get("window", []))) and hay_ground_left():
		text += " There's still grass to cut: raise Hay under Household priorities."
	elif _in_window(actions().get("make_hay", {}).get("window", [])):
		text += " The grass in reach is cut: hay can come from a meadow next summer, a neighbor, or Reed's stack."
	else:
		text += " With the grass gone, hay can only come from a neighbor now."
	var offers: Array = []
	for n in neighbors:
		if not Settlers.living(n).is_empty() and not n.has("left") and Cattle.hay_spare(self, n) >= 100.0:
			offers.append("the %s could spare about %s" % [Settlers.plural(n), tok("kg", snappedf(Cattle.hay_spare(self, n), 50.0))])
	if not offers.is_empty():
		var said := "; ".join(PackedStringArray(offers))
		text += " " + said.substr(0, 1).to_upper() + said.substr(1) + ": make them a deal."
	if not bool(features.get(key, false)):
		features[key] = true
		announce("The hay won't last the winter", text)
	if clock.day % 7 == 1:
		log_event(text)


## Moves a project up (delta < 0) or down the queue.
func move_project(building_id: String, delta: int) -> void:
	var ids: Array = projects().map(func(b): return str(b["id"]))
	var i := ids.find(building_id)
	var j := clampi(i + delta, 0, ids.size() - 1)
	if i < 0 or i == j:
		return
	ids.remove_at(i)
	ids.insert(j, building_id)
	project_order = ids
	# Hands go where the queue now says, from the next job on.
	for t in tasks.duplicate():
		if _is_construction_task(t) and str(t["person"]) == "":
			tasks.erase(t)
	_plan_work()
	_assign_tasks()
	_update_activities()
	changed.emit()


## Sets a project aside (no one works on it) or takes it up again.
func set_project_suspended(building_id: String, on: bool) -> void:
	var b := find_building(building_id)
	if b.is_empty() or str(b.get("status", "")) != "under_construction" or bool(b.get("suspended", false)) == on:
		return
	b["suspended"] = on
	if on:
		for t in tasks.duplicate():
			if str(t.get("building", "")) == building_id and str(t["person"]) == "":
				tasks.erase(t)
	(b["history"] as Array).append({"date": clock.date_text(), "event": "Set aside" if on else "Taken up again"})
	log_event(("Work on the %s is set aside for now." if on else "Work on the %s is taken up again.") % str(b["name"]).to_lower())
	_plan_work()
	_assign_tasks()
	_update_activities()
	world_changed.emit()
	changed.emit()


## Where a project stands, in a few words: set aside, under way, or waiting.
func project_status(b: Dictionary) -> String:
	if bool(b.get("suspended", false)):
		return "set aside"
	var bid := str(b["id"])
	var mine: Array = tasks.filter(func(t): return str(t.get("building", "")) == bid)
	if mine.any(func(t): return str(t["person"]) != ""):
		return "under way"
	if not mine.is_empty():
		return "next when hands are free"
	return "waiting for hands"


func _tasks_for(building_id: String, action_id: String) -> Array:
	return tasks.filter(func(t): return str(t.get("building", "")) == building_id and t["action"] == action_id)


func _construction_count() -> int:
	return tasks.filter(func(t): return _is_construction_task(t)).size()


func _is_construction_task(t: Dictionary) -> bool:
	if t["action"] == "build" or t["action"] == "fell_timber" or t["action"] == "cut_trail" or t["action"] == "make_way":
		return true
	return t["action"] == "quarry_stone" and str(t.get("building", "")) != ""


## Queues timber felling and building work for unfinished structures,
## after survival work has had first call on the household's hands.
func _plan_construction() -> void:
	var max_c := int(rules.get("max_construction_tasks", 3))
	for b in projects(true):
		var c: Dictionary = b["construction"]
		var bid := str(b["id"])
		var action_id := "build"
		var short := 0.0
		var per := 0.0
		var logs_per_tree := expected_amount("fell_timber")
		var timber_short := float(c["timber_needed"]) - float(c["timber_delivered"]) \
			- _tasks_for(bid, "fell_timber").size() * logs_per_tree
		var stone_needed := float(c.get("stone_needed", 0.0))
		var stone_have := float(c.get("stone_delivered", 0.0))
		if float(c["timber_delivered"]) < float(c["timber_needed"]):
			action_id = "fell_timber"
			short = timber_short
			per = logs_per_tree
		elif stone_have < stone_needed:
			# Stone from the heap first; quarry what's still missing.
			var from_heap := minf(float(stock["stone"]), stone_needed - stone_have)
			if from_heap > 0.0:
				stock["stone"] = float(stock["stone"]) - from_heap
				c["stone_delivered"] = stone_have + from_heap
				stone_have += from_heap
				if stone_have >= stone_needed:
					b["history"].append({"date": clock.date_text(), "event": "Stone gathered"})
					world_changed.emit()
					continue
			action_id = "quarry_stone"
			per = expected_amount("quarry_stone")
			short = stone_needed - stone_have - _tasks_for(bid, "quarry_stone").size() * per
		else:
			short = float(c["labor_needed"]) - float(c["labor_done"]) \
				- _tasks_for(bid, "build").size() * float(actions()["build"]["hours"])
			per = float(actions()["build"]["hours"])
		if per <= 0.0:
			continue
		var free := _free_people_for(action_id) - _waiting_count(3)  # every job already waiting, projects higher in the queue included
		while short > 0.0 and free > 0 and _construction_count() < max_c:
			var extra := {"building": bid}
			var pos := WorldData.vec3(b.get("position", {}))
			if action_id == "fell_timber":
				var tree := _nearest_free_tree(pos)
				if tree.is_empty():
					break
				extra["tree"] = int(tree["i"])
				extra["site"] = {"x": float(tree["x"]), "z": float(tree["z"])}
			elif action_id == "quarry_stone":
				var rock := _nearest_rock_with_stone()
				if rock.is_empty():
					break
				extra["site"] = {"x": float(rock["x"]), "z": float(rock["z"]), "rock": int(rock["i"])}
			else:
				extra["site"] = {"x": pos.x, "z": pos.z}
			_queue(action_id, true, extra)
			short -= per
			free -= 1


## The wagon trail, while the Hales are cutting it: a couple of jobs at a time,
## after the day's needs and the projects in the queue.
func _plan_trail() -> void:
	var r: Dictionary = Roads.trail(self)
	var mending := not r.is_empty() and str(r.get("status", "")) == "complete" and Roads.Traffic.owes_mending(self, r, "hales")
	if r.is_empty() or not (Roads.hales_cut(r) or mending):
		return
	var t: Dictionary = Roads.T()
	var free := _free_people_for("cut_trail") - _waiting_count(3)
	while free > 0 and tasks.filter(func(x): return x["action"] == "cut_trail").size() < (1 if mending else int(t.get("max_tasks", 2))):
		_queue("cut_trail", true, {"road": str(r["id"]), "site": Roads.work_site(self, r)})
		free -= 1


## The paths and lanes the player has staked (step 47): a couple of jobs at a time on the first of them, after the
## day's needs, the building projects and the wagon trail. A stone walk waits for stone in the heap: someone
## quarries it first.
func _plan_ways() -> void:
	var w: Dictionary = Ways.next_to_cut(self)
	if w.is_empty():
		return
	var t: Dictionary = Ways.W()
	var per := float(t.get("task_hours", 4))
	var free := _free_people_for("make_way") - _waiting_count(3)
	var mine: Array = tasks.filter(func(x): return str(x.get("way", "")) == str(w["id"]) and str(x["action"]) == "make_way")
	# The way's hours go up only when a job is finished: a job under way counts in full.
	var ahead := 0.0
	for x in mine:
		ahead += float(x["hours"])
	var stone_promised := 0.0
	for x in mine:
		stone_promised += Ways.stone_for_hours(w, float(x["hours"]))
	while free > 0 and mine.size() < int(t.get("max_tasks", 2)):
		var h := minf(per, Ways.hours_left(w) - ahead)
		if h <= 0.01:
			break
		var stone := Ways.stone_for_hours(w, h)
		if stone > 0.0 and float(stock["stone"]) - stone_promised < stone:
			if not tasks.any(func(x): return str(x.get("for_way", "")) == str(w["id"])):
				var rock := _nearest_rock_with_stone()
				if not rock.is_empty():
					_queue("quarry_stone", true, {"site": {"x": float(rock["x"]), "z": float(rock["z"]), "rock": int(rock["i"])}, "for_way": str(w["id"])})
			break
		var task := {"way": str(w["id"]), "hours": h, "site": Ways.work_site(w, ahead)}
		_queue("make_way", true, task)
		mine.append(task)
		ahead += h
		stone_promised += stone
		free -= 1


func _complete_way_work(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var w: Dictionary = Ways.find(self, str(task.get("way", "")))
	if w.is_empty():
		return
	var what := Ways.add_hours(self, w, float(task["hours"]), m)
	if what != "":
		log_event("%s: %s." % [Household.first_name(m), what])
		if not (m.get("history", []) as Array).any(func(h): return str(h.get("event", "")) == "Worked on %s" % str(w["name"]).replace("The ", "the ")):
			Household.add_history(m, clock.date_text(), "Worked on %s" % str(w["name"]).replace("The ", "the "))


## A way was staked, cut further, finished or called off: the paces and the drawing are worked out again.
func ways_changed() -> void:
	way_cache = {}
	paths_changed.emit()
	world_changed.emit()
	changed.emit()


func _complete_trail_work(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var r: Dictionary = Roads.trail(self)
	if r.is_empty():
		return
	Roads.add_hours(self, r, float(task["hours"]), Household.first_name(m), "hales")
	Household.add_history(m, clock.date_text(), "Worked on the wagon trail" if str(r.get("status", "")) != "complete" else "Helped mend the valley trail")


## True if (x, z) is inside another household's claim: the Hales don't cut
## timber, quarry stone or gather firewood there.
func on_others_land(x: float, z: float) -> bool:
	for c in claims:
		if household and str(c.get("holder", "")) == household.id:
			continue
		if str(c.get("status", "")) == "abandoned":
			continue  # a family that left: theirs still, but nobody's there to mind
		if in_claim(c, x, z):
			return true
	return false


## Is this tree down? The list of felled trees is what is saved; with hundreds of stumps and every tree in the
## valley asked about, looking through the list each time was the slowest thing in a morning.
func is_felled(i: int) -> bool:
	if _felled_count != felled_trees.size() or not is_same(_felled_seen, felled_trees):
		_felled_lookup = {}
		for t in felled_trees:
			_felled_lookup[int(t)] = true
		_felled_seen = felled_trees
		_felled_count = felled_trees.size()
	return _felled_lookup.has(i)


## Can the household get to ground across the creek today (by a footbridge, or because a grown member can wade)?
## Every place on the far side has the same answer, so searches ask this once instead of once for each tree.
func far_side_reachable() -> bool:
	var bridged := not footbridges().is_empty()
	var child_age := int(crossing_rules().get("child_age", 12))
	for m in household.living():
		if Household.age_of(m, clock) > child_age and (bridged or why_cannot_ford(m) == ""):
			return true
	return false


func _nearest_free_tree(near: Vector3) -> Dictionary:
	var reserved := {}
	for t in tasks:
		if t.has("tree"):
			reserved[int(t["tree"])] = true
	var best := {}
	var best_d := INF
	for tr in trees:
		# Distance first: only a tree nearer than the best so far is worth the other questions.
		var d := Vector2(float(tr["x"]) - near.x, float(tr["z"]) - near.z).length_squared()
		if d >= best_d:
			continue
		var i := int(tr["i"])
		if is_felled(i) or reserved.has(i) or on_others_land(float(tr["x"]), float(tr["z"])) or not reachable_now(float(tr["x"]), float(tr["z"])):
			continue
		best_d = d
		best = tr
	return best


func _complete_felling(task: Dictionary, m: Dictionary) -> void:
	var b := find_building(str(task.get("building", "")))
	var i := int(task.get("tree", -1))
	tasks.erase(task)
	m["task"] = 0
	if i >= 0 and not is_felled(i):
		felled_trees.append(i)
		tree_felled.emit(i)
	if b.is_empty():
		return
	var c: Dictionary = b["construction"]
	var logs := expected_amount("fell_timber")
	c["timber_delivered"] = minf(float(c["timber_delivered"]) + logs, float(c["timber_needed"]))
	_add_builder(c, m)
	log_event("%s felled a tree: %s logs for the %s (%s of %s)." % [Household.first_name(m), fmt(logs),
		str(b["name"]).to_lower(), fmt(float(c["timber_delivered"])), fmt(float(c["timber_needed"]))])
	if float(c["timber_delivered"]) >= float(c["timber_needed"]):
		b["history"].append({"date": clock.date_text(), "event": "Timber gathered"})
	world_changed.emit()


func _complete_building_work(task: Dictionary, m: Dictionary) -> void:
	var b := find_building(str(task.get("building", "")))
	tasks.erase(task)
	m["task"] = 0
	if b.is_empty() or str(b.get("status", "")) == "complete":
		return  # (finished by another pair of hands this hour: it was finished twice, "Built by" twice in its record)
	var c: Dictionary = b["construction"]
	var hours := float(task["hours"])
	# Some stages need more than one pair of hands (raising the upper wall logs).
	var ph := build_phase(b)
	var crew_seen: Dictionary = c.get("crew_seen", {})
	var me := Household.first_name(m)
	crew_seen[me] = clock.total_hours
	c["crew_seen"] = crew_seen
	if int(ph.get("needs_crew", 1)) > 1:
		var crew := {me: true}
		for other in tasks:
			if str(other.get("building", "")) == str(b["id"]) and other["action"] == "build" and str(other.get("person", "")) != "":
				crew[str(other["person"])] = true
		for name in crew_seen:
			if clock.total_hours - int(crew_seen[name]) <= 3:
				crew[name] = true
		if crew.size() < int(ph["needs_crew"]):
			var rate := float(structure_types.get(str(b.get("type", "")), {}).get("lone_worker_rate", 0.5))
			hours *= rate
			c["lone_hours"] = float(c.get("lone_hours", 0.0)) + float(task["hours"])
	c["labor_done"] = float(c["labor_done"]) + hours
	_clear_as_it_goes(b)
	var before := str(ph.get("label", ""))
	_add_builder(c, m)
	var after := str(build_phase(b).get("label", ""))
	if before != after and after != "" and float(c["labor_done"]) < float(c["labor_needed"]):
		b["history"].append({"date": clock.date_text(), "event": "%s done; now %s" % [before, after.to_lower()]})
		log_event("The %s: %s done. Next: %s." % [str(b["name"]).to_lower(), before.to_lower(), after.to_lower()])
	if float(c["labor_done"]) >= float(c["labor_needed"]):
		_finish_structure(b)
	world_changed.emit()


## Standing trees inside a footprint.
func trees_on(x: float, z: float, rotation_deg: float, fp: Dictionary) -> Array:
	var out: Array = []
	var w := float(fp.get("width", 4)) / 2.0
	var d := float(fp.get("depth", 4)) / 2.0
	var th := deg_to_rad(rotation_deg)
	for tr in trees:
		var i := int(tr["i"])
		if is_felled(i):
			continue
		var dx := float(tr["x"]) - x
		var dz := float(tr["z"]) - z
		if absf(dx * cos(th) - dz * sin(th)) <= w and absf(dx * sin(th) + dz * cos(th)) <= d:
			out.append(i)
	return out


## Ground that has to be cleared (a hay meadow, step 48): its trees come down as the work goes, the wood to the
## woodpile, as there's room.
func _clear_as_it_goes(b: Dictionary) -> void:
	var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
	if not bool(t.get("clears_trees", false)):
		return
	var c: Dictionary = b["construction"]
	var on: Array = trees_on(float(b["position"]["x"]), float(b["position"]["z"]), float(b.get("rotation_y_degrees", 0.0)), b.get("footprint", {}))
	if on.is_empty():
		return
	# Of what's still standing, as many as the share of the work done says should be down.
	var total := int(c.get("trees_at_start", -1))
	if total < 0:
		total = on.size()
		c["trees_at_start"] = total
	var due := floori(float(total) * clampf(float(c["labor_done"]) / maxf(float(c["labor_needed"]), 1.0), 0.0, 1.0))
	var down := total - on.size()
	var per := float(Ways.W().get("firewood_per_tree_kg", 120))
	for k in maxi(due - down, 0):
		var i := int(on[k])
		felled_trees.append(i)
		tree_felled.emit(i)
		stock["firewood"] = maxf(float(stock.get("firewood", 0.0)), minf(float(stock.get("firewood", 0.0)) + per, capacity("firewood")))


func _add_builder(c: Dictionary, m: Dictionary) -> void:
	var builders: Array = c.get("builders", [])
	var name := Household.first_name(m)
	if not builders.has(name):
		builders.append(name)
	c["builders"] = builders


func _finish_structure(b: Dictionary) -> void:
	var c: Dictionary = b["construction"]
	b["status"] = "complete"
	b["construction_year"] = clock.year
	b["completed"] = clock.date_text()
	if str(b.get("type", "")) == "hay_meadow":
		b["meadow_from"] = meadow_from_year()
	var names: Array = c.get("builders", [])
	var by := ""
	if names.size() == 1:
		by = " by %s" % names[0]
	elif names.size() > 1:
		by = " by %s and %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names[-1]]
	b["history"].append({"date": clock.date_text(), "event": "Built%s" % by})
	if str(b.get("type", "")) == "garden_plot":
		_init_garden(b)
	var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
	if str(t.get("type", "")) == "residential":
		b["occupancy_capacity"] = int(t.get("occupancy_capacity", 4))
		b["condition"] = 100
		b["materials"] = ["timber", "stone"]
		b["utilities"] = {"water": "creek", "electricity": false, "sewage": false}
	for m in household.living():
		if names.has(Household.first_name(m)):
			Household.add_history(m, clock.date_text(), "Helped build the %s" % str(b["name"]).to_lower())
	if names.is_empty():
		log_event("The %s is finished." % str(b["name"]).to_lower())
	else:
		log_event("%s finished the %s." % [by.trim_prefix(" by "), str(b["name"]).to_lower()])
	if str(b.get("type", "")) in ["store", "trading_post"]:
		Trader.opened(self, b)  # (the player keeps the store: step 52)


# --- Region ---------------------------------------------------------------------

func zone() -> Dictionary:
	for z in region.get("zones", []):
		if str(z["id"]) == active_zone:
			return z
	return {}


## The active zone's corner, in region coordinates.
func zone_origin() -> Vector3:
	var o: Dictionary = zone().get("origin", {})
	return Vector3(float(o.get("x", 0)), 0.0, float(o.get("z", 0)))


func zone_size() -> float:
	return float(zone().get("size_m", 256))


func _quarried_by_zone() -> Dictionary:
	var out := quarried_elsewhere.duplicate(true)
	out[active_zone] = quarried.duplicate()
	return out


func _felled_by_zone() -> Dictionary:
	var out := felled_elsewhere.duplicate(true)
	out[active_zone] = felled_trees.duplicate()
	return out


# --- The creek -------------------------------------------------------------------

## Sets each building's foundation height from the ground under it.
func _settle_buildings() -> void:
	for b in buildings:
		if str(b.get("type", "")) == "footbridge":
			continue  # it sits on its sills above the banks, not on the ground
		_settle(b)


func _settle(b: Dictionary) -> void:
	if terrain == null:
		return
	var p := WorldData.vec3(b.get("position", {}))
	var fp: Dictionary = b.get("footprint", {})
	var g := terrain.ground_under(p, float(fp.get("width", 4)), float(fp.get("depth", 4)), float(b.get("rotation_y_degrees", 0)))
	var pos: Dictionary = b.get("position", {})
	pos["y"] = snappedf(float(g["mean"]), 0.01)
	b["position"] = pos


## Height of the creek's water surface at a given z.
func water_level(z: float) -> float:
	return terrain.bed(z) + float(creek.get("stage", 0.3))


## Is there water over the house floor right now?
func is_home_flooded() -> bool:
	var home := find_building(household.home) if household else {}
	if home.is_empty() or terrain == null or not bool(creek.get("flooding", false)):
		return false
	var p := WorldData.vec3(home.get("position", {}))
	var floors: Dictionary = creek_rules.get("floor_above_ground_m", {})
	return water_level(p.z) > p.y + float(floors.get(str(home.get("type", "residential")), 0.3))


## Is a task's work site under water? (Water can still be fetched at the edge.)
func site_flooded(task: Dictionary) -> bool:
	if terrain == null or not bool(creek.get("flooding", false)) or task["action"] == "fetch_water":
		return false
	var site: Dictionary = task.get("site", {})
	if site.is_empty():
		return false
	var x := float(site["x"])
	var z := float(site["z"])
	return terrain.height(x, z) < water_level(z)


## The nearest dry ground well above the flood, near the house.
func _find_refuge() -> Dictionary:
	var home := WorldData.vec3(find_building(household.home).get("position", {}))
	for r in range(10, 120, 5):
		for k in 16:
			var a := TAU * k / 16.0
			var x := home.x + cos(a) * r
			var z := home.z + sin(a) * r
			if terrain.height(x, z) > water_level(z) + 1.5:
				return {"x": x, "z": z}
	return {"x": home.x, "z": home.z}


## How high a building's floor sits above the creek banks (negative: below).
func floor_above_banks(b: Dictionary) -> float:
	var p := WorldData.vec3(b.get("position", {}))
	var floors: Dictionary = creek_rules.get("floor_above_ground_m", {})
	var floor := p.y + float(floors.get(str(b.get("type", "residential")), 0.2))
	return floor - terrain.bank_top(p.z)


static func flood_risk_label(margin: float) -> String:
	if margin < 0.0:
		return "very high — below the top of the banks"
	if margin < 0.5:
		return "high — the first big flood reaches it"
	if margin < 1.2:
		return "moderate — only big floods"
	if margin < 2.5:
		return "low"
	return "very low"


## A day of creek: rain on the catchment and snowmelt upstream become flow;
## flow sets the water level; hard cold freezes it over.
func _creek_day(first: bool) -> void:
	var r := creek_rules
	var w := weather if weather_enabled else {}
	var temp := float(w.get("temp_c", 10.0))
	var prev_stage := float(creek.get("stage", 0.25))
	var quick := float(creek.get("quick_mm", 0.0))
	var rain := float(w.get("precip_mm", 0.0)) if str(w.get("type", "")).ends_with("rain") else 0.0
	var melt := float(w.get("melt_cm", 0.0)) * float(r.get("snow_water_mm_per_cm", 2.5)) * float(r.get("upstream_snow_factor", 1.5))
	var rc: Dictionary = r.get("runoff_coefficient", {})
	var wet := temp < 0.0 or float(w.get("snow_cm", 0.0)) > 1.0 or quick > 8.0
	var coef := float(rc.get("wet_or_frozen_ground", 0.55)) if wet else float(rc.get("normal", 0.25))
	quick += rain * coef + melt * 0.8
	var release := quick * float(r.get("quick_release_per_day", 0.4))
	quick -= release
	var base := float((r.get("baseflow_m3s_by_month", []) as Array)[clock.month - 1])
	var flow := base + release * float(r.get("catchment_km2", 18.0)) * 1000.0 / 86400.0
	var stage := pow(flow / float(r.get("channel_width_m", 3.5)), float(r.get("rating_exponent", 0.6)))
	# Ice.
	var cold_days := int(creek.get("cold_days", 0))
	var warm_days := int(creek.get("warm_days", 0))
	var frozen := bool(creek.get("frozen", false))
	cold_days = cold_days + 1 if temp < float(r.get("freeze_below_c", -6.0)) else 0
	warm_days = warm_days + 1 if temp > float(r.get("thaw_above_c", 1.5)) else 0
	var froze := false
	var thawed := false
	if not frozen and cold_days >= int(r.get("freeze_after_days", 4)):
		frozen = true
		froze = true
	elif frozen and warm_days >= int(r.get("thaw_after_days", 2)):
		frozen = false
		thawed = true
	var flooding := stage > terrain.bank_height if terrain else false
	creek = {"flow": snappedf(flow, 0.001), "stage": snappedf(stage, 0.01), "quick_mm": quick,
		"frozen": frozen, "cold_days": cold_days, "warm_days": warm_days, "flooding": flooding,
		"peak": maxf(float(creek.get("peak", 0.0)), stage) if flooding else 0.0}
	if first:
		return
	if froze:
		log_event("The creek has frozen over. Water means cutting through the ice.")
	if thawed:
		log_event("The ice on the creek is breaking up.")
	if stage - prev_stage >= float(r.get("rising_fast_m_per_day", 0.3)) and stage > 0.8:
		log_event("The creek is rising fast (%s deep)." % tok("ft", stage))
	if flooding and prev_stage <= terrain.bank_height:
		log_event("The creek has burst its banks.")
		flood_history.append({"date": clock.date_text(), "stage": snappedf(stage, 0.01)})
		Director.chronicle(self, "flood", "The creek burst its banks.")
	elif flooding and flood_history.size() > 0:
		flood_history[-1]["stage"] = maxf(float(flood_history[-1]["stage"]), snappedf(stage, 0.01))
	if not flooding and prev_stage > terrain.bank_height:
		log_event("The flood is going down.")
	_bridges_in_flood()
	if stage <= float(r.get("low_water_stage_m", 0.12)) and prev_stage > float(r.get("low_water_stage_m", 0.12)):
		log_event("The creek is running low.")
	if flooding:
		_flood_damage()


## Which flood this is (each flood gets an entry in the flood history).
func flood_event_id() -> int:
	return flood_history.size()


## Water over a building's floor does damage once per flood.
func _flood_damage() -> void:
	var losses: Dictionary = creek_rules.get("flood_losses", {})
	var event := flood_history.size()
	for b in buildings:
		if str(b.get("status", "complete")) != "complete" or int(b.get("flooded_in_event", 0)) == event:
			continue
		var p := WorldData.vec3(b.get("position", {}))
		var depth := water_level(p.z) - (p.y + float((creek_rules.get("floor_above_ground_m", {}) as Dictionary).get(str(b.get("type", "")), 0.2)))
		if depth <= 0.0:
			continue
		b["flooded_in_event"] = event
		var what := ""
		var btype := str(b.get("type", ""))
		if btype == "log_cabin" or btype == "residential":
			btype = "home" if str(b["id"]) == household.home else "empty_house"
		match btype:
			"empty_house":
				what = "water inside (nobody living there)"
			"home":
				var lost := 0.0
				var cellar_kg := food_in_cellar()
				var outside := maxf(float(stock["food"]) - cellar_kg, 0.0)
				lost = outside * float(losses.get("house_food_outside_cellar", 0.35))
				_take_food(lost)
				household.wellbeing = maxf(household.wellbeing - float(losses.get("morale", 15)), 0.0)
				what = "food spoiled: %s" % tok("kg", lost)
			"woodshed":
				var wet := float(stock["firewood"]) * float(losses.get("woodshed_firewood", 0.3))
				stock["firewood"] = float(stock["firewood"]) - wet
				what = "firewood soaked: %s" % tok("kg", wet)
			"root_cellar":
				var cellar_loss := food_in_cellar() * float(losses.get("cellar_food", 0.5))
				_take_stored_food(cellar_loss)
				what = "stored food ruined: %s" % tok("kg", cellar_loss)
			"garden_plot":
				if b.has("garden"):
					for bed in b["garden"]["beds"]:
						if str(bed["state"]) != "empty":
							bed["condition"] = maxf(float(bed["condition"]) - float(losses.get("garden_condition", 0.45)), 0.0)
				what = "crops drowned"
			_:
				what = "water inside"
		var text := "Flood: water %s deep in the %s — %s." % [tok("cm", depth * 100.0), str(b.get("name", "building")).to_lower(), what]
		log_event(text)
		var h: Array = b.get("history", [])
		h.append({"date": clock.date_text(), "event": "Flooded, water %s deep (%s)" % [tok("cm", depth * 100.0), what]})
		b["history"] = h
	world_changed.emit()


## Takes from long-keeping stores first (what a cellar holds).
func _take_stored_food(kg: float) -> void:
	var left := kg
	for k in food_lots.keys():
		if k == "forage" or left <= 0.0:
			continue
		var take := minf(float(food_lots[k]), left)
		food_lots[k] = float(food_lots[k]) - take
		left -= take
	_recount_food()


func creek_text() -> String:
	if creek.is_empty():
		return ""
	var stage := float(creek.get("stage", 0.0))
	var state := "normal"
	if bool(creek.get("frozen", false)):
		state = "frozen over"
	elif bool(creek.get("flooding", false)):
		state = "FLOODING"
	elif stage > terrain.bank_height * 0.75:
		state = "high"
	elif stage <= float(creek_rules.get("low_water_stage_m", 0.12)):
		state = "low"
	return "Creek: %s · %s deep · flow %s m³/s\n%s" % [state, tok("ft", stage), str(snappedf(float(creek.get("flow", 0.0)), 0.01)), crossing_text()]


## How the creek can be crossed today, for the panel.
func crossing_text() -> String:
	var adult := {"born": {"year": clock.year - 30, "month": 1, "day": 1}}
	var child := {"born": {"year": clock.year - 9, "month": 1, "day": 1}}
	var a := why_cannot_ford(adult)
	var c := why_cannot_ford(child)
	var t := ""
	if bool(creek.get("frozen", false)):
		t = "Crossing: on the ice"
	elif a == "" and c == "":
		t = "Crossing: wade it (shallow)"
	elif a == "":
		t = "Crossing: adults can wade it; too deep for children"
	else:
		t = "Crossing: no wading (%s)" % a
	var fb := footbridges().size()
	if fb > 0:
		t += " · footbridge" + ("s" if fb > 1 else "")
	return t


# --- Weather -------------------------------------------------------------------

func weather_type() -> Dictionary:
	var types: Dictionary = weather_rules.get("types", {})
	return types.get(str(weather.get("type", "clear")), {"label": "Clear", "light": 1.0, "work_rate": 1.0})


## Bad weather slows outdoor work.
func weather_work_rate() -> float:
	if not weather_enabled:
		return 1.0
	return float(weather_type().get("work_rate", 1.0))


## e.g. "Rain, 9°C".
func weather_text() -> String:
	if not weather_enabled or weather.is_empty():
		return ""
	return "%s, %s" % [weather_type().get("label", ""), tok("C", float(weather.get("temp_c", 0)))]


func snow_cm() -> float:
	return float(weather.get("snow_cm", 0.0)) if weather_enabled else 0.0


## Draws a new day's weather: temperature wanders around the month's average,
## wet days come in spells, wet days below freezing bring snow.
func _new_weather_day(first: bool) -> void:
	if not weather_enabled:
		return
	var w := weather_rules
	var mean := float((w.get("monthly_mean_temp_c", []) as Array)[clock.month - 1]) + Scenarios.temp_shift(self)
	var sd := float(w.get("daily_temp_sd_c", 4.0))
	var persist := float(w.get("temp_persistence", 0.6))
	var anomaly := persist * float(weather.get("anomaly", 0.0)) + sqrt(1.0 - persist * persist) * sd * weather_rng.randfn(0.0, 1.0)
	var temp := mean + anomaly
	var p := minf(float((w.get("monthly_wet_day_chance", []) as Array)[clock.month - 1]) * Scenarios.wet_factor(self), 0.95)
	var was_wet := float(weather.get("precip_mm", 0.0)) > 0.0
	if was_wet:
		p += float(w.get("wet_spell_persistence", 0.35)) * (1.0 - p)
	var mm := 0.0
	var kind := "clear"
	var heavy := false
	if weather_rng.randf() < p:
		heavy = weather_rng.randf() < float(w.get("heavy_chance_on_wet_day", 0.15)) * Scenarios.heavy_factor(self)
		var extreme := heavy and weather_rng.randf() < float(w.get("extreme_chance_on_wet_day", 0.025)) * Scenarios.extreme_factor(self) / maxf(float(w.get("heavy_chance_on_wet_day", 0.15)), 0.01)
		if extreme:
			# A great storm: a nor'easter, or the tail of a hurricane.
			mm = float(w.get("extreme_mm", 65.0)) * weather_rng.randf_range(0.8, 1.5)
		elif heavy:
			mm = float(w.get("heavy_mm", 25.0)) * weather_rng.randf_range(0.7, 1.4)
		else:
			mm = float(w.get("wet_day_mean_mm", 7.0)) * weather_rng.randf_range(0.3, 1.7)
		var snowing := temp < float(w.get("snow_below_c", 0.5))
		kind = ("heavy_" if heavy else "") + ("snow" if snowing else "rain")
	else:
		var fog: Dictionary = w.get("fog_chance_on_dry_day", {})
		if weather_rng.randf() < float(fog.get(clock.season(), 0.05)):
			kind = "fog"
		elif weather_rng.randf() < float(w.get("overcast_chance_on_dry_day", 0.3)):
			kind = "overcast"
	var snow_before := float(weather.get("snow_cm", 0.0))
	var snow := snow_before
	if kind.ends_with("snow"):
		snow += mm * float(w.get("snow_cm_per_mm", 1.0))
	var melt := 0.0
	if temp > 0.0:
		melt = minf(snow, temp * float(w.get("snow_melt_cm_per_degree_day", 0.6)))
		snow -= melt
	if kind.ends_with("rain"):
		snow -= mm * 0.5
	# Lying snow settles and compacts.
	snow *= 1.0 - float(w.get("snow_settle_per_day", 0.08))
	snow = maxf(snow, 0.0)
	weather = {"type": kind, "temp_c": snappedf(temp, 0.1), "precip_mm": snappedf(mm, 0.1),
		"snow_cm": snappedf(snow, 0.1), "melt_cm": snappedf(melt, 0.1), "anomaly": anomaly, "was_wet": was_wet}
	if first:
		return
	if heavy and mm > float(w.get("extreme_mm", 65.0)) * 0.75:
		log_event("A great storm: %s of %s in a day." % [tok("mm", mm), "snow" if kind.ends_with("snow") else "rain"])
	elif heavy:
		log_event("%s all day (%s)." % [weather_type()["label"], tok("mm", mm)])
	if kind.ends_with("snow") and snow_before < 0.5 and clock.month >= 9:
		log_event("First snow of the winter.")
	if temp < mean - 2.0 * sd:
		# Two deviations below the mean is a cold snap in winter; in summer it's only a cold day for the season.
		log_event(("Cold for the season: %s." if clock.month >= 5 and clock.month <= 9 else "A cold snap: %s.") % tok("C", temp))
	if snow_before >= 1.0 and snow < 0.5:
		log_event("The last of the snow has melted.")


## Rain off the roof into the rain barrel, if there is one.
func _catch_rain() -> void:
	if not weather_enabled or not str(weather.get("type", "")).ends_with("rain"):
		return
	var area := building_effect("rain_catch_m2")
	if area <= 0.0:
		return
	var eff := building_effect("rain_catch_efficiency")
	eff = clampf(eff, 0.0, 1.0) if eff > 0.0 else 0.8
	var litres := float(weather.get("precip_mm", 0.0)) / 24.0 * area * eff
	var room := maxf(capacity("water") - float(stock["water"]), 0.0)
	var kept := minf(litres, room)
	_mix_water(kept, 0.0)  # rain is clean
	stock["water"] = float(stock["water"]) + kept
	rain_caught_today += kept


# --- Footpaths -----------------------------------------------------------------

func path_rules() -> Dictionary:
	return rules.get("paths", {})


func _cell_key(x: float, z: float) -> String:
	var size := float(path_rules().get("cell_size_m", 1.0))
	return "%d,%d" % [floori(x / size), floori(z / size)]


func path_level(wear: float) -> Dictionary:
	var levels: Array = path_rules().get("levels", [])
	var level: Dictionary = levels[0] if not levels.is_empty() else {"name": "grass", "speed_kmh": 3.0}
	for l in levels:
		if wear >= float(l["min_wear"]):
			level = l
	return level


func path_level_index(wear: float) -> int:
	var levels: Array = path_rules().get("levels", [])
	var idx := 0
	for i in levels.size():
		if wear >= float(levels[i]["min_wear"]):
			idx = i
	return idx


## The ground cells a straight walk from a to b crosses, with the metres in each.
func _route_cells(a: Vector2, b: Vector2) -> Array:
	var size := float(path_rules().get("cell_size_m", 1.0))
	var dist := a.distance_to(b)
	var steps := maxi(ceili(dist / (size * 0.5)), 1)
	var step_len := dist / steps
	var out: Array = []
	for i in steps:
		var p := a.lerp(b, (i + 0.5) / steps)
		out.append([_cell_key(p.x, p.y), step_len])
	return out


## Walking to the work and back: wears the ground and takes time from the
## worker's day (less on a good path).
func _walk(m: Dictionary, task: Dictionary, action: Dictionary) -> void:
	var site: Dictionary = task.get("site", {})
	if site.is_empty() or home_door.is_empty():
		return
	var a := Vector2(float(home_door["x"]), float(home_door["z"]))
	var b := Vector2(float(site["x"]), float(site["z"]))
	var passes := 2 * int(action.get("trips", 1))
	var grass_speed := float(path_level(0.0).get("speed_kmh", 3.0)) * 1000.0
	var hours := 0.0
	var grass_hours := 0.0
	var wear_per := float(path_rules().get("wear_per_pass", 1.0)) * passes
	if str(task.get("action", "")) in ["make_hay", "mind_herd", "look_country", "stake_meadow"]:
		wear_per = 0.0  # out to wherever the grass stands (or the herd grazes), a different place each day: no path wears in (step 49)
	var seen := {}
	# Wet ground slows everyone, except on a stone walk (step 47).
	var mud := muddy()
	var mud_factor := float(Ways.W().get("mud_speed_factor", 0.8))
	var grass_now := grass_speed * (mud_factor if mud else 1.0)
	# Across the creek: by the footbridge if there is one, else wading (owner, doc §2).
	var legs: Array = [[a, b]]
	var crossing := crossing_for(m, a, b)
	var by_way := false
	if str(crossing.get("by", "")) == "bridge":
		legs = [[a, crossing["near"]], [crossing["far"], b]]
		hours += float(crossing["span"]) * passes / grass_speed
	elif str(crossing.get("by", "")) == "ford":
		var cr := crossing_rules()
		hours += float(crossing.get("extra_hours", 0.2)) * passes
		if float(weather.get("temp_c", 10.0)) < float(cr.get("cold_wading_below_c", 10.0)) and weather_enabled:
			household.wellbeing = maxf(household.wellbeing - float(cr.get("cold_wading_wellbeing", 0.3)) * passes, 0.0)
		m["waded_today"] = true
	else:
		# By a made path, when that's quicker than straight across (step 47).
		var via: Array = Ways.route(self, a, b)
		if not via.is_empty():
			by_way = true
			legs = [[a, via[0]]]
			for i in range(1, via.size()):
				legs.append([via[i - 1], via[i]])
			legs.append([via[-1], b])
			grass_hours += a.distance_to(b) * passes / grass_now
	for leg in legs:
		for c in _route_cells(leg[0], leg[1]):
			var key: String = c[0]
			var metres: float = c[1]
			var kmh := float(path_level(float(path_wear.get(key, 0.0))).get("speed_kmh", 3.0))
			var made: Array = Ways.speed_at(self, key) if not ways.is_empty() else [0.0, false]
			kmh = maxf(kmh, float(made[0]))
			if mud and not bool(made[1]):
				kmh *= mud_factor
			var speed := kmh * 1000.0
			hours += metres * passes / speed
			if not by_way:
				grass_hours += metres * passes / grass_now
			if not seen.has(key) and wear_per > 0.0:
				seen[key] = true
				path_wear[key] = float(path_wear.get(key, 0.0)) + wear_per
	m["labor_used_today"] = float(m["labor_used_today"]) + hours
	walked_today += hours
	walk_saved_today += grass_hours - hours
	var route := str(action.get("route", ""))
	if route != "" and not named_routes.has(route):
		_maybe_name_route(route, a, b)


# --- The creek as a barrier (Early-Game Expansion §2; 0.0.4) ---------------------------

func crossing_rules() -> Dictionary:
	return rules.get("creek_crossing", {})


func _side(x: float, z: float) -> float:
	return signf(x - terrain.creek_x(z)) if terrain else 1.0


## True if a straight walk from a to b crosses the creek.
func crosses_creek(a: Vector2, b: Vector2) -> bool:
	var sa := _side(a.x, a.y)
	var sb := _side(b.x, b.y)
	return sa != 0.0 and sb != 0.0 and sa != sb


## Footbridges standing and usable.
func footbridges() -> Array:
	return buildings.filter(func(bd): return str(bd.get("type", "")) == "footbridge" and str(bd.get("status", "")) == "complete")


## The two ends of a footbridge, as {near side sign: Vector2}.
func bridge_ends(bd: Dictionary) -> Array:
	var c := WorldData.vec3(bd.get("position", {}))
	var th := deg_to_rad(float(bd.get("rotation_y_degrees", 0.0)))
	var half := float(bd.get("footprint", {}).get("width", 6.0)) / 2.0
	var dir := Vector2(cos(th), -sin(th))
	return [Vector2(c.x, c.z) + dir * half, Vector2(c.x, c.z) - dir * half]


## Why this person can't wade across today, or "" if they can.
func why_cannot_ford(m: Dictionary) -> String:
	if creek.is_empty():
		return ""
	if bool(creek.get("frozen", false)):
		return ""  # across on the ice
	var cr := crossing_rules()
	var depth := float(creek.get("stage", 0.0))
	if bool(creek.get("flooding", false)):
		return "the creek is in flood"
	if float(creek.get("flow", 0.0)) > float(cr.get("unsafe_flow_m3s", 3.0)):
		return "the current is too strong"
	var child := Household.age_of(m, clock) <= int(cr.get("child_age", 12))
	var limit := float(cr.get("child_max_depth_m", 0.35)) if child else float(cr.get("adult_max_depth_m", 0.75))
	if depth > limit:
		return "too deep for a child to wade" if child else "too deep to wade"
	return ""


var _creek_wait_logged := ""


func _blocked_by_creek(task: Dictionary) -> bool:
	var site: Dictionary = task.get("site", {})
	if site.is_empty() or home_door.is_empty():
		return false
	return str(crossing_for({"born": {"year": clock.year - 30, "month": 1, "day": 1}}, Vector2(float(home_door["x"]), float(home_door["z"])), Vector2(float(site["x"]), float(site["z"]))).get("by", "")) == "none"


## How a person gets from a to b across the creek: {} if no crossing,
## {"by": "bridge", near, far, span} or {"by": "ford", extra_hours}, or {"by": "none", why}.
func crossing_for(m: Dictionary, a: Vector2, b: Vector2) -> Dictionary:
	if not crosses_creek(a, b):
		return {}
	var best := {}
	var best_len := INF
	for bd in footbridges():
		var ends := bridge_ends(bd)
		var e0: Vector2 = ends[0]
		var e1: Vector2 = ends[1]
		if _side(e0.x, e0.y) != _side(a.x, a.y):
			var t := e0
			e0 = e1
			e1 = t
		var length := a.distance_to(e0) + e0.distance_to(e1) + e1.distance_to(b)
		if length < best_len:
			best_len = length
			best = {"by": "bridge", "near": e0, "far": e1, "span": e0.distance_to(e1), "bridge": str(bd["id"])}
	var why := why_cannot_ford(m) if not m.is_empty() else ""
	if why == "" and not m.is_empty():
		var cr := crossing_rules()
		var depth := float(creek.get("stage", 0.0))
		var extra := 0.0 if bool(creek.get("frozen", false)) else (float(cr.get("ford_hours", 0.2)) if depth <= float(cr.get("shallow_m", 0.45)) else float(cr.get("deep_ford_hours", 0.5)))
		# Wading is quicker than a long way round to the bridge, but people keep their feet dry if it's close.
		var direct := a.distance_to(b)
		if best.is_empty() or best_len - direct > float(cr.get("bridge_detour_ok_m", 250.0)):
			return {"by": "ford", "extra_hours": extra}
	if not best.is_empty():
		return best
	return {"by": "none", "why": why if why != "" else "no way across"}


## Can this person get to a work site today?
func can_reach(m: Dictionary, site: Dictionary) -> bool:
	if site.is_empty() or home_door.is_empty() or terrain == null:
		return true
	var c := crossing_for(m, Vector2(float(home_door["x"]), float(home_door["z"])), Vector2(float(site["x"]), float(site["z"])))
	return str(c.get("by", "ford")) != "none"


## Can any grown member of the household get to (x, z) today? Used to choose sites.
func reachable_now(x: float, z: float) -> bool:
	if home_door.is_empty() or terrain == null:
		return true
	# This side of the creek: any grown member can walk there. The far side: the same answer for every place on it.
	if crosses_creek(Vector2(float(home_door["x"]), float(home_door["z"])), Vector2(x, z)):
		return far_side_reachable()
	var child_age := int(crossing_rules().get("child_age", 12))
	for m in household.living():
		if Household.age_of(m, clock) > child_age:
			return true
	return false


## Where a footbridge goes when the player points at (x, z): on the creek's centre
## line at that z, turned to cross it square. Returns {x, z, rot, span} or {why}.
func footbridge_site(x: float, z: float) -> Dictionary:
	if terrain == null:
		return {"why": "No creek here."}
	var cr := crossing_rules()
	if terrain.distance_to_creek(x, z) > float(cr.get("bridge_snap_m", 8.0)):
		return {"why": "A footbridge has to cross the creek: point at the water."}
	var cx := terrain.creek_x(z)
	var slope := terrain.creek_amplitude / terrain.creek_wavelength * cos((z - terrain.anchor.z) / terrain.creek_wavelength)
	var span := terrain.channel_half_width * 2.0 + 2.0 * float(cr.get("bridge_bank_overlap_m", 1.0))
	for bd in buildings:
		if str(bd.get("type", "")) == "footbridge" and absf(float(bd["position"]["z"]) - z) < float(cr.get("bridge_spacing_m", 20.0)):
			return {"why": "There's already a footbridge close by."}
	return {"x": snappedf(cx, 0.1), "z": snappedf(z, 0.1), "rot": snappedf(rad_to_deg(atan(slope)), 0.1), "span": snappedf(span, 0.1)}


## A flood high enough takes a footbridge with it: it has to be rebuilt in part.
func _bridges_in_flood() -> void:
	if not bool(creek.get("flooding", false)):
		return
	var clearance := float(crossing_rules().get("bridge_washout_above_banks_m", 0.4))
	if float(creek.get("stage", 0.0)) < terrain.bank_height + clearance:
		return
	for bd in footbridges():
		bd["status"] = "under_construction"
		var c: Dictionary = bd["construction"]
		c["labor_done"] = float(c["labor_needed"]) * (1.0 - float(crossing_rules().get("washout_repair_share", 0.5)))
		c["timber_delivered"] = maxf(float(c.get("timber_delivered", 0.0)) - float(c.get("timber_needed", 0.0)) * 0.5, 0.0)
		(bd["history"] as Array).append({"date": clock.date_text(), "event": "Washed out in the flood; half of it to rebuild"})
		log_event("The flood has taken the footbridge. It will have to be rebuilt in part.")
		world_changed.emit()


## When most of a route has become footpath, it gets a name and a record.
func _maybe_name_route(route: String, a: Vector2, b: Vector2) -> void:
	var cells := _route_cells(a, b)
	if cells.size() < 4:
		return
	var needed := 2  # footpath level
	var ok := 0
	for c in cells:
		if path_level_index(float(path_wear.get(c[0], 0.0))) >= needed:
			ok += 1
	if float(ok) / cells.size() < float(path_rules().get("named_when_share_at_level", 0.8)):
		return
	named_routes[route] = clock.date_text()
	log_event("A path is worn to %s." % route)
	var home := find_building(household.home)
	if not home.is_empty():
		var h: Array = home.get("history", [])
		h.append({"date": clock.date_text(), "event": "A path is worn to %s" % route})
		home["history"] = h
	paths_changed.emit()


## Grass creeps back over paths that aren't walked.
func _paths_day() -> void:
	var decay := float(path_rules().get("decay_per_day", 0.02))
	# Wear is kept to a thousandth. Nothing reads it finer than that (a trail starts at 20), and with ten
	# households the worn cells run to twenty thousand: at full precision they were more than half of every save.
	for key in path_wear.keys():
		var w := snappedf(float(path_wear[key]) * (1.0 - decay), 0.001)
		if w < 0.5:
			path_wear.erase(key)
		else:
			path_wear[key] = w
	paths_changed.emit()


## Cells worn at least to a trail: Array of [x, z, level index]. Level 4 is a cut
## wagon trail (roads.gd), drawn wider and darker.
func visible_path_cells() -> Array:
	var size := float(path_rules().get("cell_size_m", 1.0))
	var out: Array = []
	for c in Roads.cells(self):
		out.append([float(c[0]), float(c[1]), 4])
	out.append_array(Ways.cells(self))
	# Most worn cells are still grass (thousands of them, with ten households walking about): one comparison
	# passes over those, and only the cells worn to a trail are worked out.
	var levels: Array = path_rules().get("levels", [])
	var trail_at := float(levels[1]["min_wear"]) if levels.size() > 1 else INF
	for key in path_wear:
		var wear := float(path_wear[key])
		if wear < trail_at:
			continue
		var parts := str(key).split(",")
		out.append([(float(parts[0]) + 0.5) * size, (float(parts[1]) + 0.5) * size, path_level_index(wear)])
	return out


# --- Food stores and spoilage -----------------------------------------------------

func food_kinds() -> Dictionary:
	return crops_data.get("food_kinds", {})


func _spoil_rate(kind: String) -> float:
	return float(food_kinds().get(kind, {}).get("spoil_per_day", 0.04))


## Sum of an effect over finished buildings (e.g. "cellar_kg").
func building_effect(effect: String) -> float:
	var total := 0.0
	for b in buildings:
		if str(b.get("status", "complete")) != "complete":
			continue
		var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
		total += float(t.get("effects", {}).get(effect, 0.0))
	return total


func cellar_capacity() -> float:
	return building_effect("cellar_kg")


## Garden produce kept in the cellar (it takes the long-keeping food first).
func food_in_cellar() -> float:
	var produce := 0.0
	for k in food_lots:
		if k != "forage":
			produce += float(food_lots[k])
	return minf(produce, cellar_capacity())


## Spoilage per day for a kind, given where it's kept: the cellar slows it;
## roots kept in the house freeze in winter and spoil faster.
func effective_spoil_rate(kind: String) -> float:
	var base := _spoil_rate(kind)
	if kind == "forage":
		return base
	var produce := 0.0
	for k in food_lots:
		if k != "forage":
			produce += float(food_lots[k])
	var cellar := cellar_capacity()
	var protected := 1.0 if produce <= 0.0 else clampf(cellar / produce, 0.0, 1.0)
	var cellar_mult := 1.0
	for b in buildings:
		if str(b.get("status", "complete")) == "complete":
			var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
			if t.get("effects", {}).has("cellar_spoilage_multiplier"):
				cellar_mult = float(t["effects"]["cellar_spoilage_multiplier"])
	if cellar <= 0.0:
		protected = 0.0
	var outside_mult := 1.0
	if clock.season() == "winter" and bool(food_kinds().get(kind, {}).get("freezes", false)):
		outside_mult = float(garden_settings().get("winter_freeze_spoilage_multiplier", 3.0))
	# Fresh meat hung in a freezing shed keeps (the old way to keep pork without salt).
	var frozen := float(weather.get("temp_c", 10.0)) < 0.0 if weather_enabled else clock.season() == "winter"
	var mixed := protected * cellar_mult + (1.0 - protected) * outside_mult
	if frozen and food_kinds().get(kind, {}).has("keeps_frozen_multiplier"):
		outside_mult = float(food_kinds()[kind]["keeps_frozen_multiplier"])
		# While it's freezing, meat is hung in the cold, not put down the cellar, where it would keep three times worse
		# (step 45: eight pigs butchered in January lost 20 kg a day in the cellar).
		mixed = minf(protected * cellar_mult + (1.0 - protected) * outside_mult, outside_mult)
	return base * mixed


## If something changed stock["food"] directly, treat the difference as fresh food.
func _sync_food_lots() -> void:
	var total := 0.0
	for k in food_lots:
		total += float(food_lots[k])
	var diff := float(stock["food"]) - total
	if diff > 0.001:
		food_lots["forage"] = float(food_lots.get("forage", 0.0)) + diff
	elif diff < -0.001:
		_take_food(-diff)
	_recount_food()


func _recount_food() -> void:
	var total := 0.0
	for k in food_lots.keys():
		if float(food_lots[k]) < 0.001:
			food_lots.erase(k)
		else:
			total += float(food_lots[k])
	stock["food"] = total


## Adds food of a kind, up to what the stores can hold. Returns what fit.
func add_food(kind: String, kg: float) -> float:
	var room := maxf(capacity("food") - float(stock["food"]), 0.0)
	var added := clampf(kg, 0.0, room)
	food_lots[kind] = float(food_lots.get(kind, 0.0)) + added
	_recount_food()
	return added


## Eats from whatever spoils fastest first.
func _take_food(kg: float) -> void:
	var kinds := food_lots.keys()
	kinds.sort_custom(func(a, b): return _spoil_rate(a) > _spoil_rate(b))
	var left := kg
	for k in kinds:
		if left <= 0.0:
			break
		var take := minf(float(food_lots[k]), left)
		food_lots[k] = float(food_lots[k]) - take
		left -= take
	_recount_food()


func _spoil_hour() -> void:
	var rates := {}
	for k in food_lots.keys():
		rates[k] = effective_spoil_rate(k)
	var lost := 0.0
	for k in food_lots.keys():
		var was := float(food_lots[k])
		food_lots[k] = was * (1.0 - float(rates[k]) / 24.0)
		# Spoiled vegetables, grain and milk go to the pigs (or the heap); spoiled meat
		# isn't safe pig feed and is buried (Early-Game Expansion §6).
		if str(food_kinds().get(k, {}).get("spoiled_to", "pigs")) == "pigs":
			lost += was - float(food_lots[k])
		else:
			spoiled_buried_kg += was - float(food_lots[k])
	scraps_kg += lost  # spoiled food isn't gone: it goes to the pigs, or the heap
	_recount_food()


func compost_rules() -> Dictionary:
	return rules.get("scraps_and_compost", {})


## Midnight: scraps beyond a couple of days' feed go on the compost heap, and the
## heap matures.
func _compost_day() -> void:
	var cr := compost_rules()
	var keep := animal_feed_need() * float(cr.get("keep_scraps_days", 2.0))
	if scraps_kg > keep:
		compost["fresh_kg"] = float(compost.get("fresh_kg", 0.0)) + (scraps_kg - keep) * float(cr.get("heap_share", 0.5))
		scraps_kg = keep
	var f := float(compost.get("fresh_kg", 0.0))
	var matured := f / maxf(float(cr.get("days_to_mature", 120)), 1.0)
	compost["fresh_kg"] = f - matured
	compost["ready_kg"] = float(compost.get("ready_kg", 0.0)) + matured


## Works ready compost into a bed at planting, if there's enough. Returns true.
func _compost_bed(bed: Dictionary) -> bool:
	var cr := compost_rules()
	var need := float(garden_settings().get("bed_area_m2", 12)) * float(cr.get("kg_per_m2", 2.0))
	if float(compost.get("ready_kg", 0.0)) < need:
		return false
	compost["ready_kg"] = float(compost["ready_kg"]) - need
	bed["composted"] = true
	return true


func spoilage_per_day() -> float:
	var total := 0.0
	for k in food_lots:
		total += float(food_lots[k]) * effective_spoil_rate(k)
	return total


## e.g. "fresh 20 · potatoes 95 · beans 14"
func food_breakdown() -> String:
	var parts: Array[String] = []
	for k in food_lots:
		if float(food_lots[k]) >= 0.5:
			parts.append("%s %s" % [food_kinds().get(k, {}).get("label", k), tok("kg", float(food_lots[k]))])
	return " · ".join(PackedStringArray(parts))


# --- Garden --------------------------------------------------------------------

func crops() -> Dictionary:
	return crops_data.get("crops", {})


func garden_settings() -> Dictionary:
	return crops_data.get("garden", {})


func _init_garden(b: Dictionary) -> void:
	var g := garden_settings()
	var plan: Array = g.get("default_plan", [])
	var beds: Array = []
	for i in int(g.get("beds", 4)):
		beds.append({"plan": str(plan[i]) if i < plan.size() else "", "crop": "", "state": "empty",
			"planted_at": 0, "ready_at": 0, "last_tended": 0, "condition": 1.0})
	b["garden"] = {"beds": beds}


static func _md(m: int, d: int) -> int:
	return m * 100 + d


func _date_is(pair: Array) -> bool:
	return clock.month == int(pair[0]) and clock.day == int(pair[1])


func in_planting_window(crop_id: String) -> bool:
	var w: Array = crops().get(crop_id, {}).get("plant_window", [])
	if w.size() < 2:
		return false
	var today := _md(clock.month, clock.day)
	return today >= _md(int(w[0][0]), int(w[0][1])) and today <= _md(int(w[1][0]), int(w[1][1]))


func gardens() -> Array:
	return buildings.filter(func(b): return b.has("garden") and str(b.get("status", "")) == "complete")


func set_bed_plan(building_id: String, bed: int, crop_id: String) -> void:
	var b := find_building(building_id)
	if not b.has("garden"):
		return
	var beds: Array = b["garden"]["beds"]
	if bed < 0 or bed >= beds.size():
		return
	beds[bed]["plan"] = crop_id
	_plan_work()
	_assign_tasks()
	_update_activities()
	changed.emit()
	world_changed.emit()


func days_since(hour_stamp: int) -> float:
	return float(clock.total_hours - hour_stamp) / 24.0


## 0..1 for a growing crop; 1 when ready.
func bed_growth(bed: Dictionary) -> float:
	if str(bed.get("state", "empty")) == "empty":
		return 0.0
	var span := maxf(float(int(bed["ready_at"]) - int(bed["planted_at"])), 1.0)
	return clampf(float(clock.total_hours - int(bed["planted_at"])) / span, 0.0, 1.0)


func _bed_has_task(bid: String, i: int) -> bool:
	return tasks.any(func(t): return str(t.get("building", "")) == bid and int(t.get("bed", -1)) == i)


func _garden_task_count() -> int:
	return tasks.filter(func(t): return str(actions().get(t["action"], {}).get("kind", "")) == "garden").size()


## Plants, tends and harvests the beds the player has planned.
func _plan_garden() -> void:
	if not bool(priorities.get("garden", {}).get("enabled", false)):
		return
	var max_g := int(rules.get("max_garden_tasks", 3))
	var tend_every := float(garden_settings().get("tend_every_days", 7))
	var wanted: Array = []  # [action_id, building id, bed index, site]
	for b in gardens():
		var bid := str(b["id"])
		var pos := WorldData.vec3(b.get("position", {}))
		var beds: Array = b["garden"]["beds"]
		for i in beds.size():
			var bed: Dictionary = beds[i]
			if _bed_has_task(bid, i):
				continue
			var state := str(bed["state"])
			if state == "ready":
				wanted.push_front(["harvest_bed", bid, i, pos])
			elif state == "empty" and str(bed["plan"]) != "" and in_planting_window(str(bed["plan"])):
				wanted.append(["plant_bed", bid, i, pos])
			elif state == "growing" and days_since(int(bed["last_tended"])) >= tend_every - 1.0:
				wanted.append(["tend_bed", bid, i, pos])
	for w in wanted:
		if _garden_task_count() >= max_g:
			break
		if _free_people_for(w[0]) - _waiting_count(2) <= 0:
			continue
		var p: Vector3 = w[3]
		_queue(w[0], true, {"building": w[1], "bed": w[2], "site": {"x": p.x, "z": p.z}})


func _complete_garden_work(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var b := find_building(str(task.get("building", "")))
	if not b.has("garden"):
		return
	var beds: Array = b["garden"]["beds"]
	var i := int(task.get("bed", -1))
	if i < 0 or i >= beds.size():
		return
	var bed: Dictionary = beds[i]
	var who := Household.first_name(m)
	match str(task["action"]):
		"plant_bed":
			var crop_id := str(bed["plan"])
			var crop: Dictionary = crops().get(crop_id, {})
			if crop.is_empty() or str(bed["state"]) != "empty":
				return
			bed["crop"] = crop_id
			bed["state"] = "growing"
			bed["planted_at"] = clock.total_hours
			bed["ready_at"] = clock.total_hours + int(float(crop["days_to_ready"]) * 24.0)
			bed["last_tended"] = clock.total_hours
			bed["condition"] = 1.0
			var dressed := _compost_bed(bed)
			log_event("%s planted %s in bed %d%s." % [who, str(crop["label"]).to_lower(), i + 1, ", dug in with compost" if dressed else ""])
		"tend_bed":
			bed["last_tended"] = clock.total_hours
		"harvest_bed":
			if str(bed["state"]) != "ready":
				return
			var crop_id := str(bed["crop"])
			var crop: Dictionary = crops().get(crop_id, {})
			var area := float(garden_settings().get("bed_area_m2", 12))
			var boost := 1.0 + (float(compost_rules().get("yield_boost", 0.2)) if bool(bed.get("composted", false)) else 0.0)
			var amount := snappedf(area * float(crop.get("yield_kg_per_m2", 0)) * float(bed["condition"]) * boost, 0.1)
			var kept := add_food(crop_id, amount)
			Scenarios.harvested(self, kept)  # a way to play may count what the garden gave (step 58)
			var text := "%s harvested %s of %s from bed %d" % [who, tok("kg", amount), str(crop.get("label", crop_id)).to_lower(), i + 1]
			if kept < amount - 0.05:
				text += " — no room for %s of it" % tok("kg", amount - kept)
			log_event(text + ".")
			b["history"].append({"date": clock.date_text(), "event": "Harvested %s of %s" % [tok("kg", amount), str(crop.get("label", crop_id)).to_lower()]})
			bed["state"] = "empty"
			bed["crop"] = ""
			bed["condition"] = 1.0
			bed.erase("composted")
	world_changed.emit()


func _garden_hour() -> void:
	for b in gardens():
		var beds: Array = b["garden"]["beds"]
		for i in beds.size():
			var bed: Dictionary = beds[i]
			if str(bed["state"]) == "growing" and clock.total_hours >= int(bed["ready_at"]):
				bed["state"] = "ready"
				var crop_name := str(crops().get(bed["crop"], {}).get("label", "crop")).to_lower()
				# "The corn ... is", "the beans ... are".
				log_event("The %s in bed %d %s ready to harvest." % [crop_name, i + 1, "are" if crop_name.ends_with("s") else "is"])
				world_changed.emit()


## Once a day: neglect, crops left too long, and frost.
func _garden_day() -> void:
	var g := garden_settings()
	var frost: Dictionary = crops_data.get("frost", {})
	var first_frost := _date_is(frost.get("first_autumn_frost", [10, 10]))
	var freeze := _date_is(frost.get("ground_freezes", [12, 1]))
	if first_frost and not gardens().is_empty():
		log_event("First frost.")
	# A frost out of season, in a way to play that has them (step 58): it takes what the first frost of autumn takes.
	var odd_frost := Scenarios.frost_today(self)
	var odd_took := 0
	if odd_frost:
		log_event("A frost in %s." % Clock.MONTH_NAMES[clock.month - 1])
	for b in gardens():
		var beds: Array = b["garden"]["beds"]
		for i in beds.size():
			var bed: Dictionary = beds[i]
			var state := str(bed["state"])
			if state == "empty":
				continue
			var crop: Dictionary = crops().get(bed["crop"], {})
			var label := str(crop.get("label", "crop")).to_lower()
			if ((first_frost or odd_frost) and bool(crop.get("frost_tender", false))) or freeze:
				log_event("%s killed the %s in bed %d." % ["The frost" if first_frost or odd_frost else "The hard freeze", label, i + 1])
				b["history"].append({"date": clock.date_text(), "event": "Lost the %s to %s" % [label, "frost" if first_frost or odd_frost else "the freeze"]})
				if odd_frost:
					odd_took += 1
				bed["state"] = "empty"
				bed["crop"] = ""
				bed["condition"] = 1.0
				continue
			var cond := float(bed["condition"])
			if state == "growing" and days_since(int(bed["last_tended"])) > float(g.get("tend_every_days", 7)):
				cond -= float(g.get("neglect_loss_per_day", 0.03))
			if state == "ready" and days_since(int(bed["ready_at"])) > float(g.get("overripe_after_days", 21)):
				cond -= float(g.get("overripe_loss_per_day", 0.03))
			bed["condition"] = clampf(cond, 0.0, 1.0)
			if cond <= 0.05:
				log_event("The %s in bed %d are lost to weeds and rot." % [label, i + 1])
				bed["state"] = "empty"
				bed["crop"] = ""
				bed["condition"] = 1.0
	if odd_frost:
		Scenarios.frost_took(self, odd_took)
	world_changed.emit()


# --- Stone -----------------------------------------------------------------------

## The rock numbered i (rocks are listed in number order, so this is usually one step).
func _rock(i: int) -> Dictionary:
	if i >= 0 and i < rocks.size() and int(rocks[i]["i"]) == i:
		return rocks[i]
	for r in rocks:
		if int(r["i"]) == i:
			return r
	return {}


func rock_stone_left(i: int) -> float:
	var r := _rock(i)
	return 0.0 if r.is_empty() else maxf(float(r["kg"]) - float(quarried.get(str(i), 0.0)), 0.0)


func rock_fraction_left(i: int) -> float:
	var r := _rock(i)
	return 1.0 if r.is_empty() else clampf(rock_stone_left(i) / maxf(float(r["kg"]), 1.0), 0.0, 1.0)


## The rock nearest the house that still has stone in it.
func _nearest_rock_with_stone() -> Dictionary:
	var home := WorldData.vec3(find_building(household.home).get("position", {})) if household else Vector3.ZERO
	var best := {}
	var best_d := INF
	for r in rocks:
		var d := Vector2(float(r["x"]) - home.x, float(r["z"]) - home.z).length_squared()
		if d >= best_d:
			continue
		if rock_stone_left(int(r["i"])) < 1.0 or on_others_land(float(r["x"]), float(r["z"])) or not reachable_now(float(r["x"]), float(r["z"])):
			continue
		best_d = d
		best = r
	return best


func _complete_quarrying(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var site: Dictionary = task.get("site", {})
	var i := int(site.get("rock", -1))
	var want := expected_amount("quarry_stone") * (0.75 + 0.5 * Household.skill(m, "quarry_stone"))
	var got := minf(want, rock_stone_left(i)) if i >= 0 else 0.0
	got = minf(got, maxf(capacity("stone") - float(stock["stone"]), 0.0))
	if i >= 0:
		quarried[str(i)] = float(quarried.get(str(i), 0.0)) + got
		rock_quarried.emit(i, rock_fraction_left(i))
	stock["stone"] = float(stock["stone"]) + got
	var text := "%s broke %s of stone from a rock" % [Household.first_name(m), tok("kg", got)]
	if i >= 0 and rock_stone_left(i) < 1.0:
		text += " — the rock is gone"
	log_event(text + ".")


# --- Livestock -------------------------------------------------------------------

func species_rules(species: String) -> Dictionary:
	return animal_rules.get("species", {}).get(species, {})


func living_animals(species := "") -> Array:
	return household.animals.filter(func(a): return bool(a.get("alive", true)) and (species == "" or a["species"] == species))


func flock() -> Dictionary:
	var f := living_animals("chickens")
	return f[0] if not f.is_empty() else {}


func _in_window(w: Array) -> bool:
	if w.size() < 2:
		return true
	var today := _md(clock.month, clock.day)
	var a := _md(int(w[0][0]), int(w[0][1]))
	var b := _md(int(w[1][0]), int(w[1][1]))
	return (today >= a and today <= b) if a <= b else (today >= a or today <= b)


## Can this work be done today (season window, dry weather)?
func action_available(action_id: String) -> bool:
	var action: Dictionary = actions().get(action_id, {})
	if action.has("window") and not _in_window(action["window"]):
		return false
	if bool(action.get("dry_weather_only", false)) and weather_enabled and float(weather.get("precip_mm", 0.0)) > 0.0:
		return false
	return true


## Out at pasture (grazing / rooting in the woods) or kept in and fed?
func is_housed(species: String) -> bool:
	var r := species_rules(species)
	if weather_enabled and float(weather.get("snow_cm", 0.0)) > 10.0:
		return true
	match species:
		"cow":
			return not _in_window(r.get("grazing_window", []))
		"pig":
			return not _in_window(r.get("foraging_window", []))
		"chickens":
			return _in_window(r.get("housed_window", []))
	return false


func has_shelter(species: String) -> bool:
	for b in buildings:
		if str(b.get("status", "complete")) != "complete":
			continue
		var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
		if (t.get("effects", {}).get("shelters", []) as Array).has(species):
			return true
	return false


## A line written for the Hales, said of the household the player follows now (step 51: "the Hales" becomes "the
## Pratts" when the Pratts carry on). Lines about what the Hales did before stay as they were written.
func our(text: String) -> String:
	if household == null or household.plural() == "Hales":
		return text
	var p := household.plural()
	var own := p + ("'" if p.ends_with("s") else "'s")
	return text.replace("the Hales'", "the " + own).replace("The Hales'", "The " + own).replace("the Hales", "the " + p).replace("The Hales", "The " + p)


## Who speaks for the household: the eldest man living, else the eldest grown woman, else the eldest living (Abel,
## while he lives; step 51).
func head_name() -> String:
	var live: Array = household.living() if household != null else []
	if live.is_empty():
		return "nobody"
	var adults: Array = live.filter(func(m): return Household.age_of(m, clock) >= 16)
	var pool: Array = adults if not adults.is_empty() else live
	var men: Array = pool.filter(func(m): return str(m.get("sex", "")) == "male")
	if not men.is_empty():
		pool = men
	pool.sort_custom(func(a, b): return Household.age_of(a, clock) > Household.age_of(b, clock))
	return Household.first_name(pool[0])


## "the cow" or "the cows": what eats the hay (found playing step 50: three cows and "the cow needs").
func cows_word() -> String:
	return "the cow" if living_animals("cow").size() <= 1 else "the cows"


func animal_hay_need(winter := false) -> float:
	var total := 0.0
	for a in living_animals("cow"):
		if winter or is_housed("cow"):
			total += float(species_rules("cow").get("hay_kg_per_day_housed", 12)) * (float(species_rules("cow").get("calf_hay_share", 0.4)) if str(a.get("role", "")) == "calf" else 1.0)
	# A visitor's animals wintering here eat from the Hales' stack too (Clark's bull).
	total += Visitors.hay_need(self, winter)
	return total


func animal_water_need() -> float:
	var total := 0.0
	for a in living_animals():
		var sp := str(a["species"])
		if not is_housed(sp):
			continue
		var r := species_rules(sp)
		if sp == "chickens":
			total += float(r.get("water_l_per_bird_housed", 0.3)) * (int(a.get("hens", 0)) + int(a.get("roosters", 0)))
		elif sp == "pig" and pigs_out:
			continue  # out in the woods, they find their own
		else:
			total += float(r.get("water_l_per_day_housed", 0.0))
	return total


## The family keeps back a month's food for itself (animals.json, feeding.keep_for_family_days); below that the
## pigs are turned out to root for what they can find and the hens get nothing from the store (step 45: ten pigs
## ate the Hales' winter food in six weeks). Decided once a day.
func _decide_feeding() -> void:
	var keep := family_use("food") * float(animal_rules.get("feeding", {}).get("keep_for_family_days", 30))
	# Only while they're kept in and fed: out of the winter they feed themselves anyway.
	var out := not household.living().is_empty() and (is_housed("pig") or is_housed("chickens")) and float(stock["food"]) < keep
	if out == pigs_out:
		return
	pigs_out = out
	if is_housed("pig") and not living_animals("pig").is_empty() or is_housed("chickens") and not flock().is_empty():
		log_event("Food is short: the pigs are turned out to root for what they can find, and the hens get nothing from the store." if out \
			else "There's food enough again: the pigs and the hens are fed from the store.")


## What the housed pigs and hens eat from the family's food a day; with even_if_out, what they would if fed (step 52:
## Jonas keeps his table for them).
func animal_feed_need(even_if_out := false) -> float:
	var total := 0.0
	if pigs_out and not even_if_out:
		return 0.0  # turned out for want of food: nothing from the store (step 45)
	for a in living_animals():
		var sp := str(a["species"])
		if not is_housed(sp):
			continue
		var r := species_rules(sp)
		if sp == "chickens":
			total += float(r.get("feed_food_kg_per_bird_housed", 0.1)) * (int(a.get("hens", 0)) + int(a.get("roosters", 0)))
		elif sp == "pig":
			total += float(r.get("feed_food_kg_per_day_housed", 1.5))
	return total


static func ensure_animal_defaults(a: Dictionary) -> void:
	for k in {"alive": true, "health": 100.0, "history": [], "milk_factor": 1.0, "role": "", "task": 0}:
		if not a.has(k):
			var v = {"alive": true, "health": 100.0, "history": [], "milk_factor": 1.0, "role": "", "task": 0}[k]
			a[k] = v.duplicate() if v is Array else v


## The animals and stores the family brought with them.
func _bring_animals() -> void:
	var start: Dictionary = animal_rules.get("start", {})
	household.animals = []
	for a in start.get("animals", []):
		var rec: Dictionary = (a as Dictionary).duplicate(true)
		ensure_animal_defaults(rec)
		var born: Dictionary = rec.get("born", {})
		var h: Array = rec["history"]
		if not born.is_empty():
			h.append({"date": Clock.format_date(int(born["year"]), int(born["month"]), int(born["day"])), "event": "Born"})
		h.append({"date": clock.date_text(), "event": "Came to the valley with the Hales"})
		household.animals.append(rec)
	var stores: Dictionary = start.get("stores", {})
	for r in stores:
		stock[r] = float(stock.get(r, 0.0)) + float(stores[r])


func animal_age_text(a: Dictionary) -> String:
	var born: Dictionary = a.get("born", {})
	if born.is_empty():
		return ""
	var months := (clock.year - int(born["year"])) * 12 + clock.month - int(born["month"])
	if months >= 24:
		return "%d years" % int(months / 12)
	var days := int(animal_age_days(a))
	if months < 2:
		return "%d weeks" % int(days / 7) if days >= 14 else "%d days" % days
	return "%d months" % months


func _plan_animals() -> void:
	if not is_work_hour(clock.hour) or household.living().is_empty():
		return
	var any_animals := not living_animals().is_empty()
	# Daily tending: milking, eggs, feeding and watering.
	if any_animals and bool(priorities.get("animals", {}).get("enabled", false)) and tended_on != clock.date_text() \
			and not tasks.any(func(t): return t["action"] == "tend_animals"):
		var housed := is_housed("cow") or is_housed("pig") or is_housed("chickens")
		var hours := float(actions()["tend_animals"].get("hours_housed" if housed else "hours", 1))
		_queue("tend_animals", true, {"hours": hours, "site": _animal_site()})
	# Butchering: when the cold comes, the pigs being fattened; and whenever food runs short, whatever pig can be
	# spared, the breeding stock last (step 45). One pig a day.
	var bc: Dictionary = animal_rules.get("butchering", {})
	if butchered_on != clock.date_text() and not tasks.any(func(t): return t["action"] == "butcher"):
		var mode := ""
		# (Outside the winter the pigs feed themselves in the woods and the family on fresh food: a low store then
		# isn't want, unless the family is actually going hungry.)
		if urgent_need("food") and (shortages.get("food", false) or is_housed("pig")):
			mode = "desperate"
		elif pigs_out and is_housed("pig"):
			mode = "want"
		elif bool(priorities.get("butchering", {}).get("enabled", false)) and _in_window([bc.get("not_before", [11, 15]), [2, 28]]) \
				and (not weather_enabled or float(weather.get("temp_c", 0.0)) < float(bc.get("below_c", 5.0))):
			mode = "season"
		var best := pig_to_butcher(mode) if mode != "" else {}
		if not best.is_empty():
			butchered_on = clock.date_text()
			_queue("butcher", true, {"animal": str(best["id"]), "hours": float(bc.get("hours_per_pig", 6)), "site": _animal_site()})
			if mode == "want" or mode == "desperate":
				log_event("Food is short: the %s will butcher %s." % [household.plural(), str(best.get("name", "a pig"))])
	# Salting fresh meat while there's salt.
	var fresh := float(food_lots.get("fresh_meat", 0.0))
	if float(stock.get("salt", 0.0)) >= 0.5:
		_no_salt_logged = false  # salt again: the warning may come again when it runs out
	if fresh > 5.0 and not tasks.any(func(t): return t["action"] == "salt_meat"):
		if float(stock.get("salt", 0.0)) >= 0.5:
			_queue("salt_meat", true, {"site": _animal_site()})
		elif not smokehouse().is_empty():
			if not tasks.any(func(t): return t["action"] == "smoke_meat") and float(stock.get("firewood", 0.0)) >= 4.0 \
					and not Exchange.neighbor_smoking_booked(self):
				var sp := WorldData.vec3(smokehouse().get("position", {}))
				_queue("smoke_meat", true, {"site": {"x": sp.x + 2.2, "z": sp.z}})
		elif not _no_salt_logged:
			_no_salt_logged = true
			log_event("No salt left: fresh meat can't be cured and will spoil.")


## The pig to butcher next. "season": the heaviest pig being fattened (60 kg or more) whose meat there's room to
## keep, or if the food won't see the animals through to the spring, the heaviest anyway (what won't fit is shared
## with the neighbours). "want" (the pigs turned out for want of food): any pig not kept for breeding, 30 kg or more.
## "desperate" (the family's own food nearly gone) and "asked" (the player's "Butcher a pig"): any pig, those kept
## for breeding last, the boar before the sow.
func pig_to_butcher(mode: String) -> Dictionary:
	var pigs := living_animals("pig")
	var share := float(species_rules("pig").get("carcass_share", 0.6))
	var room := capacity("food") - float(stock["food"])
	var heaviest := func(list: Array) -> Dictionary:
		var best := {}
		for p in list:
			if best.is_empty() or float(p.get("weight_kg", 0)) > float(best.get("weight_kg", 0)):
				best = p
		return best
	match mode:
		"season":
			var fattened := pigs.filter(func(p): return str(p.get("role", "")) == "fattening" and float(p.get("weight_kg", 0)) >= 60.0)
			var fits: Dictionary = heaviest.call(fattened.filter(func(p): return float(p["weight_kg"]) * share <= room))
			if not fits.is_empty():
				return fits
			return heaviest.call(fattened) if _feed_wont_last() else {}
		"want":
			return heaviest.call(pigs.filter(func(p): return str(p.get("role", "")) != "breeding" and float(p.get("weight_kg", 0)) >= 30.0))
		"desperate", "asked":
			for group in [pigs.filter(func(p): return str(p.get("role", "")) != "breeding"),
					pigs.filter(func(p): return str(p.get("role", "")) == "breeding" and str(p.get("sex", "")) == "male"), pigs]:
				var best: Dictionary = heaviest.call(group)
				if not best.is_empty():
					return best
	return {}


## Will the food store see the family and the animals it feeds through to the spring, when the pigs go back to the
## woods? (At today's use.)
func _feed_wont_last() -> bool:
	var w: Array = species_rules("pig").get("foraging_window", [[4, 15], [11, 15]])
	var m := int(w[0][0])
	var d := int(w[0][1])
	var y := clock.year if (clock.month < m or (clock.month == m and clock.day < d)) else clock.year + 1
	var days_to_spring := Clock.julian_day_number(y, m, d) - Clock.julian_day_number(clock.year, clock.month, clock.day)
	return days_of_supply("food") < float(days_to_spring)


func _animal_site() -> Dictionary:
	var home := WorldData.vec3(find_building(household.home).get("position", {}))
	return {"x": home.x + 6.0, "z": home.z + 4.0}


func _complete_tending(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	tended_on = clock.date_text()
	var season := clock.season()
	for cow in living_animals("cow"):
		if str(cow.get("sex", "female")) != "female" or str(cow.get("role", "")) == "calf":
			continue
		var r := species_rules("cow")
		var milk := float(r.get("milk_food_kg_per_day", {}).get(season, 0.0)) * float(cow.get("milk_factor", 1.0)) \
			* cow_lactation(cow) * float(cow.get("health", 100.0)) / 100.0
		cow["milk_today"] = snappedf(milk, 0.1)
		if milk > 0.0:
			add_food("milk", milk)
	var f := flock()
	if not f.is_empty():
		var r := species_rules("chickens")
		var eggs := float(f.get("hens", 0)) * float(r.get("eggs_per_hen_per_day", {}).get(season, 0.3))
		if is_housed("chickens") and (shortages.get("food", false) or pigs_out):
			eggs *= 0.3
		f["eggs_today"] = roundi(eggs)
		add_food("eggs", eggs * float(r.get("egg_food_kg", 0.05)))


func _complete_butchering(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var pig := {}
	for p in living_animals("pig"):
		if str(p["id"]) == str(task.get("animal", "")):
			pig = p
	if pig.is_empty():
		return
	var meat := float(pig.get("weight_kg", 0)) * float(species_rules("pig").get("carcass_share", 0.6))
	var kept := add_food("fresh_meat", meat)
	pig["alive"] = false
	pig["died"] = {"year": clock.year, "month": clock.month, "day": clock.day, "cause": "butchered"}
	pig["history"].append({"date": clock.date_text(), "event": "Butchered: %s of pork" % tok("kg", meat)})
	var text := "%s butchered %s: %s of pork" % [Household.first_name(m), pig["name"], tok("kg", meat)]
	if kept < meat - 0.5:
		# What won't fit goes to the neighbours, as fresh pork did at butchering time (step 45).
		var shared: Dictionary = Exchange.share_meat(self, meat - kept)
		if float(shared.get("kg", 0.0)) > 0.0:
			text += " (%s shared with %s" % [tok("kg", float(shared["kg"])), str(shared["to"])]
			text += ")" if meat - kept - float(shared["kg"]) < 0.5 else "; no room for %s)" % tok("kg", meat - kept - float(shared["kg"]))
		else:
			text += " (no room to store %s)" % tok("kg", meat - kept)
	log_event(text + ".")


func _complete_salting(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var s_rules: Dictionary = animal_rules.get("salting", {})
	var per10 := float(s_rules.get("salt_kg_per_10kg_meat", 1.0))
	var kg := minf(float(s_rules.get("kg_per_task", 40)), float(food_lots.get("fresh_meat", 0.0)))
	kg = minf(kg, float(stock.get("salt", 0.0)) / per10 * 10.0)
	if kg <= 0.0:
		return
	food_lots["fresh_meat"] = float(food_lots.get("fresh_meat", 0.0)) - kg
	food_lots["salt_pork"] = float(food_lots.get("salt_pork", 0.0)) + kg
	stock["salt"] = float(stock["salt"]) - kg / 10.0 * per10
	_recount_food()
	log_event("%s salted %s of meat into the barrel." % [Household.first_name(m), tok("kg", kg)])


## The finished smokehouse, if the household has one.
func smokehouse() -> Dictionary:
	for b in buildings:
		if str(b.get("type", "")) == "smokehouse" and str(b.get("status", "")) == "complete":
			return b
	return {}


func _complete_smoking(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var kg := smoke_meat(float(animal_rules.get("smoking", {}).get("kg_per_task", 40)) * (0.75 + 0.5 * Household.skill(m, "smoke_meat")))
	if kg > 0.0:
		log_event("%s smoked %s of meat in the smokehouse." % [Household.first_name(m), tok("kg", kg)])


## Smokes up to max_kg of fresh meat: burns firewood, and the meat dries to
## smoked_meat (it loses weight). Returns the fresh meat used.
func smoke_meat(max_kg: float) -> float:
	var r: Dictionary = animal_rules.get("smoking", {})
	var wood_per := float(r.get("firewood_kg_per_kg_meat", 0.8))
	var kg := minf(max_kg, float(food_lots.get("fresh_meat", 0.0)))
	kg = minf(kg, float(stock.get("firewood", 0.0)) / maxf(wood_per, 0.01))
	if kg <= 0.0:
		return 0.0
	food_lots["fresh_meat"] = float(food_lots.get("fresh_meat", 0.0)) - kg
	food_lots["smoked_meat"] = float(food_lots.get("smoked_meat", 0.0)) + kg * float(r.get("yield", 0.8))
	stock["firewood"] = float(stock["firewood"]) - kg * wood_per
	_recount_food()
	return kg


func _complete_hunt(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	Finding.by_the_way(self, "hunt", Household.first_name(m), Exchange.HALES, Vector2.ZERO, m)  # a hunter ranges beyond the valley (step 62)
	var h: Dictionary = animal_rules.get("hunting", {})
	var chance := float(h.get("chance_by_season", {}).get(clock.season(), 0.3)) * (0.75 + 0.5 * Household.skill(m, "hunt")) * Scenarios.hunt_factor(self)
	if rng.randf() < chance:
		var meat := float(h.get("deer_meat_kg", 25))
		var kept := add_food("fresh_meat", meat)
		var text := "%s shot a deer: %s of venison" % [Household.first_name(m), tok("kg", meat)]
		if kept < meat - 0.5:
			var shared: Dictionary = Exchange.share_meat(self, meat - kept, "venison")
			text += (" (%s shared with %s)" % [tok("kg", float(shared["kg"])), str(shared["to"])]) if float(shared.get("kg", 0.0)) > 0.0 \
				else " (no room to store %s)" % tok("kg", meat - kept)
		log_event(text + ".")
	else:
		log_event("%s came back from hunting empty-handed." % Household.first_name(m))


## Once a day: feeding, health, growth, births, foxes, cheese and hay.
func _animals_day() -> void:
	_decide_feeding()
	# At grass, the cows eat down the grass nearest the house first (step 49).
	if not is_housed("cow") and not living_animals("cow").is_empty():
		var want := animal_hay_need(true)
		if Pasture.ours_up(self):
			# Up with the valley's herd on the summer pasture (step 53): the grass by the house is left for hay.
			grazing = {"want": want, "found": snappedf(want * Pasture.share_today(self), 0.1), "up": true}
		else:
			var found := Grass.graze(self, household.id, hay_home(), want)
			grazing = {"want": want, "found": found}
	else:
		grazing = {}
	var temp := float(weather.get("temp_c", 10.0)) if weather_enabled else 10.0
	var tended := tended_on == Clock.format_date(clock.year, clock.month, clock.day) or _was_yesterday(tended_on)
	for a in living_animals():
		var sp := str(a["species"])
		var r := species_rules(sp)
		var housed := is_housed(sp)
		var loss := 0.0
		match sp:
			"cow":
				if housed and shortages.get("hay", false):
					loss += float(r.get("hungry_health_loss", 3.0))
				if housed and (animals_thirsty or shortages.get("water", false)):
					loss += float(r.get("thirsty_health_loss", 4.0))
				if not has_shelter("cow") and temp < float(r.get("cold_below_c", -12.0)):
					loss += float(r.get("cold_health_loss", 1.5))
				var mf := float(a.get("milk_factor", 1.0))
				if tended:
					mf = minf(mf + float(r.get("milk_recovery_per_day", 0.05)), 1.0)
				else:
					mf = maxf(mf - float(r.get("missed_milking_drop", 0.15)), 0.2)
				a["milk_factor"] = mf
				if a.has("calved") and cow_lactation(a) <= 0.0 and not bool(a.get("dry_logged", false)):
					a["dry_logged"] = true
					a["history"].append({"date": clock.date_text(), "event": "Gone dry"})
					if a.has("in_calf"):
						log_event("%s has gone dry, as a cow in calf does. She'll give milk again when she calves." % a.get("name", "The cow"))
					else:
						log_event("%s has gone dry. With no bull to put her in calf, there'll be no milk until she calves again." % a.get("name", "The cow"))
			"pig":
				var w := float(a.get("weight_kg", 30))
				if housed and pigs_out:
					w -= float(r.get("turned_out_loss_kg_per_day", 0.3))  # rooting under the snow for what they can find
				elif housed:
					if shortages.get("food", false):
						loss += float(r.get("hungry_health_loss", 3.0))
						w -= 0.3
					else:
						w += float(r.get("growth_kg_per_day_housed", 0.25))
				else:
					w += float(r.get("growth_kg_per_day_foraging", 0.45))
				var cap := pig_cap(a)
				var old := float(a.get("weight_kg", 30))
				if w > old and w > cap:
					w = maxf(old, cap)  # full grown: no more gain
				if old > cap:
					w = maxf(cap, old - 0.3)  # over the cap (owner set Rose's at 350 lb): she slims to it
				# To a hundredth: a tenth put every day's 0.35 kg on a rounding midpoint, to fall either way.
				a["weight_kg"] = snappedf(maxf(w, 1.0), 0.01)
				var fr: Dictionary = r.get("farrow", {})
				if str(a.get("role", "")) == "breeding" and str(a.get("sex", "")) == "female" and bool(a.get("in_pig", false)) \
						and clock.month == int(fr.get("month", 4)) and clock.day == int(fr.get("day", 20)):
					a["in_pig"] = false
					_farrow(a, fr)
				var br: Dictionary = r.get("breeding", {})
				if str(a.get("role", "")) == "breeding" and str(a.get("sex", "")) == "female" and not bool(a.get("in_pig", false)) \
						and clock.month == int(br.get("month", 12)) and clock.day == int(br.get("day", 27)):
					_breed_sow(a, br)
				# Young males kept for meat are castrated (barrows grow calmer and the meat isn't tainted),
				# once the household has said which, if any, to keep whole (owner: a choice on each young boar).
				if str(a.get("sex", "")) == "male" and not bool(a.get("castrated", false)) and str(a.get("role", "")) != "breeding" and not bool(a.get("keep_whole", false)) \
						and animal_age_days(a) >= float(r.get("castrate_at_days", 42)) and Exchange.young_boars_decided(self, a):
					a["castrated"] = true
					a["history"].append({"date": clock.date_text(), "event": "Castrated (kept for meat)"})
			"chickens":
				if housed and shortages.get("food", false):
					loss += 2.0
				if not has_shelter("chickens") and int(a.get("hens", 0)) > 0 \
						and rng.randf() < float(r.get("fox_chance_per_night_without_coop", 0.02)):
					a["hens"] = int(a["hens"]) - 1
					log_event("A fox took one of the hens in the night.")
					a["history"].append({"date": clock.date_text(), "event": "A fox took a hen"})
				var hatch: Dictionary = r.get("hatch", {})
				if clock.month == int(hatch.get("month", 5)) and clock.day == int(hatch.get("day", 15)) \
						and int(a.get("roosters", 0)) > 0 and int(a.get("hens", 0)) > 0:
					a["chicks"] = int(a.get("chicks", 0)) + int(hatch.get("chicks", 5))
					a["chicks_hatched"] = clock.total_hours
					log_event("%d chicks have hatched." % int(hatch.get("chicks", 5)))
				if int(a.get("chicks", 0)) > 0 and days_since(int(a.get("chicks_hatched", clock.total_hours))) >= float(r.get("chicks_grow_up_days", 120)):
					_chicks_grow_up(a, r)
		var health := float(a.get("health", 100.0))
		if loss > 0.0:
			health -= loss
		else:
			health = minf(health + float(r.get("recover_per_day", 2.0)), 100.0)
		a["health"] = health
		if health <= 0.0:
			a["alive"] = false
			a["health"] = 0.0
			a["died"] = {"year": clock.year, "month": clock.month, "day": clock.day, "cause": "neglect"}
			a["history"].append({"date": clock.date_text(), "event": "Died"})
			var aname := str(a.get("name", "An animal"))
			log_event("%s %s died." % [aname, "have" if sp == "chickens" else "has"])  # "The hens have died."
	# Surplus milk is made into cheese.
	var ch: Dictionary = animal_rules.get("cheese", {})
	var milk := float(food_lots.get("milk", 0.0))
	var keep := float(ch.get("keep_fresh_milk_kg", 2.0))
	if milk > keep:
		food_lots["milk"] = keep
		food_lots["cheese"] = float(food_lots.get("cheese", 0.0)) + (milk - keep) * float(ch.get("cheese_yield", 0.5))
		_recount_food()
	# Hay keeps far better under a roof.
	var hr: Dictionary = animal_rules.get("hay", {})
	var hs := hay_split()
	stock["hay"] = float(stock.get("hay", 0.0)) - float(hs["roof"]) * float(hr.get("spoil_per_day_in_barn", 0.00014)) \
		- (float(hs["stack"]) + float(hs["ricks_plain"])) * float(hr.get("spoil_per_day_outside", 0.0008)) \
		- float(hs["ricks_thatched"]) * float(hr.get("spoil_per_day_thatched", 0.0003))


func _was_yesterday(date_text: String) -> bool:
	# Tending happens after dawn, so at midnight "today's" tending is the day just ended.
	return date_text != "" and date_text != clock.date_text()


## Days since the animal was born (0 if unknown).
func animal_age_days(a: Dictionary) -> float:
	var born: Dictionary = a.get("born", {})
	if born.is_empty():
		return 9999.0
	return float(_days_between(int(born["year"]), int(born["month"]), int(born["day"]), clock.year, clock.month, clock.day))


static func _days_between(y1: int, m1: int, d1: int, y2: int, m2: int, d2: int) -> int:
	return _day_number(y2, m2, d2) - _day_number(y1, m1, d1)


## Days since a fixed epoch (proleptic Gregorian), for date arithmetic.
static func _day_number(y: int, m: int, d: int) -> int:
	var a := int((14 - m) / 12)
	var yy := y + 4800 - a
	var mm := m + 12 * a - 3
	return d + int((153 * mm + 2) / 5) + 365 * yy + int(yy / 4) - int(yy / 100) + int(yy / 400) - 32045


## How heavy a pig grows: a breeding sow to the sow cap (350 lb), a boar to the
## breeding cap, the rest to the fattening cap.
func pig_cap(a: Dictionary) -> float:
	var mx: Dictionary = species_rules("pig").get("max_kg", {})
	if str(a.get("role", "")) == "breeding":
		if str(a.get("sex", "")) == "female" and mx.has("sow"):
			return float(mx["sow"])
		return float(mx.get("breeding", 170.0))
	return float(mx.get("other", 150.0))


## An intact male pig old enough to breed.
func boar() -> Dictionary:
	var min_age := float(species_rules("pig").get("breeding", {}).get("boar_min_age_days", 240))
	for p in living_animals("pig"):
		if str(p.get("sex", "")) == "male" and not bool(p.get("castrated", false)) and animal_age_days(p) >= min_age:
			return p
	# No boar of their own: a neighbour on decent terms lends theirs.
	for n in neighbors:
		if Exchange.regard(n) < 0.0:
			continue
		for p in n.get("animals", []):
			if str(p.get("species", "")) == "pig" and bool(p.get("alive", true)) and str(p.get("sex", "")) == "male" \
					and not bool(p.get("castrated", false)) and animal_age_days(p) >= min_age:
				return p
	return {}


func _breed_sow(sow: Dictionary, _br: Dictionary) -> void:
	var b := boar()
	if b.is_empty():
		sow["history"].append({"date": clock.date_text(), "event": "Not bred: no boar"})
		log_event("%s wasn't bred this winter: there's no boar, so there'll be no litter in the spring." % sow.get("name", "The sow"))
		return
	sow["in_pig"] = true
	sow["history"].append({"date": clock.date_text(), "event": "Bred to %s" % b.get("name", "the boar")})
	log_event("%s has been put to %s. Piglets due in April." % [sow.get("name", "The sow"), b.get("name", "the boar")])


## How far into her milk the cow is: 1 for the first months after calving, tapering to 0 (dry).
func cow_lactation(cow: Dictionary) -> float:
	var calved: Dictionary = cow.get("calved", {})
	if calved.is_empty():
		return 0.0  # a heifer: no milk until her first calf
	var lr: Dictionary = species_rules("cow").get("lactation", {})
	var days := float(_days_between(int(calved["year"]), int(calved["month"]), int(calved["day"]), clock.year, clock.month, clock.day))
	var full := float(lr.get("full_days", 200))
	var dry := float(lr.get("dry_days", 330))
	if days <= full:
		return 1.0
	return clampf(1.0 - (days - full) / maxf(dry - full, 1.0), 0.0, 1.0)


## A name for a new animal: one from the list never used in the valley; then one whose last bearer is dead (a
## butchered pig's name comes round again, as on a farm); then "Piglet 2", "Piglet 3" (the owner, 2 Dec: "the Hales
## have two piglets named Piglet": the twelve names ran out in the third spring).
func unique_animal_name(names: Array, fallback: String) -> String:
	var ever: Array = []
	var living: Array = []
	var all_animals: Array = household.animals.duplicate()
	for nb in neighbors:
		all_animals.append_array(nb.get("animals", []))
	for a in all_animals:
		ever.append(str(a.get("name", "")))
		if bool(a.get("alive", true)):
			living.append(str(a.get("name", "")))
	for cand in names:
		if not ever.has(str(cand)):
			return str(cand)
	for cand in names:
		if not living.has(str(cand)):
			return str(cand)
	var k := 2
	while living.has("%s %d" % [fallback, k]):
		k += 1
	return "%s %d" % [fallback, k]


func _farrow(sow: Dictionary, fr: Dictionary) -> void:
	var names: Array = species_rules("pig").get("names", [])
	var n := int(fr.get("litter", 5))
	var next_id := household.animals.size() + 1
	for i in n:
		var name := unique_animal_name(names, "Piglet")
		var rec := {"id": "animal_%06d" % (next_id + i), "species": "pig", "name": name,
			"sex": "male" if i % 2 == 0 else "female", "born": {"year": clock.year, "month": clock.month, "day": clock.day},
			"role": "fattening", "weight_kg": float(fr.get("piglet_kg", 2.0)), "castrated": false}
		ensure_animal_defaults(rec)
		rec["history"].append({"date": clock.date_text(), "event": "Born to %s" % sow.get("name", "the sow")})
		household.animals.append(rec)
	Exchange.on_farrow(self, household.animals.slice(household.animals.size() - n))
	sow["history"].append({"date": clock.date_text(), "event": "Farrowed %d piglets" % n})
	log_event("%s has farrowed: %d piglets." % [sow.get("name", "The sow"), n])
	world_changed.emit()


func _chicks_grow_up(f: Dictionary, r: Dictionary) -> void:
	var chicks := int(f.get("chicks", 0))
	var cockerels := roundi(chicks * float(r.get("cockerel_share", 0.5)))
	var pullets := chicks - cockerels
	var hens := mini(int(f.get("hens", 0)) + pullets, int(r.get("max_hens", 12)))
	var extra := int(f.get("hens", 0)) + pullets - hens
	f["hens"] = hens
	f["chicks"] = 0
	var for_pot := cockerels + extra
	if for_pot > 0:
		add_food("fresh_meat", for_pot * float(r.get("bird_carcass_food_kg", 1.0)))
		log_event("The young cockerels have gone to the pot (%d birds)." % for_pot)
	f["history"].append({"date": clock.date_text(), "event": "%d pullets joined the hens" % pullets})


## Keep a pig for breeding or fatten it for the winter.
func set_animal_role(animal_id: String, role: String) -> void:
	for a in household.animals:
		if str(a["id"]) == animal_id:
			if role == "breeding" and bool(a.get("castrated", false)):
				return  # a barrow can't be a boar
			a["role"] = role
	changed.emit()


func animal_summary(a: Dictionary) -> String:
	var sp := str(a["species"])
	match sp:
		"cow":
			var state := "out at pasture" if not is_housed("cow") else ("in the barn" if has_shelter("cow") else "kept by the house")
			if state == "out at pasture" and Pasture.ours_up(self):
				state = Pasture.where_now(self)  # with the valley's herd (step 53), on the high ground or the aftermath
			var milk_txt := "dry" if cow_lactation(a) <= 0.0 else "milk %d%%" % roundi(100.0 * float(a.get("milk_factor", 1.0)) * cow_lactation(a))
			if not a.has("calved") and str(a.get("sex", "female")) == "female":
				milk_txt = "a heifer: no milk until her first calf"
			if str(a.get("role", "")) == "calf":
				return "%s, %s calf, %s · %s" % [a["name"], "heifer" if str(a.get("sex", "")) == "female" else "bull", animal_age_text(a), state]
			var ic: Dictionary = a.get("in_calf", {})
			if not ic.is_empty() and bool(ic.get("noted", false)):
				var due: Array = Exchange.ymd_of(int(ic["due_no"]))
				milk_txt += " · in calf, due %s" % Clock.format_date(due[0], due[1], due[2])
			return "%s, cow, %s · %s · %s" % [a["name"], animal_age_text(a), state, milk_txt]
		"pig":
			var role := ("boar" if str(a.get("sex", "")) == "male" else "sow") if str(a.get("role", "")) == "breeding" \
				else ("kept" if str(a.get("role", "")) == "keep" else "fattening")
			if str(a.get("role", "")) == "breeding" and bool(a.get("in_pig", false)):
				role += ", in pig"
			return "%s, pig (%s), %s" % [a["name"], role, tok("kg", float(a.get("weight_kg", 0)))]
		"chickens":
			var t := "%d hens, %d rooster%s" % [int(a.get("hens", 0)), int(a.get("roosters", 0)), "" if int(a.get("roosters", 0)) == 1 else "s"]
			if int(a.get("chicks", 0)) > 0:
				t += ", %d chicks" % int(a["chicks"])
			var eggs := int(a.get("eggs_today", 0))
			return t + " · %d egg%s today" % [eggs, "" if eggs == 1 else "s"]
	return str(a.get("name", "?"))


# --- Water quality and waste -----------------------------------------------------
# Waste (people, and animals when they're kept in) seeps toward the creek: a
# privy concentrates it in one pit; without one it's scattered round the house
# and rain washes it in. What reaches the creek fades with distance from the
# water, flows downstream only (+z), fades downstream, and is diluted by the
# flow — so a dry summer concentrates it. The household's stored water is a mix
# of what was fetched (and clean rain). Fouled water brings the flux.

func water_level_label(conc: float) -> String:
	var lv: Dictionary = water_rules.get("levels", {})
	if conc < float(lv.get("clean_below", 0.03)):
		return "clean"
	if conc < float(lv.get("fouled_from", 0.12)):
		return "slightly fouled"
	return "fouled"


func _building_of_type(type_id: String) -> Dictionary:
	for b in buildings:
		if str(b.get("type", "")) == type_id and str(b.get("status", "complete")) == "complete":
			return b
	return {}


func privy() -> Dictionary:
	return _building_of_type("privy")


func well() -> Dictionary:
	return _building_of_type("well")


func _ground_frozen() -> bool:
	if not weather_enabled:
		return clock.season() == "winter"
	return float(weather.get("temp_c", 5.0)) < 0.0 or float(weather.get("snow_cm", 0.0)) > 5.0


func _wet_today() -> bool:
	return weather_enabled and float(weather.get("precip_mm", 0.0)) > 0.0


## Every source of waste: where it is, how much a day, and how it travels.
func pollution_sources() -> Array:
	var out: Array = []
	var wash: Dictionary = (water_rules.get("wash", {}) as Dictionary).duplicate()
	var wet := _wet_today()
	if _ground_frozen():
		# Frozen, snow-covered ground: little washes in until the thaw.
		wash["surface_dry"] = float(wash.get("surface_frozen", 0.1))
		wash["surface_wet"] = float(wash.get("surface_frozen", 0.1))
		wash["privy_dry"] = float(wash.get("privy_frozen", 0.5))
		wash["privy_wet"] = float(wash.get("privy_frozen", 0.5))
	var people := float(household.living().size()) * float(water_rules.get("waste_load_per_person_per_day", 1.0)) if household else 0.0
	var home := WorldData.vec3(find_building(household.home).get("position", {})) if household else Vector3.ZERO
	var p := privy()
	if people > 0.0:
		if p.is_empty():
			out.append({"kind": "people", "name": "the family (no privy)", "pos": home, "load": people,
				"seep": float(water_rules.get("surface_seep_length_m", 18.0)),
				"wash": float(wash.get("surface_wet" if wet else "surface_dry", 1.0))})
		else:
			out.append({"kind": "privy", "name": "the privy", "pos": WorldData.vec3(p["position"]), "load": people,
				"seep": float(water_rules.get("privy_seep_length_m", 10.0)),
				"wash": float(wash.get("privy_wet" if wet else "privy_dry", 1.0))})
	var al: Dictionary = water_rules.get("animal_load_per_day", {})
	var barn := _building_of_type("barn")
	var pen := WorldData.vec3(barn["position"]) if not barn.is_empty() else home
	var penned := 0.0
	for a in living_animals():
		var sp := str(a["species"])
		var load := float(al.get(sp, 0.0))
		if sp == "chickens":
			load *= maxf(float(int(a.get("hens", 0)) + int(a.get("roosters", 0))) / 7.0, 0.0)
			out.append({"kind": "animals", "name": "the hens", "pos": home, "load": load,
				"seep": float(water_rules.get("surface_seep_length_m", 18.0)),
				"wash": float(wash.get("surface_wet" if wet else "surface_dry", 1.0))})
			continue
		if is_housed(sp):
			penned += load
		elif sp == "cow":
			# A cow at pasture wades in to drink.
			var cz := home.z
			out.append({"kind": "animals", "name": "the cow at pasture", "pos": Vector3(terrain.creek_x(cz) if terrain else home.x, 0, cz),
				"load": load * float(water_rules.get("grazing_cow_share_into_creek", 0.25)), "seep": 1000.0, "wash": 1.0})
	if penned > 0.0:
		out.append({"kind": "animals", "name": "the animals in the barn" if not barn.is_empty() else "the animals kept by the house",
			"pos": pen, "load": penned, "seep": float(water_rules.get("surface_seep_length_m", 18.0)),
			"wash": float(wash.get("surface_wet" if wet else "surface_dry", 1.0))})
	out.append_array(Settlers.pollution_sources(self, wash, wet))
	for pulse in water_pulses:
		out.append({"kind": "pulse", "name": str(pulse.get("name", "a flood")), "pos": Vector3(float(pulse["x"]), 0, float(pulse["z"])),
			"load": float(pulse["load"]), "seep": 1000.0, "wash": 1.0})
	return out


## How much of a source's waste reaches the creek each day, and where.
func _entering_creek(src: Dictionary) -> float:
	if terrain == null:
		return 0.0
	var pos: Vector3 = src["pos"]
	var d := maxf(terrain.distance_to_creek(pos.x, pos.z) - terrain.channel_half_width, 0.0)
	return float(src["load"]) * exp(-d / float(src["seep"])) * float(src["wash"])


## Share of a source's waste that reaches the creek (for cards and previews).
func seep_share(pos: Vector3, seep_m: float) -> float:
	if terrain == null:
		return 0.0
	var d := maxf(terrain.distance_to_creek(pos.x, pos.z) - terrain.channel_half_width, 0.0)
	return exp(-d / seep_m)


## How fouled the creek is at a point along it (sources upstream only).
func creek_conc(z: float, sources: Array = []) -> float:
	if sources.is_empty():
		sources = pollution_sources()
	var fade := float(water_rules.get("downstream_fade_m", 250.0))
	var total := 0.0
	for src in sources:
		var sz: float = (src["pos"] as Vector3).z
		if sz > z + 1.0:
			continue  # downstream of here
		total += _entering_creek(src) * exp(-maxf(z - sz, 0.0) / fade)
	var q := maxf(float(creek.get("flow", 0.36)), 0.02)
	return total / (q * float(water_rules.get("dilution_per_m3s", 86.4)))


## How fouled a well is: waste seeping through the ground nearby.
func well_conc(w: Dictionary = {}) -> float:
	if w.is_empty():
		w = well()
	if w.is_empty():
		return 0.0
	return well_conc_at(WorldData.vec3(w["position"]))


func well_conc_at(wp: Vector3) -> float:
	var wr: Dictionary = water_rules.get("well", {})
	var total := 0.0
	for src in pollution_sources():
		if str(src["kind"]) == "pulse" or str(src.get("name", "")) == "the cow at pasture":
			continue
		var d := Vector2(wp.x - (src["pos"] as Vector3).x, wp.z - (src["pos"] as Vector3).z).length()
		total += float(src["load"]) * exp(-d / float(wr.get("seep_length_m", 6.0)))
	return total / float(wr.get("volume", 3.0))


## How fouled the water fetched at a site is (the well, or the creek there).
func source_conc_at(site: Dictionary) -> float:
	if site.is_empty():
		return 0.0
	if bool(site.get("well", false)):
		return well_conc()
	return creek_conc(float(site.get("z", 0.0)))


## Where to fetch water: the well if there is one and its water is clean (or no
## worse than the creek); otherwise the usual spot on the bank — unless it's
## fouled and a cleaner spot (upstream) is among the usual places, then that one.
## Only the household's own planning (apply = true) moves the usual spot; looking
## (the panel) never changes anything.
func water_source(apply := false) -> Dictionary:
	var list: Array = sites.get("water", [])
	var sources := pollution_sources()
	var best := {}
	var best_c := INF
	for site in list:
		var c := creek_conc(float(site["z"]), sources)
		if c < best_c - 0.002:
			best_c = c
			best = site
	var w := well()
	if not w.is_empty():
		var wc := well_conc(w)
		if best.is_empty() or water_level_label(wc) == "clean" or wc <= best_c + 0.01:
			var wp := WorldData.vec3(w["position"])
			return {"x": wp.x + 1.2, "z": wp.z, "well": true}
	var habit: Dictionary = habit_sites.get("water", {})
	if habit.is_empty() or best.is_empty():
		return {}
	var hc := creek_conc(float(habit["z"]), sources)
	if water_level_label(hc) == "fouled" and best_c < hc * 0.7:
		if not apply:
			return (best as Dictionary).duplicate()
		if not bool(habit.get("moved_for_quality", false)):
			log_event("The water at the usual spot tastes off. The %s now fetch it further upstream." % household.plural())
		habit_sites["water"] = (best as Dictionary).duplicate()
		habit_sites["water"]["moved_for_quality"] = true
		return (best as Dictionary).duplicate()
	return {}


## Fetched or caught water mixes into what's in the barrel.
func _mix_water(litres: float, conc: float) -> void:
	var have := float(stock.get("water", 0.0))
	if have + litres <= 0.0:
		return
	water_conc = (water_conc * have + conc * litres) / (have + litres)


## Once a day: who falls ill from the water, who recovers, floods and the privy.
func _water_day() -> void:
	# Pulses (a flooded privy) wear off.
	water_pulses = water_pulses.filter(func(p): return int(p.get("until", 0)) > clock.total_hours)
	var pr := privy()
	if not pr.is_empty() and bool(creek.get("flooding", false)) and int(pr.get("flood_washed_event", -1)) != int(flood_event_id()):
		var pp := WorldData.vec3(pr["position"])
		if terrain and terrain.height(pp.x, pp.z) < water_level(pp.z):
			pr["flood_washed_event"] = int(flood_event_id())
			var pf: Dictionary = water_rules.get("privy_flood", {})
			water_pulses.append({"name": "the flooded privy", "x": terrain.creek_x(pp.z), "z": pp.z,
				"load": float(pf.get("load", 20.0)), "until": clock.total_hours + 24 * int(pf.get("days", 3))})
			(pr["history"] as Array).append({"date": clock.date_text(), "event": "Flooded: the pit washed into the creek"})
			log_event("The flood has washed out the privy pit. The creek below it is foul for a few days.")
	var ill: Dictionary = water_rules.get("illness", {})
	for m in household.living():
		if m.has("illness"):
			var left := int(m["illness"].get("days_left", 1)) - 1
			if left > 0:
				m["illness"]["days_left"] = left
			elif Sickness.ill_with(m) != "":
				Sickness.over(self, m)  # a sickness taken from somebody: over it, and safe from it for good (step 60)
			else:
				m.erase("illness")
				log_event("%s is over the flux." % Household.first_name(m))
				Household.add_history(m, clock.date_text(), "Recovered from the flux")
			continue
		var excess := water_conc - float(ill.get("safe_below", 0.03))
		if excess <= 0.0:
			continue
		var chance := float(ill.get("chance_per_day_per_unit", 0.05)) * excess * vulnerability(m)
		if rng.randf() < chance:
			var days := rng.randi_range(int(ill.get("days_min", 4)), int(ill.get("days_max", 9)))
			m["illness"] = {"name": str(ill.get("name", "the flux")), "days_left": days, "since": clock.date_text()}
			m["last_harm"] = "flux"
			log_event("%s has the flux (bad water, %s)." % [Household.first_name(m), water_level_label(water_conc)])
			Household.add_history(m, clock.date_text(), "Fell ill with the flux")


## A hint while placing a privy or a well.
func water_placement_note(type_id: String, x: float, z: float) -> String:
	if terrain == null:
		return ""
	var d := maxf(terrain.distance_to_creek(x, z) - terrain.channel_half_width, 0.0)
	if type_id == "privy":
		var share := exp(-d / float(water_rules.get("privy_seep_length_m", 10.0)))
		var note := "%s from the creek: about %d%% seeps in" % [tok("m", d), roundi(share * 100.0)]
		var spot: Dictionary = habit_sites.get("water", {})
		if not spot.is_empty() and z < float(spot["z"]) - 1.0 and share > 0.05:
			note += ", upstream of where you fetch water"
		var w := well()
		if not w.is_empty():
			var wp := WorldData.vec3(w["position"])
			var wd := Vector2(wp.x - x, wp.z - z).length()
			note += "  ·  %s from the well%s" % [tok("m", wd), " (too close)" if wd < 20.0 else ""]
		return note
	# A well: how clean the water here would be, and the biggest nearby source.
	var label := water_level_label(well_conc_at(Vector3(x, 0, z)))
	var worst := 0.0
	var what := ""
	var dist := 0.0
	var seep := float(water_rules.get("well", {}).get("seep_length_m", 6.0))
	for src in pollution_sources():
		if str(src["kind"]) == "pulse" or str(src.get("name", "")) == "the cow at pasture":
			continue
		var sd := Vector2((src["pos"] as Vector3).x - x, (src["pos"] as Vector3).z - z).length()
		var reach := float(src["load"]) * exp(-sd / seep)
		if reach > worst:
			worst = reach
			what = str(src["name"])
			dist = sd
	if what == "":
		return "Water here would be clean"
	return "Water here would be %s (nearest waste: %s, %s away)" % [label, what, tok("m", dist)]


## What the panel says about water.
func water_report() -> Dictionary:
	var sources := pollution_sources()
	var src := water_source()
	var at := src if not src.is_empty() else (habit_sites.get("water", {}) as Dictionary)
	var spot_conc := source_conc_at(at) if not at.is_empty() else 0.0
	var c := my_claim()
	var leaving := 0.0
	if not c.is_empty() and terrain:
		# Where the creek leaves the claim (its furthest-downstream point inside it).
		var z := float(c["z"]) + float(c["depth"]) / 2.0 + float(c["width"]) / 2.0
		while z > float(c["z"]) - 300.0 and not in_claim(c, terrain.creek_x(z), z):
			z -= 2.0
		leaving = creek_conc(z + 2.0, sources)
	return {"drinking": water_conc, "source": "the well" if bool(at.get("well", false)) else "the creek", "spot": spot_conc,
		"leaving": leaving, "flow": float(creek.get("flow", 0.0)), "sources": sources}


# --- Land claims ----------------------------------------------------------------
# A claim is a rectangle (centre, width, depth, rotation) in region coordinates,
# the same shape as a building footprint. Status: "claimed" (stepped out, not yet
# marked on the ground) → "marked" (bounds walked, trees blazed, corners set).
# Registering a deed needs a land office, which comes later.

func acres(m2: float) -> float:
	return m2 / float(land_rules.get("acre_m2", 4046.86))


func claim_of(household_id: String) -> Dictionary:
	for c in claims:
		if str(c.get("holder", "")) == household_id:
			return c
	return {}


func my_claim() -> Dictionary:
	return claim_of(household.id) if household else {}


func claim_area_m2(c: Dictionary) -> float:
	return float(c.get("width", 0)) * float(c.get("depth", 0))


## The four corners, in order around the edge.
static func claim_corners(c: Dictionary) -> Array:
	var center := Vector3(float(c["x"]), 0.0, float(c["z"]))
	var basis := Basis(Vector3.UP, deg_to_rad(float(c.get("rotation_y_degrees", 0.0))))
	var hw := float(c["width"]) / 2.0
	var hd := float(c["depth"]) / 2.0
	var pts: Array = []
	for local in [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(hw, 0, hd), Vector3(-hw, 0, hd)]:
		pts.append(center + basis * local)
	return pts


## Area of a claim on one side of the creek (side +1: east of the creek, -1: west),
## sampled on a 4 m grid.
func claim_side_area_m2(c: Dictionary, side: int) -> float:
	if c.is_empty():
		return 0.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in claim_corners(c):
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var step := 4.0
	var n := 0
	var z := lo.y + step / 2.0
	while z < hi.y:
		var cx: float = terrain.creek_x(z)
		var x := lo.x + step / 2.0
		while x < hi.x:
			if signf(x - cx) == float(side) and in_claim(c, x, z):
				n += 1
			x += step
		z += step
	return n * step * step


## Which side of the creek the Hales live on (+1 east, -1 west).
func home_side() -> int:
	var h := WorldData.vec3(find_building(household.home).get("position", {})) if household else Vector3.ZERO
	return 1 if h.x >= terrain.creek_x(h.z) else -1


## The founding household (the Hales). The valley's lines were drawn from their place and stay drawn from it, whoever
## the household is now: the trail behind their lot, their side of the creek for new claims, a newcomer's lot no bigger
## than theirs (step 52: after the Pratts or Jonas Reed carry on, these moved with the household, and a saved and loaded
## game refitted the families' claims to Reed's little lot).
func founders_id() -> String:
	if not founding.is_empty():
		return str(founding[0].get("household", ""))
	return household.id if household else ""


func founders_claim() -> Dictionary:
	return claim_of(founders_id())


func founders_home() -> Dictionary:
	var fid := founders_id()
	if household != null and fid == household.id:
		return find_building(household.home)
	for n in neighbors:
		if str(n["id"]) == fid:
			return find_any_building(str(n.get("home", "")))
	return find_building(household.home) if household else {}


func founders_side() -> int:
	var h := WorldData.vec3(founders_home().get("position", {}))
	return 1 if h.x >= terrain.creek_x(h.z) else -1


## Asked thousands of times a day (every tree and rock against every claim), so it is plain arithmetic:
## the point turned back by the claim's rotation, then compared with half the width and depth.
static func in_claim(c: Dictionary, x: float, z: float) -> bool:
	if c.is_empty():
		return false
	var dx := x - float(c["x"])
	var dz := z - float(c["z"])
	var rot := float(c.get("rotation_y_degrees", 0.0))
	if rot == 0.0:
		return absf(dx) <= float(c["width"]) / 2.0 and absf(dz) <= float(c["depth"]) / 2.0
	var a := deg_to_rad(rot)
	var ca := cos(a)
	var sa := sin(a)
	return absf(dx * ca - dz * sa) <= float(c["width"]) / 2.0 and absf(dx * sa + dz * ca) <= float(c["depth"]) / 2.0


func claim_perimeter_m(c: Dictionary) -> float:
	return 2.0 * (float(c.get("width", 0)) + float(c.get("depth", 0)))


## Metres of creek bank inside the claim.
func claim_frontage_m(c: Dictionary) -> float:
	if terrain == null or c.is_empty():
		return 0.0
	var z0 := float(zone().get("origin", {}).get("z", 0))
	var size := float(zone().get("size_m", 256))
	var total := 0.0
	var z := z0
	while z < z0 + size:
		if in_claim(c, terrain.creek_x(z), z):
			total += 2.0
		z += 2.0
	return total


## What's on the claim: standing trees, rocks with stone, buildings.
func claim_contents(c: Dictionary) -> Dictionary:
	var trees_n := 0
	for t in trees:
		if in_claim(c, float(t["x"]), float(t["z"])) and not is_felled(int(t["i"])):
			trees_n += 1
	var rocks_n := 0
	for r in rocks:
		if in_claim(c, float(r["x"]), float(r["z"])) and rock_stone_left(int(r["i"])) > 0.0:
			rocks_n += 1
	var b_n := 0
	for b in buildings:
		var p := WorldData.vec3(b.get("position", {}))
		if in_claim(c, p.x, p.z):
			b_n += 1
	return {"trees": trees_n, "rocks": rocks_n, "buildings": b_n}


## Empty if this would be an acceptable claim for the household, otherwise why not.
func why_not_claim(c: Dictionary, holder := "") -> String:
	var a := acres(claim_area_m2(c))
	var acre := float(land_rules.get("acre_m2", 4046.86))
	if a > float(land_rules.get("max_acres", 6.0)) + 0.01:
		return "Too big: at most %s for one family's home lot." % tok("land", float(land_rules.get("max_acres", 6.0)) * acre)
	if a < float(land_rules.get("min_acres", 1.0)) - 0.01:
		return "Too small: at least %s." % tok("land", float(land_rules.get("min_acres", 1.0)) * acre)
	var o: Dictionary = zone().get("origin", {})
	var size := float(zone().get("size_m", 256))
	for p in claim_corners(c):
		if p.x < float(o.get("x", 0)) or p.z < float(o.get("z", 0)) or p.x > float(o.get("x", 0)) + size or p.z > float(o.get("z", 0)) + size:
			return "It runs off the edge of the valley."
	var who := holder if holder != "" else household.id
	if who == household.id:
		var home := WorldData.vec3(find_building(household.home).get("position", {}))
		if not in_claim(c, home.x, home.z):
			return "Your house has to be on your claim."
	for other in claims:
		if str(other.get("holder", "")) != who and claims_overlap(c, other):
			return "It overlaps another family's claim."
	if Pasture.agreed(self):
		var cc := claim_corners(c)
		for k in 49:
			var u := float(k % 7) / 6.0
			var v := float(k / 7) / 6.0
			var p: Vector3 = (cc[0] as Vector3).lerp(cc[1], u).lerp((cc[3] as Vector3).lerp(cc[2], u), v)
			if Pasture.covers(self, p.x, p.z):
				return "It runs onto the summer pasture: that's the valley's, common to the families with cattle."
	return ""


static func claims_overlap(a: Dictionary, b: Dictionary) -> bool:
	# Separating-axis test for two rotated rectangles.
	var pa := claim_corners(a)
	var pb := claim_corners(b)
	for poly in [pa, pb]:
		for i in 4:
			var e: Vector3 = poly[(i + 1) % 4] - poly[i]
			var axis := Vector2(-e.z, e.x).normalized()
			var mina := INF
			var maxa := -INF
			var minb := INF
			var maxb := -INF
			for p in pa:
				var v := axis.dot(Vector2(p.x, p.z))
				mina = minf(mina, v)
				maxa = maxf(maxa, v)
			for p in pb:
				var v2 := axis.dot(Vector2(p.x, p.z))
				minb = minf(minb, v2)
				maxb = maxf(maxb, v2)
			if maxa <= minb or maxb <= mina:
				return false
	return true


## The household (re)draws its claim. Moving the bounds means marking them again.
func set_claim(x: float, z: float, width: float, depth: float, rotation_deg: float) -> String:
	var c := {"x": snappedf(x, 0.1), "z": snappedf(z, 0.1), "width": snappedf(width, 0.5), "depth": snappedf(depth, 0.5),
		"rotation_y_degrees": snappedf(rotation_deg, 0.1)}
	var why := why_not_claim(c)
	if why != "":
		return why
	var old := my_claim()
	if old.is_empty():
		old = _new_claim_record()
		claims.append(old)
	for k in c:
		old[k] = c[k]
	var was_marked := str(old.get("status", "")) == "marked"
	old["status"] = "claimed"
	old.erase("marked")
	old.erase("corners")
	(old["history"] as Array).append({"date": clock.date_text(), "event": "Bounds redrawn: %s%s" % [tok("land", claim_area_m2(old)),
		" (to be marked again)" if was_marked else ""]})
	log_event("The %s claim is redrawn: %s." % [household.family_name, tok("land", claim_area_m2(old))])
	tasks = tasks.filter(func(t): return not (t["action"] == "mark_bounds" and str(t.get("person", "")) == ""))
	old.erase("sides_done")
	old.erase("walkers")
	world_changed.emit()
	changed.emit()
	save_soon()
	return ""


func _new_claim_record() -> Dictionary:
	return {"id": "claim_%06d" % (claims.size() + 1), "zone": active_zone, "holder": household.id,
		"holder_name": household.family_name, "status": "claimed", "since": clock.date_text(), "history": []}


## Makes sure the household has a claim: on a new world, the default home lot
## around the house; on an older save, one fitted around its buildings.
func _ensure_claims(upgrading: bool) -> void:
	if household == null or not my_claim().is_empty():
		return
	var home := WorldData.vec3(find_building(household.home).get("position", {}))
	var dc: Dictionary = land_rules.get("default_claim", {})
	var w := float(dc.get("width", 130))
	var d := float(dc.get("depth", 140))
	var cx := home.x
	var cz := home.z
	if upgrading:
		# Fit around everything the family has built, with a margin.
		var margin := float(land_rules.get("fit_margin_m", 20))
		var lo := Vector2(home.x, home.z)
		var hi := lo
		for b in buildings:
			var p := WorldData.vec3(b.get("position", {}))
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
		w = maxf(w, hi.x - lo.x + 2.0 * margin)
		d = maxf(d, hi.y - lo.y + 2.0 * margin)
		cx = (lo.x + hi.x) / 2.0
		cz = (lo.y + hi.y) / 2.0
	# Within the law's limit and the valley's edges.
	var max_m2 := float(land_rules.get("max_acres", 6.0)) * float(land_rules.get("acre_m2", 4046.86))
	if w * d > max_m2:
		var k := sqrt(max_m2 / (w * d))
		w *= k
		d *= k
	var o: Dictionary = zone().get("origin", {})
	var size := float(zone().get("size_m", 256))
	var ox := float(o.get("x", 0))
	var oz := float(o.get("z", 0))
	w = minf(w, size)
	d = minf(d, size)
	cx = clampf(cx, ox + w / 2.0, ox + size - w / 2.0)
	cz = clampf(cz, oz + d / 2.0, oz + size - d / 2.0)
	var c := _new_claim_record()
	c.merge({"x": snappedf(cx, 0.1), "z": snappedf(cz, 0.1), "width": snappedf(w, 0.5), "depth": snappedf(d, 0.5), "rotation_y_degrees": 0.0})
	if upgrading:
		c["since"] = "1 April 1824"
	(c["history"] as Array).append({"date": str(c["since"]), "event": "Home lot claimed: %s" % tok("land", claim_area_m2(c))})
	claims.append(c)
	if upgrading:
		log_event("(Save upgraded: the %s home lot is now a claim of %s around their buildings. It isn't marked on the ground yet.)" % [
			household.family_name, tok("land", claim_area_m2(c))])


func marking_hours(c: Dictionary) -> float:
	return snappedf(claim_perimeter_m(c) / 100.0 * float(land_rules.get("marking", {}).get("hours_per_100m", 1.5)), 0.5)


## Empty if the household can walk and mark its bounds now, otherwise why not.
func why_not_mark() -> String:
	var c := my_claim()
	if c.is_empty():
		return "No claim."
	if str(c.get("status", "")) == "marked":
		return "Already marked."
	if tasks.any(func(t): return t["action"] == "mark_bounds"):
		return "Already on the list."
	return ""


## The bounds are walked one side at a time (whoever is free takes a side).
func request_marking() -> bool:
	if why_not_mark() != "":
		return false
	var c := my_claim()
	var pts := claim_corners(c)
	c["sides_done"] = 0
	var per_m := float(land_rules.get("marking", {}).get("hours_per_100m", 1.5)) / 100.0
	for i in 4:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		var mid := (a + b) / 2.0
		_queue("mark_bounds", false, {"hours": maxf(snappedf(a.distance_to(b) * per_m, 0.5), 0.5), "side": i,
			"site": {"x": mid.x, "z": mid.z}})
	_assign_tasks()
	_update_activities()
	changed.emit()
	return true


func _complete_marking(task: Dictionary, m: Dictionary) -> void:
	tasks.erase(task)
	m["task"] = 0
	var c := my_claim()
	if c.is_empty():
		return
	c["sides_done"] = int(c.get("sides_done", 0)) + 1
	var walkers: Array = c.get("walkers", [])
	if not walkers.has(Household.first_name(m)):
		walkers.append(Household.first_name(m))
	c["walkers"] = walkers
	if int(c["sides_done"]) < 4:
		world_changed.emit()
		return
	# Corner stones from the heap if there's enough; otherwise oak posts.
	var need := 4.0 * float(land_rules.get("marking", {}).get("corner_stone_kg", 40))
	var corners := "posts"
	if float(stock.get("stone", 0.0)) >= need:
		stock["stone"] = float(stock["stone"]) - need
		corners = "stones"
	c["status"] = "marked"
	c["marked"] = clock.date_text()
	c["corners"] = corners
	var who := " and ".join(PackedStringArray(walkers))
	(c["history"] as Array).append({"date": clock.date_text(), "event": "Bounds walked and marked by %s: trees blazed, corner %s set" % [who, corners]})
	for p in household.living():
		if walkers.has(Household.first_name(p)):
			Household.add_history(p, clock.date_text(), "Walked and marked the bounds of the %s claim" % household.family_name)
	c.erase("walkers")
	log_event("%s walked the bounds of the claim, blazing trees and setting corner %s." % [who, corners])
	world_changed.emit()
	save_soon()


# --- Activities ------------------------------------------------------------

func _update_activities() -> void:
	var child_under := int(rules.get("child_age_under", 14))
	var meals: Array = schedule().get("meal_hours", [])
	var home_flooded := is_home_flooded()
	var flooding := bool(creek.get("flooding", false))
	var storm := weather_enabled and str(weather.get("type", "")).begins_with("heavy_")
	if home_flooded:
		if refuge.is_empty():
			refuge = _find_refuge()
			log_event("Water in the house. The %s family has gone up to high ground." % household.family_name)
	elif not refuge.is_empty():
		refuge = {}
		log_event("The water has gone down. The %s family is back in the house." % household.family_name)
	for m in household.members:
		var activity := "Tending the homestead"
		var place := "home"
		var task := task_of(m)
		if not Household.is_alive(m):
			activity = "Buried in the family plot"
			place = "grave"
		elif home_flooded:
			# Nobody stays in a flooded house.
			place = "refuge"
			if not task.is_empty() and is_work_hour(clock.hour) and not site_flooded(task):
				activity = str(actions()[task["action"]].get("doing", "Working"))
				place = "site"
			elif is_sleep_hour(clock.hour):
				activity = "Camped on high ground, out of the flood"
			elif meals.has(clock.hour) or meals.has(float(clock.hour)):
				activity = "Eating what they carried up the hill"
			else:
				activity = "Sheltering on high ground from the flood"
		elif not task.is_empty() and is_work_hour(clock.hour) and site_flooded(task):
			activity = "Waiting for the water to go down"
			place = "asleep"
		elif not task.is_empty() and is_work_hour(clock.hour):
			activity = str(actions()[task["action"]].get("doing", "Working"))
			if task["action"] == "fetch_water" and bool(task.get("site", {}).get("well", false)):
				activity = "Drawing water at the well"
			if task["action"] == "build":
				var b := find_building(str(task.get("building", "")))
				var t: Dictionary = structure_types.get(str(b.get("type", "")), {})
				activity = str(t.get("doing", "Building"))
			elif task["action"] == "make_way":
				var wy: Dictionary = Ways.find(self, str(task.get("way", "")))
				activity = str(Ways.kind(str(wy.get("kind", ""))).get("doing", "Cutting a path"))
			elif task["action"] == "look_country":
				activity = "Gone %s for the day, to look over the country" % str((Finding.ways(self).get(str(task.get("way", "")), {}) as Dictionary).get("label", "out"))
			elif task["action"] == "make_hay" and task.get("site", {}).has("meadows"):
				activity = "Mowing in the meadows below"  # (step 63)
			elif task["action"] == "help_neighbor" and str(task.get("purpose", "")) == "volunteer":
				var nb: Dictionary = Settlers.find(self, str(task.get("for", "")))
				var hb: Dictionary = find_any_building(str(task.get("help_building", "")))
				activity = "Lending the %s a hand with their %s" % [Settlers.plural(nb), Exchange._kind_word(hb)] if not nb.is_empty() else "Helping the neighbors"
			place = "site"
		elif is_sleep_hour(clock.hour):
			activity = "Asleep"
			place = "asleep"
		elif m["condition"] == "sick":
			activity = "Resting, unwell"
			place = "asleep"
		elif School.activity(self, m) != "" and not flooding and not storm:
			# In the schoolroom from nine to one in the winter term (step 39); they eat what they carried.
			activity = School.activity(self, m)
			place = "school"
		elif meals.has(clock.hour) or meals.has(float(clock.hour)):
			activity = "Eating"
			place = "home"
		elif flooding:
			activity = "Indoors, watching the floodwater"
			place = "asleep"
		elif storm:
			activity = "Sheltering indoors from the storm"
			place = "asleep"
		elif Sickness.is_tending(self, m):
			activity = "Nursing the sick"  # (step 60: the hours it takes are off the day's work already)
			place = "home"
		elif Household.age_of(m, clock) < child_under:
			activity = "Playing near the house"
			place = "play"
		m["activity"] = activity
		m["place"] = place


func person_summary(m: Dictionary) -> String:
	if not Household.is_alive(m):
		var born: Dictionary = m.get("born", {})
		var died: Dictionary = m.get("died", {})
		return "%s (%d–%d)" % [m.get("name", "?"), int(born.get("year", 0)), int(died.get("year", 0))]
	return "%s, %d · %s" % [m.get("name", "?"), Household.age_of(m, clock), m.get("activity", "")]


# --- Log -------------------------------------------------------------------

func log_event(text: String) -> void:
	text = owns(text)
	var line := "%s · %s" % [clock.short_date_text(), text] if clock else text
	log_lines.append(line)
	if log_lines.size() > LOG_LIMIT:
		log_lines.pop_front()
	logged.emit(line)


## A quantity in a unit (kg, L, C, m, m2, cm, mm), written as a token the
## display renders in metric or US units: [[kg:60]].
static func tok(unit: String, value: float) -> String:
	return "[[%s:%s]]" % [unit, str(snappedf(value, 0.01))]


static func fmt(x: float) -> String:
	if absf(x) >= 10.0 or is_equal_approx(x, roundf(x)):
		return str(roundi(x))
	return "%.1f" % x


# --- Save / load -----------------------------------------------------------

## Saves next to the project while running from the editor (so they're easy
## to find on disk); in an exported game, in the user's app-data folder.
static func save_dir() -> String:
	return "res://saves" if OS.has_feature("editor") else "user://saves"


static func default_save_path() -> String:
	return save_dir().path_join(SAVE_FILE)


func to_dict() -> Dictionary:
	return {
		"game": "Settlement",
		"format_version": FORMAT_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"clock": clock.to_dict(),
		"household": household.to_dict(),
		"stockpile": stock.duplicate(),
		"shortages": shortages.duplicate(),
		"buildings": buildings.duplicate(true),
		"tasks": tasks.duplicate(true),
		"priorities": priorities.duplicate(true),
		"region": str(region.get("id", "")),
		"active_zone": active_zone,
		"felled_trees": _felled_by_zone(),
		"quarried": _quarried_by_zone(),
		"food_lots": food_lots.duplicate(),
		"path_wear": path_wear.duplicate(),
		"named_routes": named_routes.duplicate(),
		"habit_sites": habit_sites.duplicate(true),
		"weather": weather.duplicate(),
		"weather_enabled": weather_enabled,
		"weather_rng": {"seed": str(weather_rng.seed), "state": str(weather_rng.state)},
		"creek": creek.duplicate(),
		"flood_history": flood_history.duplicate(true),
		"refuge": refuge.duplicate(),
		"tended_on": tended_on,
		"claims": claims.duplicate(true),
		"water_conc": water_conc,
		"neighbors": neighbors.duplicate(true),
		"agreements": agreements.duplicate(true),
		"announcements": announcements.duplicate(true),
		"settler_pending": settler_pending.duplicate(),
		"ledger": ledger.duplicate(true),
		"debts": debts.duplicate(true),
		"requests": requests.duplicate(true),
		"knowledge": knowledge.duplicate(true),
		"scraps_kg": scraps_kg,
		"visits": visits.duplicate(true),
		"project_order": project_order.duplicate(),
		"roads": roads.duplicate(true),
		"ways": ways.duplicate(true),
		"grass": grass.duplicate(true),
		"no_salt_logged": _no_salt_logged,
		"founding": founding.duplicate(true),
		"leases": leases.duplicate(true),
		"easements": easements.duplicate(true),
		"purse": purse.duplicate(true),
		"township": township.duplicate(true),
		"school": school.duplicate(true),
		"pasture": pasture.duplicate(true),
		"dealings": dealings.duplicate(true),
		"director": director.duplicate(true),
		"chronicle": chronicle.duplicate(true),
		"scenario": scenario.duplicate(true),
		"sickness": sickness.duplicate(true),
		"country_known": country_known.duplicate(true),
		"meadows": meadows.duplicate(true),
		"features": features.duplicate(true),
		"compost": compost.duplicate(true),
		"water_pulses": water_pulses.duplicate(true),
		"butchered_on": butchered_on,
		"hunted_on": hunted_on,
		"pigs_out": pigs_out,
		"animals_thirsty": animals_thirsty,
		"next_task_id": _next_task_id,
		# Stored as strings: JSON numbers can't hold 64-bit integers exactly.
		"rng": {"seed": str(rng.seed), "state": str(rng.state)},
		"log": log_lines.duplicate(),
	}


func from_dict(d: Dictionary) -> bool:
	var version := int(d.get("format_version", 0))
	if version < 1 or version > FORMAT_VERSION:
		push_error("Unsupported save format: %s" % d.get("format_version"))
		return false
	_ensure_rules()
	clock = Clock.new()
	clock.from_dict(d.get("clock", {}))
	household = Household.new()
	household.from_dict(d.get("household", {}))
	var saved_stock: Dictionary = d.get("stockpile", {})
	stock = {}
	for r in RESOURCES:
		stock[r] = float(saved_stock.get(r, 0))
	shortages = (d.get("shortages", {}) as Dictionary).duplicate()
	buildings = (d.get("buildings", []) as Array).duplicate(true)
	tasks = (d.get("tasks", []) as Array).duplicate(true)
	for t in tasks:
		t["id"] = int(t["id"])
	_next_task_id = int(d.get("next_task_id", 1))
	priorities = (d.get("priorities", rules.get("priorities_default", {})) as Dictionary).duplicate(true)
	active_zone = str(d.get("active_zone", active_zone))
	felled_elsewhere = {}
	var felled = d.get("felled_trees", [])
	if felled is Array:
		# Saves from before zones: the trees were all in the first zone.
		felled_trees = (felled as Array).map(func(v): return int(v))
	else:
		for z in felled:
			var list: Array = (felled[z] as Array).map(func(v): return int(v))
			if str(z) == active_zone:
				felled_trees = list
			else:
				felled_elsewhere[str(z)] = list
	household.zone = str(d.get("household", {}).get("zone", active_zone))
	quarried = {}
	quarried_elsewhere = {}
	var q: Dictionary = d.get("quarried", {})
	for z in q:
		if str(z) == active_zone:
			quarried = (q[z] as Dictionary).duplicate()
		else:
			quarried_elsewhere[str(z)] = (q[z] as Dictionary).duplicate()
	for b in buildings:
		var c: Dictionary = b.get("construction", {})
		if not c.is_empty() and not c.has("stone_needed"):
			c["stone_needed"] = 0.0
			c["stone_delivered"] = 0.0
	for b in buildings:
		if not b.has("zone"):
			b["zone"] = active_zone
	food_lots = (d.get("food_lots", {"forage": float(stock["food"])}) as Dictionary).duplicate()
	path_wear = (d.get("path_wear", {}) as Dictionary).duplicate()
	named_routes = (d.get("named_routes", {}) as Dictionary).duplicate()
	habit_sites = (d.get("habit_sites", {}) as Dictionary).duplicate(true)
	weather_enabled = bool(d.get("weather_enabled", true))
	weather = (d.get("weather", {}) as Dictionary).duplicate()
	if d.has("weather_rng"):
		weather_rng.seed = str(d["weather_rng"].get("seed", "4242")).to_int()
		weather_rng.state = str(d["weather_rng"].get("state", "0")).to_int()
	else:
		weather_rng.seed = int(weather_rules.get("random_seed", 4242)) + clock.total_hours
	if weather.is_empty():
		_new_weather_day(true)
	creek = (d.get("creek", {}) as Dictionary).duplicate()
	for k in ["cold_days", "warm_days"]:
		if creek.has(k):
			creek[k] = int(creek[k])
	flood_history = (d.get("flood_history", []) as Array).duplicate(true)
	refuge = (d.get("refuge", {}) as Dictionary).duplicate()
	tended_on = str(d.get("tended_on", ""))
	claims = (d.get("claims", []) as Array).duplicate(true)
	water_conc = float(d.get("water_conc", 0.0))
	neighbors = (d.get("neighbors", []) as Array).duplicate(true)
	Settlers.refresh_brings(self)
	agreements = (d.get("agreements", []) as Array).duplicate(true)
	announcements = (d.get("announcements", []) as Array).duplicate(true)
	ledger = (d.get("ledger", []) as Array).duplicate(true)
	debts = (d.get("debts", []) as Array).duplicate(true)
	for dt in debts:
		dt["due_no"] = int(dt.get("due_no", 0))
	requests = (d.get("requests", []) as Array).duplicate(true)
	knowledge = (d.get("knowledge", {}) as Dictionary).duplicate(true)
	scraps_kg = float(d.get("scraps_kg", 0.0))
	visits = (d.get("visits", []) as Array).duplicate(true)
	project_order = (d.get("project_order", []) as Array).duplicate()
	roads = (d.get("roads", []) as Array).duplicate(true)
	ways = (d.get("ways", []) as Array).duplicate(true)
	grass = (d.get("grass", {}) as Dictionary).duplicate(true)
	grass_cache = {}
	way_cache = {}
	# Said once per shortage, and a loaded game remembers it said it (the step 48 soak: a twin said it again).
	_no_salt_logged = bool(d.get("no_salt_logged", false))
	founding = (d.get("founding", []) as Array).duplicate(true)
	leases = (d.get("leases", []) as Array).duplicate(true)
	easements = (d.get("easements", []) as Array).duplicate(true)
	purse = (d.get("purse", {}) as Dictionary).duplicate(true)
	township = (d.get("township", {}) as Dictionary).duplicate(true)
	school = (d.get("school", {}) as Dictionary).duplicate(true)
	pasture = (d.get("pasture", {}) as Dictionary).duplicate(true)
	if school.has("started_no"):
		school["started_no"] = int(school["started_no"])
	for k in ["cents", "earned", "spent_own", "spent_others", "sales"]:
		if purse.has(k):
			purse[k] = int(purse[k])
	features = (d.get("features", {}) as Dictionary).duplicate(true)
	director = (d.get("director", {}) as Dictionary).duplicate(true)
	chronicle = (d.get("chronicle", []) as Array).duplicate(true)
	scenario = (d.get("scenario", {}) as Dictionary).duplicate(true)
	sickness = (d.get("sickness", {}) as Dictionary).duplicate(true)  # (none in a game saved before step 60: the rule is off)
	country_known = (d.get("country_known", {}) as Dictionary).duplicate(true)  # (none in a game saved before step 62)
	meadows = (d.get("meadows", {}) as Dictionary).duplicate(true)  # (none in a game saved before step 63)
	Scenarios.loaded(self)
	Director.loaded(self)
	dealings = (d.get("dealings", {}) as Dictionary).duplicate(true)
	if not d.has("dealings"):
		# A game saved before step 54: the valley's count starts from the fullest tally a child of the household has
		# kept (the same answers, counted since step 20 while a child of 6 to 15 was watching).
		var most := 0
		for m in household.members:
			var saw: Dictionary = m.get("saw", {})
			var n := 0
			for k in saw:
				n += int(saw[k])
			if n > most:
				most = n
				dealings = saw.duplicate()
				dealings["since"] = ""
	for k in dealings:
		if k != "since":
			dealings[k] = int(dealings[k])
	compost = (d.get("compost", {"fresh_kg": 0.0, "ready_kg": 0.0}) as Dictionary).duplicate(true)
	for rq in requests:
		rq["day"] = int(rq.get("day", 0))
	settler_pending = {}
	for k in (d.get("settler_pending", {}) as Dictionary):
		settler_pending[k] = int(d["settler_pending"][k])
	for n in neighbors:
		n["arrived_no"] = int(n.get("arrived_no", 0))
		for j in n.get("plan", []):
			j["start"] = int(j["start"])
	water_pulses = (d.get("water_pulses", []) as Array).duplicate(true)
	butchered_on = str(d.get("butchered_on", ""))
	hunted_on = str(d.get("hunted_on", ""))
	pigs_out = bool(d.get("pigs_out", false))
	animals_thirsty = bool(d.get("animals_thirsty", false))
	var pigs_before_breeding := household.animals.any(func(x): return str(x.get("species", "")) == "pig") \
		and not household.animals.any(func(x): return x.has("castrated"))
	for a in household.animals:
		ensure_animal_defaults(a)
		a["task"] = int(a.get("task", 0))
		for k in ["hens", "roosters", "chicks", "eggs_today", "chicks_hatched"]:
			if a.has(k):
				a[k] = int(a[k])
		# Saves from before breeding mattered (owner: "how is Rose having litters without a male pig?").
		if str(a.get("species", "")) == "pig":
			if str(a.get("sex", "")) == "male" and not a.has("castrated"):
				a["castrated"] = str(a.get("role", "")) != "breeding" and animal_age_days(a) >= float(species_rules("pig").get("castrate_at_days", 42))
			if str(a.get("sex", "")) == "female" and str(a.get("role", "")) == "breeding" and not a.has("in_pig"):
				# She came in pig in spring 1824; any later litter needs a boar.
				a["in_pig"] = _day_number(clock.year, clock.month, clock.day) < _day_number(1824, 4, 20)
		# Saves from before calving was recorded: Bessie calved on the journey. Only the cow that came with the
		# wagon: a heifer bought since has never calved, and must not be given a calving date from before she was born.
		if str(a.get("species", "")) == "cow" and not a.has("calved") and str(a.get("id", "")) == "animal_000001":
			a["calved"] = {"year": 1824, "month": 3, "day": 20}
		if str(a.get("species", "")) == "cow" and a.has("calved") and a.has("born") \
				and _day_number(int(a["calved"]["year"]), int(a["calved"]["month"]), int(a["calved"]["day"])) < _day_number(int(a["born"]["year"]), int(a["born"]["month"]), int(a["born"]["day"])):
			a.erase("calved")  # that mistake, already in a save
			a.erase("dry_logged")
	# Two living pigs with one name (older saves, where the names ran out): the second gets a name of its own.
	var seen_names: Array = []
	for a in household.animals:
		if not bool(a.get("alive", true)) or str(a.get("species", "")) != "pig":
			continue
		var nm := str(a.get("name", ""))
		if seen_names.has(nm):
			a["name"] = unique_animal_name(species_rules("pig").get("names", []), "Piglet")
			(a["history"] as Array).append({"date": clock.date_text(), "event": "Named %s (another pig was called %s)" % [a["name"], nm]})
		seen_names.append(str(a["name"]))
	# Saves from before the boar: Duke came with the wagon (owner's choice: a boar, no bull).
	if pigs_before_breeding and boar().is_empty():
		for start_a in animal_rules.get("start", {}).get("animals", []):
			if str(start_a.get("name", "")) == "Duke":
				var duke: Dictionary = (start_a as Dictionary).duplicate(true)
				duke["id"] = "animal_%06d" % (household.animals.size() + 1)
				ensure_animal_defaults(duke)
				duke["history"].append({"date": "1 April 1824", "event": "Came to the valley with the Hales"})
				household.animals.append(duke)
				log_event("(Save upgraded: Duke the boar came with the wagon, and breeding now needs him.)")
		# If Duke would already have served Rose this winter, she's in pig.
		var today := _day_number(clock.year, clock.month, clock.day)
		for sow in household.animals:
			if str(sow.get("species", "")) == "pig" and str(sow.get("sex", "")) == "female" and str(sow.get("role", "")) == "breeding":
				var due := _day_number(clock.year, 4, 20)
				sow["in_pig"] = today < due and today >= _day_number(clock.year - 1, 12, 27)
				if today < _day_number(1824, 4, 20):
					sow["in_pig"] = true
	if not (d.get("household", {}) as Dictionary).has("animals"):
		_bring_animals()
		log_event("(Save upgraded: the animals that came with the wagon — a cow, pigs and hens — and some hay and salt.)")
	if creek.is_empty():
		_creek_day(true)
	_settle_buildings()
	_ensure_claims(true)
	Property.upgrade(self)
	Settlers.refit_claims(self)
	Settlers.upgrade_gardens(self)
	Settlers.upgrade_skills(self)
	Settlers.schedule_late_arrivals(self)
	var defaults: Dictionary = rules.get("priorities_default", {})
	for k in defaults:
		if not priorities.has(k):
			priorities[k] = (defaults[k] as Dictionary).duplicate()
	for b in buildings:
		if str(b.get("type", "")) == "garden_plot" and str(b.get("status", "")) == "complete" and not b.has("garden"):
			_init_garden(b)
	var saved_rng: Dictionary = d.get("rng", {})
	rng.seed = str(saved_rng.get("seed", "1824")).to_int()
	rng.state = str(saved_rng.get("state", "0")).to_int()
	log_lines = (d.get("log", []) as Array).duplicate()
	if version == 1:
		_migrate_from_v1()
	_suffering_logged = household.wellbeing < 30.0
	_silence_logged = household.living().is_empty()
	_accum = 0.0
	_update_activities()
	Sickness.loaded(self)  # (whole numbers made whole again, on the rule's record and on the people: step 60)
	Finding.loaded(self)  # what the valley knows of the country; a game saved before step 62 begins knowing today
	Meadows.loaded(self)
	return true


## Version 1 saves had no individual people data: fill it in from the
## household file (skills) and give everyone a starting history.
func _migrate_from_v1() -> void:
	var fresh := Household.new()
	fresh.from_dict(WorldData.load_json(HOUSEHOLD_PATH))
	var start: Dictionary = rules.get("start_date", {})
	var settled := Clock.format_date(int(start.get("year", 1824)), int(start.get("month", 4)), int(start.get("day", 1)))
	for m in household.members:
		var src := fresh.find(str(m.get("id", "")))
		if not src.is_empty() and (m["skills"] as Dictionary).is_empty():
			m["skills"] = (src["skills"] as Dictionary).duplicate()
		if (m["history"] as Array).is_empty():
			_add_birth_history(m)
			Household.add_history(m, settled, "Settled at the homestead beside the creek")
	log_event("(Save upgraded: the family now lives as individuals.)")


## The game (main.gd) turns this on. When on, the game also saves the moment land changes hands or
## bounds are redrawn or marked, so a change to the land is never lost to a crash or a Stop in the editor.
## Tests leave it off, so they never write over the player's save.
var autosave := false


## Saves now if autosave is on (after a change that shouldn't wait for dawn).
func save_soon() -> void:
	if autosave:
		save_game(true)


# --- Saved states ("Save as…" and the list to load from) -------------------------------
# Each is a whole game in saves/states/, with an index (states.json) of what each one is.
# Kinds: "named" (the player saved it), "monthly" (kept automatically on the 1st of each month),
# "before" (kept automatically before loading another state or starting a new world).
# Loading a state makes it the current game; play then autosaves from there.

const STATE_KEEP := {"monthly": 48, "before": 10}


## Where saved states go; tests point this elsewhere so they never touch the player's saves.
var states_path := ""


func states_dir() -> String:
	return states_path if states_path != "" else save_dir().path_join("states")


func _states_index_path() -> String:
	return states_dir().path_join("states.json")


func _read_states_index() -> Array:
	var p := _states_index_path()
	if not FileAccess.file_exists(p):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return (parsed as Array) if parsed is Array else []


func _write_states_index(index: Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(states_dir()))
	var f := FileAccess.open(_states_index_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(index, "  "))
		f.close()


## The saved states, newest game date first (then most recently saved). Each: file, label, kind,
## date (game date), time (game time), hours (game clock), saved_at (real time), family.
func list_states() -> Array:
	var out: Array = []
	for e in _read_states_index():
		if e is Dictionary and FileAccess.file_exists(states_dir().path_join(str(e.get("file", "")))):
			out.append(e)
	out.sort_custom(func(a, b):
		if int(a.get("hours", 0)) != int(b.get("hours", 0)):
			return int(a.get("hours", 0)) > int(b.get("hours", 0))
		return str(a.get("saved_at", "")) > str(b.get("saved_at", "")))
	return out


## Saves the game as it stands now under a name. Returns the file name, or "" if it couldn't.
func save_state(label: String, kind := "named") -> String:
	if clock == null:
		return ""
	label = label.strip_edges()
	if label == "":
		label = "%s, %s" % [clock.date_text(), clock.time_text()]
	var now := Time.get_datetime_string_from_system()
	var stamp := now.replace("-", "").replace(":", "").replace("T", "-")
	var base := "%04d-%02d-%02d_%02dh_%s_%s" % [clock.year, clock.month, clock.day, clock.hour, kind, stamp]
	var fname := base + ".json"
	var k := 2
	while FileAccess.file_exists(states_dir().path_join(fname)):
		fname = "%s_%d.json" % [base, k]
		k += 1
	var d := to_dict()
	d["state"] = {"label": label, "kind": kind}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(states_dir()))
	var f := FileAccess.open(states_dir().path_join(fname), FileAccess.WRITE)
	if f == null:
		log_event("Could not save the state (%s)." % error_string(FileAccess.get_open_error()))
		return ""
	f.store_string(JSON.stringify(d, "  ", true, true))
	f.close()
	var index := _read_states_index()
	index.append({"file": fname, "label": label, "kind": kind, "date": clock.date_text(), "time": clock.time_text(),
		"hours": clock.total_hours, "saved_at": now, "family": household.family_name if household != null else ""})
	# Only so many automatic ones are kept; the oldest go first. Named states are never removed.
	if STATE_KEEP.has(kind):
		var mine: Array = index.filter(func(e): return str(e.get("kind", "")) == kind)
		mine.sort_custom(func(a, b): return str(a.get("saved_at", "")) < str(b.get("saved_at", "")))
		while mine.size() > int(STATE_KEEP[kind]):
			var old: Dictionary = mine.pop_front()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(states_dir().path_join(str(old["file"]))))
			index.erase(old)
	_write_states_index(index)
	if kind == "named":
		log_event("Saved as \"%s\" (%s)." % [label, clock.date_text()])
		changed.emit()
	return fname


## Loads a saved state and makes it the current game. What was being played is kept first as a
## "before" state, so nothing is lost by loading.
func load_state(fname: String) -> bool:
	var p := states_dir().path_join(fname)
	if not FileAccess.file_exists(p):
		return false
	var label := fname
	for e in _read_states_index():
		if str(e.get("file", "")) == fname:
			label = str(e.get("label", fname))
	if clock != null:
		save_state("Before loading \"%s\"" % label, "before")
	if not load_game(p):
		return false
	save_game(true)  # the current game is now this one, so a restart comes back to it
	log_event("Loaded \"%s\": %s, %s." % [label, clock.date_text(), clock.time_text()])
	changed.emit()
	return true


func delete_state(fname: String) -> void:
	var index := _read_states_index()
	index = index.filter(func(e): return str(e.get("file", "")) != fname)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(states_dir().path_join(fname)))
	_write_states_index(index)


## Called each dawn by the game: on the 1st of the month, keep a monthly state.
func monthly_state() -> void:
	if clock != null and clock.day == 1:
		save_state(clock.date_text(), "monthly")


func save_game(quiet := false, path := "") -> bool:
	if clock == null:
		return false
	var p := path if path != "" else default_save_path()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p.get_base_dir()))
	var file := FileAccess.open(p, FileAccess.WRITE)
	if file == null:
		log_event("Could not save (%s)." % error_string(FileAccess.get_open_error()))
		changed.emit()
		return false
	# Every digit (full_precision): a figure read back a hair different could tip a choice the other way, and the loaded
	# game play on differently from the one that saved it (step 53: a family's firewood at nine-tenths of its pile).
	file.store_string(JSON.stringify(to_dict(), "  ", true, true))
	file.close()
	if not quiet:
		log_event("Game saved.")
		changed.emit()
	return true


func load_game(path := "") -> bool:
	var p := path if path != "" else default_save_path()
	if not FileAccess.file_exists(p):
		return false
	var d: Dictionary = WorldData.load_json(p)
	if d.is_empty() or not from_dict(d):
		return false
	if household.living().is_empty():
		log_event("Welcome back. The %s homestead is silent, as you left it." % household.family_name)
		if not requests.any(func(r): return str(r.get("kind", "")) == "carry_on"):
			Succession.offer(self)  # a save from before step 51: the question it never asked
	else:
		log_event("Welcome back. The %s family is as you left them." % household.family_name)
	world_loaded.emit()
	changed.emit()
	return true
