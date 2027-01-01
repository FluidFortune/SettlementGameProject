## The country round the valley, as a map in the Land section (step 61). Two scales: the land round the valley
## (the nine squares, with the creek, the valley floor, the road and the houses), and the country (the creek from
## its head to the river, the line of its watershed, the road's two ends). It draws what the region record holds
## (data/world/region.json, "country") and what stands in the valley. Nothing on it can be pressed yet.
extends Control

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Units = preload("res://scripts/ui/units.gd")

var sim
## false: the land round the valley. true: the country, from the creek's head to the river.
var wide := false:
	set(v):
		wide = v
		queue_redraw()

const GROUND := Color("#16262a")
const HOME := Color("#22383a")
const FLOOR := Color(0.37, 0.89, 0.63, 0.16)
const SHED := Color(0.3, 0.85, 1.0, 0.07)
const ROAD := Color("#c9a070")
const SHORT := {"zone_-1_-1": "NW heights", "zone_0_-1": "Upper creek", "zone_1_-1": "NE heights", "zone_-1_0": "West ridge", "zone_0_0": "The valley",
	"zone_1_0": "East ridge", "zone_-1_1": "SW heights", "zone_0_1": "Lower creek", "zone_1_1": "SE heights"}


func _init() -> void:
	custom_minimum_size = Vector2(290, 262)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if sim == null or sim.terrain == null or not sim.terrain.country_on:
		return
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.SUNK)
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.RULE2, false, 1.0)
	if wide:
		_draw_country()
	else:
		_draw_land()


func _text(at: Vector2, text: String, color: Color, px := 10, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(UiTheme.sans(), at, text, align, width, px, color)


func _text_width(text: String, px := 10) -> float:
	return UiTheme.sans().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _dist(km: float) -> String:
	return sim.Country.distance_text(km, Units.is_metric())


# --- The land round the valley: the nine squares --------------------------------------------

func _draw_land() -> void:
	var t = sim.terrain
	var span: Vector2 = t.country_max - t.country_min
	var pad_top := 20.0
	var pad_bottom := 22.0
	var side := minf(size.x - 16.0, size.y - pad_top - pad_bottom)
	var o := Vector2((size.x - side) / 2.0, pad_top)
	var k := side / span.x
	var to := func(x: float, z: float) -> Vector2: return o + Vector2(x - t.country_min.x, z - t.country_min.y) * k
	draw_rect(Rect2(o, Vector2(side, side)), GROUND)
	# the valley floor: the flats along the creek, wider in the meadows below
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var creek := PackedVector2Array()
	var z: float = t.country_min.y
	while z <= t.country_max.y + 0.01:
		var cx: float = t.creek_x(z)
		var gen: float = t.anchor.x + t.creek_base_x + t._bend(z)
		var fw: float = t.floor_width(gen, z) if t.beyond(gen, z) > 0.0 else t.terrace_at
		left.append(to.call(gen - fw, z))
		right.append(to.call(gen + fw, z))
		creek.append(to.call(cx, z))
		z += 24.0
	for i in left.size() - 1:
		draw_colored_polygon(PackedVector2Array([left[i], right[i], right[i + 1], left[i + 1]]), FLOOR)
	# the squares
	for zn in sim.Country.zones(sim):
		var zo: Dictionary = zn.get("origin", {})
		var r := Rect2(to.call(float(zo.get("x", 0)), float(zo.get("z", 0))), Vector2.ONE * float(zn.get("size_m", 768)) * k)
		var home: bool = str(zn.get("id", "")) == str(sim.active_zone)
		if home:
			draw_rect(r, Color(UiTheme.GOLD, 0.1))
		draw_rect(r, UiTheme.GOLD if home else UiTheme.RULE, false, 1.0)
	draw_polyline(creek, UiTheme.CYAN, 1.5, true)
	# the road: the valley's own, and going on from its two ends
	var road: Array = sim.Country.valley_road(sim)
	if not road.is_empty():
		var lines: Array = [road]
		lines.append_array(sim.Country.far_road(sim))
		for line in lines:
			var pl := PackedVector2Array()
			for p in line:
				pl.append(to.call((p as Vector2).x, (p as Vector2).y))
			draw_polyline(pl, ROAD, 1.2, true)
	# the houses: the household's own in gold, the others plain
	for b in sim.all_buildings():
		if not str(b.get("type", "")) in ["homestead", "log_cabin", "trading_post", "store"] or str(b.get("status", "complete")) != "complete":
			continue
		var p: Dictionary = b.get("position", {})
		var ours: bool = str(b.get("id", "")) == str(sim.household.home)
		draw_circle(to.call(float(p.get("x", 0)), float(p.get("z", 0))), 2.4 if ours else 1.6, UiTheme.GOLD if ours else UiTheme.INK2)
	# names
	for zn in sim.Country.zones(sim):
		var zo2: Dictionary = zn.get("origin", {})
		var name: String = SHORT.get(str(zn.get("id", "")), str(zn.get("name", "")))
		var home2: bool = str(zn.get("id", "")) == str(sim.active_zone)
		var c: Vector2 = to.call(float(zo2.get("x", 0)), float(zo2.get("z", 0)))
		# (the creek and the road run down the middle squares: their names are set in two lines, clear of them)
		var parts: PackedStringArray = name.split(" ") if int(zn.get("grid", [0, 0])[0]) == 0 else PackedStringArray([name])
		for n in parts.size():
			_text(c + Vector2(4.0, 11.0 + 10.0 * n), parts[n], UiTheme.GOLD if home2 else UiTheme.INK3, 9)
	# where the creek and the road go on to
	var ends: Dictionary = sim.Country.road_ends(sim)
	var narrows: Dictionary = sim.Country.place(sim, "narrows")
	var river: Dictionary = sim.Country.place(sim, "river")
	var top := "↑ %s %s" % [str(narrows.get("name", "the creek's head")) + ("" if sim.Finding.at_least(sim, "narrows", "seen") else ", by report,"), _dist(float(narrows.get("km", 0.0)))]
	var bottom := "↓ %s %s" % [str(river.get("name", "the river")), _dist(float(river.get("km", 0.0)))]
	if not road.is_empty():
		top += "  ·  %s %s" % [str((ends["up"] as Dictionary).get("name", "")), _dist(float((ends["up"] as Dictionary).get("km", 0.0)))]
		bottom += "  ·  %s %s" % [str((ends["down"] as Dictionary).get("name", "")), _dist(float((ends["down"] as Dictionary).get("km", 0.0)))]
	_text(Vector2(o.x, 13.0), top, UiTheme.INK2, 10)
	_text(Vector2(o.x, o.y + side + 15.0), bottom, UiTheme.INK2, 10)
	_draw_sites(func(p: Vector2) -> Vector2: return to.call(p.x, p.y), Rect2(o, Vector2(side, side)), true)
	_scale_bar(Vector2(o.x + side - 6.0, o.y + side - 8.0), k * 1000.0)
	_north(Vector2(o.x + side - 12.0, o.y + 16.0))


# --- The country: from the creek's head to the river ---------------------------------------

func _draw_country() -> void:
	var c: Dictionary = sim.Country.C(sim)
	var t = sim.terrain
	var mid: Vector2 = sim.Country.middle(sim)
	# the sketch's frame, in kilometres east and south of the valley's middle
	var lo := Vector2(-7.4, -7.5)
	var hi := Vector2(7.4, 8.3)
	var pad := 8.0
	var k := minf((size.x - pad * 2.0) / (hi.x - lo.x), (size.y - pad * 2.0) / (hi.y - lo.y))
	# (the panel is wider than the sketch is tall: more of the country is shown to east and west)
	var half_w := maxf((size.x - pad * 2.0) / k / 2.0, hi.x)
	lo.x = -half_w
	hi.x = half_w
	var o := Vector2((size.x - (hi.x - lo.x) * k) / 2.0, (size.y - (hi.y - lo.y) * k) / 2.0)
	var to := func(p) -> Vector2: return o + (Vector2(float(p[0]), float(p[1])) - lo) * k
	var frame := Rect2(o, (hi - lo) * k)
	draw_rect(frame, GROUND)
	# the watershed: what drains to the valley
	var shed := PackedVector2Array()
	for p in c.get("watershed", []):
		shed.append(to.call(p))
	if shed.size() >= 3:
		draw_colored_polygon(shed, SHED)
		for i in shed.size():
			_dashes(shed[i], shed[(i + 1) % shed.size()], Color(UiTheme.CYAN, 0.55))
	# the river
	var river := PackedVector2Array()
	for p in (c.get("river", {}) as Dictionary).get("line", []):
		river.append(to.call(p))
	if river.size() >= 2:
		draw_polyline(_clip(river, frame), Color(UiTheme.CYAN, 0.9), 3.0, true)
	# the creek: above the squares, through them, and down to the river
	var creek: Dictionary = c.get("creek", {})
	var line := PackedVector2Array()
	var up: Array = (creek.get("line_up", []) as Array).duplicate()
	up.reverse()
	for p in up:
		line.append(to.call(p))
	var z: float = t.country_min.y
	while z <= t.country_max.y + 0.01:
		line.append(to.call([(t.creek_x(z) - mid.x) / 1000.0, (z - mid.y) / 1000.0]))
		z += 96.0
	for p in creek.get("line_down", []):
		line.append(to.call(p))
	draw_polyline(line, UiTheme.CYAN, 1.5, true)
	# the road, to its two ends
	var road: Dictionary = c.get("road", {})
	var rl := PackedVector2Array()
	var ru: Array = (road.get("line_up", []) as Array).duplicate()
	ru.reverse()
	for p in ru:
		rl.append(to.call(p))
	for p in road.get("line_down", []):
		rl.append(to.call(p))
	var cut: bool = not sim.Country.valley_road(sim).is_empty()
	var shown_end := o + frame.size
	if rl.size() >= 2:
		var shown := _clip(rl, frame)
		if shown.size() >= 1:
			shown_end = shown[shown.size() - 1]
		if cut:
			draw_polyline(shown, ROAD, 1.3, true)
		else:
			for i in shown.size() - 1:
				_dashes(shown[i], shown[i + 1], Color(ROAD, 0.7))
	# the nine squares, the valley among them
	var sq := Rect2(to.call([(t.country_min.x - mid.x) / 1000.0, (t.country_min.y - mid.y) / 1000.0]), (t.country_max - t.country_min) / 1000.0 * k)
	draw_rect(sq, UiTheme.RULE, false, 1.0)
	var third := sq.size / 3.0
	draw_rect(Rect2(sq.position + third, third), UiTheme.GOLD)
	# names (the narrows is one of the country's sites: it is drawn with them, as well as it is known)
	var ends: Dictionary = sim.Country.road_ends(sim)
	for id in ["creek_head"]:
		var pl: Dictionary = sim.Country.place(sim, id)
		if pl.is_empty():
			continue
		var at: Vector2 = to.call([pl.get("x_km", 0.0), pl.get("z_km", 0.0)])
		draw_circle(at, 1.8, UiTheme.INK2)
		_text(at + Vector2(5.0, 3.0), str(pl.get("name", "")), UiTheme.INK2, 9)
	_draw_sites(func(p: Vector2) -> Vector2: return to.call([(p.x - mid.x) / 1000.0, (p.y - mid.y) / 1000.0]), frame, false)
	_text(sq.position + Vector2(sq.size.x + 5.0, sq.size.y / 2.0 + 3.0), "the valley", UiTheme.GOLD, 9)
	if river.size() >= 2:
		_text(to.call([lo.x + 0.4, 7.6]), str((c.get("river", {}) as Dictionary).get("name", "the river")), Color(UiTheme.CYAN, 0.9), 9)
	_text(to.call([4.1, -3.3]), "its watershed", Color(UiTheme.CYAN, 0.7), 9)
	var up_end: Dictionary = ends["up"]
	var down_end: Dictionary = ends["down"]
	var how := "" if cut else " (no road yet)"
	_text(Vector2(o.x + 4.0, o.y + 12.0), "↖ %s %s%s" % [str(up_end.get("name", "")), _dist(float(up_end.get("km", 0.0))), how], ROAD, 10)
	# (the road's lower end: named in the corner it makes for, to the right of where the road and the river leave)
	var dn := "%s %s ↘" % [str(down_end.get("name", "")), _dist(float(down_end.get("km", 0.0)))]
	var dn_x := o.x + frame.size.x - _text_width(dn) - 6.0
	var dn_y := o.y + frame.size.y - 6.0
	if shown_end.x > dn_x - 8.0:
		dn_y -= 30.0  # (a narrow panel: the name goes above the lines instead)
	_text(Vector2(dn_x, dn_y), dn, ROAD, 10)
	_scale_bar(Vector2(o.x + frame.size.x - 6.0, o.y + 16.0), k * (1.0 if Units.is_metric() else 1.609344), true)


## The country's sites, as well as the valley knows them (step 62). One seen is a mark at its place with its name;
## one measured has a ring round the mark; one only heard of is a question mark in the middle of the square it is
## said to lie in (a rumour has a direction, not a place). Nothing is drawn of a site nobody has heard of.
## near: the map of the nine squares (names are written); far: the country to the river (marks only, but for the
## narrows, which is beyond the squares).
func _draw_sites(to: Callable, frame: Rect2, near: bool) -> void:
	var F = sim.Finding
	for s in F.all(sim):
		var lvl: String = F.level(sim, str(s["id"]))
		if lvl == "":
			continue
		var beyond_squares: bool = s.has("place")
		var name := str(s.get("name", "")).trim_prefix("the ")
		var at: Vector2 = to.call(F.position(sim, s))
		if lvl == "heard" and not beyond_squares:
			# the middle of its square, a little off so that two rumours in one square don't sit on each other
			for zn in sim.Country.zones(sim):
				if str(zn.get("id", "")) == str(s.get("zone", "")):
					var zo: Dictionary = zn.get("origin", {})
					var half := float(zn.get("size_m", 768)) / 2.0
					var nudge := Vector2(0.0, 90.0 if str(s["id"]).hash() % 2 == 0 else -90.0)
					at = to.call(Vector2(float(zo.get("x", 0)) + half, float(zo.get("z", 0)) + half) + nudge)
		if not frame.grow(2.0).has_point(at):
			continue
		var color: Color = UiTheme.INK2 if lvl == "heard" else UiTheme.INK
		if lvl == "heard":
			draw_arc(at, 4.0, 0.0, TAU, 16, Color(color, 0.8), 1.0, true)
			_text(at + Vector2(-2.5, 3.5), "?", color, 9)
		else:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3.5), at + Vector2(3.5, 0), at + Vector2(0, 3.5), at + Vector2(-3.5, 0)]), color)
			if lvl == "measured":
				draw_arc(at, 6.0, 0.0, TAU, 20, color, 1.0, true)
		if near or beyond_squares:
			var label := name + ("?" if lvl == "heard" else "")
			var w := _text_width(label, 9)
			var lx := at.x + 7.0 if at.x + 9.0 + w < frame.end.x else at.x - 7.0 - w
			draw_rect(Rect2(lx - 2.0, at.y - 5.5, w + 4.0, 11.0), Color(UiTheme.SUNK, 0.82))
			_text(Vector2(lx, at.y + 3.0), label, color if lvl != "heard" else Color(color, 0.9), 9)


## A polyline kept to the points inside a frame (the sketch's lines run on past its edge).
func _clip(line: PackedVector2Array, frame: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size():
		var p := line[i]
		if frame.has_point(p):
			out.append(p)
		elif i > 0 and frame.has_point(line[i - 1]):
			out.append(_to_edge(line[i - 1], p, frame))
		elif i + 1 < line.size() and frame.has_point(line[i + 1]):
			out.append(_to_edge(line[i + 1], p, frame))
	return out


## The point where the way from a point inside a frame to one outside it crosses the frame's edge.
func _to_edge(inside: Vector2, outside: Vector2, frame: Rect2) -> Vector2:
	var lo := 0.0
	var hi := 1.0
	for i in 16:
		var m := (lo + hi) / 2.0
		if frame.has_point(inside.lerp(outside, m)):
			lo = m
		else:
			hi = m
	return inside.lerp(outside, lo)


func _dashes(a: Vector2, b: Vector2, color: Color) -> void:
	var n := maxi(int(a.distance_to(b) / 5.0), 1)
	for i in n:
		if i % 2 == 0:
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), color, 1.0, true)


## A bar of a round length, its right end at `at`. px_per: pixels to a kilometre (or, with `miles`, to a mile).
func _scale_bar(at: Vector2, px_per: float, miles := false) -> void:
	var metric := Units.is_metric()
	var length := 0.5
	var label := "500 m"
	if miles:
		length = 2.0
		label = "2 km" if metric else "2 miles"
	elif not metric:
		length = 0.402336  # a quarter of a mile
		label = "¼ mile"
	var w := px_per * length
	draw_line(at - Vector2(w, 0.0), at, UiTheme.INK2, 1.0)
	draw_line(at - Vector2(w, 3.0), at - Vector2(w, -3.0), UiTheme.INK2, 1.0)
	draw_line(at - Vector2(0.0, 3.0), at + Vector2(0.0, 3.0), UiTheme.INK2, 1.0)
	_text(at - Vector2(w, 5.0), label, UiTheme.INK2, 9, HORIZONTAL_ALIGNMENT_CENTER, w)


func _north(at: Vector2) -> void:
	draw_line(at + Vector2(0.0, 9.0), at - Vector2(0.0, 5.0), UiTheme.INK2, 1.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(-3.0, -1.0), at - Vector2(0.0, 6.0), at + Vector2(3.0, -1.0)]), UiTheme.INK2, 1.0, true)
	_text(at + Vector2(-3.5, 19.0), "N", UiTheme.INK2, 9)
