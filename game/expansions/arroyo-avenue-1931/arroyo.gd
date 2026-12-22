extends "res://expansions/los-angeles-today/la.gd"
## Arroyo Avenue, about 1931: a test (22 Dec 2026).
##
## The owner made an atlas of eight sheets setting the County Surveyor's map of Arroyo Avenue (C.S. B-426, surveyed
## 1929-30, with later revisions) beside today's map of the same ground, Barranca Street in West Covina to Union Avenue
## in Pomona, and asked: "Try a small test of the 1931 corridor." This is that test: the same ground the Los Angeles
## County scenario draws as it is today, drawn as it might have stood then: the new road staked across the groves, the
## old road over the hills, and no freeway.
##
## It runs on the Los Angeles scenario's engine. Only what makes it this corridor is set here; the data is in data/, made
## by tools/ (README.md says what comes from the sheets, what from the map's own dates, and what is drawn by rule).
## It shares Los Angeles' origin and squares, so a place here is the same place there.


func _init() -> void:
	data_dir = "res://expansions/arroyo-avenue-1931/data/"
	save_path = "user://arroyo_avenue_1931.json"
	mayor = ""
	banners = false
	palm_streets = false
	sidewalks = false
	street_lamps = false
	signals_on = false
	groves = true
	traffic_density = 0.03
	day0_unix = -1200787200  # Monday 14 December 1931
	city_name = "Arroyo Avenue"
	title_line = "ARROYO AVENUE, 1931 · Barranca Street to Pomona · a test"
	city_line = "Los Angeles County, about 1931 · a test, not a survey"
	welcome = "Arroyo Avenue, about 1931: a test.\nThe new road staked across the groves, the old road over the hills, no freeway. Roads and names from the County Surveyor's sheets (B-426, 1929–30); buildings from today's map, those built by 1931; the groves are drawn by rule. Keys 1–9 go to places. Map data © OpenStreetMap contributors; heights from the USGS 3DEP survey."
	haze = 0.000025
	start_car = Vector2(-117.8795, 34.07188)  # on Arroyo Avenue, east of Barranca Street
	places = [
		["Barranca Street: Arroyo Avenue begins", -117.88128, 34.07189, 90.0, -24.0, 900.0],
		["Oregon Avenue (Grand Avenue today): the new road is only staked from here", -117.87242, 34.07177, 90.0, -24.0, 900.0],
		["Old Holt Avenue crosses the new line", -117.86462, 34.07027, 60.0, -24.0, 1000.0],
		["The Pomona and Covina Road, over the hills", -117.85392, 34.07411, 110.0, -22.0, 1300.0],
		["The Shouse and Chapman tract", -117.84750, 34.06950, 90.0, -26.0, 1500.0],
		["Kellogg Hill: the old road and the new line share the pass", -117.82650, 34.06620, 100.0, -22.0, 1300.0],
		["The San Dimas Avenue junction: the first survey ran straight on to Valley Boulevard", -117.81025, 34.06415, 105.0, -26.0, 1500.0],
		["The Pomona and Covina Road at Valley Boulevard", -117.79562, 34.06124, 80.0, -24.0, 1000.0],
		["Pomona: Bellevue Avenue and Holt", -117.78758, 34.06139, 90.0, -24.0, 900.0],
	]
