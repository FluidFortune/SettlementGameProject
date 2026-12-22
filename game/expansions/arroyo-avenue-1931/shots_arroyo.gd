extends SceneTree
## Renders the Arroyo Avenue corridor as it might have stood about 1931, or as it is today, from the same cameras
## (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/arroyo-avenue-1931/shots_arroyo.gd [-- when=today] [only=2,5]
## when=1931 (the default) is this scenario; when=today is the Los Angeles County scenario, which draws the same ground
## on the same origin, so each camera stands in the same place. Shots go to user://shots/arroyo_<when>_*.png.

var s: Node3D
var only: Array = []
var when := "1931"
## [name, lon, lat, yaw, pitch, distance, hour]
const SHOTS := [
	["1_the_corridor_from_the_south", -117.8300, 34.0640, 0.0, -50.0, 6500.0, 13.0],
	["2_barranca_to_oregon", -117.8775, 34.0719, 270.0, -24.0, 1100.0, 14.0],
	["3_old_holt_crosses_the_new_line", -117.8646, 34.0703, 250.0, -26.0, 1200.0, 14.0],
	["4_the_pomona_and_covina_road_over_the_hills", -117.8500, 34.0725, 270.0, -24.0, 1500.0, 14.0],
	["5_kellogg_hill", -117.8280, 34.0665, 280.0, -20.0, 1500.0, 14.0],
	["6_the_san_dimas_avenue_junction", -117.8090, 34.0640, 285.0, -30.0, 1700.0, 14.0],
	["7_valley_boulevard_at_the_pomona_and_covina_road", -117.7956, 34.0612, 270.0, -26.0, 1100.0, 14.0],
	["8_pomona_bellevue_and_holt", -117.7876, 34.0614, 270.0, -26.0, 900.0, 14.0],
	["9_on_arroyo_avenue_east_of_barranca", -117.8790, 34.07188, 270.0, -7.0, 110.0, 15.0],
	["10_sheet_1_from_straight_above", -117.8749, 34.0714, 0.0, -89.0, 1750.0, 13.0],
	["11_sheet_2_from_straight_above", -117.8585, 34.0705, 0.0, -89.0, 2000.0, 13.0],
	["12_sheets_7_and_8_from_straight_above", -117.7930, 34.0625, 0.0, -89.0, 2400.0, 13.0],
]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
		if a.begins_with("when="):
			when = a.trim_prefix("when=")
	DirAccess.make_dir_recursive_absolute("user://shots")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://arroyo_shots.json"))
	s = load("res://expansions/los-angeles-today/la.tscn" if when == "today" else "res://expansions/arroyo-avenue-1931/arroyo.tscn").instantiate()
	s.set("save_path", "user://arroyo_shots.json")
	root.add_child(s)
	_run.call_deferred()


func _shot(name: String) -> void:
	for k in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://shots/arroyo_%s_%s.png" % [when, name])
	print("shot ", when, " ", name)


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
		var at: Vector2 = s._xz(float(v[1]), float(v[2]))
		s._view_to(Vector3(at.x, 0, at.y), float(v[3]), float(v[4]), float(v[5]))
		s.env.fog_density = s.haze * clampf(2500.0 / float(v[5]), 0.06, 1.0)
		s._stream(true)
		for k in 64:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://arroyo_shots.json"))
	quit()
