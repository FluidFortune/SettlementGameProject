extends SceneTree
## Renders the Los Angeles scenario (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/los-angeles-today/shots_la.gd [-- only=3,7]
## Shots go to user://shots/la_*.png. The city is the map's; the cars are the running traffic.

var s: Node3D
var only: Array = []
const SHOTS := [
	["1_from_griffith_park_to_downtown", -1420, -3200, 152, -16, 900, 15.5],
	["2_dodger_stadium_from_behind_home_plate", "@home", 0, -25, -20, 150, 16.0],
	["3_dodger_stadium_in_chavez_ravine", 4100, 1560, 210, -34, 650, 16.0],
	["4_griffith_observatory", -1417, -3400, 10, -12, 150, 15.0],
	["5_the_hollywood_bowl", -4985, -2770, 0, -26, 230, 16.0],
	["6_the_greek_theatre", -1040, -3550, 60, -30, 190, 16.0],
	["7_downtown_skyline_from_the_north", 3000, 3900, 165, -14, 1100, 15.5],
	["8_city_hall", 3893, 3736, 225, -14, 420, 15.0],
	["9_bunker_hill_library_tower_and_central_library", 2819, 4029, 215, -8, 620, 14.5],
	["10_disney_hall_and_the_music_center", 3263, 3524, 210, -24, 260, 15.0],
	["11_crypto_com_arena", 1654, 4905, 135, -26, 420, 15.0],
	["12_union_station", 4511, 3483, -90, -18, 260, 15.0],
	["13_capitol_records", -3805, -1732, 200, -12, 150, 15.0],
	["14_hollywood_boulevard_and_the_chinese_theatre", "@TCL Chinese Theatre", 0, 175, -28, 170, 15.0],
	["15_the_wiltern", -2169, 2900, -135, -16, 150, 15.0],
	["16_the_hollywood_sign_on_mount_lee", -3379, -5152, 10, -10, 330, 15.0],
	["17_silver_lake_reservoir", 2100, -1350, 30, -32, 800, 15.0],
	["18_the_four_level_interchange", 3520, 2950, 200, -45, 420, 14.0],
	["19_the_whole_map", 0, 0, 0, -62, 9500, 14.0],
	["21_broadway_theatres", 2949, 4625, -34, -7, 70, 15.0],
	["22_broadway_at_night", 2949, 4625, -34, -7, 70, 20.0],
	["23_original_tommys", 778, 1985, 30, -20, 45, 16.0],
	["24_la_live", 1720, 4740, 150, -26, 200, 18.2],
	["25_cinerama_dome", -3974, -1121, 20, -32, 120, 15.0],
	["26_hollywood_boulevard_street_level", -4900, -1490, 270, -6, 60, 15.0],
	["27_a_junction_with_signals", "@signal", 0, 30, -18, 45, 15.0],
	["28_the_101_at_rush_hour", -3300, -1760, 120, -24, 170, 16.0],
	["29_sunset_and_vermont", -1300, -1040, 45, -26, 130, 15.5],
	["30_the_110_and_downtown", 3000, 3300, 160, -14, 400, 15.8],
	["31_wilshire_in_koreatown", -1700, 2900, 90, -32, 240, 13.0],
	["32_traffic_from_griffith_park_at_dusk", -1420, -3200, 152, -14, 1100, 17.8],
	["33_city_hall_all_for_one", 3893, 3736, 250, -8, 125, 15.0],
	["34_hail_mayor_zora_on_broadway", 2949, 4625, -34, -7, 70, 15.0],
	["35_banners_on_hollywood_boulevard", -4700, -1495, 268, -30, 220, 15.0],
	["36_banners_over_downtown", 2800, 4100, 200, -18, 700, 15.0],
]

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
	DirAccess.make_dir_recursive_absolute("user://shots")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_shots.json"))
	s = load("res://expansions/los-angeles-today/la.tscn").instantiate()
	s.set("save_path", "user://la_shots.json")
	root.add_child(s)
	_run.call_deferred()


func _shot(name: String) -> void:
	for k in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://shots/la_%s.png" % name)
	print("shot ", name)


func _run() -> void:
	for k in 5:
		await process_frame
	s._hud_keys.visible = false
	for v in SHOTS:
		if not only.is_empty() and not only.has(str(v[0]).split("_")[0]):
			continue
		s.hour = float(v[6])
		s._update_sun()
		var at := Vector2.ZERO
		if v[1] is String:
			for lm in s.map["landmarks"]:
				if str(v[1]) == "@home" and lm.has("home"):
					# Above the stands behind home plate, looking out to centre field.
					at = Vector2(float(lm["home"][0]), float(lm["home"][1])) + Vector2(float(lm["cf"][0]), float(lm["cf"][1])) * 60.0
				elif "@" + str(lm["n"]) == str(v[1]) and lm["c"] is Array:
					at = Vector2(float(lm["c"][0]), float(lm["c"][1]))
		else:
			at = Vector2(float(v[1]), float(v[2]))
		if str(v[1]) == "@signal":
			at = s._signals[s._signals.size() >> 1]["p"]
		s._view_to(Vector3(at.x, 0, at.y), float(v[3]), float(v[4]), float(v[5]))
		s._stream(true)
		for k in 64:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	if only.is_empty() or only.has("20"):
		# At the wheel on Sunset.
		var sunset: Array = s.roads.filter(func(r): return str(r["n"]) == "West Sunset Boulevard" and str(r["k"]) == "primary")
		s._park_car((sunset[int(sunset.size() * 0.4)]["pts"] as PackedVector2Array)[0])
		s.toggle_drive()
		for k in 240:
			s.drive_step(1.0 / 30.0, 1.0 if s.car_speed < 13.0 else 0.0, 0.0)
		s.rig.position = s.car.position
		s.rig.yaw_deg = rad_to_deg(s.car.rotation.y)
		s.rig._apply()
		s._stream(true)
		s._update_hud()
		await _shot("20_driving_on_sunset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_shots.json"))
	quit()
