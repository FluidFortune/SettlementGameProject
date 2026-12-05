extends SceneTree
## Renders the Hill Valley Scenario prototype from a fresh town (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##       -s res://expansions/larkin-hollow-1955/shots_larkin.gd
## Shots go to user://shots/hill_valley_*.png. Nothing is posed: the town is the generated one,
## the traffic and crews are where the running scene has them.

var s: Node3D


func _initialize() -> void:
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


func _shot(name: String) -> void:
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://shots/hill_valley_%s.png" % name)
	print("shot ", name)


func _run() -> void:
	for k in 5:
		await process_frame
	s.state["speed"] = 1
	s._hud_help.visible = false
	_view(140, 60, 20, -55, 1250, 14.5)
	await _shot("1_overview")
	_view(215, 120, 55, -24, 120, 15.5)
	await _shot("2_square")
	_view(300, -700, 200, -38, 260, 10.5)
	s.state["t_min"] = 2.0 * 1440.0 + 10.5 * 60.0  # a Monday, crews at work
	await _shot("3_cedar_heights")
	_view(210, -560, 120, -20, 70, 10.5)
	s.state["t_min"] = 2.0 * 1440.0 + 10.5 * 60.0
	await _shot("4_old_cedar_and_framing")
	s.state["t_min"] = 2.0 * 1440.0 + 16.8 * 60.0
	s._set_mode("drive", false)
	s.rig.pitch_deg = -18.0
	s.rig.distance = 18.0
	for k in 150:
		s.drive_step(1.0 / 30.0, 1.0, 0.0)
	for k in 40:
		s.drive_step(1.0 / 30.0, 0.6, 0.0)
		await process_frame
	await _shot("5_kettle_on_main_street")
	s.kettle_speed = 0.0
	s._set_mode("free", false)
	_view(250, 150, 60, -18, 150, 20.5)
	await _shot("6_square_at_night")
	s._train_t = 50.0
	_view(-640, 990, 200, -26, 200, 11.0)
	await _shot("7_depot_and_train")
	_view(400, 1130, 330, -22, 130, 17.5)
	await _shot("8_highway_strip")
	# Building: plan a freeway, watch it go up.
	s._train_t = -100.0
	var bd = s.build
	s.state["t_min"] = 30.0 * 1440.0 + 10.0 * 60.0
	bd.toggle_bar()
	bd.pick_tool("freeway")
	for p in [Vector2(-700, 560), Vector2(500, 560), Vector2(1100, 300)]:
		bd.click(p)
	bd.finish_route()
	_view(150, 560, 30, -42, 420, 11.0)
	await _shot("9_freeway_plan")
	bd.approve()
	bd.pick_tool("residential")
	bd.click(Vector2(600, 600))
	bd.click(Vector2(840, 830))
	bd.approve()
	bd.toggle_bar()
	for d in 75:
		s.advance(1440.0)
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0
	while not s.working_hours():
		s.state["t_min"] = float(s.state["t_min"]) + 60.0
	s.state["t_min"] = float(s.state["t_min"]) + 3.5 * 60.0
	bd._works_dirty = true
	_view(-150, 560, 35, -24, 160, 0.0)
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + 10.5 * 60.0
	await _shot("10_freeway_going_up")
	for d in 330:
		s.advance(1440.0)
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + 15.5 * 60.0
	bd._works_dirty = true
	_view(280, 560, 50, -30, 230, 15.5)
	for k in 40:
		await process_frame
	await _shot("11_freeway_interchange")
	_view(720, 715, 20, -40, 200, 12.0)
	await _shot("12_new_zone")
	_view(-760, 590, 300, -26, 170, 12.0)
	await _shot("13_end_piece_and_temporary_roadway")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://larkin_shots.json"))
	quit()
