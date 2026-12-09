extends SceneTree
## Renders the Hill Valley Scenario from a fresh town (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/larkin-hollow-1955/shots_larkin.gd [-- only=3,7]
## Shots go to user://shots/hill_valley_*.png. Nothing is posed: the town is the generated one,
## what's built is built by the game's own crews over game time, and the traffic is wherever the
## running scene has it.

var s: Node3D
var only: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
	DirAccess.make_dir_recursive_absolute("user://shots")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://larkin_shots.json"))
	s = load("res://expansions/larkin-hollow-1955/larkin.tscn").instantiate()
	s.set("save_path", "user://larkin_shots.json")
	root.add_child(s)
	_run.call_deferred()


func _view(x: float, z: float, yaw: float, pitch: float, dist: float, hour: float) -> void:
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + hour * 60.0
	s.rig.chase = null
	s.rig.position = Vector3(x, s.ground(x, z), z)
	s.rig.yaw_deg = yaw
	s.rig.pitch_deg = pitch
	s.rig.distance = dist
	s.rig._apply()


## To the next weekday morning, so crews are at work in the picture.
func _working_morning() -> void:
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + 10.5 * 60.0
	while not s.working_hours():
		s.state["t_min"] = float(s.state["t_min"]) + 1440.0


func _shot(name: String) -> void:
	if not only.is_empty() and not only.has(name.split("_")[0]):
		return
	for k in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://shots/hill_valley_%s.png" % name)
	print("shot ", name)


func _run() -> void:
	for k in 5:
		await process_frame
	var bd = s.build
	s.state["speed"] = 1
	_view(215, 120, 55, -24, 120, 15.5)
	await _shot("1_square_with_keys")
	s._hud_help.visible = false
	_view(140, 60, 20, -55, 1250, 14.5)
	await _shot("2_overview")
	s.state["t_min"] = 2.0 * 1440.0
	_working_morning()
	_view(300, -700, 200, -38, 260, 10.5)
	await _shot("3_cedar_heights")
	# A boulevard with a bend, planned: the panel and the build bar.
	s.state["t_min"] = 100.0 * 1440.0
	bd.toggle_bar()
	bd.pick_tool("boulevard")
	for p in [Vector2(-120, 600), Vector2(-120, 760), Vector2(-20, 880)]:
		bd.click(p)
	bd.finish_route()
	_view(-90, 740, 20, -50, 300, 11.0)
	await _shot("4_boulevard_plan")
	bd.approve()
	bd.pick_tool("residential")
	bd.click(Vector2(600, 600))
	bd.click(Vector2(840, 830))
	bd.approve()
	bd.pick_tool("freeway")
	for p in [Vector2(-700, 560), Vector2(500, 560), Vector2(1100, 300)]:
		bd.click(p)
	bd.finish_route()
	_view(300, 520, 25, -45, 520, 11.0)
	await _shot("5_freeway_plan")
	bd.approve()
	bd.pick_tool("ramp")
	bd.click(Vector2(0, 560))
	bd.click(Vector2(140, 610))
	bd.approve()
	bd.pick_tool("ramp")
	bd.click(Vector2(-200, 560))
	bd.click(Vector2(-340, 624))
	bd.approve()
	bd.pick_tool("street")
	bd.click(Vector2(504, 608))
	bd.click(Vector2(600, 632))
	bd.finish_route()
	bd.approve()
	bd.pick_tool("backroad")
	for p in [Vector2(640, 896), Vector2(640, 850), Vector2(720, 830)]:
		bd.click(p)
	bd.finish_route()
	bd.approve()
	bd.pick_tool("backroad")
	bd.click(Vector2(-340, 624))
	bd.click(Vector2(-248, 608))
	bd.finish_route()
	bd.approve()
	bd.toggle_bar()
	for d in 200:
		s.advance(1440.0)
	_working_morning()
	bd.stale()
	_view(420, 560, 300, -22, 190, 10.5)
	_working_morning()
	await _shot("6_freeway_going_up_at_the_bend")
	for d in 260:
		s.advance(1440.0)
	bd.stale()
	for k in 600:
		s.traffic.step(0.25)
	_view(250, 565, 50, -32, 210, 15.5)
	for k in 40:
		await process_frame
	await _shot("7_interchange_and_traffic")
	_view(60, 590, 150, -28, 120, 15.5)
	await _shot("8_ramp_placed_by_hand")
	_view(128, 578, 115, -24, 62, 15.5)
	await _shot("20_merge_lane_at_an_exit")
	_view(-170, 578, 245, -24, 70, 15.5)
	await _shot("21_merge_lane_at_an_entry")
	_view(280, 560, 0, -62, 230, 15.5)
	await _shot("22_interchange_from_above")
	_view(690, 720, 20, -42, 260, 12.0)
	await _shot("9_zone_slant_street_and_bent_backroad")
	_view(-60, 770, 30, -40, 230, 12.0)
	await _shot("10_boulevard_with_a_bend")
	s.kettle.position = Vector3(-845.0, s.ground(-845.0, 560.0) + 0.15, 560.0)
	s.kettle.rotation = Vector3(0.0, -PI / 2.0, 0.0)
	s._set_mode("drive", false)
	s.rig.pitch_deg = -14.0
	s.rig.distance = 20.0
	for k in 330:
		s.drive_step(1.0 / 30.0, 0.8, 0.0)
		if k > 250:
			await process_frame
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + 16.5 * 60.0
	await _shot("11_the_kettle_on_the_freeway")
	s.kettle_speed = 0.0
	s._set_mode("free", false)
	_view(-780, 580, 300, -26, 170, 12.0)
	await _shot("12_end_piece_and_temporary_roadway")
	_view(250, 150, 60, -18, 150, 20.5)
	await _shot("13_square_at_night")
	# The monorail option: a line on the boulevard and one on the freeway, with all four kinds of station.
	s.mono.toggle()
	bd.toggle_bar()
	bd.pick_tool("monorail")
	bd.click(Vector2(-120, 620))
	bd.click(Vector2(-30, 868))
	bd.approve()
	bd.pick_tool("st_stop")
	bd.click(Vector2(-120, 680))
	bd.approve()
	bd.pick_tool("st_main")
	bd.click(Vector2(-78, 806))
	_view(-90, 760, 60, -38, 190, 11.0)
	await _shot("14_main_station_plan")
	bd.approve()
	bd.pick_tool("monorail")
	bd.click(Vector2(-640, 560))
	bd.click(Vector2(-240, 560))
	bd.approve()
	bd.pick_tool("st_parkride")
	bd.click(Vector2(-320, 530))
	bd.approve()
	bd.pick_tool("st_frontage")
	bd.click(Vector2(-500, 560))
	bd.approve()
	bd.toggle_bar()
	for d in 24:
		s.advance(1440.0)
	_working_morning()
	bd.stale()
	_view(-100, 740, 70, -26, 150, 10.5)
	_working_morning()
	await _shot("15_monorail_going_up")
	for d in 90:
		s.advance(1440.0)
	bd.stale()
	for k in 200:
		s.mono.frame(0.25, true)
		s.traffic.step(0.25)
	_view(-95, 745, 65, -24, 150, 15.0)
	await _shot("16_boulevard_line_and_stations")
	_view(-118, 684, 100, -14, 60, 15.0)
	await _shot("17_street_stop_close")
	_view(-330, 545, 200, -30, 150, 15.0)
	await _shot("18_park_and_ride")
	_view(-500, 565, 20, -26, 150, 15.0)
	await _shot("19_frontage_road_station")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://larkin_shots.json"))
	quit()
