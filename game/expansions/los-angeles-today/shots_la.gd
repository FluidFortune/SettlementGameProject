extends SceneTree
## Renders the Los Angeles scenario (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/los-angeles-today/shots_la.gd [-- only=3,7]
## Shots go to user://shots/la_*.png. The region is the map's; the cars are the running traffic, the trains the Metro's.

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
	["19_the_whole_county", -1536, 28220, 0, -62, 135475, 14.0],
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
	["37_the_sixth_street_viaduct", "@Sixth Street Viaduct", 0, 300, -12, 480, 16.0],
	["38_the_vincent_thomas_bridge", "@Vincent Thomas Bridge", 0, 160, -10, 1400, 16.0],
	["39_the_long_beach_international_gateway", "@Long Beach International Gateway", 0, 200, -12, 1200, 15.5],
	["40_container_cranes_on_terminal_island", "#-118.2665,33.7535", 0, 120, -20, 700, 15.0],
	["41_the_queen_mary", "@The Queen Mary", 0, 230, -16, 520, 15.5],
	["42_the_uss_iowa", "@Battleship USS Iowa", 0, 250, -18, 420, 15.0],
	["43_the_korean_bell_of_friendship", "@Korean Bell of Friendship", 0, 200, -12, 60, 15.0],
	["44_sunken_city_and_point_fermin", "@Sunken City", 0, 340, -22, 300, 15.5],
	["45_point_vicente_lighthouse", "@Point Vicente Lighthouse", 0, 60, -8, 180, 16.5],
	["46_terranea_and_the_palos_verdes_coast", "#-118.3945,33.7345", 0, 20, -16, 1100, 16.0],
	["47_the_portuguese_bend_landslide", "@Portuguese Bend landslide", 0, 10, -24, 1700, 15.0],
	["48_where_crenshaw_boulevard_ends", "@Crenshaw Boulevard ends", 0, 170, -18, 160, 15.0],
	["49_the_santa_monica_pier", "@Pacific Wheel", 0, 300, -14, 330, 15.5],
	["50_the_third_street_promenade", "@Third Street Promenade", 0, 160, -30, 260, 15.0],
	["51_venice_beach", "@Venice sign", 0, 250, -20, 230, 16.0],
	["52_marina_del_rey", "#-118.452,33.979", 0, 200, -32, 1000, 15.0],
	["53_lax_and_the_theme_building", "@Theme Building", 0, 250, -20, 520, 15.0],
	["54_lax_from_above", "#-118.408,33.942", 0, 0, -50, 4200, 15.0],
	["55_sofi_the_forum_and_intuit_dome", "@SoFi Stadium", 0, 200, -26, 1300, 15.5],
	["56_usc_and_the_coliseum", "@Los Angeles Memorial Coliseum", 0, 210, -28, 750, 15.5],
	["57_ucla_royce_hall_and_powell", "@Royce Hall", 0, 260, -24, 330, 15.5],
	["58_lmu_sacred_heart_chapel", "@Sacred Heart Chapel", 0, 220, -16, 260, 15.5],
	["59_beverly_center_and_west_hollywood", "@Beverly Center", 0, 200, -22, 650, 15.5],
	["60_the_grove_and_farmers_market", "@The Grove", 0, 210, -28, 380, 15.0],
	["61_the_sunset_strip", "@Sunset Strip billboards", 0, 250, -14, 500, 17.2],
	["62_academy_museum_lacma_petersen", "@Academy Museum", 0, 200, -22, 420, 15.0],
	["63_the_wilshire_grand_crown", "@Wilshire Grand Center", 0, 230, -12, 1250, 15.5],
	["64_metro_at_expo_park", "#-118.2856,34.0182", 0, 200, -22, 260, 15.0],
	["65_the_c_line_on_the_105", "#-118.2805,33.9285", 0, 160, -18, 420, 15.0],
	["66_long_beach_and_the_aquarium", "@Aquarium of the Pacific", 0, 210, -18, 700, 15.5],
	["67_randys_donuts", "@Randy's Donuts", 0, 200, -12, 90, 15.0],
	["68_angels_gate_lighthouse", "@Angels Gate Lighthouse", 0, 300, -8, 140, 15.5],
	["74_the_sixth_street_viaduct_close", "@Sixth Street Viaduct", 0, 200, -9, 190, 16.4],
	["75_the_ribbon_of_light", "@Sixth Street Viaduct", 0, 200, -9, 190, 18.4],
	["76_under_the_viaduct", "@Sixth Street Viaduct", 0, 290, -4, 70, 16.0],
	["77_the_vincent_thomas_bridge_close", "@Vincent Thomas Bridge", 0, 160, -10, 650, 16.0],
	["78_the_vincent_thomas_bridge_from_above", "#-118.2717,33.7497", 0, 200, -24, 520, 16.0],
	["79_the_long_beach_gateway_from_above", "@Long Beach International Gateway", 0, 200, -24, 600, 16.0],
	["80_lancaster_and_the_antelope_valley", "#-118.137,34.66", 0, 20, -20, 4500, 15.5],
	["81_palmdale_and_the_14", "#-118.105,34.565", 0, 340, -22, 3000, 15.5],
	["82_malibu_point_dume_and_zuma", "#-118.8065,34.0011", 0, 300, -20, 2200, 16.0],
	["83_the_san_gabriels_from_mount_wilson", "#-118.0647,34.2257", 0, 340, -18, 3500, 15.0],
	["84_pasadena_and_the_rose_bowl", "#-118.1676,34.1613", 0, 20, -22, 2200, 15.5],
	["85_avalon_on_catalina", "#-118.3267,33.3428", 0, 220, -20, 1500, 15.5],
	["86_santa_clarita_and_the_5", "#-118.54,34.39", 0, 330, -22, 4000, 15.5],
	["87_mount_baldy", "#-117.6463,34.2891", 0, 300, -16, 6000, 15.0],
	["88_san_clemente_island", "#-118.52,32.92", 0, 320, -18, 14000, 15.0],
	["89_the_valley_from_mulholland", "#-118.47,34.17", 0, 0, -12, 6000, 16.0],
	["90_castaic_lake", "#-118.6,34.53", 0, 330, -22, 3500, 15.0],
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
	s._hud_msg.text = ""  # (the welcome: a shot shows the game, not its greeting)
	s._msg_t = 0.0
	s.build.set_speed(0)
	for v in SHOTS:
		if not only.is_empty() and not only.has(str(v[0]).split("_")[0]):
			continue
		s.build.state["t_min"] = float(s.build.day()) * 1440.0 + float(v[6]) * 60.0
		s.hour = float(v[6])
		s._update_sun()
		var at := Vector2.ZERO
		if v[1] is String and str(v[1]).begins_with("#"):
			var ll := str(v[1]).trim_prefix("#").split(",")
			at = s._xz(float(ll[0]), float(ll[1]))
		elif v[1] is String:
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
		s.env.fog_density = 0.00004 * clampf(2500.0 / float(v[5]), 0.06, 1.0)
		s._stream(true)
		for k in 64:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	if only.is_empty() or only.has("20"):
		# At the wheel on Sunset.
		var sunset: Array = []
		for ri in s.nr:
			if s.kind_of(ri) == "primary" and str(s.names[s.r_name[ri]]) == "West Sunset Boulevard":
				sunset.append(ri)
		s._park_car(s.road(sunset[int(sunset.size() * 0.4)])["pts"][0])
		s.toggle_drive()
		for k in 240:
			s.drive_step(1.0 / 30.0, 1.0 if s.car_speed < 13.0 else 0.0, 0.0)
		s.rig.position = s.car.position
		s.rig.yaw_deg = rad_to_deg(s.car.rotation.y)
		s.rig._apply()
		s._stream(true)
		s._update_hud()
		await _shot("20_driving_on_sunset")
	if only.is_empty() or only.has("69") or only.has("70") or only.has("71") or only.has("72") or only.has("73"):
		await _building()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_shots.json"))
	quit()


## Building in Koreatown: a tower going up, apartments and a park finished, a renovation and a demolition under way.
func _building() -> void:
	var b = s.build
	var c: Vector2 = s._xz(-118.2900, 34.0610)
	s._view_to(Vector3(c.x, 0, c.y), 200.0, -30.0, 600.0)
	s._stream(true)
	b.toggle_bar()
	var used := {}
	var place := func(type: String, floors: int, size: float) -> bool:
		for r in range(0, 9):
			for q in 12:
				var at: Vector2 = c + Vector2.from_angle(TAU * q / 12.0 + r) * (r * 55.0)
				var key := "%d_%d" % [int(at.x / 20.0), int(at.y / 20.0)]
				if used.has(key):
					continue
				var box := PackedVector2Array([at + Vector2(-size, -size), at + Vector2(size, -size), at + Vector2(size, size), at + Vector2(-size, size)])
				var keys: Array = b.buildings_in(box)
				if keys.size() < 2:
					continue
				b.select(keys)
				if type == "bulldoze":
					b.plan_bulldoze()
				elif type == "renovate":
					var tallest: String = keys[0]
					for k2: String in keys:
						if float(b.info(k2)["h"]) > float(b.info(tallest)["h"]):
							tallest = k2
					b.select([tallest])
					b.plan_renovate({"facade": 4, "add": 2, "use": 1})
				else:
					b.plan_rebuild(type, floors)
				if not b._ok_btn.disabled:
					used[key] = true
					b.approve()
					return true
				b.drop()
		return false
	place.call("tower", 42, 34.0)
	b.advance(60.0 * 24.0 * 175.0)
	place.call("apartments", 6, 26.0)
	place.call("park", 0, 24.0)
	place.call("mixed", 5, 22.0)
	b.advance(60.0 * 24.0 * 90.0)
	place.call("renovate", 0, 14.0)
	place.call("bulldoze", 0, 18.0)
	place.call("offices", 12, 26.0)
	b.advance(60.0 * 24.0 * 3.0 + 60.0 * 3.0)
	b.state["t_min"] = float(b.day()) * 1440.0 + 15.0 * 60.0
	s.hour = 15.0
	s._update_sun()
	b._draw_sites()
	b.tool = ""
	b._hover = ""
	b._draw_ghost()
	print("projects: ", b.status_line())
	for p in b.state["projects"]:
		print("  ", p["title"], ": ", p["days"][mini(int(p["stage"]), p["days"].size() - 1)][0], " ", snappedf(float(p["prog"]), 0.01))
	var views := [["70_building_in_koreatown", c, 200.0, -32.0, 560.0]]
	var tower := Vector2.ZERO
	var reno := Vector2.ZERO
	for p in b.state["projects"]:
		if str(p.get("build", "")) == "tower":
			tower = Vector2(float(p["c"][0]), float(p["c"][1]))
		if str(p["type"]) == "renovate":
			reno = Vector2(float(p["c"][0]), float(p["c"][1]))
	if tower != Vector2.ZERO:
		views.append(["71_a_tower_going_up", tower, 160.0, -20.0, 420.0])
	if reno != Vector2.ZERO:
		views.append(["72_a_renovation", reno, 200.0, -16.0, 150.0])
	for v in views:
		if not only.is_empty() and not only.has(str(v[0]).split("_")[0]):
			continue
		var at: Vector2 = v[1]
		s._view_to(Vector3(at.x, 0, at.y), float(v[2]), float(v[3]), float(v[4]))
		s.env.fog_density = 0.00004
		s._stream(true)
		for k in 30:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	if only.is_empty() or only.has("73"):
		b.advance(60.0 * 24.0 * 400.0)
		b.state["t_min"] = float(b.day()) * 1440.0 + 15.5 * 60.0
		s.hour = 15.5
		s._update_sun()
		b.drop_tool()
		b._draw_sites()
		s._view_to(Vector3(c.x, 0, c.y), 200.0, -30.0, 560.0)
		s._stream(true)
		s._update_hud()
		await _shot("73_built")
	if only.is_empty() or only.has("69"):
		# Picking a building: its outline, and the panel with what it is and what can be done.
		s._view_to(Vector3(c.x, 0, c.y), 160.0, -24.0, 300.0)
		s._stream(true)
		# As a click would: whatever is under the middle of the screen.
		b.tool = "select"
		var hit: Dictionary = b.pick(Vector2(640, 390))
		if str(hit.get("key", "")) != "":
			b.select([str(hit["key"])])
		b._draw_ghost()
		s._update_hud()
		await _shot("69_picking_a_building")
