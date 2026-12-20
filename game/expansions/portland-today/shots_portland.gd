extends SceneTree
## Renders the Portland scenario (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/portland-today/shots_portland.gd [-- only=3,7]
## Shots go to user://shots/pdx_*.png. The region is the map's; the cars are the running traffic, the trains TriMet's.

var s: Node3D
var only: Array = []
## [name, lon, lat, yaw, pitch, distance, hour] (or "@landmark name" in place of lon, lat)
const SHOTS := [
	["1_downtown_from_the_east", -122.6745, 45.5165, 285.0, -18.0, 1600.0, 16.0],
	["2_the_bridges_from_the_eastside", -122.6650, 45.5195, 95.0, -14.0, 1700.0, 15.5],
	["3_st_johns_bridge", -122.7650, 45.5840, 40.0, -12.0, 1000.0, 15.5],
	["4_the_whole_region", -122.66, 45.50, 0.0, -60.0, 30000.0, 14.0],
	["5_from_the_west_hills", -122.7163, 45.5252, 258.0, -4.0, 250.0, 15.5],
	["6_the_fremont_bridge", -122.6835, 45.5385, 200.0, -14.0, 900.0, 15.5],
	# The bridges, each seen square-on from upstream or down (yaw: degrees off square-on), close enough to see it built.
	["7_st_johns_bridge", "@St. Johns Bridge", 0, 20.0, -10.0, 520.0, 15.0],
	["8_fremont_bridge", "@Fremont Bridge", 0, 15.0, -8.0, 520.0, 15.0],
	["9_broadway_bridge", "@Broadway Bridge", 0, 20.0, -10.0, 330.0, 15.0],
	["10_steel_bridge", "@Steel Bridge", 0, 160.0, -10.0, 260.0, 15.0],
	["11_burnside_bridge", "@Burnside Bridge", 0, 20.0, -10.0, 260.0, 15.0],
	["12_morrison_bridge", "@Morrison Bridge", 0, 20.0, -10.0, 260.0, 15.0],
	["13_hawthorne_bridge", "@Hawthorne Bridge", 0, 20.0, -9.0, 330.0, 15.0],
	["14_marquam_and_tilikum", "@Marquam Bridge", 0, 20.0, -9.0, 420.0, 15.0],
	["15_tilikum_crossing", "@Tilikum Crossing", 0, 200.0, -9.0, 380.0, 15.0],
	["16_ross_island_bridge", "@Ross Island Bridge", 0, 20.0, -9.0, 380.0, 15.0],
	["17_sellwood_bridge", "@Sellwood Bridge", 0, 20.0, -9.0, 330.0, 15.0],
	["18_interstate_bridge", "@Interstate Bridge", 0, 20.0, -9.0, 560.0, 15.0],
	["20_mount_hood_from_the_eastside", -122.6560, 45.5160, 258.0, -3.0, 400.0, 14.0],
	["21_st_helens_rainier_and_adams", -122.6600, 45.5600, 322.0, -3.0, 500.0, 14.0],
	["22_mount_jefferson_from_the_hills", -122.6900, 45.4850, 216.0, -3.0, 500.0, 14.0],
	["24_st_johns_close", "@St. Johns Bridge", 0, 35.0, -6.0, 260.0, 15.0],
	["25_hawthorne_close", "@Hawthorne Bridge", 0, 30.0, -8.0, 170.0, 15.0],
	["26_burnside_close", "@Burnside Bridge", 0, 30.0, -8.0, 150.0, 15.0],
	["27_tilikum_close", "@Tilikum Crossing", 0, 30.0, -8.0, 230.0, 15.0],
	["28_union_station", "@Union Station clock tower", 0, 0.0, -6.0, 130.0, 15.0],
	["29_the_portland_oregon_sign", "@Portland Oregon sign", 0, 0.0, -2.0, 140.0, 18.0],
	["30_pioneer_courthouse_square", "@Pioneer Courthouse Square", 0, 225.0, -24.0, 120.0, 17.0],
	["31_chinatown_gateway", "@Chinatown Gateway", 0, 0.0, -4.0, 45.0, 15.0],
	["32_uss_blueback_at_omsi", "@USS Blueback", 0, 90.0, -12.0, 120.0, 15.0],
	["33_the_aerial_tram", "@Portland Aerial Tram", 0, 20.0, -6.0, 520.0, 15.0],
	["34_willamette_falls", "@Willamette Falls", 0, 200.0, -16.0, 330.0, 14.0],
	["35_big_pink_and_downtown", -122.6780, 45.5210, 300.0, -10.0, 900.0, 15.0],
	["36_hagg_lake_and_the_coast_range", -123.2200, 45.4875, 270.0, -14.0, 3000.0, 14.0],
	["37_forest_grove", -123.1110, 45.5200, 330.0, -16.0, 900.0, 14.0],
	["38_vineyards_above_dundee_on_99w", -123.0150, 45.2850, 120.0, -14.0, 900.0, 14.0],
	["39_mcminnville_third_street", -123.1980, 45.2100, 300.0, -18.0, 700.0, 14.0],
	["40_sr_47_through_gaston", -123.1400, 45.4360, 180.0, -12.0, 900.0, 14.0],
	["41_douglas_firs_close", -123.2280, 45.4650, 90.0, -8.0, 160.0, 14.0],
	["23_the_cascades_from_above", -122.6560, 45.5160, 258.0, -6.0, 4000.0, 14.0],
	["19_oregon_city_arch_bridge", "@Oregon City Bridge", 0, 20.0, -10.0, 200.0, 15.0],
]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
	DirAccess.make_dir_recursive_absolute("user://shots")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://portland_shots.json"))
	s = load("res://expansions/portland-today/portland.tscn").instantiate()
	s.set("save_path", "user://portland_shots.json")
	root.add_child(s)
	_run.call_deferred()


func _shot(name: String) -> void:
	for k in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://shots/pdx_%s.png" % name)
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
		var yaw := float(v[3])
		var lift := -1.0
		if v[1] is String:
			for lm in s.map["landmarks"]:
				if "@" + str(lm["n"]) == str(v[1]) and lm["c"] is Array:
					at = Vector2(float(lm["c"][0]), float(lm["c"][1]))
					var raw: Array = lm.get("path", [])
					if raw.size() >= 6:
						# Square-on to the bridge's line, the yaw given off that.
						var a := Vector2(float(raw[0]), float(raw[1]))
						var e := Vector2(float(raw[raw.size() - 3]), float(raw[raw.size() - 2]))
						var u := (e - a).normalized()
						yaw += rad_to_deg(atan2(u.y, -u.x))
						lift = float(raw[int(raw.size() / 6.0) * 3 + 2])
					elif lm.has("base"):
						lift = float(lm["base"]) + 8.0
					# Facing the landmark's front (its "out", or along its axis), the yaw given off that.
					var front: Array = lm.get("out", lm.get("ax", []))
					if front.size() == 2:
						yaw += rad_to_deg(atan2(float(front[0]), float(front[1])))
					if str(lm["kind"]) == "tram":
						var tw: Array = lm["tower"]
						at = Vector2(float(tw[0]), float(tw[1]))
						lift = float(tw[2]) - 20.0
					if str(lm["kind"]) == "falls":
						lift = 14.0
		else:
			at = s._xz(float(v[1]), float(v[2]))
		s._view_to(Vector3(at.x, 0, at.y), yaw, float(v[4]), float(v[5]))
		if lift > 0.0:
			s.rig.position.y = lift  # looking at the deck, not the water under it
			s.rig._apply()
		s.env.fog_density = s.haze * clampf(2500.0 / float(v[5]), 0.06, 1.0)
		s._stream(true)
		for k in 64:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://portland_shots.json"))
	quit()
