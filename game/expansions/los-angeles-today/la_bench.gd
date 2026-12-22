extends CanvasLayer
## A benchmark for a city on this engine (Los Angeles, Portland, Kettle Driver's editions): F9 in the scene, or
## `start(scene)`. It runs the same three views each time, with the frame rate uncapped, and reports for each how fast
## the picture is drawn and how much of the city is being worked: the cars the region *models* (a number: the busy
## afternoon's density over every road) against the cars actually *driven* round you (each one stepped and drawn), the
## squares drawn in full, the draw calls and triangles. The report is shown, copied to the clipboard and saved to
## user://bench_<time>.txt, so it can be sent on from any machine (the owner's MacBook Air is the one that matters).
##
## The views: the whole region from above; standing at street level downtown; moving through the city at 90 km/h
## (which brings new squares in as it goes). Each is given 4 s to settle and measured for 10 s.

const SETTLE := 4.0
const MEASURE := 10.0

var s: Node3D
var extra_passes: Array = []  # [[label, Callable]]: run the views again after each of these (Kettle Driver: its picture settings)
var first_label := ""  # what the first pass is called, when there are others
var done: Callable  # called with the report's text when it's over
var report := ""

var _label: Label
var _stage := ""
var _times := PackedFloat32Array()
var _measuring := false
var _move := Vector2.ZERO
var _was_drive := false
var _vsync := 0
var _max_fps := 0
var _rows: Array = []


static func start(scene: Node3D, passes: Array = [], when_done := Callable(), first := "") -> Node:
	var b: CanvasLayer = load("res://expansions/los-angeles-today/la_bench.gd").new()
	b.s = scene
	b.extra_passes = passes
	b.first_label = first
	b.done = when_done
	scene.add_child(b)
	return b


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = -90.0
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	_run.call_deferred()


func _process(delta: float) -> void:
	if _move != Vector2.ZERO:
		var p: Vector3 = s.rig.position + Vector3(_move.x, 0, _move.y) * delta
		p.x = clampf(p.x, s.x0 + 800.0, s.x0 + s.nx * s.square - 800.0)
		p.z = clampf(p.z, s.z0 + 800.0, s.z0 + s.nz * s.square - 800.0)
		s.rig.position = Vector3(p.x, s.ground(p.x, p.z), p.z)
		s.rig._apply()
	if _measuring:
		_times.append(delta * 1000.0)


func _wait(t: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < t * 1000.0:
		await get_tree().process_frame


func _view(view: String, pass_label: String) -> void:
	_stage = view
	_label.text = "Benchmark%s: %s (settling)" % [pass_label, view]
	await _wait(SETTLE)
	var t0 := Time.get_ticks_msec()
	while not (s._queue as Array).is_empty() and Time.get_ticks_msec() - t0 < 30000 and _move == Vector2.ZERO:
		await get_tree().process_frame  # (a slow machine is given till the squares in view are all drawn)
	_label.text = "Benchmark%s: %s (measuring)" % [pass_label, view]
	_times.clear()
	_measuring = true
	await _wait(MEASURE)
	_measuring = false
	var a := Array(_times)
	a.sort()
	var n := maxi(a.size(), 1)
	var sum := 0.0
	for v in a:
		sum += v
	var worst1 := 0.0  # the mean of the slowest 1% of frames
	var k := maxi(int(n * 0.01), 1)
	for i in k:
		worst1 += a[n - 1 - i] if a.size() > i else 0.0
	var t1 := Time.get_ticks_usec()
	for i in 20:  # what the driven cars cost the processor, apart from the picture
		s._traffic_step(1.0 / 30.0)
	var traffic_ms := (Time.get_ticks_usec() - t1) / 20000.0
	_rows.append({"pass": pass_label, "traffic": traffic_ms, "view": view, "frames": a.size(), "fps": 1000.0 * n / maxf(sum, 0.001), "ms": sum / n,
		"low1": 1000.0 / maxf(worst1 / k, 0.001), "worst": a[n - 1] if not a.is_empty() else 0.0,
		"driven": int(s.traffic.get("live")), "detail": s._detailed.size(),
		"draws": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"tris": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)),
		"vram": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1e6,
		"ram": OS.get_static_memory_usage() / 1e6})


func _views(pass_label: String) -> void:
	var c := Vector3(s.x0 + s.nx * s.square / 2.0, 0, s.z0 + s.nz * s.square / 2.0)
	_move = Vector2.ZERO
	s._view_to(c, 0.0, -62.0, maxf(s.nx, s.nz) * s.square * 0.6)
	await _view("the whole region from above", pass_label)
	var pl: Array = s.places[mini(1, s.places.size() - 1)] if str(s.places[0][0]) != "Downtown and the waterfront" else s.places[0]
	var p: Vector2 = s._xz(float(pl[1]), float(pl[2]))
	s._view_to(Vector3(p.x, 0, p.y), 200.0, -12.0, 40.0)
	await _view("street level, %s" % str(pl[0]).get_slice(":", 0), pass_label)
	_move = Vector2(-0.6, 0.8).normalized() * 25.0
	await _view("moving through the city at 90 km/h", pass_label)
	_move = Vector2.ZERO


func _run() -> void:
	_was_drive = s.mode == "drive"
	if _was_drive:
		s.toggle_drive()
	_vsync = DisplayServer.window_get_vsync_mode()
	_max_fps = Engine.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var back: Vector3 = s.rig.position
	await _views(first_label)
	for ep in extra_passes:
		(ep[1] as Callable).call()
		await _views(" [%s]" % ep[0])
	DisplayServer.window_set_vsync_mode(_vsync)
	Engine.max_fps = _max_fps
	s.rig.position = back
	s.rig._apply()
	report = _text()
	print(report)
	var f := FileAccess.open("user://bench_%s.txt" % Time.get_datetime_string_from_system().replace(":", "-"), FileAccess.WRITE)
	if f != null:
		f.store_string(report)
		f.close()
	DisplayServer.clipboard_set(report)
	_label.text = ""
	if _was_drive:
		s.toggle_drive()
	if done.is_valid():
		done.call(report)
	else:
		_show()


func _text() -> String:
	var size := get_viewport().get_visible_rect().size
	var t := "BENCHMARK · %s · %s\n" % [s.title_line, Time.get_datetime_string_from_system()]
	t += "Machine: %s · %s (%d threads) · %s\n" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count(), OS.get_model_name()]
	t += "Graphics: %s (%s) · %s · %s\n" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_method()]
	t += "Picture: %d x %d (window %s) · Godot %s%s\n" % [int(size.x), int(size.y), str(DisplayServer.window_get_size()), Engine.get_version_info()["string"], " · in a browser: the frame rate is capped by the browser" if OS.has_feature("web") else " · frame rate uncapped for the test"]
	t += "The region: %d squares of %d m (%d with ground of their own) · %d roads · %s cars MODELLED on its roads · up to %s can be DRIVEN at once, within %d m of where you look · detail drawn within %d m\n" % [
		s.squares.size(), int(s.square), s.g_has.count(1), s.nr, _n(int(s.traffic.get("region_cars"))), _n(int(s.traffic.get("n"))), int(s.traffic.get("ZONE")), int(s.detail_reach)]
	if s.has_meta("opened_ms"):
		t += "Opened in %.1f s\n" % (float(s.get_meta("opened_ms")) / 1000.0)
	t += "\n%-66s %7s %8s %8s %9s %8s %10s %7s %7s %8s %7s %7s\n" % ["view", "fps", "ms/frame", "1% low", "worst ms", "DRIVEN", "traffic ms", "squares", "draws", "tris", "VRAM MB", "RAM MB"]
	for r in _rows:
		t += "%-66s %7.1f %8.1f %8.1f %9.1f %8s %10.1f %7d %7d %8s %7.0f %7.0f\n" % [(str(r["view"]) + str(r["pass"])).left(66), r["fps"], r["ms"], r["low1"], r["worst"], _n(r["driven"]), r["traffic"], r["detail"], r["draws"], _n(r["tris"]), r["vram"], r["ram"]]
	t += "\n(fps: frames a second over %d s. 1%% low: the rate of the slowest 1%% of frames. DRIVEN: cars being stepped and drawn at the end of the view; the rest of the MODELLED cars are a count, not a cost. traffic ms: the processor's time to move the driven cars one step, apart from drawing. Saved in the game's user folder as bench_<time>.txt and copied to the clipboard.)\n" % int(MEASURE)
	return t


static func _n(v: int) -> String:
	var t := str(v)
	var out := ""
	while t.length() > 3:
		out = "," + t.right(3) + out
		t = t.left(t.length() - 3)
	return t + out


func _show() -> void:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	sb.set_content_margin_all(18)
	sb.set_corner_radius_all(8)
	pc.add_theme_stylebox_override("panel", sb)
	add_child(pc)
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	var te := TextEdit.new()
	te.text = report
	te.editable = false
	te.custom_minimum_size = Vector2(1120, 420)
	te.add_theme_font_size_override("font_size", 12)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "Courier New", "monospace"])
	te.add_theme_font_override("font", mono)
	vb.add_child(te)
	var b := Button.new()
	b.text = "Close (the report is on the clipboard, and saved)"
	b.pressed.connect(queue_free)
	vb.add_child(b)
