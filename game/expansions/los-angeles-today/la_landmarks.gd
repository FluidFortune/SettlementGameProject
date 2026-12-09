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
			"spire":
				top = _spire(t, c, b, float(lm["roof"]), float(lm["h"]))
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


## The Wilshire Grand: the map's tower up to its roof at 284 m, then its glass sail and the spire to 335 m.
func _spire(t, c: Vector2, b: float, roof: float, h: float) -> float:
	var u := Vector2(0.6, 0.8)
	for k in 4:
		var f := k / 4.0
		_box(t, c, u, 15.0 * (1.0 - f), 1.2, b + roof + 4.0 * k, b + roof + 4.0 * (k + 1), Color(0.75, 0.85, 0.92))
	_box(t, c, u, 0.7, 0.7, b + roof, b + h, WHITE)
	return b + h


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
