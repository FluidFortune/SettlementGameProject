## A small drawn icon for the panel (step 44): crisp at any size, no image files, no font gaps.
## Set `kind` and `color`; it draws itself in its own square.
extends Control

var kind := "dot":
	set(v):
		kind = v
		queue_redraw()
var color := Color(0.9, 0.9, 0.9):
	set(v):
		color = v
		queue_redraw()


static func make(k: String, c: Color, px := 16) -> Control:
	var g: Control = load("res://scripts/ui/glyph.gd").new()
	g.kind = k
	g.color = c
	g.custom_minimum_size = Vector2(px, px)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := Vector2((size.x - s) / 2.0, (size.y - s) / 2.0)
	var u := s / 16.0  # drawn on a 16-unit square
	var w := maxf(1.4, 1.5 * u)
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * u
	match kind:
		"pause":
			draw_rect(Rect2(p.call(4, 3), Vector2(3, 10) * u), color)
			draw_rect(Rect2(p.call(9, 3), Vector2(3, 10) * u), color)
		"slow":
			draw_polyline(PackedVector2Array([p.call(5, 4), p.call(11, 8), p.call(5, 12), p.call(5, 4)]), color, w, true)
		"play1":
			draw_colored_polygon(PackedVector2Array([p.call(5, 3), p.call(12, 8), p.call(5, 13)]), color)
		"play2":
			draw_colored_polygon(PackedVector2Array([p.call(2, 4), p.call(8, 8), p.call(2, 12)]), color)
			draw_colored_polygon(PackedVector2Array([p.call(8, 4), p.call(14, 8), p.call(8, 12)]), color)
		"play3":
			draw_colored_polygon(PackedVector2Array([p.call(0, 5), p.call(5, 8), p.call(0, 11)]), color)
			draw_colored_polygon(PackedVector2Array([p.call(5.5, 5), p.call(10.5, 8), p.call(5.5, 11)]), color)
			draw_colored_polygon(PackedVector2Array([p.call(11, 5), p.call(16, 8), p.call(11, 11)]), color)
		"up":  # a chevron pointing up (fold away)
			draw_polyline(PackedVector2Array([p.call(4, 10), p.call(8, 6), p.call(12, 10)]), color, w, true)
		"down":
			draw_polyline(PackedVector2Array([p.call(4, 6), p.call(8, 10), p.call(12, 6)]), color, w, true)
		"right":
			draw_polyline(PackedVector2Array([p.call(6, 4), p.call(10, 8), p.call(6, 12)]), color, w, true)
		"close":
			draw_line(p.call(4, 4), p.call(12, 12), color, w, true)
			draw_line(p.call(12, 4), p.call(4, 12), color, w, true)
		"house":  # Household
			draw_polyline(PackedVector2Array([p.call(2, 8), p.call(8, 2.5), p.call(14, 8)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(4, 7), p.call(4, 14), p.call(12, 14), p.call(12, 7)]), color, w, true)
			draw_rect(Rect2(p.call(7, 10), Vector2(2.2, 4) * u), color)
		"neighbors":  # two roofs
			draw_polyline(PackedVector2Array([p.call(0.5, 9), p.call(4.5, 5), p.call(8.5, 9)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(2, 8.5), p.call(2, 14), p.call(7, 14), p.call(7, 8.5)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(7.5, 6), p.call(11.5, 2), p.call(15.5, 6)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(9, 5.5), p.call(9, 11), p.call(14, 11), p.call(14, 5.5)]), color, w, true)
		"animals":  # a cow bell
			draw_polyline(PackedVector2Array([p.call(5, 5), p.call(4, 12), p.call(12, 12), p.call(11, 5), p.call(5, 5)]), color, w, true)
			draw_arc(p.call(8, 4.5), 2.2 * u, PI, TAU, 10, color, w, true)
			draw_circle(p.call(8, 13.6), 1.3 * u, color)
		"land":  # a staked plot
			draw_rect(Rect2(p.call(2.5, 4), Vector2(11, 9) * u), color, false, w)
			for c in [Vector2(2.5, 4), Vector2(13.5, 4), Vector2(2.5, 13), Vector2(13.5, 13)]:
				draw_circle(p.call(c.x, c.y), 1.6 * u, color)
		"water":  # a drop
			var pts := PackedVector2Array([p.call(8, 1.5)])
			for i in 13:
				var a := deg_to_rad(-30.0 + 240.0 * i / 12.0)
				pts.append(p.call(8 + 4.6 * cos(a), 9.8 + 4.6 * sin(a)))
			pts.append(p.call(8, 1.5))
			draw_polyline(pts, color, w, true)
		"stores":  # a barrel
			draw_polyline(PackedVector2Array([p.call(5, 2), p.call(3.5, 8), p.call(5, 14), p.call(11, 14), p.call(12.5, 8), p.call(11, 2), p.call(5, 2)]), color, w, true)
			draw_line(p.call(4, 5.5), p.call(12, 5.5), color, w * 0.8, true)
			draw_line(p.call(4, 10.5), p.call(12, 10.5), color, w * 0.8, true)
		"priorities":  # a list with ticks
			for y in [4.0, 8.0, 12.0]:
				draw_rect(Rect2(p.call(2, y - 1.3), Vector2(2.6, 2.6) * u), color)
				draw_line(p.call(6.5, y), p.call(14, y), color, w, true)
		"work":  # an axe
			draw_line(p.call(4, 14), p.call(11, 3), color, w * 1.2, true)
			draw_colored_polygon(PackedVector2Array([p.call(9, 2), p.call(14.5, 4.5), p.call(12.5, 8.5), p.call(9.6, 6)]), color)
		"build":  # a hammer
			draw_line(p.call(5, 14), p.call(10, 6), color, w * 1.2, true)
			draw_colored_polygon(PackedVector2Array([p.call(6.5, 3), p.call(13, 6.5), p.call(11.8, 8.6), p.call(5.3, 5.1)]), color)
		"projects":  # stakes and a line
			draw_line(p.call(2, 12), p.call(14, 12), color, w, true)
			for x in [3.5, 8.0, 12.5]:
				draw_line(p.call(x, 12), p.call(x, 4), color, w, true)
			draw_line(p.call(3.5, 5), p.call(12.5, 5), color, w * 0.7, true)
		"valley":  # two hills and the creek below them
			draw_polyline(PackedVector2Array([p.call(1, 10.5), p.call(5.2, 4.5), p.call(8, 8.5), p.call(10.8, 3.5), p.call(15, 10.5)]), color, w, true)
			draw_polyline(PackedVector2Array([p.call(2, 13.6), p.call(5.5, 12.6), p.call(9.5, 14.2), p.call(14, 13)]), color, w * 0.8, true)
		"journal":  # a book
			draw_polyline(PackedVector2Array([p.call(8, 4), p.call(2, 3), p.call(2, 13), p.call(8, 14), p.call(14, 13), p.call(14, 3), p.call(8, 4), p.call(8, 14)]), color, w, true)
		"game":  # a cog
			draw_arc(p.call(8, 8), 4.2 * u, 0, TAU, 20, color, w, true)
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(p.call(8 + 4.4 * cos(a), 8 + 4.4 * sin(a)), p.call(8 + 6.6 * cos(a), 8 + 6.6 * sin(a)), color, w * 1.3, true)
			draw_circle(p.call(8, 8), 1.4 * u, color)
		"flame":
			draw_colored_polygon(PackedVector2Array([p.call(8, 1.5), p.call(12, 7), p.call(12, 11), p.call(8, 14.5), p.call(4, 11), p.call(4, 7.5), p.call(6, 9), p.call(6.5, 5)]), color)
		"wheat":
			draw_line(p.call(8, 15), p.call(8, 3), color, w, true)
			for y in [4.0, 7.0, 10.0]:
				draw_line(p.call(8, y + 2), p.call(5, y), color, w, true)
				draw_line(p.call(8, y + 2), p.call(11, y), color, w, true)
		"hay":
			draw_colored_polygon(PackedVector2Array([p.call(2, 14), p.call(4, 7), p.call(8, 3), p.call(12, 7), p.call(14, 14)]), Color(color, 0.85))
		_:
			draw_circle(p.call(8, 8), 3.0 * u, color)
