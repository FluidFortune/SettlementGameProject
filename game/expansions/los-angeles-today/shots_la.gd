extends SceneTree
## Renders the Los Angeles scenario (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/los-angeles-today/shots_la.gd [-- only=3,7]
## Shots go to user://shots/la_*.png. The city is the map's; the cars are the running traffic.

var s: Node3D
var only: Array = []
const SHOTS := [
	["1_from_griffith_park_to_downtown", -1420, -3200, 152, -16, 900, 15.5],
	["2_dodger_stadium_in_chavez_ravine", 4100, 1560, 210, -30, 650, 16.0],
	["3_downtown_from_echo_park", 2250, 1640, 150, -12, 700, 16.5],
	["4_silver_lake_reservoir", 2100, -1350, 30, -32, 800, 15.0],
	["5_the_101_through_hollywood", -3420, -1700, 60, -20, 260, 15.0],
	["6_the_four_level_interchange", 3520, 2950, 200, -45, 420, 14.0],
	["7_los_feliz_and_the_hills", -900, -2200, 0, -22, 1400, 15.5],
	["8_hollywood_hills_and_the_cahuenga_pass", -4500, -2600, 120, -24, 900, 15.0],
	["9_the_whole_map", 0, 0, 0, -62, 9500, 14.0],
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
		s._view_to(Vector3(float(v[1]), 0, float(v[2])), float(v[3]), float(v[4]), float(v[5]))
		s._stream(true)
		for k in 40:
			s._traffic_step(0.1)
		s._update_hud()
		await _shot(str(v[0]))
	if only.is_empty() or only.has("10"):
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
		await _shot("10_driving_on_sunset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_shots.json"))
	quit()
