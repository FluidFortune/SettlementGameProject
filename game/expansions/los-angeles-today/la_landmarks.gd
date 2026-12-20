extends RefCounted
## The city's landmarks. Each stands on the map's own footprint of it, at its real height; where the
## map has only an outline, the shape that makes the place recognisable is built here to the real
## thing's dimensions: Griffith Observatory's three domes, the Hollywood Bowl's shell and its seats
## up the hillside, the Greek's seats, Dodger Stadium's five decks and its field (330 ft down the
## lines, 395 ft to centre), the Capitol Records tower, the Bonaventure's five glass cylinders, the
## Disney Hall's steel sails, Union Station's clock tower, the Wiltern's tower, Central Library's
## tiled pyramid, the Wilshire Grand's sail and spire. Buildings the map models in parts (City Hall,
## the U.S. Bank Tower, the Crypto.com Arena's roof) are drawn from those parts with the rest.
## The Hollywood Sign's letters are a licensed trademark: its nine panels are drawn plain.

var s  # the scene (la.gd)
var glow  # what glows: signs, marquees, screens (the scene's Tri for its lit material)
var drawn: Array = []  # what was drawn, by name, with its highest point: [name, kind, top]

const WHITE := Color(0.94, 0.93, 0.9)
const CREAM := Color(0.9, 0.85, 0.72)
const COPPER := Color(0.4, 0.5, 0.47)
const TILE := Color(0.68, 0.33, 0.24)
const STEEL := Color(0.86, 0.87, 0.89)
const GLASS := Color(0.42, 0.52, 0.58)


func build(t) -> void:
	for lm in s.map.get("landmarks", []):
		var outline := _outline(lm)
		var c := Vector2(float(lm["c"][0]), float(lm["c"][1]))
		var b := float(lm.get("base", s.ground(c.x, c.y)))
		var top := b
		match str(lm["kind"]):
			"observatory":
				top = _observatory(t, outline, c, b)
			"capitol":
				top = _capitol(t, outline, c, b)
			"bonaventure":
				top = _bonaventure(t, outline, c, b)
			"disney":
				top = _disney(t, outline, c, b)
			"union":
				top = _union(t, outline, c, b)
			"wiltern":
				top = _wiltern(t, outline, b)
			"library":
				top = _library(t, outline, c, b)
			"arena":
				top = _arena(t, outline, c, b, float(lm["h"]), float(lm["roof"]))
			"chinese":
				top = _chinese(t, outline, c, b)
			"wilshire_grand":
				top = _wilshire_grand(t, outline, lm)
			"arches":
				top = _arches(t, lm)
			"suspension":
				top = _suspension(t, lm)
			"cablestay":
				top = _cablestay(t, lm)
			"liner":
				top = _liner(t, outline, lm)
			"battleship":
				top = _battleship(t, outline, lm)
			"bell":
				top = _bell(t, c, b)
			"sunken":
				top = _sunken(t, c, b)
			"lighthouse_victorian":
				top = _fermin(t, c, b)
			"lighthouse":
				top = _vicente(t, c, b)
			"lighthouse_breakwater":
				top = _angels(t, c, b)
			"cranes":
				top = _cranes(t, lm)
			"aquarium":
				top = _aquarium(t, outline, b)
			"wheel":
				top = _wheel(t, c, b, float(lm["h"]))
			"coaster":
				top = _coaster(t, c, b)
			"promenade":
				top = _promenade(t, c, b)
			"venice_sign":
				top = _venice_sign(t, c, b)
			"theme":
				top = _theme(t, c, b, float(lm["h"]))
			"control_tower":
				top = _control_tower(t, c, b, float(lm["h"]))
			"pylons":
				top = _pylons(t, c, b)
			"statue":
				top = _statue(t, c, b)
			"coliseum":
				top = _coliseum(t, outline, lm)
			"royce":
				top = _royce(t, outline, lm)
			"powell":
				top = _powell(t, outline, lm)
			"chapel":
				top = _chapel(t, outline, lm)
			"sofi":
				top = _sofi(t, outline, lm)
			"forum":
				top = _forum(t, outline, c, b, float(lm["h"]))
			"intuit":
				top = _intuit(t, outline, c, b)
			"beverly_center":
				top = _beverly(t, outline, b, float(lm["h"]))
			"grove":
				top = _grove(t, c)
			"clock_tower":
				top = _clock_tower(t, outline)
			"sphere":
				top = _sphere(t, c, b)
			"petersen":
				top = _petersen(t, outline, b)
			"tarpits":
				top = _tarpits(t, c, b)
			"billboards":
				top = _billboards(t, c)
			"donut":
				top = _donut(t, outline, c, b)
			"road_end":
				top = _road_end(t, c, b, str(lm["text"]))
			"boats":
				top = _boats(lm)
			"label":
				var lb := Label3D.new()
				lb.text = str(lm["text"])
				lb.font_size = 28
				lb.pixel_size = 0.12
				lb.outline_size = 10
				lb.modulate = Color(1.0, 0.95, 0.8)
				lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				lb.position = _v(c, b + float(lm.get("up", 12.0)))
				lb.visibility_range_begin = 60.0
				lb.visibility_range_end = 2500.0
				s.add_child(lb)
				top = b
			"belltower":
				_extrude(t, outline, b, b + float(lm["h"]), Color(0.5, 0.25, 0.58), Color(0.5, 0.25, 0.58))
				top = b + float(lm["h"])
			"bowl":
				top = _bowl(t, outline, lm)
			"greek":
				top = _greek(t, outline, lm)
			"sign":
				top = _sign(t, c)
			"ballpark":
				top = _ballpark(t, outline, lm)
			"cinerama":
				top = _cinerama(t, outline, c, b, float(lm["h"]))
			"marquee":
				top = _marquee(t, lm)
			"stand":
				top = _stand(t, outline, lm)
			"lalive":
				top = _screens(lm)
			"clock":
				top = _clock(t, c)
		drawn.append([str(lm["n"]), str(lm["kind"]), top])


func _outline(lm: Dictionary) -> PackedVector2Array:
	var flat: Array = lm["p"]
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# ---------------------------------------------------------------- shapes

func _tri(t, a: Vector3, b: Vector3, c: Vector3, col: Color, up := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a).normalized()
	if up != Vector3.ZERO and n.dot(up) < 0.0:
		n = -n
	t.v.append_array([a, b, c])
	for k in 3:
		t.n.append(n)
		t.c.append(col)


## A footprint stood up from y0 to y1, with a flat roof.
func _extrude(t, poly: PackedVector2Array, y0: float, y1: float, col: Color, roof: Color) -> void:
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var turn := 1.0 if area > 0.0 else -1.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var e := (b - a).normalized()
		t.wall(_v(a, 0), _v(b, 0), y1, y0, Vector3(e.y, 0.0, -e.x) * turn, col)
	var tris := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tris.size(), 3):
		_tri(t, _v(poly[tris[i]], y1), _v(poly[tris[i + 1]], y1), _v(poly[tris[i + 2]], y1), roof, Vector3.UP)


func _cylinder(t, c: Vector2, r: float, y0: float, y1: float, col: Color, sides := 24, cap := true) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := c + Vector2(cos(a0), sin(a0)) * r
		var p1 := c + Vector2(cos(a1), sin(a1)) * r
		t.wall(_v(p0, 0), _v(p1, 0), y1, y0, Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0)), col)
		if cap:
			_tri(t, _v(c, y1), _v(p0, y1), _v(p1, y1), col, Vector3.UP)


## A dome of radius r sitting on y0 (rings of quads up to the top).
func _dome(t, c: Vector2, r: float, y0: float, rise: float, col: Color, sides := 24) -> void:
	var rings := 8
	for j in rings:
		var b0 := PI / 2.0 * j / rings
		var b1 := PI / 2.0 * (j + 1) / rings
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var q := [Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]
			var p00 := _v(c + q[0] * r * cos(b0), y0 + rise * sin(b0))
			var p01 := _v(c + q[1] * r * cos(b0), y0 + rise * sin(b0))
			var p10 := _v(c + q[0] * r * cos(b1), y0 + rise * sin(b1))
			var p11 := _v(c + q[1] * r * cos(b1), y0 + rise * sin(b1))
			var out := Vector3(cos(a0) * cos(b0), sin(b0), sin(a0) * cos(b0))
			_tri(t, p00, p01, p11, col, out)
			_tri(t, p00, p11, p10, col, out)


## A box on the ground plan: centre c, half-sizes hu along u and hv across, from y0 to y1.
func _box(t, c: Vector2, u: Vector2, hu: float, hv: float, y0: float, y1: float, col: Color) -> void:
	var v := Vector2(-u.y, u.x)
	var poly := PackedVector2Array([c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv])
	_extrude(t, poly, y0, y1, col, col)


## A pyramid on a rectangle: centre c, half-sizes hu and hv, from y0 up to an apex at y1.
func _pyramid(t, c: Vector2, u: Vector2, hu: float, hv: float, y0: float, y1: float, col: Color, apex_scale := 0.0) -> void:
	var v := Vector2(-u.y, u.x)
	var base := [c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv]
	for k in 4:
		var a: Vector2 = base[k]
		var b: Vector2 = base[(k + 1) % 4]
		var ta := c + (a - c) * apex_scale
		var tb := c + (b - c) * apex_scale
		var out := _v(((a + b) / 2.0 - c).normalized(), 0.6)
		_tri(t, _v(a, y0), _v(b, y0), _v(tb, y1), col, out)
		if apex_scale > 0.0:
			_tri(t, _v(a, y0), _v(tb, y1), _v(ta, y1), col, out)
	if apex_scale > 0.0:
		_tri(t, _v(c + (base[0] - c) * apex_scale, y1), _v(c + (base[1] - c) * apex_scale, y1), _v(c + (base[2] - c) * apex_scale, y1), col, Vector3.UP)
		_tri(t, _v(c + (base[0] - c) * apex_scale, y1), _v(c + (base[2] - c) * apex_scale, y1), _v(c + (base[3] - c) * apex_scale, y1), col, Vector3.UP)


## The way a footprint's longest side runs.
func _axis(poly: PackedVector2Array) -> Vector2:
	var best := Vector2.RIGHT
	var length := 0.0
	for i in poly.size():
		var e := poly[(i + 1) % poly.size()] - poly[i]
		if e.length() > length:
			length = e.length()
			best = e.normalized()
	return best


func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


# ---------------------------------------------------------------- the landmarks

## Griffith Observatory: white, its long front facing south over the city; the planetarium's big
## copper dome in the middle, a telescope dome at each end.
func _observatory(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	_extrude(t, poly, b - 1.0, b + 12.0, WHITE, WHITE)
	var r := _bounds(poly)
	_cylinder(t, c, 13.5, b + 12.0, b + 20.5, WHITE)
	_dome(t, c, 13.2, b + 20.5, 13.2, COPPER)
	_cylinder(t, c, 1.2, b + 33.0, b + 35.9, COPPER)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(c.x + side * (r.size.x / 2.0 - 9.0), r.end.y - 14.0)
		_cylinder(t, at, 5.8, b + 12.0, b + 16.0, WHITE)
		_dome(t, at, 5.6, b + 16.0, 5.6, COPPER)
	return b + 35.9


## The Capitol Records tower: a round stack of floors, each shaded by a white fin, and a needle on top.
func _capitol(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	var r := 0.0
	for q in poly:
		r += q.distance_to(c)
	r /= poly.size()
	_cylinder(t, c, r * 0.86, b, b + 44.0, Color(0.28, 0.32, 0.36))
	var y := b + 5.0
	while y < b + 43.0:
		_cylinder(t, c, r, y, y + 0.35, WHITE)
		y += 3.4
	_cylinder(t, c, r * 0.45, b + 44.0, b + 46.8, WHITE)
	_box(t, c, Vector2.RIGHT, 0.25, 0.25, b + 46.8, b + 74.0, WHITE)
	_box(t, c, Vector2.RIGHT, 0.5, 0.5, b + 74.0, b + 75.0, Color(0.95, 0.1, 0.1))
	return b + 75.0


## The Westin Bonaventure: a concrete podium and five mirrored glass cylinders, the middle one tallest.
func _bonaventure(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	_extrude(t, poly, b - 1.0, b + 22.0, Color(0.7, 0.69, 0.66), Color(0.6, 0.6, 0.58))
	var u := _axis(poly)
	var v := Vector2(-u.y, u.x)
	_cylinder(t, c, 18.0, b + 22.0, b + 112.0, Color(0.4, 0.44, 0.45), 28)
	for su: float in [-1.0, 1.0]:
		for sv: float in [-1.0, 1.0]:
			_cylinder(t, c + (u * su + v * sv) * 21.0, 12.5, b + 22.0, b + 105.0, Color(0.44, 0.48, 0.49), 24)
	return b + 112.0


## Walt Disney Concert Hall: stainless steel sails, each leaning out and rising to a different height.
func _disney(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	var top := b
	var n := poly.size()
	_extrude(t, poly, b - 1.0, b + 18.0, Color(0.78, 0.78, 0.8), Color(0.75, 0.76, 0.78))
	for i in n:
		var a := poly[i]
		var e := poly[(i + 1) % n]
		var ha := b + 24.0 + 12.7 * (0.5 + 0.5 * sin(i * 0.55))
		var he := b + 24.0 + 12.7 * (0.5 + 0.5 * sin((i + 1) * 0.55))
		var lean_a := (a - c).normalized() * 3.0 * (0.5 + 0.5 * cos(i * 0.7))
		var lean_e := (e - c).normalized() * 3.0 * (0.5 + 0.5 * cos((i + 1) * 0.7))
		var out := _v((a + e) / 2.0 - c, 0).normalized()
		var shade := 0.88 + 0.12 * absf(out.x)
		_tri(t, _v(a, b), _v(e, b), _v(e + lean_e, he), STEEL * shade, out)
		_tri(t, _v(a, b), _v(e + lean_e, he), _v(a + lean_a, ha), STEEL * shade, out)
		top = maxf(top, maxf(ha, he))
	return top


## Union Station: long low mission-style halls under red tile, and the clock tower by the entrance on Alameda Street.
func _union(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	_extrude(t, poly, b - 1.0, b + 14.0, CREAM, TILE)
	var west := poly[0]
	for q in poly:
		if q.x < west.x:
			west = q
	var at := Vector2(west.x + 14.0, c.y - 18.0)
	_box(t, at, Vector2.RIGHT, 4.6, 4.6, b, b + 34.0, CREAM)
	_pyramid(t, at, Vector2.RIGHT, 5.0, 5.0, b + 34.0, b + 38.0, TILE)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_box(t, at + d * 4.65, Vector2(d.y, d.x) if d.x == 0.0 else Vector2.UP, 1.4, 0.05, b + 28.5, b + 31.3, Color(0.15, 0.15, 0.15))
	return b + 38.0


## The Wiltern and the Pellissier Building: a 12-storey blue-green tower on the corner of Wilshire and
## Western, the theatre low behind it.
func _wiltern(t, poly: PackedVector2Array, b: float) -> float:
	var col := Color(0.34, 0.58, 0.52)
	_extrude(t, poly, b - 1.0, b + 14.0, col, col.darkened(0.2))
	var corner := poly[0]
	for q in poly:
		if q.x + q.y < corner.x + corner.y:
			corner = q
	var at := corner + Vector2(11.0, 11.0)
	_box(t, at, Vector2.RIGHT, 10.0, 10.0, b, b + 51.0, col)
	_box(t, at, Vector2.RIGHT, 7.0, 7.0, b + 51.0, b + 57.3, col.lightened(0.1))
	return b + 57.3


## Central Library: the low stone building and its tower, topped by a pyramid of coloured tiles and a torch.
func _library(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	_extrude(t, poly, b - 1.0, b + 20.0, CREAM, CREAM.darkened(0.15))
	var u := _axis(poly)
	_box(t, c, u, 11.0, 11.0, b + 20.0, b + 44.0, CREAM)
	var bands := [Color(0.85, 0.65, 0.25), Color(0.7, 0.25, 0.2), Color(0.25, 0.45, 0.55), Color(0.85, 0.65, 0.25), Color(0.15, 0.15, 0.15), Color(0.7, 0.25, 0.2)]
	for k in 6:
		var s0 := 1.0 - k / 6.0
		var s1 := 1.0 - (k + 1) / 6.0
		_pyramid(t, c, u, 11.0 * s0, 11.0 * s0, b + 44.0 + 3.0 * k, b + 44.0 + 3.0 * (k + 1), bands[k], s1 / s0 if s0 > 0.0 else 0.0)
	_box(t, c, u, 0.6, 0.6, b + 62.0, b + 65.0, Color(0.9, 0.75, 0.3))
	return b + 65.0


## The Crypto.com Arena: its oval at the map's height, and a shallow domed roof.
func _arena(t, poly: PackedVector2Array, c: Vector2, b: float, h: float, roof: float) -> float:
	var walls := Color(0.74, 0.77, 0.8)
	_extrude(t, poly, b - 1.0, b + h, walls, walls)
	for k in 6:
		var s0 := cos(PI / 2.0 * k / 6.0)
		var s1 := cos(PI / 2.0 * (k + 1) / 6.0)
		var y0 := b + h + (roof - h) * sin(PI / 2.0 * k / 6.0)
		var y1 := b + h + (roof - h) * sin(PI / 2.0 * (k + 1) / 6.0)
		for i in poly.size():
			var a := poly[i]
			var e := poly[(i + 1) % poly.size()]
			_tri(t, _v(c + (a - c) * s0, y0), _v(c + (e - c) * s0, y0), _v(c + (e - c) * s1, y1), Color(0.82, 0.83, 0.85), Vector3.UP)
			_tri(t, _v(c + (a - c) * s0, y0), _v(c + (e - c) * s1, y1), _v(c + (a - c) * s1, y1), Color(0.82, 0.83, 0.85), Vector3.UP)
	return b + roof


## The TCL Chinese Theatre: the map's building, and over its forecourt on Hollywood Boulevard the
## red columns and the two-tiered bronze roof.
func _chinese(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	var r := _bounds(poly)
	var at := Vector2(c.x, lerpf(c.y, r.position.y, 0.55))
	var red := Color(0.66, 0.2, 0.15)
	for side: float in [-1.0, 1.0]:
		_box(t, at + Vector2(side * 6.0, -3.0), Vector2.RIGHT, 0.8, 0.8, b, b + 15.0, red)
	_box(t, at, Vector2.RIGHT, 9.0, 4.0, b + 12.0, b + 16.0, red)
	var bronze := Color(0.33, 0.45, 0.36)
	_pyramid(t, at, Vector2.RIGHT, 14.0, 8.0, b + 16.0, b + 20.0, bronze, 0.6)
	_box(t, at, Vector2.RIGHT, 6.0, 3.6, b + 20.0, b + 23.0, red)
	_pyramid(t, at, Vector2.RIGHT, 9.0, 5.5, b + 23.0, b + 28.0, bronze, 0.15)
	return b + 28.0


## An amphitheatre's seats: rows in arcs round its stage, each on the hillside where it falls,
## filling the map's outline of the seating.
func _seats(t, poly: PackedVector2Array, stage: Vector2, from_r: float, col: Color, step := 1.8) -> float:
	var top := -INF
	var far := 0.0
	for q in poly:
		far = maxf(far, q.distance_to(stage))
	var r := from_r
	var row := 0
	while r < far:
		var a := 0.0
		while a < TAU:
			var d0 := Vector2.from_angle(a)
			var d1 := Vector2.from_angle(a + 0.035)
			var p0 := stage + d0 * r
			var p1 := stage + d1 * r
			if Geometry2D.is_point_in_polygon(p0, poly) and Geometry2D.is_point_in_polygon(p1, poly) and fmod(a, 0.42) > 0.03:
				var y0: float = s.ground(p0.x, p0.y)
				var y1: float = s.ground(p1.x, p1.y)
				var q0 := stage + d0 * (r + step * 0.55)
				var q1 := stage + d1 * (r + step * 0.55)
				var shade := col if row % 2 == 0 else col.darkened(0.08)
				t.quad(_v(p0, y0 + 0.45), _v(p1, y1 + 0.45), _v(q1, y1 + 0.45), _v(q0, y0 + 0.45), shade)
				t.wall(_v(p0, 0), _v(p1, 0), y0 + 0.45, y0 - 0.6, _v(-d0, 0), shade.darkened(0.25))
				top = maxf(top, y0)
			a += 0.035
		r += step
		row += 1
	return top


## The Hollywood Bowl: the band shell's white concentric arches, the stage, and seats up the hill.
func _bowl(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	if lm.get("stage") == null:
		return 0.0
	var stage := Vector2(float(lm["stage"][0]), float(lm["stage"][1]))
	var c := Vector2(float(lm["c"][0]), float(lm["c"][1]))
	var facing := (c - stage).normalized()  # toward the audience
	var across := Vector2(-facing.y, facing.x)
	var gy: float = s.ground(stage.x, stage.y)
	# The stage: a half-round platform in front of the shell.
	for k in 18:
		var a0 := -PI / 2.0 + PI * k / 18.0
		var a1 := -PI / 2.0 + PI * (k + 1) / 18.0
		var p0 := stage + (facing * cos(a0) + across * sin(a0)) * 17.0
		var p1 := stage + (facing * cos(a1) + across * sin(a1)) * 17.0
		_tri(t, _v(stage, gy + 1.3), _v(p0, gy + 1.3), _v(p1, gy + 1.3), Color(0.55, 0.42, 0.3), Vector3.UP)
		t.wall(_v(p0, 0), _v(p1, 0), gy + 1.3, gy - 0.5, _v(p0 - stage, 0).normalized(), Color(0.3, 0.25, 0.2))
	# The shell: arches, each smaller and further back than the one before.
	var top := gy
	for ring in 6:
		var radius := 18.0 - ring * 2.3
		var depth := -ring * 2.6
		for k in 20:
			var a0 := PI * k / 20.0
			var a1 := PI * (k + 1) / 20.0
			var front := stage + facing * depth
			var back := stage + facing * (depth - 2.6)
			var pa := front + across * cos(a0) * radius
			var pb := front + across * cos(a1) * radius
			var qa := back + across * cos(a0) * (radius - 0.4)
			var qb := back + across * cos(a1) * (radius - 0.4)
			var ya := gy + 1.3 + sin(a0) * radius * 0.85
			var yb := gy + 1.3 + sin(a1) * radius * 0.85
			t.quad(_v(pa, ya), _v(pb, yb), _v(qb, yb - 0.3), _v(qa, ya - 0.3), WHITE)
			top = maxf(top, ya)
	_seats(t, poly, stage, 26.0, Color(0.6, 0.5, 0.38))
	return top


## The Greek Theatre: its seats climb the canyon from the stage (the stage house is the map's).
func _greek(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	if lm.get("stage") == null:
		return 0.0
	var stage := Vector2(float(lm["stage"][0]), float(lm["stage"][1]))
	return _seats(t, poly, stage, 12.0, Color(0.55, 0.45, 0.4), 1.5)


## The Hollywood Sign's nine panels, 45 ft high and 350 ft along the slope of Mount Lee, facing the city.
## (Plain: the lettering is a licensed trademark.)
func _sign(t, c: Vector2) -> float:
	var east: float = s.ground(c.x + 8.0, c.y) - s.ground(c.x - 8.0, c.y)
	var south: float = s.ground(c.x, c.y + 8.0) - s.ground(c.x, c.y - 8.0)
	var downhill := -Vector2(east, south).normalized()
	var along := Vector2(-downhill.y, downhill.x)
	var top := 0.0
	for k in 9:
		var at := c + along * (k - 4.0) * 12.0
		var gy: float = s.ground(at.x, at.y)
		for side: float in [-1.0, 1.0]:
			_box(t, at + along * side * 3.5 - downhill * 1.2, along, 0.15, 0.15, gy - 1.0, gy + 2.0, Color(0.45, 0.45, 0.45))
		_box(t, at, along, 4.8, 0.2, gy + 1.5, gy + 15.2, WHITE)
		top = maxf(top, gy + 15.2)
	return top


## Dodger Stadium: the field level, set into Chavez Ravine; home plate to the south-southwest, 330 ft
## down the lines and 395 ft to centre; five decks of seats in their colours (field level yellow, loge
## orange, club turquoise, reserve light blue, the top deck maroon), from behind home plate out toward
## the foul poles. The outfield pavilions and their roofs are the map's.
func _ballpark(t, _poly: PackedVector2Array, lm: Dictionary) -> float:
	var home := Vector2(float(lm["home"][0]), float(lm["home"][1]))
	var cf := Vector2(float(lm["cf"][0]), float(lm["cf"][1]))
	var fy := float(lm["y"]) + 0.25
	var grass := Color(0.32, 0.56, 0.26)
	var dirt := Color(0.66, 0.46, 0.3)
	var fence: Array[Vector2] = []
	for k in range(-45, 46, 3):
		var r := 100.6 + (120.4 - 100.6) * pow(1.0 - absf(k) / 45.0, 1.4)
		fence.append(home + cf.rotated(deg_to_rad(k)) * r)
	# The outfield grass, the warning track and the wall.
	for i in fence.size() - 1:
		_tri(t, _v(home, fy), _v(fence[i], fy), _v(fence[i + 1], fy), grass, Vector3.UP)
		var in0 := home + (fence[i] - home) * (1.0 - 4.6 / home.distance_to(fence[i]))
		var in1 := home + (fence[i + 1] - home) * (1.0 - 4.6 / home.distance_to(fence[i + 1]))
		t.quad(_v(in0, fy + 0.03), _v(in1, fy + 0.03), _v(fence[i + 1], fy + 0.03), _v(fence[i], fy + 0.03), dirt)
		t.wall(_v(fence[i], 0), _v(fence[i + 1], 0), fy + 2.6, fy - 0.5, _v(home - fence[i], 0).normalized(), Color(0.15, 0.25, 0.45))
	# The infield: the dirt arc, the grass inside the base paths, the bases, the mound.
	for k in range(-45, 45, 3):
		var a := home + cf.rotated(deg_to_rad(k)) * 29.0
		var b := home + cf.rotated(deg_to_rad(k + 3)) * 29.0
		_tri(t, _v(home, fy + 0.05), _v(a, fy + 0.05), _v(b, fy + 0.05), dirt, Vector3.UP)
	var first := home + cf.rotated(deg_to_rad(45)) * 27.43
	var third := home + cf.rotated(deg_to_rad(-45)) * 27.43
	var second := home + cf * 38.8
	var inset := 0.86
	var mid := home + cf * 19.4
	t.quad(_v(mid + (home - mid) * inset, fy + 0.08), _v(mid + (first - mid) * inset, fy + 0.08), _v(mid + (second - mid) * inset, fy + 0.08), _v(mid + (third - mid) * inset, fy + 0.08), grass.lightened(0.06))
	for base: Vector2 in [home, first, second, third]:
		_box(t, base, cf, 0.3, 0.3, fy + 0.08, fy + 0.15, WHITE)
	_cylinder(t, home + cf * 18.44, 2.7, fy + 0.05, fy + 0.3, dirt, 16)
	for side: float in [-1.0, 1.0]:
		var line := cf.rotated(deg_to_rad(45.0 * side))
		_box(t, home + line * 50.3, line, 50.3, 0.05, fy + 0.06, fy + 0.1, WHITE)
		_box(t, home + line * 100.6, Vector2.RIGHT, 0.3, 0.3, fy, fy + 25.0, Color(0.95, 0.85, 0.2))  # foul poles
	# The decks. Each follows a line round the field: out along the left-field line, round behind home
	# plate, out along the right-field line; how far out along the lines it reaches is the deck's own.
	var decks := [
		[0.0, 24.0, 1.0, 9.0, 98.0, Color(0.92, 0.8, 0.3)],
		[18.0, 36.0, 13.0, 20.0, 92.0, Color(0.9, 0.52, 0.26)],
		[30.0, 44.0, 23.0, 28.0, 72.0, Color(0.25, 0.62, 0.6)],
		[40.0, 60.0, 31.0, 40.0, 86.0, Color(0.48, 0.68, 0.88)],
		[54.0, 76.0, 43.0, 53.0, 62.0, Color(0.56, 0.27, 0.32)],
	]
	var top := fy
	for d in decks:
		var path := _deck_path(home, cf, float(d[4]))
		for i in path.size() - 1:
			var p0: Vector2 = path[i][0]
			var n0: Vector2 = path[i][1]
			var p1: Vector2 = path[i + 1][0]
			var n1: Vector2 = path[i + 1][1]
			var f0 := p0 + n0 * float(d[0])
			var f1 := p1 + n1 * float(d[0])
			var b0 := p0 + n0 * float(d[1])
			var b1 := p1 + n1 * float(d[1])
			var col: Color = d[5]
			# Rows stepping up from the front of the deck to the back.
			for k in 4:
				var s0 := k / 4.0
				var s1 := (k + 1) / 4.0
				var y := fy + lerpf(float(d[2]), float(d[3]), s1)
				t.quad(_v(f0.lerp(b0, s0), y), _v(f1.lerp(b1, s0), y), _v(f1.lerp(b1, s1), y), _v(f0.lerp(b0, s1), y), col if k % 2 == 0 else col.darkened(0.1))
				t.wall(_v(f0.lerp(b0, s0), 0), _v(f1.lerp(b1, s0), 0), y, fy + lerpf(float(d[2]), float(d[3]), s0), _v(-n0, 0), col.darkened(0.3))
			t.wall(_v(f0, 0), _v(f1, 0), fy + float(d[2]), fy + float(d[2]) - 2.5, _v(-n0, 0), WHITE)  # the fascia
			t.wall(_v(b0, 0), _v(b1, 0), fy + float(d[3]) + 2.0, fy + float(d[2]) - 3.0, _v(n0, 0), Color(0.8, 0.79, 0.75))
			top = maxf(top, fy + float(d[3]) + 2.0)
	return top


## The line the stands follow round a ballpark: [[point, outward normal], ...], 18 m outside the
## foul lines out to `reach` m from home, and 25 m round behind home plate.
func _deck_path(home: Vector2, cf: Vector2, reach: float) -> Array:
	var out: Array = []
	var left := cf.rotated(deg_to_rad(-45))
	var right := cf.rotated(deg_to_rad(45))
	var left_out := left.rotated(deg_to_rad(-90))
	var right_out := right.rotated(deg_to_rad(90))
	var d := reach
	while d > 0.0:
		out.append([home + left * d + left_out * 18.0, left_out])
		d -= 8.0
	for k in 13:
		# Round behind home plate, from the left line's outside to the right line's.
		var n := cf.rotated(deg_to_rad(-135.0 - 90.0 * k / 12.0))
		out.append([home + n * 18.0, n])
	d = 0.0
	while d <= reach:
		out.append([home + right * d + right_out * 18.0, right_out])
		d += 8.0
	return out


# ---------------------------------------------------------------- signs, marquees, screens

func _glow_box(c: Vector2, u: Vector2, hu: float, hv: float, y0: float, y1: float, col: Color) -> void:
	_box(glow, c, u, hu, hv, y0, y1, col)


## A label on a sign: flat on its face (not turned to the camera), lit.
func _sign_text(text: String, at: Vector3, facing: Vector2, size: int, col: Color) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = size
	lb.pixel_size = 0.02
	lb.outline_size = 0
	lb.modulate = col
	lb.shaded = false
	lb.double_sided = false
	lb.position = at
	lb.rotation.y = atan2(facing.x, facing.y)
	lb.visibility_range_end = 450.0
	s.add_child(lb)


## The Cinerama Dome: a geodesic dome, its panels catching the light each a little differently.
func _cinerama(t, poly: PackedVector2Array, c: Vector2, b: float, h: float) -> float:
	var r := 0.0
	for q in poly:
		r = maxf(r, q.distance_to(c))
	r = minf(r, 38.0)
	var rings := 7
	var sides := 30
	for j in rings:
		var b0 := PI / 2.0 * j / rings
		var b1 := PI / 2.0 * (j + 1) / rings
		for k in sides:
			var a0 := TAU * (k + 0.5 * (j % 2)) / sides
			var a1 := TAU * (k + 1 + 0.5 * (j % 2)) / sides
			var am := (a0 + a1) / 2.0
			var p00 := _v(c + Vector2(cos(a0), sin(a0)) * r * cos(b0), b + h * sin(b0))
			var p01 := _v(c + Vector2(cos(a1), sin(a1)) * r * cos(b0), b + h * sin(b0))
			var p1 := _v(c + Vector2(cos(am), sin(am)) * r * cos(b1), b + h * sin(b1))
			var shade := 0.82 + 0.1 * float((j * 7 + k * 3) % 3)
			_tri(t, p00, p01, p1, Color(0.86, 0.84, 0.8) * shade, Vector3(cos(am), 0.8, sin(am)))
			var q0 := _v(c + Vector2(cos(a1), sin(a1)) * r * cos(b1), b + h * sin(b1))
			_tri(t, p01, q0, p1, Color(0.86, 0.84, 0.8) * (shade - 0.05), Vector3(cos(a1), 0.8, sin(a1)))
	return b + h


## A theatre's marquee over the door and its blade sign up the front, both lit; the name on each.
func _marquee(t, lm: Dictionary) -> float:
	var at := Vector2(float(lm["c"][0]), float(lm["c"][1]))
	var out := Vector2(float(lm["out"][0]), float(lm["out"][1]))
	var along := Vector2(-out.y, out.x)
	var b := float(lm["base"])
	var h := float(lm["h"])
	var name := str(lm["short"]).to_upper()
	# The marquee: a box over the pavement, its edges lit with bulbs.
	var front := at + out * 3.6
	_box(t, at + out * 1.8, along, 6.5, 1.8, b + 4.3, b + 5.9, Color(0.2, 0.18, 0.16))
	_glow_box(front, along, 6.6, 0.06, b + 4.25, b + 5.95, Color(1.0, 0.9, 0.55))
	_glow_box(at + out * 1.8, along, 6.3, 1.7, b + 4.2, b + 4.25, Color(1.0, 0.95, 0.8))
	_sign_text(name, _v(front + out * 0.08, b + 5.1), out, 64, Color(0.1, 0.06, 0.04))
	# The blade: standing out from the wall above the marquee, the name down it, lit round its edge.
	var blade := at + out * 1.6 + along * 4.0
	var top := b + clampf(h + 4.0, 14.0, 34.0)
	_box(t, blade, out, 1.3, 0.25, b + 6.5, top, Color(0.62, 0.12, 0.1))
	for side: float in [-1.0, 1.0]:
		_glow_box(blade + out * side * 1.3, out, 0.06, 0.28, b + 6.5, top, Color(1.0, 0.85, 0.45))
		_sign_text("\n".join(name.split("")), _v(blade + along * side * 0.27, (b + 6.5 + top) / 2.0), along * side, 72, Color(1.0, 0.92, 0.65))
	return top


## Original Tommy's: the little white stand at Beverly and Rampart and its sign on a pole by the street.
func _stand(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var c := Vector2(float(lm["c"][0]), float(lm["c"][1]))
	var street := Vector2(float(lm["street"][0]), float(lm["street"][1]))
	var b: float = s.ground(c.x, c.y)
	if poly.size() >= 3:
		_extrude(t, poly, b - 0.5, b + 3.6, WHITE, Color(0.7, 0.7, 0.68))
		var r := _bounds(poly)
		c = r.get_center()
	else:
		_box(t, c, Vector2.RIGHT, 4.0, 3.0, b - 0.5, b + 3.6, WHITE)
	_box(t, c, Vector2.RIGHT, 4.3, 3.3, b + 2.8, b + 3.3, Color(0.75, 0.15, 0.12))  # the stripe round the top
	var pole := c.lerp(street, 0.7)
	_box(t, pole, Vector2.RIGHT, 0.18, 0.18, b, b + 8.0, Color(0.4, 0.4, 0.42))
	var facing := (street - c).normalized().rotated(PI / 2.0)
	_glow_box(pole, facing, 2.4, 0.2, b + 8.0, b + 10.4, Color(1.0, 0.97, 0.9))
	for side: float in [-1.0, 1.0]:
		var face := Vector2(-facing.y, facing.x) * side
		_sign_text("TOMMY'S", _v(pole + face * 0.22, b + 9.2), face, 90, Color(0.75, 0.1, 0.08))
	return b + 10.4


## L.A. Live: video screens on the faces of the buildings round the plaza.
func _screens(lm: Dictionary) -> float:
	var colours := [Color(0.25, 0.55, 1.0), Color(1.0, 0.35, 0.6), Color(0.95, 0.8, 0.3), Color(0.4, 1.0, 0.7)]
	var top := 0.0
	var n := 0
	for sc in lm["screens"]:
		var at := Vector2(float(sc[0]), float(sc[1]))
		var out := Vector2(float(sc[2]), float(sc[3]))
		var along := Vector2(-out.y, out.x)
		var b: float = s.ground(at.x, at.y)
		_glow_box(at + out * 0.6, along, 10.0, 0.15, b + 7.0, b + 18.0, colours[n % colours.size()])
		_glow_box(at + out * 0.75, along, 9.0, 0.05, b + 8.0, b + 10.0, colours[(n + 1) % colours.size()])
		top = maxf(top, b + 18.0)
		n += 1
	return top


## The Eastern Columbia's clock tower, turquoise and gold, on its roof on Broadway.
func _clock(t, c: Vector2) -> float:
	var b: float = s.ground(c.x, c.y) + 57.8
	var turq := Color(0.24, 0.6, 0.56)
	var gold := Color(0.85, 0.7, 0.3)
	_box(t, c, Vector2.RIGHT, 5.0, 5.0, b - 12.0, b + 8.0, turq)
	_box(t, c, Vector2.RIGHT, 3.6, 3.6, b + 8.0, b + 12.0, gold)
	_pyramid(t, c, Vector2.RIGHT, 3.6, 3.6, b + 12.0, b + 15.0, gold)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_box(glow, c + d * 5.05, Vector2(d.y, d.x) if d.y != 0.0 else Vector2.UP, 2.2, 0.05, b + 1.5, b + 5.9, Color(1.0, 0.98, 0.9))
	return b + 15.0


# ---------------------------------------------------------------- the region's landmarks (9 Dec)

## A square tube between two points (beams, cables, arches, crane members).
func _beam(t, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	d = d.normalized()
	var e1 := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var e2 := d.cross(e1).normalized() * r
	var c := [e1 + e2, e1 - e2, -e1 - e2, -e1 + e2]
	for k in 4:
		var p: Vector3 = c[k]
		var q: Vector3 = c[(k + 1) % 4]
		var out := (p + q).normalized()
		t.v.append_array([a + p, b + p, b + q, a + p, b + q, a + q])
		for z in 6:
			t.n.append(out)
			t.c.append(col)


func _rng_of(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r


## The deck's height along a bridge, from its profile [[distance from its start, height], ...].
func _deck_y(prof: Array, d: float) -> float:
	if prof.is_empty():
		return 0.0
	if d <= float(prof[0][0]):
		return float(prof[0][1])
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		if d <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (d - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.01))
	return float(prof[prof.size() - 1][1])


## The Wilshire Grand Center: the podium over its whole block; the tower, the slab along Wilshire at the
## Figueroa end, glass to its 73rd floor (253 m); its sail, the glass crown rising 30 m toward the end where
## the spire stands (283 m); and the spire up the sail's high edge, to 335.3 m (1,100 ft).
func _wilshire_grand(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"])
	var glass := Color(0.36, 0.47, 0.56)
	_extrude(t, poly, b - 0.6, b + 30.0, Color(0.48, 0.55, 0.6), Color(0.4, 0.44, 0.46))
	var flat: Array = lm["tower"]
	var hull := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		hull.append(Vector2(float(flat[i]), float(flat[i + 1])))
	var c := Vector2.ZERO
	for q in hull:
		c += q
	c /= hull.size()
	var u := _axis(hull)
	var tip := c + u * 30.0
	if lm.get("spire") != null:
		tip = Vector2(float(lm["spire"][0]), float(lm["spire"][1]))
	if (tip - c).dot(u) < 0.0:
		u = -u
	var lo := INF
	var hi := -INF
	for q in hull:
		lo = minf(lo, (q - c).dot(u))
		hi = maxf(hi, (q - c).dot(u))
	var roof := b + float(lm["roof"])
	var sail := b + float(lm["sail"])
	var crown := func(q: Vector2) -> float:
		var f := clampf(((q - c).dot(u) - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
		return roof + (sail - roof) * pow(f, 1.6)
	var area := 0.0
	for i in hull.size():
		area += hull[i].cross(hull[(i + 1) % hull.size()])
	var turn := 1.0 if area > 0.0 else -1.0
	for i in hull.size():
		var a := hull[i]
		var e := hull[(i + 1) % hull.size()]
		var out := Vector2(e - a).normalized()
		var n3 := Vector3(out.y, 0.0, -out.x) * turn
		t.wall(_v(a, 0), _v(e, 0), roof, b + 30.0, n3, glass)
		# Its floors: a lighter line every 3.6 m.
		var y := b + 33.0
		while y < roof:
			t.wall(_v(a + Vector2(n3.x, n3.z) * 0.05, 0), _v(e + Vector2(n3.x, n3.z) * 0.05, 0), y + 0.35, y, n3, glass.lightened(0.25))
			y += 3.6
		# The sail's sides, up to the crown's line.
		var ya: float = crown.call(a)
		var ye: float = crown.call(e)
		_tri(t, _v(a, roof), _v(e, roof), _v(e, ye), Color(0.62, 0.74, 0.82), n3)
		_tri(t, _v(a, roof), _v(e, ye), _v(a, ya), Color(0.62, 0.74, 0.82), n3)
	var tris := Geometry2D.triangulate_polygon(hull)
	for i in range(0, tris.size(), 3):
		var p0 := hull[tris[i]]
		var p1 := hull[tris[i + 1]]
		var p2 := hull[tris[i + 2]]
		_tri(t, _v(p0, crown.call(p0)), _v(p1, crown.call(p1)), _v(p2, crown.call(p2)), Color(0.7, 0.8, 0.88), Vector3.UP)
	# The spire: a mast tapering from the sail's high edge to the top; lit up its spine at night.
	var top := b + float(lm["h"])
	var foot := b + 245.0
	for k in 6:
		var f0 := k / 6.0
		var f1 := (k + 1) / 6.0
		_box(t, tip, u, lerpf(1.3, 0.25, f0), lerpf(1.3, 0.25, f0), lerpf(foot, top, f0), lerpf(foot, top, f1), Color(0.88, 0.9, 0.92))
	_box(glow, tip - u * 1.4, u, 0.12, 0.12, foot, top - 6.0, Color(0.8, 0.9, 1.0))
	return top


## The Sixth Street Viaduct (2022), the "Ribbon of Light": a concrete deck 30 m wide, ten pairs of white concrete arches
## 3 m wide and canted 9 degrees outward (9.1 m tall, 18.3 m beside the river, 12.2 m by the 101; the heights come with the
## map), a net of crossed cables from each arch down to the deck's edge, and Y-shaped bents whose arms rise through the
## deck's edges into the arches. Lights under the arches and along the deck's edges light them at night. It follows the
## map's road over the bridge as it bends ("path": its centre line and height every 5 m); the scene's own bridge piers
## are left out along it (la.gd's _pierless).
func _arches(t, lm: Dictionary) -> float:
	var raw: Array = lm.get("path", [])
	if raw.size() < 12:
		return 0.0
	var pts := PackedVector3Array()
	for k in range(0, raw.size() - 2, 3):
		pts.append(Vector3(float(raw[k]), float(raw[k + 2]), float(raw[k + 1])))
	var cum := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		cum.append(cum[k - 1] + Vector2(pts[k].x - pts[k - 1].x, pts[k].z - pts[k - 1].z).length())
	var length := cum[cum.size() - 1]
	var half := 15.0  # 100 ft: the roadway, bike lanes and sidewalks
	var pairs := int(lm.get("pairs", 10))
	var rises: Array = lm.get("rises", [])
	var white := Color(0.95, 0.95, 0.93)
	var deck_col := Color(0.78, 0.77, 0.74)
	var under := Color(0.58, 0.57, 0.55)
	var cable := Color(0.32, 0.33, 0.35)
	var light := Color(0.85, 0.9, 1.0)
	var cant := tan(deg_to_rad(9.0))
	var start := length * 0.12
	var span := (length * 0.76) / pairs
	var top := 0.0
	# The deck: one slab under the map's road, with an edge beam and parapet each side, the whole length.
	var d := 0.0
	while d < length - 0.5:
		var d1 := minf(d + 6.0, length)
		var m := (d + d1) / 2.0
		var at := _path_at(pts, cum, m)
		var c := Vector2(at.x, at.z)
		var u := _path_dir(pts, cum, m)
		var nn := Vector2(-u.y, u.x)
		var hu := (d1 - d) / 2.0 + 0.15
		_box(t, c, u, hu, half - 0.6, at.y - 2.2, at.y - 0.3, under)
		for side: float in [-1.0, 1.0]:
			_box(t, c + nn * side * (half - 0.3), u, hu, 0.55, at.y - 2.6, at.y + 1.05, white)
			_box(glow, c + nn * side * (half + 0.27), u, hu, 0.02, at.y - 1.9, at.y - 1.6, light)
		d = d1
	# The bents: under each end of each arch, a column that forks into two arms up to the deck's edges.
	for k in pairs + 1:
		var dk := start + k * span
		var at := _path_at(pts, cum, dk)
		var c := Vector2(at.x, at.z)
		var u := _path_dir(pts, cum, dk)
		var nn := Vector2(-u.y, u.x)
		var gy: float = s.ground(c.x, c.y)
		var fork := maxf(gy + 2.5, at.y - 8.0)
		if fork - gy > 0.5:
			_box(t, c, u, 1.4, 2.2, gy - 0.6, fork + 0.6, deck_col)
		for side: float in [-1.0, 1.0]:
			_beam(t, _v(c, fork), _v(c + nn * side * (half - 0.4), at.y - 0.6), 1.25, deck_col)
	# The approaches, before the first arch and after the last: plain columns with a cap.
	for part: Vector2 in [Vector2(0.0, start), Vector2(start + pairs * span, length)]:
		var dd := part.x + 24.0
		while dd < part.y - 12.0:
			var at := _path_at(pts, cum, dd)
			var c := Vector2(at.x, at.z)
			var u := _path_dir(pts, cum, dd)
			var gy: float = s.ground(c.x, c.y)
			if at.y - gy > 3.5:
				_box(t, c, u, 1.2, 2.0, gy - 0.6, at.y - 3.4, deck_col)
				_box(t, c, u, 1.0, half * 0.85, at.y - 3.4, at.y - 2.2, deck_col)
			dd += 30.0
	# The arches, each pair leaning away from the road, and the crossed cables that hang the deck from them.
	for k in pairs:
		var s0 := start + k * span
		var rise: float = float(rises[k]) if k < rises.size() else 9.1
		for side: float in [-1.0, 1.0]:
			var arc: Array[Vector3] = []
			var feet: Array[Vector3] = []
			for j in 17:
				var f := j / 16.0
				var dd := s0 + f * span
				var at := _path_at(pts, cum, dd)
				var u := _path_dir(pts, cum, dd)
				var nn := Vector2(-u.y, u.x)
				var h := rise * 4.0 * f * (1.0 - f)
				arc.append(_v(Vector2(at.x, at.z) + nn * side * (half - 0.4 + h * cant), at.y + 0.6 + h))
				feet.append(_v(Vector2(at.x, at.z) + nn * side * (half - 0.4), at.y + 0.9))
			for j in 16:
				var f := (j + 0.5) / 16.0
				var r := 1.55 - 0.45 * (1.0 - absf(f - 0.5) * 2.0)  # 3 m wide at the springs, a little slimmer at the crown
				_beam(t, arc[j], arc[j + 1], r, white)
				_beam(glow, arc[j] + Vector3(0, -r - 0.04, 0), arc[j + 1] + Vector3(0, -r - 0.04, 0), 0.12, light)
				top = maxf(top, arc[j].y + r)
			for j in range(2, 15, 2):
				for lean: int in [-2, 2]:
					_beam(t, arc[j], feet[clampi(j + lean, 0, 16)], 0.06, cable)
	return top


## A point along a path of [x, y, z] points with their distances along it: where it is, d metres along.
func _path_at(pts: PackedVector3Array, cum: PackedFloat32Array, d: float) -> Vector3:
	var k := clampi(cum.bsearch(d) - 1, 0, pts.size() - 2)
	var f := clampf((d - cum[k]) / maxf(cum[k + 1] - cum[k], 0.01), 0.0, 1.0)
	return pts[k].lerp(pts[k + 1], f)


## Which way a path runs on the plan, d metres along (over 10 m, so a short kink doesn't twist what's built on it).
func _path_dir(pts: PackedVector3Array, cum: PackedFloat32Array, d: float) -> Vector2:
	var a := _path_at(pts, cum, d - 5.0)
	var b := _path_at(pts, cum, d + 5.0)
	var v := Vector2(b.x - a.x, b.z - a.z)
	return v.normalized() if v.length() > 0.01 else Vector2.RIGHT


## The Vincent Thomas Bridge (1963): a suspension bridge, painted green, its 457 m main span 56 m over the
## Main Channel between San Pedro and Terminal Island; towers 111 m; blue lights along its cables.
func _suspension(t, lm: Dictionary) -> float:
	var a := Vector2(float(lm["from"][0]), float(lm["from"][1]))
	var e := Vector2(float(lm["to"][0]), float(lm["to"][1]))
	var prof: Array = lm["prof"]
	var u := (e - a).normalized()
	var nn := Vector2(-u.y, u.x)
	var length := a.distance_to(e)
	var mid := length / 2.0
	var span := float(lm["span"])
	var tower := float(lm["tower"])
	var half := float(lm.get("half", 9.5))  # from the map: the main span's carriageways and their width
	var green := Color(0.33, 0.52, 0.44)
	var towers := [mid - span / 2.0, mid + span / 2.0]
	for d: float in towers:
		var at := a + u * d
		var deck := _deck_y(prof, d)
		for side: float in [-1.0, 1.0]:
			var leg := at + nn * side * (half + 1.5)
			_box(t, leg, u, 2.2, 1.6, -0.5, tower, green)
		for y: float in [deck - 3.0, tower * 0.68, tower - 2.0]:
			_box(t, at, nn, half + 2.0, 1.4, y - 1.4, y + 1.4, green)
	for side: float in [-1.0, 1.0]:
		var cable: Array[Vector3] = []
		var anchors := [maxf(mid - span / 2.0 - 154.0, 0.0), minf(mid + span / 2.0 + 154.0, length)]
		var pts_d: Array[float] = []
		var d0: float = anchors[0]
		while d0 <= anchors[1]:
			pts_d.append(d0)
			d0 += 12.0
		for d: float in pts_d:
			var y: float
			if d < towers[0]:
				y = lerpf(_deck_y(prof, anchors[0]) + 2.0, tower, (d - anchors[0]) / maxf(towers[0] - anchors[0], 1.0))
			elif d > towers[1]:
				y = lerpf(tower, _deck_y(prof, anchors[1]) + 2.0, (d - towers[1]) / maxf(anchors[1] - towers[1], 1.0))
			else:
				var f: float = (d - float(towers[0])) / span
				y = lerpf(tower, _deck_y(prof, d) + 4.0, 1.0 - pow(2.0 * f - 1.0, 2.0))
			cable.append(_v(a + u * d + nn * side * (half + 1.5), y))
		for k in cable.size() - 1:
			_beam(t, cable[k], cable[k + 1], 0.38, green.darkened(0.1))
			var deck := _deck_y(prof, pts_d[k])
			if cable[k].y > deck + 2.5:
				_beam(t, cable[k], Vector3(cable[k].x, deck, cable[k].z), 0.05, Color(0.25, 0.3, 0.28))
			if k % 2 == 0:
				_box(glow, Vector2(cable[k].x, cable[k].z), u, 0.25, 0.25, cable[k].y + 0.4, cable[k].y + 0.9, Color(0.35, 0.55, 1.0))
	return tower


## The Long Beach International Gateway (2020), which replaced the Gerald Desmond Bridge: cable-stayed,
## its 305 m main span 62 m over the Back Channel; each of its two towers two white pylons, 157 m (515 ft).
func _cablestay(t, lm: Dictionary) -> float:
	var a := Vector2(float(lm["from"][0]), float(lm["from"][1]))
	var e := Vector2(float(lm["to"][0]), float(lm["to"][1]))
	var prof: Array = lm["prof"]
	var u := (e - a).normalized()
	var nn := Vector2(-u.y, u.x)
	var length := a.distance_to(e)
	var mid := length / 2.0
	var span := float(lm["span"])
	var tower := float(lm["tower"])
	var half := float(lm.get("half", 15.0))  # from the map: the main span's carriageways and their width
	var white := Color(0.94, 0.94, 0.92)
	for d: float in [mid - span / 2.0, mid + span / 2.0]:
		var at := a + u * d
		for side: float in [-1.0, 1.0]:
			var p := at + nn * side * (half + 2.5)
			for k in 8:
				var f0 := k / 8.0
				var f1 := (k + 1) / 8.0
				_box(t, p, u, lerpf(3.4, 2.0, f0), lerpf(2.6, 1.5, f0), lerpf(-0.5, tower, f0), lerpf(-0.5, tower, f1), white)
			# Stays fanning from the pylon's top third to the deck's edge, both ways.
			for k in 20:
				var y := tower * 0.62 + k * (tower * 0.35 / 20.0)
				for way: float in [-1.0, 1.0]:
					var dd := d + way * (14.0 + k * 7.0)
					if dd < 0.0 or dd > length:
						continue
					var deck := a + u * dd + nn * side * (half - 0.5)
					_beam(t, _v(p, y), _v(deck, _deck_y(prof, dd) + 1.0), 0.09, Color(0.82, 0.83, 0.85))
	return tower


## The Queen Mary (1936), moored at Long Beach since 1967: 310.7 m, her hull black over a red boot-topping,
## white decks above, three red funnels with black tops.
func _liner(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	return _ship(t, poly, lm, true)


## The USS Iowa, at San Pedro: a battleship, haze grey, 270 m; three gun turrets of three 16-inch guns.
func _battleship(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	return _ship(t, poly, lm, false)


func _ship(t, poly: PackedVector2Array, _lm: Dictionary, liner: bool) -> float:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var u := _axis(poly)
	var v := Vector2(-u.y, u.x)
	var lo := INF
	var hi := -INF
	var wide := 0.0
	for q in poly:
		lo = minf(lo, (q - c).dot(u))
		hi = maxf(hi, (q - c).dot(u))
		wide = maxf(wide, absf((q - c).dot(v)))
	c += u * (lo + hi) / 2.0
	var half := (hi - lo) / 2.0
	# The bow is the narrower end.
	var at_end := func(sgn: float) -> float:
		var w := 0.0
		for q in poly:
			if ((q - c).dot(u)) * sgn > half * 0.8:
				w = maxf(w, absf((q - c).dot(v)))
		return w
	if float(at_end.call(1.0)) > float(at_end.call(-1.0)):
		u = -u
	var sea := -0.3
	if liner:
		_extrude(t, poly, sea - 0.2, sea + 2.0, Color(0.6, 0.12, 0.1), Color(0.6, 0.12, 0.1))
		_extrude(t, poly, sea + 2.0, sea + 16.0, Color(0.1, 0.1, 0.11), Color(0.72, 0.66, 0.55))
		_box(t, c - u * half * 0.06, u, half * 0.52, wide * 0.8, sea + 16.0, sea + 26.0, WHITE)
		_box(t, c - u * half * 0.1, u, half * 0.4, wide * 0.7, sea + 26.0, sea + 31.0, WHITE)
		_box(t, c + u * half * 0.38, u, 4.0, wide * 0.6, sea + 26.0, sea + 33.0, WHITE)  # the bridge
		for f: float in [0.2, 0.02, -0.16]:
			var at := c + u * half * f
			_box(t, at, u, 5.5, 3.8, sea + 31.0, sea + 48.0, Color(0.78, 0.18, 0.12))
			_box(t, at, u, 5.6, 3.9, sea + 48.0, sea + 52.0, Color(0.08, 0.08, 0.08))
		for f: float in [0.62, -0.66]:
			_beam(t, _v(c + u * half * f, sea + 16.0), _v(c + u * half * f, sea + 62.0), 0.4, Color(0.6, 0.5, 0.36))
		return sea + 62.0
	var grey := Color(0.5, 0.53, 0.56)
	_extrude(t, poly, sea - 0.2, sea + 9.0, grey, Color(0.42, 0.43, 0.43))
	_box(t, c - u * half * 0.02, u, half * 0.2, wide * 0.55, sea + 9.0, sea + 18.0, grey)
	_box(t, c + u * half * 0.08, u, half * 0.08, wide * 0.4, sea + 18.0, sea + 30.0, grey)
	_box(t, c + u * half * 0.1, u, 3.0, 3.0, sea + 30.0, sea + 44.0, grey.darkened(0.1))
	for f: float in [0.0, -0.12]:
		_box(t, c + u * half * f, u, 3.5, 3.0, sea + 18.0, sea + 32.0, grey.darkened(0.05))
	for f: float in [0.52, 0.36, -0.46]:
		var at := c + u * half * f
		var aim := u if f > 0.0 else -u
		_box(t, at, u, 6.5, 7.0, sea + 9.0, sea + 13.0, grey.lightened(0.05))
		for g in 3:
			var foot := at + aim * 6.0 + v * (g - 1) * 2.0
			_beam(t, _v(foot, sea + 11.5), _v(foot + aim * 16.0, sea + 12.2), 0.45, grey.darkened(0.2))
	return sea + 44.0


## The Korean Bell of Friendship (1976), in Angels Gate Park above the harbour mouth: a bronze bell in a
## pavilion of stone and painted wood under a double roof, green tiles turned up at the corners.
func _bell(t, c: Vector2, b: float) -> float:
	var u := Vector2.RIGHT
	_box(t, c, u, 9.0, 9.0, b - 1.0, b + 1.2, Color(0.75, 0.72, 0.66))
	for i in 4:
		for j in 4:
			if i in [1, 2] and j in [1, 2]:
				continue
			var p := c + Vector2(-6.0 + i * 4.0, -6.0 + j * 4.0)
			_cylinder(t, p, 0.35, b + 1.2, b + 6.0, Color(0.62, 0.18, 0.14), 8)
	_box(t, c, u, 7.0, 7.0, b + 6.0, b + 6.8, Color(0.25, 0.48, 0.42))
	_pyramid(t, c, u, 9.5, 9.5, b + 6.8, b + 9.4, Color(0.22, 0.45, 0.42), 0.45)
	_box(t, c, u, 4.6, 4.6, b + 9.4, b + 10.4, Color(0.62, 0.18, 0.14))
	_pyramid(t, c, u, 6.2, 6.2, b + 10.4, b + 13.0, Color(0.22, 0.45, 0.42), 0.15)
	_cylinder(t, c, 1.15, b + 2.4, b + 5.4, Color(0.45, 0.37, 0.2), 16)
	_dome(t, c, 1.15, b + 5.4, 0.6, Color(0.45, 0.37, 0.2), 16)
	return b + 13.0


## Sunken City: the streets and house sites that slid into the sea at Point Fermin in 1929, broken slabs
## of pavement tipped every way at the foot of the cliff, painted with graffiti.
func _sunken(t, c: Vector2, _b: float) -> float:
	var r := _rng_of(1929)
	var top := 0.0
	var paint := [Color(0.85, 0.25, 0.4), Color(0.2, 0.6, 0.85), Color(0.95, 0.8, 0.2), Color(0.3, 0.75, 0.35)]
	for k in 34:
		var p := c + Vector2(r.randf_range(-70.0, 70.0), r.randf_range(-20.0, 55.0))
		var y: float = maxf(s.ground(p.x, p.y), 0.3)
		var u := Vector2.from_angle(r.randf() * TAU)
		var v := Vector2(-u.y, u.x)
		var hu := r.randf_range(2.0, 4.5)
		var hv := r.randf_range(1.5, 3.5)
		var col := Color(0.36, 0.36, 0.37) if r.randf() < 0.5 else Color(0.66, 0.65, 0.6)
		if r.randf() < 0.3:
			col = paint[r.randi() % paint.size()]
		var tilt := [r.randf_range(-1.5, 1.5), r.randf_range(-1.5, 1.5), r.randf_range(-1.5, 1.5), r.randf_range(-1.5, 1.5)]
		var q := [p - u * hu - v * hv, p + u * hu - v * hv, p + u * hu + v * hv, p - u * hu + v * hv]
		var top4: Array[Vector3] = []
		for i in 4:
			top4.append(_v(q[i], y + 0.6 + float(tilt[i])))
		t.quad(top4[0], top4[1], top4[2], top4[3], col)
		for i in 4:
			var a3: Vector3 = top4[i]
			var b3: Vector3 = top4[(i + 1) % 4]
			t.quad(a3, b3, Vector3(b3.x, b3.y - 0.5, b3.z), Vector3(a3.x, a3.y - 0.5, a3.z), col.darkened(0.3))
		top = maxf(top, y + 2.0)
	return top


## Point Fermin Lighthouse (1874): a Stick-style Victorian house with its lantern on a tower in the middle.
func _fermin(t, c: Vector2, b: float) -> float:
	var u := Vector2.RIGHT
	var white := Color(0.94, 0.92, 0.86)
	var trim := Color(0.55, 0.22, 0.18)
	_box(t, c, u, 6.0, 6.0, b - 0.5, b + 7.5, white)
	_pyramid(t, c, u, 7.0, 7.0, b + 7.5, b + 10.5, trim, 0.25)
	_box(t, c, u, 1.9, 1.9, b + 10.5, b + 14.0, white)
	_box(t, c, u, 2.4, 2.4, b + 14.0, b + 14.4, Color(0.2, 0.2, 0.2))
	_cylinder(t, c, 1.5, b + 14.4, b + 16.6, Color(0.16, 0.2, 0.22), 8)
	_box(glow, c, u, 0.8, 0.8, b + 14.8, b + 16.2, Color(1.0, 0.9, 0.6))
	_pyramid(t, c, u, 1.8, 1.8, b + 16.6, b + 18.4, trim)
	return b + 18.4


## Point Vicente Lighthouse (1926): a white tower on the cliff, 20 m, its lantern under a red dome.
func _vicente(t, c: Vector2, b: float) -> float:
	for k in 4:
		_cylinder(t, c, lerpf(2.8, 2.1, k / 4.0), b - 0.5 + k * 4.0, b + 3.5 + k * 4.0, WHITE, 16)
	_cylinder(t, c, 2.9, b + 15.5, b + 16.1, Color(0.2, 0.2, 0.2), 16)
	_cylinder(t, c, 1.8, b + 16.1, b + 18.6, Color(0.16, 0.2, 0.22), 12)
	_cylinder(glow, c, 0.8, b + 16.4, b + 18.2, Color(1.0, 0.95, 0.75), 8)
	_dome(t, c, 1.9, b + 18.6, 1.4, Color(0.62, 0.14, 0.1), 12)
	return b + 20.0


## Angels Gate Lighthouse (1913), at the end of the San Pedro breakwater: an octagonal tower in black and
## white stripes on a square base.
func _angels(t, c: Vector2, b: float) -> float:
	b = maxf(b, 4.2)
	_box(t, c, Vector2.RIGHT, 5.0, 5.0, b - 1.0, b + 5.0, WHITE)
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var p0 := c + Vector2(cos(a0), sin(a0)) * 2.7
		var p1 := c + Vector2(cos(a1), sin(a1)) * 2.7
		t.wall(_v(p0, 0), _v(p1, 0), b + 18.0, b + 5.0, Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0)), Color(0.08, 0.08, 0.08) if k % 2 == 0 else WHITE)
	_cylinder(t, c, 1.7, b + 18.0, b + 20.4, Color(0.16, 0.2, 0.22), 8)
	_cylinder(glow, c, 0.7, b + 18.3, b + 20.0, Color(0.6, 1.0, 0.6), 8)
	_pyramid(t, c, Vector2.RIGHT, 1.9, 1.9, b + 20.4, b + 22.0, Color(0.1, 0.1, 0.1))
	return b + 22.0


## The container cranes along the port's terminals: each a portal on four legs on its rails, an A-frame
## above, and a boom reaching out over the water and back over the yard.
func _cranes(t, lm: Dictionary) -> float:
	var paints := [Color(0.85, 0.2, 0.15), Color(0.9, 0.9, 0.88), Color(0.2, 0.4, 0.75), Color(0.92, 0.6, 0.15)]
	var top := 0.0
	var n := 0
	for cr in lm["cranes"]:
		var p := Vector2(float(cr[0]), float(cr[1]))
		var d := Vector2.from_angle(float(cr[2]))
		var v := Vector2(-d.y, d.x)
		var y := float(cr[3])
		var col: Color = paints[n % paints.size()]
		var frame := col if n % 3 != 1 else WHITE
		n += 1
		var legs: Array[Vector2] = []
		for a in [-1.0, 1.0]:
			for w in [-1.0, 1.0]:
				legs.append(p + d * a * 15.0 + v * w * 9.0)
		for q in legs:
			_beam(t, _v(q, y), _v(q, y + 46.0), 0.8, frame)
		for w: float in [-1.0, 1.0]:
			_beam(t, _v(p - d * 15.0 + v * w * 9.0, y + 46.0), _v(p + d * 15.0 + v * w * 9.0, y + 46.0), 0.9, frame)
			_beam(t, _v(p - d * 15.0 + v * w * 9.0, y + 12.0), _v(p + d * 15.0 + v * w * 9.0, y + 12.0), 0.6, frame)
			# The boom: out over the water, back over the yard.
			_beam(t, _v(p - d * 40.0 + v * w * 3.5, y + 48.0), _v(p + d * 72.0 + v * w * 3.5, y + 48.0), 1.1, col)
			# The A-frame, and its stays to the boom's ends.
			var apex := _v(p - d * 13.0 + v * w * 4.0, y + 82.0)
			_beam(t, _v(p - d * 15.0 + v * w * 9.0, y + 46.0), apex, 0.7, frame)
			_beam(t, _v(p + d * 4.0 + v * w * 9.0, y + 46.0), apex, 0.6, frame)
			_beam(t, apex, _v(p + d * 72.0 + v * w * 3.5, y + 49.0), 0.18, Color(0.3, 0.3, 0.3))
			_beam(t, apex, _v(p - d * 40.0 + v * w * 3.5, y + 49.0), 0.18, Color(0.3, 0.3, 0.3))
		for w2: float in [-1.0, 1.0]:
			_beam(t, _v(p - d * 15.0 + v * w2 * 9.0, y + 46.0), _v(p - d * 15.0 - v * w2 * 9.0, y + 46.0), 0.8, frame)
		_box(t, p - d * 22.0, d, 6.0, 4.5, y + 49.0, y + 55.0, frame.darkened(0.1))
		_box(t, p + d * 10.0, d, 2.0, 2.0, y + 42.0, y + 46.0, Color(0.25, 0.3, 0.35))  # the operator's cab
		top = maxf(top, y + 82.0)
	return top


## The Aquarium of the Pacific: its blue roof in waves.
func _aquarium(t, poly: PackedVector2Array, b: float) -> float:
	if poly.size() < 3:
		return b
	var u := _axis(poly)
	var v := Vector2(-u.y, u.x)
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var lo := INF
	var hi := -INF
	var wl := INF
	var wh := -INF
	for q in poly:
		lo = minf(lo, (q - c).dot(u))
		hi = maxf(hi, (q - c).dot(u))
		wl = minf(wl, (q - c).dot(v))
		wh = maxf(wh, (q - c).dot(v))
	var blue := Color(0.22, 0.42, 0.72)
	var top := b + 18.6
	for k in 36:
		var f0 := k / 36.0
		var f1 := (k + 1) / 36.0
		var y0 := b + 18.6 + 5.0 * absf(sin(PI * 3.0 * f0))
		var y1 := b + 18.6 + 5.0 * absf(sin(PI * 3.0 * f1))
		var a0 := c + u * lerpf(lo, hi, f0)
		var a1 := c + u * lerpf(lo, hi, f1)
		t.quad(_v(a0 + v * wl * 0.7, y0), _v(a1 + v * wl * 0.7, y1), _v(a1 + v * wh * 0.7, y1), _v(a0 + v * wh * 0.7, y0), blue)
		top = maxf(top, y0)
	return top


## The Santa Monica Pier's deck runs out to sea along this line.
func _pier_axis() -> Vector2:
	for pr in s.map.get("piers", []):
		if str(pr["n"]) == "Santa Monica Pier":
			var flat: Array = pr["p"]
			var poly := PackedVector2Array()
			for i in range(0, flat.size(), 2):
				poly.append(Vector2(float(flat[i]), float(flat[i + 1])))
			return _axis(poly) if poly.size() > 2 else Vector2(-0.9, 0.43)
	return Vector2(-0.9, 0.43)


## The Pacific Wheel on the Santa Monica Pier: a Ferris wheel 26 m tall, its rim lit with LEDs at night.
func _wheel(t, c: Vector2, b: float, h: float) -> float:
	var u := _pier_axis()
	var nn := Vector2(-u.y, u.x)
	var r := h / 2.0 - 1.5
	var hub := b + h / 2.0 + 0.5
	var cols := [Color(1.0, 0.3, 0.3), Color(1.0, 0.85, 0.3), Color(0.3, 0.8, 1.0), Color(0.6, 1.0, 0.4)]
	for side: float in [-1.0, 1.0]:
		var off := nn * side * 1.2
		for k in 36:
			var a0 := TAU * k / 36.0
			var a1 := TAU * (k + 1) / 36.0
			var p0 := _v(c + off + u * cos(a0) * r, hub + sin(a0) * r)
			var p1 := _v(c + off + u * cos(a1) * r, hub + sin(a1) * r)
			_beam(t, p0, p1, 0.22, WHITE)
			if k % 2 == 0:
				_beam(t, _v(c + off, hub), p0, 0.08, WHITE)
				_box(glow, Vector2(p0.x, p0.z), u, 0.2, 0.2, p0.y - 0.2, p0.y + 0.2, cols[(k >> 1) % cols.size()])
		for leg: float in [-1.0, 1.0]:
			_beam(t, _v(c + off * 2.5 + u * leg * 6.5, b), _v(c + off, hub), 0.35, WHITE)
	for k in 20:
		var a := TAU * k / 20.0
		var p := c + u * cos(a) * r
		_box(t, p, u, 0.8, 0.9, hub + sin(a) * r - 2.2, hub + sin(a) * r - 0.6, cols[k % cols.size()].darkened(0.2))
	return hub + r


## The West Coaster: a steel roller coaster looping round Pacific Park on the pier.
func _coaster(t, c: Vector2, b: float) -> float:
	var u := _pier_axis()
	var v := Vector2(-u.y, u.x)
	var prev := Vector3.ZERO
	var red := Color(0.82, 0.16, 0.12)
	for k in 73:
		var a := TAU * k / 72.0
		var p := c + u * cos(a) * 32.0 + v * sin(a) * 15.0
		var y := b + 7.0 + 4.0 * sin(a * 2.0) + 2.5 * sin(a * 3.0 + 1.0)
		var cur := _v(p, y)
		if k > 0:
			_beam(t, prev, cur, 0.3, red)
			_beam(t, prev + Vector3(0, -0.8, 0), cur + Vector3(0, -0.8, 0), 0.15, red)
		if k % 3 == 0:
			_beam(t, _v(p, b), cur, 0.22, WHITE)
		prev = cur
	return b + 14.0


## The Third Street Promenade: its ivy dinosaurs over their fountains, down the middle of the street.
func _promenade(t, c: Vector2, b: float) -> float:
	var line: PackedVector2Array = PackedVector2Array()
	var best := 0.0
	for run in s.runs_in(s._square_of(c)):
		var r: Dictionary = s.road(int(run[0]))
		if "Promenade" in str(r["n"]) and (r["pts"] as PackedVector2Array).size() > 1:
			var pts: PackedVector2Array = r["pts"]
			var length := pts[0].distance_to(pts[pts.size() - 1])
			if length > best:
				best = length
				line = pts
	var spots: Array[Vector2] = [c]
	if line.size() > 1:
		spots = [line[line.size() >> 2], line[line.size() >> 1], line[(line.size() * 3) >> 2]]
	var green := Color(0.24, 0.42, 0.2)
	for p in spots:
		var y: float = s.ground(p.x, p.y)
		_cylinder(t, p, 3.2, y, y + 0.7, Color(0.7, 0.68, 0.62), 16)
		_cylinder(t, p, 2.9, y + 0.5, y + 0.72, Color(0.3, 0.5, 0.62), 16)
		_box(t, p, Vector2.RIGHT, 2.0, 0.9, y + 0.7, y + 3.2, green)  # body
		_beam(t, _v(p + Vector2(1.6, 0), y + 2.8), _v(p + Vector2(3.0, 0), y + 6.0), 0.4, green)  # neck
		_box(t, p + Vector2(3.3, 0), Vector2.RIGHT, 0.7, 0.4, y + 5.7, y + 6.5, green)  # head
		_beam(t, _v(p - Vector2(1.8, 0), y + 2.4), _v(p - Vector2(4.0, 0), y + 1.0), 0.35, green)  # tail
		for leg: float in [-1.0, 1.0]:
			_box(t, p + Vector2(leg * 1.2, 0.5), Vector2.RIGHT, 0.3, 0.3, y + 0.7, y + 1.6, green)
			_box(t, p + Vector2(leg * 1.2, -0.5), Vector2.RIGHT, 0.3, 0.3, y + 0.7, y + 1.6, green)
	return b + 6.5


## The VENICE sign over Windward Avenue, lit at night.
func _venice_sign(t, c: Vector2, b: float) -> float:
	var dir := _street_dir(c)
	var across := Vector2(-dir.y, dir.x)
	var y := b + 9.0
	for side: float in [-1.0, 1.0]:
		_beam(t, _v(c + across * side * 9.0, b), _v(c + across * side * 9.0, y + 1.6), 0.2, Color(0.2, 0.2, 0.22))
	_beam(t, _v(c - across * 9.0, y + 1.6), _v(c + across * 9.0, y + 1.6), 0.15, Color(0.2, 0.2, 0.22))
	_box(t, c, across, 7.0, 0.15, y - 0.8, y + 1.4, Color(0.15, 0.15, 0.16))
	for side: float in [-1.0, 1.0]:
		_sign_text("VENICE", _v(c + dir * side * 0.2, y + 0.3), dir * side, 110, Color(1.0, 0.95, 0.75))
	return y + 1.6


## Which way the street nearest a place runs.
func _street_dir(c: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var gap := INF
	for run in s.runs_in(s._square_of(c)):
		var ri := int(run[0])
		if s.kind_of(ri) in ["footway", "path", "steps", "track", "service"]:
			continue
		var pts: PackedVector2Array = s.road(ri)["pts"]
		for i in range(int(run[1]), int(run[2])):
			var d := Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1]).distance_to(c)
			if d < gap:
				gap = d
				best = (pts[i + 1] - pts[i]).normalized()
	return best


## LAX's Theme Building (1961): two white parabolic arches crossing over a round restaurant lifted on its core.
func _theme(t, c: Vector2, b: float, h: float) -> float:
	var white := Color(0.95, 0.95, 0.93)
	for axis: Vector2 in [Vector2(0.94, 0.34), Vector2(-0.34, 0.94)]:
		for k in 16:
			var f0 := -1.0 + k / 8.0
			var f1 := -1.0 + (k + 1) / 8.0
			var p0 := _v(c + axis * f0 * 36.0, b + h * (1.0 - f0 * f0))
			var p1 := _v(c + axis * f1 * 36.0, b + h * (1.0 - f1 * f1))
			_beam(t, p0, p1, lerpf(0.8, 1.6, absf(f0)), white)
	_cylinder(t, c, 3.5, b, b + 17.0, white, 12)
	_cylinder(t, c, 13.0, b + 15.0, b + 19.0, white, 32)
	_dome(t, c, 13.0, b + 19.0, 2.5, white, 32)
	_cylinder(glow, c, 12.8, b + 14.6, b + 15.0, Color(0.6, 0.4, 1.0), 32, false)
	return b + h


## LAX's control tower (1996): 84 m, its shaft spreading at the top into the cab.
func _control_tower(t, c: Vector2, b: float, h: float) -> float:
	for k in 6:
		_cylinder(t, c, lerpf(4.5, 2.6, k / 6.0), b + k * 11.0, b + (k + 1) * 11.0, Color(0.88, 0.88, 0.86), 12)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector2(cos(a), sin(a))
		_beam(t, _v(c + d * 2.6, b + 58.0), _v(c + d * 7.0, b + 66.0), 0.5, Color(0.88, 0.88, 0.86))
	_cylinder(t, c, 7.5, b + 66.0, b + 67.0, Color(0.85, 0.85, 0.83), 16)
	_cylinder(t, c, 7.2, b + 67.0, b + 73.0, Color(0.2, 0.3, 0.3), 16)
	_cylinder(t, c, 7.8, b + 73.0, b + 75.0, Color(0.9, 0.9, 0.88), 16)
	_beam(t, _v(c, b + 75.0), _v(c, b + h), 0.2, Color(0.7, 0.2, 0.2))
	return b + h


## The LAX gateway: fifteen glass pylons in a ring at Century and Sepulveda, lit in colours at night; and LAX.
func _pylons(_t, c: Vector2, b: float) -> float:
	var cols := [Color(0.85, 0.55, 0.95), Color(0.5, 0.75, 1.0), Color(0.95, 0.6, 0.75)]
	for k in 15:
		var a := TAU * k / 15.0
		var p := c + Vector2(cos(a), sin(a)) * 60.0
		var y: float = s.ground(p.x, p.y)
		for j in 3:
			_box(glow, p, Vector2(cos(a), sin(a)), lerpf(1.3, 0.8, j / 3.0), lerpf(1.3, 0.8, j / 3.0), y + j * 10.0, y + (j + 1) * 10.0, cols[k % cols.size()])
	_sign_text("LAX", _v(c + Vector2(70.0, 0.0), b + 5.0), Vector2(1, 0), 400, Color(0.95, 0.95, 0.95))
	_sign_text("LAX", _v(c + Vector2(70.0, 0.0), b + 5.0), Vector2(-1, 0), 400, Color(0.95, 0.95, 0.95))
	return b + 30.0


## Tommy Trojan (1930): the bronze Trojan on his granite pedestal at the heart of USC.
func _statue(t, c: Vector2, b: float) -> float:
	var bronze := Color(0.36, 0.28, 0.18)
	_box(t, c, Vector2.RIGHT, 1.6, 1.6, b, b + 3.4, Color(0.55, 0.55, 0.56))
	_box(t, c, Vector2.RIGHT, 0.4, 0.28, b + 3.4, b + 5.0, bronze)
	_box(t, c, Vector2.RIGHT, 0.2, 0.2, b + 5.0, b + 5.4, bronze)
	_cylinder(t, c + Vector2(0.45, 0.2), 0.55, b + 3.9, b + 4.0, bronze, 10)
	_beam(t, _v(c - Vector2(0.4, 0), b + 4.6), _v(c - Vector2(0.8, 0), b + 6.0), 0.05, bronze)
	return b + 6.0


## The Los Angeles Memorial Coliseum (1923): its bowl, sunk into the ground, rows of seats round the field;
## and at the east end the Peristyle, a colonnade of arches with the Olympic torch on top.
func _coliseum(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"]) + 0.3
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var u := _axis(poly)
	if u.x < 0.0:
		u = -u  # toward the east end
	var v := Vector2(-u.y, u.x)
	var ru := 0.0
	var rv := 0.0
	for q in poly:
		ru = maxf(ru, absf((q - c).dot(u)))
		rv = maxf(rv, absf((q - c).dot(v)))
	ru = minf(ru * 0.82, 165.0)
	rv = minf(rv * 0.82, 120.0)
	var ring := func(f: float, a: float) -> Vector2:
		return c + u * cos(a) * ru * f + v * sin(a) * rv * f
	# The field.
	for k in 48:
		var a0 := TAU * k / 48.0
		var a1 := TAU * (k + 1) / 48.0
		_tri(t, _v(c, b), _v(ring.call(0.48, a0), b), _v(ring.call(0.48, a1), b), Color(0.32, 0.55, 0.27), Vector3.UP)
	var rows := 26
	for r in rows:
		var f0 := 0.48 + 0.5 * r / rows
		var f1 := 0.48 + 0.5 * (r + 1) / rows
		var y := b + 0.4 + r * 0.72
		var col := Color(0.55, 0.16, 0.14) if r % 2 == 0 else Color(0.5, 0.14, 0.12)
		for k in 64:
			var a0 := TAU * k / 64.0
			var a1 := TAU * (k + 1) / 64.0
			t.quad(_v(ring.call(f0, a0), y), _v(ring.call(f0, a1), y), _v(ring.call(f1, a1), y), _v(ring.call(f1, a0), y), col)
			t.quad(_v(ring.call(f0, a0), y), _v(ring.call(f0, a1), y), _v(ring.call(f0, a1), y - 0.72), _v(ring.call(f0, a0), y - 0.72), Color(0.68, 0.64, 0.58))
	var rim := b + rows * 0.72 + 0.4
	for k in 64:
		var a0 := TAU * k / 64.0
		var a1 := TAU * (k + 1) / 64.0
		var p0: Vector2 = ring.call(0.98, a0)
		var p1: Vector2 = ring.call(0.98, a1)
		t.wall(_v(p0, 0), _v(p1, 0), rim + 1.0, b - 1.0, _v(((p0 + p1) / 2.0 - c).normalized(), 0), Color(0.82, 0.74, 0.6))
	# The Peristyle: 13 arches across the east end.
	var east := c + u * ru * 0.98
	for k in 14:
		var p := east + v * (k - 6.5) * 6.4
		_box(t, p, u, 2.0, 1.0, b, rim + 14.0, Color(0.86, 0.78, 0.64))
	_box(t, east, u, 2.4, 45.0, rim + 10.0, rim + 16.0, Color(0.86, 0.78, 0.64))
	_box(t, east, u, 3.0, 3.0, rim + 16.0, rim + 20.0, Color(0.86, 0.78, 0.64))
	_cylinder(t, east, 2.2, rim + 20.0, rim + 22.0, Color(0.55, 0.45, 0.3), 12)
	_cylinder(glow, east, 1.4, rim + 22.0, rim + 24.5, Color(1.0, 0.6, 0.2), 8)
	return rim + 24.5


## Royce Hall (1929): UCLA's Romanesque hall of brick, its twin towers on the front facing Powell Library.
func _royce(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"])
	var brick := Color(0.66, 0.36, 0.26)
	var tile := Color(0.66, 0.33, 0.23)
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var face := (Vector2(float(lm["face"][0]), float(lm["face"][1])) - c).normalized()
	var deep := 0.0
	for q in poly:
		deep = maxf(deep, (q - c).dot(face))
	_extrude(t, poly, b - 0.5, b + 17.0, brick, tile)
	var front := c + face * (deep - 6.0)
	var side := Vector2(-face.y, face.x)
	for sgn: float in [-1.0, 1.0]:
		var p := front + side * sgn * 15.0
		_box(t, p, face, 4.2, 4.2, b + 17.0, b + 31.0, brick)
		_box(t, p, face, 3.6, 3.6, b + 31.0, b + 33.0, Color(0.85, 0.8, 0.7))
		_pyramid(t, p, face, 3.8, 3.8, b + 33.0, b + 35.6, tile)
	_pyramid(t, c, face, 20.0, 12.0, b + 17.0, b + 22.0, tile, 0.3)
	return b + 35.6


## Powell Library (1929): brick and tile, its octagonal domed tower facing Royce Hall across the quad.
func _powell(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"])
	var brick := Color(0.66, 0.36, 0.26)
	var tile := Color(0.66, 0.33, 0.23)
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var face := (Vector2(float(lm["face"][0]), float(lm["face"][1])) - c).normalized()
	_extrude(t, poly, b - 0.5, b + 16.0, brick, tile)
	_pyramid(t, c, face, 18.0, 14.0, b + 16.0, b + 20.0, tile, 0.4)
	var tower := c + face * 8.0
	_cylinder(t, tower, 9.0, b + 16.0, b + 29.0, brick, 8)
	_cylinder(t, tower, 9.4, b + 29.0, b + 30.0, Color(0.85, 0.8, 0.7), 8)
	_dome(t, tower, 8.6, b + 30.0, 7.0, tile, 8)
	_cylinder(t, tower, 1.4, b + 36.5, b + 38.8, Color(0.85, 0.8, 0.7), 8)
	return b + 38.8


## LMU's Sacred Heart Chapel (1953): white, a tall bell tower at its front, tile roofs.
func _chapel(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"])
	var white := Color(0.94, 0.92, 0.87)
	var tile := Color(0.66, 0.33, 0.23)
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var u := _axis(poly)
	var reach := 0.0
	for q in poly:
		reach = maxf(reach, (q - c).dot(u))
	_extrude(t, poly, b - 0.5, b + 14.0, white, white)
	_pyramid(t, c, u, reach, 10.0, b + 14.0, b + 19.0, tile, 0.85)
	var tw := c + u * (reach - 4.0) + Vector2(-u.y, u.x) * 9.0
	_box(t, tw, u, 3.6, 3.6, b - 0.5, b + 28.0, white)
	_box(t, tw, u, 3.2, 3.2, b + 28.0, b + 32.0, Color(0.3, 0.3, 0.3))
	_box(t, tw, u, 3.6, 3.6, b + 32.0, b + 33.0, white)
	_dome(t, tw, 3.4, b + 33.0, 3.6, tile, 12)
	_beam(t, _v(tw, b + 36.6), _v(tw, b + 37.8), 0.12, Color(0.85, 0.75, 0.4))
	return b + 37.8


## SoFi Stadium (2020): its bowl sunk into the ground under a vast translucent canopy, a rounded oblong that also
## covers the plaza and the YouTube Theater; open at the sides, on columns.
func _sofi(t, poly: PackedVector2Array, lm: Dictionary) -> float:
	var b := float(lm["base"])
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var u := _axis(poly)
	var v := Vector2(-u.y, u.x)
	var ru := 0.0
	var rv := 0.0
	for q in poly:
		ru = maxf(ru, absf((q - c).dot(u)))
		rv = maxf(rv, absf((q - c).dot(v)))
	ru *= 0.92
	rv *= 0.8
	var canopy := Color(0.93, 0.94, 0.95)
	var edge := func(a: float) -> Vector2:
		# A superellipse: an oblong with rounded ends.
		var ca := cos(a)
		var sa := sin(a)
		return c + u * signf(ca) * pow(absf(ca), 0.6) * ru + v * signf(sa) * pow(absf(sa), 0.6) * rv
	var rings := 8
	for r in rings:
		var f0 := float(r) / rings
		var f1 := float(r + 1) / rings
		var y0 := b + 52.0 - 40.0 * f0 * f0
		var y1 := b + 52.0 - 40.0 * f1 * f1
		for k in 48:
			var a0: Vector2 = edge.call(TAU * k / 48.0)
			var a1: Vector2 = edge.call(TAU * (k + 1) / 48.0)
			t.quad(_v(c + (a0 - c) * f0, y0), _v(c + (a1 - c) * f0, y0), _v(c + (a1 - c) * f1, y1), _v(c + (a0 - c) * f1, y1), canopy.darkened(0.05 * (r % 2)))
	for k in 48:
		var p: Vector2 = edge.call(TAU * k / 48.0)
		_beam(t, _v(p, s.ground(p.x, p.y)), _v(p, b + 12.0), 0.6, Color(0.75, 0.75, 0.76))
	return b + 52.0


## The Kia Forum (1967): "the Fabulous Forum", round, ringed by eighty tall white columns.
func _forum(t, poly: PackedVector2Array, c: Vector2, b: float, h: float) -> float:
	var r := 0.0
	for q in poly:
		r = maxf(r, q.distance_to(c))
	r = minf(r, 66.0)
	_cylinder(t, c, r - 4.0, b - 0.5, b + h - 1.0, Color(0.86, 0.82, 0.74), 48)
	_dome(t, c, r - 2.0, b + h - 1.0, 5.0, Color(0.88, 0.86, 0.82), 48)
	for k in 80:
		var a := TAU * k / 80.0
		var p := c + Vector2(cos(a), sin(a)) * r
		_box(t, p, Vector2(cos(a), sin(a)), 0.6, 0.9, b - 0.5, b + h, WHITE)
	_cylinder(t, c, r + 0.8, b + h, b + h + 1.4, WHITE, 80, false)
	return b + h + 5.0


## Intuit Dome (2024), the Clippers' arena: a great oval, pale and fritted, its roof covered in solar panels.
func _intuit(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	_extrude(t, poly, b - 0.5, b + 26.0, Color(0.86, 0.87, 0.89), Color(0.86, 0.87, 0.89))
	var inner := PackedVector2Array()
	for q in poly:
		inner.append(c + (q - c) * 0.88)
	_extrude(t, inner, b + 26.0, b + 32.0, Color(0.7, 0.72, 0.75), Color(0.14, 0.18, 0.3))
	return b + 32.0


## The Beverly Center (1982): a windowless box of shops lifted over eight floors of parking, its glass
## escalator tubes climbing the outside.
func _beverly(t, poly: PackedVector2Array, b: float, h: float) -> float:
	var grey := Color(0.56, 0.58, 0.6)
	_extrude(t, poly, b - 0.5, b + h, grey, Color(0.5, 0.5, 0.5))
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var y := b + 3.0
	while y < b + 26.0:
		var ring := PackedVector2Array()
		for q in poly:
			ring.append(c + (q - c) * 1.003)
		for i in ring.size():
			var r0 := ring[i]
			var r1 := ring[(i + 1) % ring.size()]
			t.wall(_v(r0, 0), _v(r1, 0), y + 0.8, y, _v((r0 + r1) / 2.0 - c, 0).normalized(), grey.darkened(0.25))
		y += 3.2
	# The escalator tubes on its longest face.
	var best := 0
	var far := -INF
	for i in poly.size():
		var e := poly[(i + 1) % poly.size()] - poly[i]
		if e.length() > far:
			far = e.length()
			best = i
	var a := poly[best]
	var e2 := poly[(best + 1) % poly.size()]
	var out := (a + e2) / 2.0 - c
	out = out.normalized() * 3.0
	_beam(t, _v(a.lerp(e2, 0.2) + out, b + 1.0), _v(a.lerp(e2, 0.5) + out, b + 30.0), 2.2, Color(0.55, 0.65, 0.72))
	_beam(t, _v(a.lerp(e2, 0.5) + out, b + 1.0), _v(a.lerp(e2, 0.8) + out, b + 30.0), 2.2, Color(0.55, 0.65, 0.72))
	return b + h


## The Grove: its fountain in the middle, and a green trolley.
func _grove(t, c: Vector2) -> float:
	var y: float = s.ground(c.x, c.y)
	_cylinder(t, c, 12.0, y, y + 0.8, Color(0.78, 0.74, 0.66), 24)
	_cylinder(t, c, 11.4, y + 0.6, y + 0.82, Color(0.3, 0.5, 0.65), 24)
	_cylinder(t, c, 1.5, y + 0.8, y + 3.5, Color(0.78, 0.74, 0.66), 12)
	_cylinder(glow, c, 0.5, y + 3.5, y + 7.0, Color(0.85, 0.92, 1.0), 8)
	var p := c + Vector2(30.0, 8.0)
	var ty: float = s.ground(p.x, p.y)
	_box(t, p, Vector2.RIGHT, 4.5, 1.3, ty + 0.4, ty + 3.0, Color(0.15, 0.4, 0.25))
	_box(t, p, Vector2.RIGHT, 4.5, 1.3, ty + 3.0, ty + 4.6, Color(0.6, 0.15, 0.12))
	return y + 7.0


## The Original Farmers Market's white clock tower at Third and Fairfax.
func _clock_tower(t, poly: PackedVector2Array) -> float:
	var c := poly[0]
	var best := -INF
	for q in poly:
		if q.x - q.y > best:  # its east and north corner, at the crossroads
			best = q.x - q.y
			c = q
	var y: float = s.ground(c.x, c.y)
	_box(t, c, Vector2.RIGHT, 2.2, 2.2, y - 0.5, y + 17.0, Color(0.95, 0.94, 0.9))
	_pyramid(t, c, Vector2.RIGHT, 2.6, 2.6, y + 17.0, y + 20.0, Color(0.2, 0.4, 0.3))
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_box(glow, c + d * 2.25, Vector2(d.y, d.x) if d.y != 0.0 else Vector2.UP, 1.1, 0.04, y + 13.0, y + 15.2, Color(1.0, 0.98, 0.9))
	_sign_text("FARMERS MARKET", _v(c + Vector2(0, 2.3), y + 10.5), Vector2(0, 1), 70, Color(0.2, 0.4, 0.3))
	return y + 20.0


## The Academy Museum's sphere (2021): a concrete ball 40 m across, lifted on legs, its top a glass dome.
func _sphere(t, c: Vector2, b: float) -> float:
	var mid := b + 24.0
	_dome(t, c, 19.0, mid, 19.0, Color(0.6, 0.72, 0.78), 24)
	_dome(t, c, 19.0, mid, -16.0, Color(0.78, 0.76, 0.72), 24)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_beam(t, _v(c + Vector2(cos(a), sin(a)) * 7.0, b), _v(c + Vector2(cos(a), sin(a)) * 9.0, mid - 12.0), 1.0, Color(0.78, 0.76, 0.72))
	return mid + 19.0


## The Petersen: its red building wrapped in ribbons of stainless steel.
func _petersen(t, poly: PackedVector2Array, b: float) -> float:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	for k in 5:
		var along := 0.0
		for i in poly.size():
			var a := poly[i]
			var e := poly[(i + 1) % poly.size()]
			var out_a := c + (a - c) * 1.06 + (a - c).normalized() * (1.0 + k * 0.4)
			var out_e := c + (e - c) * 1.06 + (e - c).normalized() * (1.0 + k * 0.4)
			var d := a.distance_to(e)
			var n := maxi(1, int(d / 4.0))
			for j in n:
				var f0 := float(j) / n
				var f1 := float(j + 1) / n
				var s0 := along + d * f0
				var s1 := along + d * f1
				var y0 := b + 5.0 + k * 4.4 + 2.5 * sin(s0 * 0.035 + k)
				var y1 := b + 5.0 + k * 4.4 + 2.5 * sin(s1 * 0.035 + k)
				var p0 := out_a.lerp(out_e, f0)
				var p1 := out_a.lerp(out_e, f1)
				t.quad(_v(p0, y0 + 1.2), _v(p1, y1 + 1.2), _v(p1, y1), _v(p0, y0), Color(0.83, 0.84, 0.86))
			along += d
	return b + 28.0


## The La Brea Tar Pits: the Lake Pit's black water, and its mammoths, one of them stuck.
func _tarpits(t, c: Vector2, b: float) -> float:
	var pit := c + Vector2(-60.0, 40.0)
	var y: float = s.ground(pit.x, pit.y) + 0.15
	for k in 24:
		var a0 := TAU * k / 24.0
		var a1 := TAU * (k + 1) / 24.0
		_tri(t, _v(pit, y), _v(pit + Vector2(cos(a0) * 34.0, sin(a0) * 20.0), y), _v(pit + Vector2(cos(a1) * 34.0, sin(a1) * 20.0), y), Color(0.07, 0.07, 0.06), Vector3.UP)
	for m in [[pit + Vector2(6.0, 2.0), 1.0, -1.2], [pit + Vector2(-30.0, -16.0), 1.0, 0.0], [pit + Vector2(-36.0, -14.0), 0.6, 0.0]]:
		var p: Vector2 = m[0]
		var sc: float = m[1]
		var my: float = maxf(s.ground(p.x, p.y), y) + float(m[2])
		var brown := Color(0.36, 0.3, 0.26)
		_box(t, p, Vector2.RIGHT, 2.6 * sc, 1.2 * sc, my + 1.4 * sc, my + 3.4 * sc, brown)
		_box(t, p + Vector2(2.9 * sc, 0), Vector2.RIGHT, 0.9 * sc, 0.8 * sc, my + 2.2 * sc, my + 3.8 * sc, brown)
		_beam(t, _v(p + Vector2(3.6 * sc, 0), my + 2.4 * sc), _v(p + Vector2(4.2 * sc, 0), my + 0.4), 0.3 * sc, brown)
		for lx: float in [-1.8, 1.8]:
			for lz: float in [-0.8, 0.8]:
				_box(t, p + Vector2(lx * sc, lz * sc), Vector2.RIGHT, 0.4 * sc, 0.4 * sc, my, my + 1.5 * sc, brown)
		for side: float in [-1.0, 1.0]:
			_beam(t, _v(p + Vector2(3.4 * sc, side * 0.5 * sc), my + 2.2 * sc), _v(p + Vector2(5.0 * sc, side * 0.9 * sc), my + 3.0 * sc), 0.12 * sc, Color(0.92, 0.9, 0.82))
	return b + 5.0


## The Sunset Strip's billboards: big lit boards on poles along Sunset Boulevard through West Hollywood.
func _billboards(t, c: Vector2) -> float:
	var cols := [Color(0.95, 0.35, 0.3), Color(0.3, 0.6, 0.95), Color(0.95, 0.85, 0.35), Color(0.6, 0.35, 0.9), Color(0.3, 0.85, 0.6), Color(0.95, 0.55, 0.2)]
	var n := 0
	var top := 0.0
	var since := 0.0
	for dz in range(-4, 5):
		for dx in range(-30, 31):
			var key := Vector2i(floori(c.x / 32.0) + dx, floori(c.y / 32.0) + dz)
			for sg: Vector2i in s._segs_near(key):
				var r: Dictionary = s.road(sg.x)
				if not str(r["n"]).ends_with("Sunset Boulevard"):
					continue
				var pts: PackedVector2Array = r["pts"]
				var a := pts[sg.y]
				var e := pts[sg.y + 1]
				since += a.distance_to(e)
				if since < 130.0 or a.distance_to(c) > 1100.0:
					continue
				since = 0.0
				var d := (e - a).normalized()
				var nn := Vector2(-d.y, d.x) * (1.0 if n % 2 == 0 else -1.0)
				var p := a + nn * (float(r["w"]) / 2.0 + 8.0)
				var y: float = s.ground(p.x, p.y)
				_box(t, p, d, 0.35, 0.35, y, y + 11.0, Color(0.35, 0.35, 0.36))
				_box(t, p - nn * 0.4, d, 7.4, 0.3, y + 10.0, y + 15.2, Color(0.2, 0.2, 0.22))
				_box(glow, p - nn * 0.65, d, 7.0, 0.05, y + 10.3, y + 14.9, cols[n % cols.size()])
				n += 1
				top = maxf(top, y + 15.2)
	return top


## Randy's Donuts (1953) in Inglewood: the giant donut on its roof, 10 m across.
func _donut(t, poly: PackedVector2Array, c: Vector2, b: float) -> float:
	if poly.size() >= 3:
		c = _bounds(poly).get_center()
	var d := _street_dir(c)
	var y := b + 5.5 + 5.0
	var brown := Color(0.72, 0.48, 0.24)
	var big := 3.6
	var tube := 1.35
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		for j in 8:
			var b0 := TAU * j / 8.0
			var b1 := TAU * (j + 1) / 8.0
			var pt := func(a: float, bb: float) -> Vector3:
				var rr := big + tube * cos(bb)
				var p := c + d * cos(a) * rr
				return _v(p, y + sin(a) * rr) + _v(Vector2(-d.y, d.x) * tube * sin(bb), 0)
			t.quad(pt.call(a0, b0), pt.call(a1, b0), pt.call(a1, b1), pt.call(a0, b1), brown if j != 2 else brown.lightened(0.2))
	for side: float in [-1.0, 1.0]:
		_beam(t, _v(c + d * side * 2.0, b + 4.5), _v(c + d * side * 2.0, y - big), 0.2, Color(0.3, 0.3, 0.3))
	return y + big + tube


## Where Crenshaw Boulevard ends, high on the Palos Verdes hills: a barrier, and beyond it the trail on
## into the Portuguese Bend Reserve and down toward the slide.
func _road_end(t, c: Vector2, b: float, text: String) -> float:
	var d := _street_dir(c)
	var across := Vector2(-d.y, d.x)
	for k in 8:
		var p := c + across * (k - 3.5) * 1.1
		_box(t, p, across, 0.55, 0.12, b + 0.6, b + 1.2, Color(0.95, 0.8, 0.1) if k % 2 == 0 else Color(0.1, 0.1, 0.1))
	for sgn: float in [-1.0, 1.0]:
		_box(t, c + across * sgn * 4.6, across, 0.1, 0.1, b, b + 1.2, Color(0.4, 0.4, 0.4))
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = 26
	lb.pixel_size = 0.03
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = _v(c, b + 4.0)
	lb.visibility_range_end = 900.0
	s.add_child(lb)
	return b + 1.2


## Boats moored in the marinas, along the docks.
func _boats(lm: Dictionary) -> float:
	var meshes: Array[ArrayMesh] = []
	for sail in 2:
		var tt = s.new_tri()
		_box(tt, Vector2.ZERO, Vector2(0, -1), 5.0, 1.6, -0.3, 1.0, WHITE)
		_box(tt, Vector2(0, -5.4), Vector2(0, -1), 0.6, 1.0, -0.3, 0.9, WHITE)
		_box(tt, Vector2(0, 0.8), Vector2(0, -1), 2.2, 1.1, 1.0, 2.2, Color(0.85, 0.87, 0.9) if sail == 0 else Color(0.3, 0.32, 0.36))
		if sail == 1:
			_beam(tt, Vector3(0, 1.0, -1.0), Vector3(0, 13.0, -1.0), 0.07, Color(0.85, 0.85, 0.85))
		meshes.append(s._to_mesh(tt, s.mat))
	for sail in 2:
		var list: Array = []
		for bt in lm["boats"]:
			if (int(bt[4]) == 2) == (sail == 1):
				list.append(bt)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[sail]
		mm.instance_count = list.size()
		for i in list.size():
			var bt: Array = list[i]
			var sc := float(bt[3]) / 10.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(bt[2])).scaled(Vector3(sc, 1.0, sc)), Vector3(float(bt[0]), -0.1, float(bt[1]))))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Boats_%d" % sail
		mmi.multimesh = mm
		s.add_child(mmi)
	return 2.0
