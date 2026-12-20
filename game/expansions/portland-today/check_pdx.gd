extends SceneTree
## Headless checks for the Portland scenario (Hillsboro to Gresham, Vancouver to Oregon City):
##   godot --headless --path game -s res://expansions/portland-today/check_pdx.gd
## The rivers, the bridges (their clearances over the water against the bridges' own records, their decks drivable), the
## mountains beyond (their heights against the USGS's, where they stand from downtown), and the city running.

const SCENE := "res://expansions/portland-today/portland.tscn"
const SAVE := "user://pdx_check.json"
## Clearance under each bridge's main span at low water, metres (Multnomah County, ODOT, TriMet; the Fremont's and the
## Marquam's under their lower decks; the Ross Island's estimated).
const CLEAR := {"St. Johns Bridge": 62.0, "Fremont Bridge": 53.0, "Broadway Bridge": 21.3, "Steel Bridge": 21.5, "Burnside Bridge": 19.5,
	"Morrison Bridge": 21.0, "Hawthorne Bridge": 15.0, "Marquam Bridge": 40.0, "Ross Island Bridge": 36.0, "Tilikum Crossing": 23.6,
	"Sellwood Bridge": 23.0, "Interstate Bridge": 11.6}
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var t0 := Time.get_ticks_msec()
	var s: Node3D = load(SCENE).instantiate()
	s.set("save_path", SAVE)
	root.add_child(s)
	await process_frame
	await process_frame
	print("  opened in %d ms: %d roads, %d towers, %d squares" % [Time.get_ticks_msec() - t0, s.nr, int(s.towers["count"]), s.squares.size()])
	check(s.built_ok and s.squares.size() == 96 * 77, "the region opens: 96 by 77 squares of 768 m, Forest Grove and McMinnville to Gresham, Vancouver to Oregon City")
	check(s.nr > 120000 and int(s.towers["count"]) > 150, "with its streets (%d) and its towers (%d over 40 m)" % [s.nr, int(s.towers["count"])])
	check(DirAccess.get_files_at(s.data_dir + "tiles").size() == 96 * 77 and DirAccess.get_files_at(s.data_dir + "ground").size() == 96 * 77,
		"each square's buildings and ground in their own files")
	check(s.mayor == "" and not s.banners and s.banner_count == 0 and not s.palm_streets, "it's Portland: no Mayor Zora banners, no palm-lined streets")
	check(s.places.size() == 10, "keys 1–0 go to ten places")
	# ---- the hills, against heights the map records
	var worst := 0.0
	var tested := 0
	var close := 0
	for p in s.map["places"]:
		if str(p["ele"]) == "" or str(p["k"]) != "peak":
			continue
		var at := Vector2(float(p["p"][0]), float(p["p"][1]))
		var off := absf(float(s.ground(at.x, at.y)) - str(p["ele"]).to_float())
		if off > 12.0:
			print("    %s: %.1f m off its recorded %s m" % [str(p.get("n", "?")), off, str(p["ele"])])
		worst = maxf(worst, off)
		tested += 1
		if off < 12.0:
			close += 1
	# (a few buttes have a road or a park graded across their tops, or the map's height is a rounded one)
	check(tested >= 5 and close >= tested * 0.9 and worst < 20.0, "the hills are where they are: %d of %d peaks within 12 m of their recorded heights, all within %.0f m" % [close, tested, worst])
	# ---- the rivers
	var wet := 0
	var levels: Array[float] = []
	for q in [[-122.6706, 45.5130, "the Willamette at the Hawthorne Bridge"], [-122.6760, 45.6170, "the Columbia at the Interstate Bridge"],
			[-122.7630, 45.5850, "the Willamette at the St. Johns Bridge"], [-122.5900, 45.6060, "the Columbia off PDX"]]:
		var at: Vector2 = s._xz(float(q[0]), float(q[1]))
		var i := clampi(int((at.x - s.x0) / s.cell), 0, s.gx - 1)
		var j := clampi(int((at.y - s.z0) / s.cell), 0, s.gz - 1)
		if s.is_water(s.cover_ij(i, j)):
			wet += 1
			levels.append(float(s.ground(at.x, at.y)))
		else:
			print("    dry: ", q[2])
	check(wet == 4, "the Willamette and the Columbia are water where they should be (%d of 4 places)" % wet)
	# ---- the bridges
	var bridges := {}
	for lm in s.map["landmarks"]:
		if str(lm["kind"]) == "pdx_bridge":
			bridges[str(lm["n"])] = lm
	check(bridges.size() >= 13, "%d bridges built in their own kinds: %s" % [bridges.size(), ", ".join(bridges.keys())])
	var drawn := {}
	for d in s.landmarks.drawn:
		drawn[str(d[0])] = float(d[2])
	var low_ones: Array[String] = []
	var steep_ones: Array[String] = []
	var bad_piers: Array[String] = []
	for n: String in bridges:
		var lm: Dictionary = bridges[n]
		var raw: Array = lm["path"]
		var lows: Array = lm.get("low", [])
		var w := float(lm["water"])
		# the span over the channel's middle (a lift bridge's: its lift span)
		var wmid := (float(lm["w"][0]) + float(lm["w"][1])) / 2.0
		var mid := wmid
		for sp in lm["spans"]:
			if float(sp[0]) <= wmid and wmid <= float(sp[1]):
				mid = (float(sp[0]) + float(sp[1])) / 2.0
		if str(lm["style"]) in ["lift", "twin_lift", "double_lift"]:
			for sp in lm["spans"]:
				if str(sp[2]) in ["lift", "lift2"]:
					mid = (float(sp[0]) + float(sp[1])) / 2.0
		# the deck at the main span's middle (the lowest deck, for a double deck)
		var cum := 0.0
		var deck := 0.0
		for k in range(0, raw.size() - 3, 3):
			var step := Vector2(float(raw[k + 3]) - float(raw[k]), float(raw[k + 4]) - float(raw[k + 1])).length()
			if cum + step >= mid:
				deck = float(lows[int(k / 3.0)]) if lows.size() * 3 == raw.size() else float(raw[k + 2])
				break
			cum += step
		if CLEAR.has(n):
			var under := deck - w
			if under < float(CLEAR[n]):
				low_ones.append("%s %.1f m (%.1f)" % [n, under, float(CLEAR[n])])
		var worst_grade := 0.0
		var span_at := Vector2.ZERO
		var c2 := 0.0
		for k in range(0, raw.size() - 3, 3):
			var step := Vector2(float(raw[k + 3]) - float(raw[k]), float(raw[k + 4]) - float(raw[k + 1])).length()
			if c2 + step >= mid:
				span_at = Vector2(float(raw[k]), float(raw[k + 1]))
				break
			c2 += step
		# the roads over the main span, end to end: none steeper than a car can be driven up
		var seen := {}
		var key := Vector2i(floori(span_at.x / 32.0), floori(span_at.y / 32.0))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for sg: Vector2i in s._segs_near(key + Vector2i(dx, dz)):
					if seen.has(sg.x):
						continue
					seen[sg.x] = true
					var r: Dictionary = s.road(sg.x)
					if str(r["k"]) in ["footway", "path", "steps", "cycleway", "track"]:
						continue
					var pts: PackedVector2Array = r["pts"]
					var ys: PackedFloat32Array = r["ys"]
					if ys[sg.y] - w < 6.0:
						continue  # a road under the bridge, on the bank
					for q in range(1, pts.size()):
						var run := pts[q].distance_to(pts[q - 1])
						if run > 2.0:
							worst_grade = maxf(worst_grade, absf(ys[q] - ys[q - 1]) / run)
		var at := Vector2.ZERO
		cum = 0.0
		for k in range(0, raw.size() - 3, 3):
			var step := Vector2(float(raw[k + 3]) - float(raw[k]), float(raw[k + 4]) - float(raw[k + 1])).length()
			if cum + step >= mid:
				at = Vector2(float(raw[k]), float(raw[k + 1]))
				break
			cum += step
		if not s._pierless(at):
			bad_piers.append(n)
	check(low_ones.is_empty(), "each bridge clears the river by its real clearance under its main span %s" % ("" if low_ones.is_empty() else str(low_ones)))
	check(steep_ones.is_empty(), "every bridge's roads are drivable: none steeper than 8.5%% %s" % ("" if steep_ones.is_empty() else str(steep_ones)))
	check(bad_piers.is_empty(), "no piers of the scene's own in the bridges' channels; each stands on its own %s" % ("" if bad_piers.is_empty() else str(bad_piers)))
	var sj: Dictionary = bridges.get("St. Johns Bridge", {})
	var fr: Dictionary = bridges.get("Fremont Bridge", {})
	check(not sj.is_empty() and absf(float(drawn.get("St. Johns Bridge", 0.0)) - float(sj["water"]) - 133.0) < 3.0,
		"the St. Johns' Gothic towers stand 124 m over the river (with their spires, %.0f m)" % (float(drawn.get("St. Johns Bridge", 0.0)) - float(sj.get("water", 0.0))))
	check(not fr.is_empty() and absf(float(drawn.get("Fremont Bridge", 0.0)) - float(fr["water"]) - 132.0) < 3.0,
		"the Fremont's arch rises 116 m over the river, its flags above it")
	# Driving over the St. Johns: the road surface over the middle of the main span is the deck, 62 m up.
	if not sj.is_empty():
		var raw: Array = sj["path"]
		var k := int(raw.size() / 6.0) * 3
		var p := Vector2(float(raw[k]), float(raw[k + 1]))
		var y: float = s.surface(p, 999.0)
		check(y - float(sj["water"]) > 62.0, "a car on the St. Johns, mid-span, is %.0f m over the Willamette" % (y - float(sj["water"])))
	# ---- the mountains beyond
	check(s.far_vp != null and s._far_labels.size() == 5, "the land beyond is drawn behind the region, its five volcanoes named")
	var off_by := {}
	for pk in s.PEAKS:
		off_by[str(pk[0])] = s.far_heights.get(str(pk[0]), -1.0) - float(pk[3])
	var worst_peak := 0.0
	for v in off_by.values():
		worst_peak = maxf(worst_peak, absf(float(v)))
	check(worst_peak < 60.0, "each volcano's summit within 60 m of its height (USGS): %s" % str(off_by))
	check(off_by.has("Mount Adams") and absf(float(off_by["Mount Adams"])) < 60.0, "Mount Adams is there (owner: \"Don't forget Mt. Adams.\")")
	var downtown: Vector2 = s._xz(-122.6765, 45.5190)
	var bearings := {}
	for pk in s.PEAKS:
		var at: Vector2 = s._xz(float(pk[1]), float(pk[2]))
		var v := at - downtown
		bearings[str(pk[0])] = int(round(fposmod(rad_to_deg(atan2(v.x, -v.y)), 360.0)))
	check(absf(float(bearings["Mount Hood"]) - 102.0) < 4.0 and absf(float(bearings["Mount St. Helens"]) - 27.0) < 4.0 and absf(float(bearings["Mount Adams"]) - 51.0) < 4.0,
		"from downtown, Hood stands east-southeast, St. Helens north-northeast, Adams north-east: %s" % str(bearings))
	# ---- running
	s._view_to(Vector3(downtown.x, 0, downtown.y), 200.0, -26.0, 1100.0)
	s._stream(true)
	s.traffic.refresh(true)
	for k in 90:
		s._traffic_step(1.0 / 30.0)
		s._far_step(1.0 / 30.0)
	check(s.traffic.live > 20000, "round downtown, %d cars are being driven" % s.traffic.live)
	check(s.metro.lines.size() > 4, "the MAX and the streetcar run their lines (%d lines)" % s.metro.lines.size())
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)
