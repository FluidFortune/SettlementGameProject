extends "res://expansions/los-angeles-today/la_landmarks.gd"
## Portland's landmarks: the bridges over the Willamette and the Columbia first (owner, 19 Dec: "attention to detail on
## the bridge and famous landmarks"). The map gives each bridge's roads; tools/landmarks_portland.py raises its deck to
## its real clearance over the river and records its line, its height every 5 m and where its spans stand (their real
## lengths, set over the channel). Each is built here along that line in its own kind of structure and its own colours:
##
##   St. Johns (1931): suspension, 368 m main span 62 m over the river, Gothic towers 124 m, ODOT green; the cathedral
##     arches of its approach over Cathedral Park.
##   Fremont (1973): tied arch, 383 m main span, arch 116 m over the river, two decks; flags at the crown (since 1976).
##   Broadway (1913): Rall bascule, its leaves' top chords dipping to the middle, counterweights over the deck; Petit
##     trusses; Golden Gate red.
##   Steel (1912): double-deck vertical lift, black: the railroad below, the road and the MAX above.
##   Burnside (1926): Strauss bascule on deck trusses; its two Italian Renaissance towers.
##   Morrison (1958): Chicago bascule on deck trusses; its control houses' canted windows.
##   Hawthorne (1910): Parker trusses and a vertical lift span, towers 50 m over the deck; green with red trim.
##   Marquam (1966): double-deck cantilever truss, 134 m span, 40 m over the river.
##   Ross Island (1926): cantilever deck truss, its lower chord an arch; deep blue-green.
##   Tilikum Crossing (2015): cable-stayed, 238 m span, white towers 55 m over the river, for trains, buses and people.
##   Sellwood (2016): three steel deck arches, two ribs each.
##   Interstate (1917, 1958): twin Parker truss bridges, each with a lift span and its towers; the hump south of it.
##   Oregon City Arch (1922): a steel arch cased in gunite over the falls' river.

var P := PackedVector3Array()  # the bridge being built: its deck line (x, height of its top deck, z), every 5 m
var C := PackedFloat32Array()  # distance along it
var LOWS := PackedFloat32Array()  # its lowest deck at each point (a double deck)
var W := 0.0  # the river's surface under it
var HALF := 10.0
var COL := Color.WHITE

const PIER := Color(0.66, 0.64, 0.6)
const ROOF_TILE := Color(0.55, 0.3, 0.22)
const LAMP := Color(1.0, 0.25, 0.18)


func build(t) -> void:
	super.build(t)
	for k in drawn.size():
		var lm: Dictionary = {}
		for x in s.map.get("landmarks", []):
			if str(x["n"]) == str(drawn[k][0]):
				lm = x
		if lm.is_empty():
			continue
		var c := Vector2(float(lm["c"][0]), float(lm["c"][1]))
		match str(lm["kind"]):
			"pdx_bridge":
				drawn[k][2] = _pdx_bridge(t, lm)
			"union_tower":
				drawn[k][2] = _union_tower(t, lm, c)
			"stag_sign":
				drawn[k][2] = _stag_sign(t, lm, c)
			"pcsq":
				drawn[k][2] = _pcsq(t, lm, c)
			"china_gate":
				drawn[k][2] = _china_gate(t, lm, c)
			"submarine":
				drawn[k][2] = _submarine(t, lm, c)
			"tram":
				drawn[k][2] = _tram(t, lm)
			"falls":
				drawn[k][2] = _falls(t, lm)


# ---------------------------------------------------------------- along the deck

func _load(lm: Dictionary) -> void:
	var raw: Array = lm["path"]
	P = PackedVector3Array()
	C = PackedFloat32Array()
	for k in range(0, raw.size() - 2, 3):
		P.append(Vector3(float(raw[k]), float(raw[k + 2]), float(raw[k + 1])))
	C.append(0.0)
	for k in range(1, P.size()):
		C.append(C[k - 1] + Vector2(P[k].x - P[k - 1].x, P[k].z - P[k - 1].z).length())
	LOWS = PackedFloat32Array(lm.get("low", []))
	W = float(lm["water"])
	HALF = float(lm["half"])
	var c: Array = lm["col"]
	COL = Color(float(c[0]), float(c[1]), float(c[2]))


func _deck(d: float) -> float:
	return _path_at(P, C, d).y


func _low(d: float) -> float:
	if LOWS.size() != P.size():
		return _deck(d)
	var k := clampi(C.bsearch(d) - 1, 0, P.size() - 2)
	var f := clampf((d - C[k]) / maxf(C[k + 1] - C[k], 0.01), 0.0, 1.0)
	return lerpf(LOWS[k], LOWS[k + 1], f)


## A point `s` metres right of the line, d along it, at height y.
func _at(d: float, s_: float, y: float) -> Vector3:
	var p := _path_at(P, C, d)
	var u := _path_dir(P, C, d)
	return Vector3(p.x - u.y * s_, y, p.z + u.x * s_)


func _plan(d: float, s_: float) -> Vector2:
	var q := _at(d, s_, 0.0)
	return Vector2(q.x, q.z)


func _bed(d: float, s_: float) -> float:
	var q := _plan(d, s_)
	return minf(s.ground(q.x, q.y), W) - 3.0


## A concrete pier across the line at d: from the riverbed (or the ground) up to `top`.
func _pier(t, d: float, top: float, along := 5.0, wide := 0.0, col := PIER) -> void:
	var half := (HALF + 2.0) if wide <= 0.0 else wide
	var c := _plan(d, 0.0)
	var u := _path_dir(P, C, d)
	_box(t, c, u, along / 2.0, half, minf(_bed(d, -half), _bed(d, half)), top, col)
	_box(t, c, u, along / 2.0 + 0.4, half + 0.4, top - 1.0, top, col.lightened(0.08))


func _b(t, a: Vector3, e: Vector3, r: float, col: Color) -> void:
	_beam(t, a, e, r, col)


## A pointed (Gothic) arch from a to e, rising `rise` above them at its point.
func _pointed(t, a: Vector3, e: Vector3, rise: float, r: float, col: Color, steps := 10) -> void:
	var prev := a
	for k in range(1, steps + 1):
		var f := float(k) / steps
		var q := a.lerp(e, f)
		q.y += rise * sqrt(1.0 - absf(1.0 - 2.0 * f))
		_b(t, prev, q, r, col)
		prev = q


# ---------------------------------------------------------------- trusses

## One side of a truss, from d0 to d1, its plane `side` metres right of the line: the lower chord at bot(d), the upper
## at top(d), `n` panels; diagonals running down toward the middle (Pratt), or alternating (Warren). `ends` slopes the end
## posts (a through truss); a deck truss has square ends.
func _truss_side(t, d0: float, d1: float, side: float, bot: Callable, top: Callable, n: int, col: Color, r := 0.32,
		warren := false, ends := true, verticals := true) -> void:
	var pb: Array[Vector3] = []
	var pt: Array[Vector3] = []
	for k in n + 1:
		var d := lerpf(d0, d1, float(k) / n)
		pb.append(_at(d, side, float(bot.call(d))))
		pt.append(_at(d, side, float(top.call(d))))
	var mid := n / 2.0
	for k in n + 1:
		if k > 0:
			_b(t, pb[k - 1], pb[k], r * 1.35, col)  # lower chord
			if not (ends and (k == 1 or k == n)):
				_b(t, pt[k - 1], pt[k], r * 1.35, col)  # upper chord
		var end_post := ends and (k == 0 or k == n)
		if verticals and not end_post:
			_b(t, pb[k], pt[k], r, col)
		if k > 0:
			if ends and k == 1:
				_b(t, pb[0], pt[1], r * 1.35, col)
			elif ends and k == n:
				_b(t, pt[n - 1], pb[n], r * 1.35, col)
			elif warren:
				if k % 2 == 1:
					_b(t, pb[k - 1], pt[k], r * 0.85, col)
				else:
					_b(t, pt[k - 1], pb[k], r * 0.85, col)
			elif float(k) - 0.5 < mid:
				_b(t, pt[k - 1], pb[k], r * 0.85, col)
			else:
				_b(t, pt[k], pb[k - 1], r * 0.85, col)


## A pair of trusses (either side of the deck at ±half), braced across their tops (a through truss) or their bottoms.
func _truss(t, d0: float, d1: float, half: float, bot: Callable, top: Callable, n: int, col: Color, r := 0.32,
		warren := false, through := true, verticals := true) -> void:
	for side: float in [-half, half]:
		_truss_side(t, d0, d1, side, bot, top, n, col, r, warren, through, verticals)
	var k0 := 1 if through else 0
	var k1 := n - 1 if through else n
	for k in range(k0, k1 + 1):
		var d := lerpf(d0, d1, float(k) / n)
		var y: float = top.call(d) if through else bot.call(d)
		_b(t, _at(d, -half, y), _at(d, half, y), r * 0.9, col)
		if k < k1:
			var e := lerpf(d0, d1, float(k + 1) / n)
			var y2: float = top.call(e) if through else bot.call(e)
			_b(t, _at(d, -half, y), _at(e, half, y2), r * 0.5, col)
			_b(t, _at(d, half, y), _at(e, -half, y2), r * 0.5, col)
	if through:
		# Portals: a deep strut and knee braces where the end posts meet the top chord.
		for k: int in [1, n - 1]:
			var d := lerpf(d0, d1, float(k) / n)
			var y: float = top.call(d)
			_b(t, _at(d, -half, y - 1.6), _at(d, half, y - 1.6), r * 0.9, col)
			for side: float in [-1.0, 1.0]:
				_b(t, _at(d, side * half, y - 4.0), _at(d, side * (half - 3.0), y - 1.6), r * 0.6, col)


## A Parker truss's upper chord: low at its ends, highest at its middle, in straight pieces panel to panel.
func _parker(d0: float, d1: float, lo: float, hi: float, base: Callable) -> Callable:
	return func(d: float) -> float:
		var f := clampf((d - d0) / maxf(d1 - d0, 1.0), 0.0, 1.0)
		return float(base.call(d)) + lerpf(lo, hi, pow(sin(PI * f), 0.6))


func _flat(off: float) -> Callable:
	return func(d: float) -> float: return _deck(d) + off


func _flat_low(off: float) -> Callable:
	return func(d: float) -> float: return _low(d) + off


func _panels(d0: float, d1: float, panel: float) -> int:
	return maxi(2, int(round((d1 - d0) / panel / 2.0)) * 2)


## A lift tower at d: four legs braced on every face, from the pier at `y0` to `y1`, its machinery house and sheaves at
## the top, its counterweight hung inside (near the top while the span is down).
func _lift_tower(t, d: float, side0: float, side1: float, y0: float, y1: float, col: Color, trim: Color, depth := 7.0) -> void:
	var legs: Array[Vector2] = [Vector2(-depth / 2.0, side0), Vector2(depth / 2.0, side0), Vector2(-depth / 2.0, side1), Vector2(depth / 2.0, side1)]
	for q in legs:
		_b(t, _at(d + q.x, q.y, y0), _at(d + q.x * 0.8, q.y, y1), 0.55, col)
	var levels := maxi(2, int((y1 - y0) / 9.0))
	for k in levels + 1:
		var y := lerpf(y0, y1, float(k) / levels)
		var y2 := lerpf(y0, y1, float(k + 1) / levels)
		for side: float in [side0, side1]:
			_b(t, _at(d - depth / 2.0, side, y), _at(d + depth / 2.0, side, y), 0.3, col)
			if k < levels:
				_b(t, _at(d - depth / 2.0, side, y), _at(d + depth / 2.0, side, y2), 0.22, col)
				_b(t, _at(d + depth / 2.0, side, y), _at(d - depth / 2.0, side, y2), 0.22, col)
		if y > y0 + 6.0:  # above the deck's clearance, braced across too
			for e: float in [-depth / 2.0, depth / 2.0]:
				_b(t, _at(d + e, side0, y), _at(d + e, side1, y), 0.3, col)
	# The machinery house across the top, and a sheave at each corner.
	var c := _plan(d, (side0 + side1) / 2.0)
	var u := _path_dir(P, C, d)
	_box(t, c, u, depth / 2.0 + 0.8, absf(side1 - side0) / 2.0 + 0.8, y1, y1 + 4.0, trim)
	_box(t, c, u, depth / 2.0 + 1.2, absf(side1 - side0) / 2.0 + 1.2, y1 + 4.0, y1 + 4.6, trim.darkened(0.2))
	for side: float in [side0, side1]:
		var sc := _plan(d, side)
		_box(t, sc, u, 2.6, 0.5, y1 - 2.4, y1 + 2.8, trim)
		_box(t, sc, u, 1.6, 1.4, y1 - 16.0, y1 - 7.0, PIER)  # the counterweight, up while the span is down
	_box(glow, c, u, 0.3, 0.3, y1 + 4.6, y1 + 5.2, LAMP)


# ---------------------------------------------------------------- the bridges

func _pdx_bridge(t, lm: Dictionary) -> float:
	_load(lm)
	var spans: Array = lm["spans"]
	var style := str(lm["style"])
	var top := W
	match style:
		"suspension":
			top = _st_johns(t, lm, spans)
		"tied_arch":
			top = _fremont(t, lm, spans)
		"rall":
			top = _broadway(t, lm, spans)
		"double_lift":
			top = _steel(t, lm, spans)
		"bascule":
			top = _bascule(t, lm, spans)
		"lift":
			top = _hawthorne(t, lm, spans, 0.0, HALF + 0.6)
		"twin_lift":
			var tw: Array = lm.get("twins", [-12.0, 12.0])
			var th := float(lm.get("twin_half", 7.5))
			for off in tw:
				top = maxf(top, _hawthorne(t, lm, spans, float(off), th))
		"double_deck":
			top = _marquam(t, lm, spans)
		"cantilever_deck":
			top = _ross_island(t, lm, spans)
		"cablestay":
			top = _tilikum(t, lm, spans)
		"deck_arch":
			top = _sellwood(t, lm, spans)
		"through_arch":
			top = _arch_bridge(t, lm, spans)
	return top


func _ends(spans: Array) -> Array[float]:
	var out: Array[float] = []
	for sp in spans:
		if out.is_empty():
			out.append(float(sp[0]))
		out.append(float(sp[1]))
	return out


## The St. Johns Bridge: towers of two steel legs joined by pointed arches, a spire cap on each leg, red lights on top;
## the cables from anchorages at the side spans' ends over the towers, hangers every 12 m; the stiffening truss along the
## deck's edges; and on the St. Johns side the approach's concrete bents, their pointed arches over Cathedral Park.
func _st_johns(t, lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var t0: float = e[1]
	var t1: float = e[2]
	var tower_top := W + float(lm.get("tower", 124.0))
	var side := HALF + 2.0
	for d: float in [t0, t1]:
		var deck := _deck(d)
		_pier(t, d, W + 6.0, 16.0, side + 4.0)
		for sg: float in [-1.0, 1.0]:
			var steps := 10
			for k in steps:
				var y0 := lerpf(W + 6.0, tower_top, float(k) / steps)
				var y1 := lerpf(W + 6.0, tower_top, float(k + 1) / steps)
				var c := _plan(d, sg * side)
				var u := _path_dir(P, C, d)
				_box(t, c, u, lerpf(3.6, 2.2, float(k) / steps), lerpf(2.4, 1.5, float(k) / steps), y0, y1, COL)
			# A spire on each leg.
			_pyramid(t, _plan(d, sg * side), _path_dir(P, C, d), 2.3, 1.6, tower_top, tower_top + 9.0, COL)
			_box(glow, _plan(d, sg * side), _path_dir(P, C, d), 0.4, 0.4, tower_top + 9.0, tower_top + 9.8, LAMP)
			# Pointed arches up each leg's face, its Gothic panels.
			for y: float in [deck + 6.0, deck + 26.0, tower_top - 22.0]:
				_pointed(t, _at(d - 2.2, sg * side, y), _at(d + 2.2, sg * side, y), 6.0, 0.25, COL.darkened(0.15), 6)
		# Joined across by pointed arches: under the deck, above it, and at the top.
		for y: float in [deck - 10.0, deck + 16.0, deck + 34.0, tower_top - 16.0]:
			_pointed(t, _at(d, -side, y), _at(d, side, y), minf(9.0, tower_top - y - 2.0), 0.9, COL)
		_box(t, _plan(d, 0.0), _path_dir(P, C, d), 1.6, side, tower_top - 3.0, tower_top - 0.5, COL)
	# The cables and their hangers.
	var a0: float = e[0]
	var a1: float = e[3]
	for sg: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var d := a0
		var first := true
		while d <= a1 + 0.01:
			var y: float
			if d < t0:
				y = lerpf(_deck(a0) + 3.0, tower_top - 2.0, pow((d - a0) / maxf(t0 - a0, 1.0), 1.15))
			elif d > t1:
				y = lerpf(tower_top - 2.0, _deck(a1) + 3.0, 1.0 - pow(1.0 - (d - t1) / maxf(a1 - t1, 1.0), 1.15))
			else:
				var f := (d - t0) / (t1 - t0)
				y = lerpf(tower_top - 2.0, _deck(d) + 3.5, 1.0 - pow(2.0 * f - 1.0, 2.0))
			var q := _at(d, sg * (HALF + 1.0), y)
			if not first:
				_b(t, prev, q, 0.42, COL.darkened(0.12))
			if y > _deck(d) + 2.0 and absf(d - t0) > 3.0 and absf(d - t1) > 3.0:
				_b(t, q, _at(d, sg * (HALF + 1.0), _deck(d)), 0.06, COL.darkened(0.3))
			prev = q
			first = false
			d += 12.0
		# The anchorages: concrete blocks where the cables come down.
		for ad: float in [a0, a1]:
			_box(t, _plan(ad, sg * (HALF + 1.0)), _path_dir(P, C, ad), 6.0, 3.0, _bed(ad, sg * HALF) + 3.0, _deck(ad) + 4.0, PIER)
	# The stiffening truss along the deck's edges, 4 m high, over the hung spans.
	_truss(t, a0, a1, HALF + 1.0, _flat(-1.2), _flat(3.2), _panels(a0, a1, 12.2), COL, 0.2, true, false)
	# The approach: concrete bents with pointed arches, across and along, on the St. Johns side (the end farther east).
	var east_end := P[P.size() - 1].x > P[0].x
	var d0 := a1 if east_end else a0
	var dir := 1.0 if east_end else -1.0
	var bent := d0 + dir * 36.0
	var prev_cols: Array = []
	while bent > 0.0 and bent < C[C.size() - 1] - 10.0:
		var deck := _deck(bent)
		var g := minf(s.ground(_plan(bent, -HALF).x, _plan(bent, -HALF).y), s.ground(_plan(bent, HALF).x, _plan(bent, HALF).y))
		if deck - g < 9.0:
			break
		var cols: Array = []
		for sg: float in [-1.0, 1.0]:
			var c := _plan(bent, sg * (HALF - 1.0))
			_box(t, c, _path_dir(P, C, bent), 1.6, 1.4, g - 1.0, deck - 1.2, Color(0.78, 0.76, 0.72))
			cols.append(sg)
		var spring := deck - 1.2 - minf(10.0, (deck - g) * 0.35)
		_pointed(t, _at(bent, -(HALF - 1.0), spring), _at(bent, HALF - 1.0, spring), deck - 1.5 - spring, 0.9, Color(0.78, 0.76, 0.72), 8)
		if not prev_cols.is_empty():
			var pb := bent - dir * 36.0
			var spring2 := minf(spring, _deck(pb) - 1.2 - minf(10.0, (_deck(pb) - g) * 0.35))
			for sg: float in [-1.0, 1.0]:
				_pointed(t, _at(pb, sg * (HALF - 1.0), spring2), _at(bent, sg * (HALF - 1.0), spring2), minf(deck, _deck(pb)) - 1.5 - spring2,
						0.9, Color(0.78, 0.76, 0.72), 10)
		prev_cols = cols
		bent += dir * 36.0
	return tower_top + 9.0


## The Fremont Bridge: the arch's two ribs over the middle 300 m, down through the decks to the main piers; hangers to the
## decks; braced across at the top; the side spans' deck arches; and the two flags at the crown.
func _fremont(t, lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var m0: float = e[1]
	var m1: float = e[2]
	var mid := (m0 + m1) / 2.0
	var crown := W + float(lm.get("rise", 116.0))
	var spring := W + 18.0
	var k := (crown - spring) / pow((m1 - m0) / 2.0, 2.0)
	var rib := HALF + 1.5
	var steps := 48
	var y_at := func(d: float) -> float: return crown - k * pow(d - mid, 2.0)
	for sg: float in [-1.0, 1.0]:
		var prev := _at(m0, sg * rib, spring)
		for q in range(1, steps + 1):
			var d := lerpf(m0, m1, float(q) / steps)
			var p := _at(d, sg * rib, float(y_at.call(d)))
			_b(t, prev, p, 1.3, COL)
			prev = p
		# Hangers from the rib to the deck's edge, every 13.7 m (a panel, 44 ft 10 in).
		var d2 := mid - floorf((mid - m0) / 13.67) * 13.67
		while d2 < m1:
			var y := float(y_at.call(d2))
			if y > _deck(d2) + 2.5:
				_b(t, _at(d2, sg * rib, y), _at(d2, sg * rib, _low(d2) - 0.5), 0.14, COL.darkened(0.15))
			d2 += 13.67
	# Bracing between the ribs where they're well above the deck.
	var d3 := mid - 110.0
	while d3 <= mid + 110.0:
		var y := float(y_at.call(d3))
		if y > _deck(d3) + 9.0:
			_b(t, _at(d3, -rib, y), _at(d3, rib, y), 0.6, COL)
			_b(t, _at(d3, -rib, y), _at(d3 + 27.4, rib, float(y_at.call(d3 + 27.4))), 0.35, COL)
			_b(t, _at(d3, rib, y), _at(d3 + 27.4, -rib, float(y_at.call(d3 + 27.4))), 0.35, COL)
		d3 += 27.34
	# The tie and the lower deck's girders along the main span; the side spans' deck arches under both decks.
	for sg: float in [-1.0, 1.0]:
		_b(t, _at(m0, sg * rib, _low(m0) - 1.0), _at(m1, sg * rib, _low(m1) - 1.0), 0.9, COL)
		for pair in [[float(e[0]), m0], [m1, float(e[3])]]:
			var a: float = pair[0]
			var b: float = pair[1]
			var cy := minf(_low(a), _low(b)) - 3.0
			var prev := _at(a, sg * rib, spring)
			for q in range(1, 17):
				var d := lerpf(a, b, q / 16.0)
				var f := (d - a) / (b - a)
				var y := lerpf(spring, cy, 1.0 - pow(2.0 * f - 1.0, 2.0))
				var p := _at(d, sg * rib, y)
				_b(t, prev, p, 0.9, COL)
				if q % 2 == 0 and q < 16:
					_b(t, p, _at(d, sg * rib, _low(d) - 0.6), 0.35, COL)
				prev = p
	for d: float in e:
		_pier(t, d, spring if (d == m0 or d == m1) else minf(spring, _low(d) - 2.0), 10.0, rib + 2.0)
	# The flags on 15 m poles at the crown, 25 by 15 ft (since 1976).
	for off: float in [-14.0, 14.0]:
		var base := _at(mid + off, 0.0, crown + 1.0)
		var tip := base + Vector3(0, 15.0, 0)
		_b(t, base, tip, 0.15, Color(0.9, 0.9, 0.88))
		var u := _path_dir(P, C, mid + off)
		var fc := Vector2(tip.x, tip.z) + u * 4.0
		for st in 7:
			var y0 := tip.y - 0.6 - st * 0.66
			_box(t, fc, u, 3.8, 0.05, y0 - 0.66, y0, Color(0.75, 0.14, 0.16) if st % 2 == 0 else Color(0.95, 0.95, 0.93))
		_box(t, fc - u * 2.1, u, 1.7, 0.07, tip.y - 0.6 - 2.6, tip.y - 0.6, Color(0.14, 0.2, 0.45))
	return crown + 16.0


## The Broadway Bridge: three Petit through trusses on the west, the Rall bascule over the channel (its leaves' top chords
## dipping to the middle, its counterweights high over the deck at the piers), a Pratt truss on the east.
func _broadway(t, _lm: Dictionary, spans: Array) -> float:
	var hi := W
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		var what := str(sp[2])
		var bot := _flat(-0.8)
		if what == "petit":
			var top := _parker(d0, d1, 11.0, 23.0, _flat(0.0))
			_truss(t, d0, d1, HALF + 0.6, bot, top, _panels(d0, d1, 8.5), COL, 0.32)
			hi = maxf(hi, _deck((d0 + d1) / 2.0) + 23.0)
		elif what == "pratt":
			_truss(t, d0, d1, HALF + 0.6, bot, _flat(11.0), _panels(d0, d1, 9.0), COL, 0.3)
		elif what == "rall":
			var mid := (d0 + d1) / 2.0
			for leaf in [[d0, mid], [mid, d1]]:
				var a: float = leaf[0]
				var b: float = leaf[1]
				var dip := func(d: float) -> float:
					var f := absf(d - mid) / (mid - d0)
					return _deck(d) + lerpf(10.0, 21.0, pow(f, 1.4))
				_truss(t, a, b, HALF + 0.6, bot, dip, _panels(a, b, 8.6), COL, 0.32)
			# The counterweights, over the deck at each pier, rolling back on the Rall wheels when it opens.
			for d: float in [d0, d1]:
				var inward := 1.0 if d == d0 else -1.0
				var c := _plan(d + inward * 6.0, 0.0)
				_box(t, c, _path_dir(P, C, d), 6.0, HALF + 1.4, _deck(d) + 14.0, _deck(d) + 23.0, PIER.darkened(0.1))
				for sg: float in [-1.0, 1.0]:
					_cylinder(t, _plan(d, sg * (HALF + 1.6)), 2.6, _deck(d) + 1.0, _deck(d) + 2.0, COL.darkened(0.2), 12)
			hi = maxf(hi, _deck(d0) + 23.0)
	for d: float in _ends(spans):
		_pier(t, d, _deck(d) - 1.6, 7.0)
	return hi


## The Steel Bridge: through Pratt trusses as deep as the two decks (the railroad through them, the road and the MAX on
## top), the double lift span between two black towers.
func _steel(t, lm: Dictionary, spans: Array) -> float:
	var rail := W + float(lm.get("rail_deck", 9.4))
	var low := func(_d: float) -> float: return rail - 1.0
	var tower_top := W + float(lm.get("tower", 62.0))
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		_truss(t, d0, d1, HALF + 0.6, low, _flat(-0.4), _panels(d0, d1, 8.0), COL, 0.34, false, false)
	var e := _ends(spans)
	for k in e.size():
		_pier(t, e[k], rail - 1.2, 8.0 if k in [1, 2] else 6.0)
	for d: float in [float(e[1]), float(e[2])]:
		var inward := 1.0 if d == float(e[1]) else -1.0
		_lift_tower(t, d + inward * 3.5, -(HALF + 0.8), HALF + 0.8, rail - 1.2, tower_top, COL, COL.lightened(0.08), 7.0)
	return tower_top + 5.0


## Burnside and Morrison: deck trusses over the side spans, the bascule's leaves as deck trusses deepest at their
## trunnions, its piers holding the counterweights; Burnside's two Italian Renaissance towers (stucco, arched windows, tile
## roofs), Morrison's control houses with their canted windows.
func _bascule(t, lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		var what := str(sp[2])
		if what == "deck_truss":
			_truss(t, d0, d1, HALF - 1.0, _flat(-9.5), _flat(-0.9), _panels(d0, d1, 8.2), COL, 0.3, true, false)
		else:
			var mid := (d0 + d1) / 2.0
			var leafbot := func(d: float) -> float:
				var f := absf(d - mid) / (mid - d0)
				return _deck(d) - lerpf(3.2, 9.5, f)
			for leaf in [[d0, mid], [mid, d1]]:
				_truss(t, float(leaf[0]), float(leaf[1]), HALF - 1.0, leafbot, _flat(-0.9), _panels(float(leaf[0]), float(leaf[1]), 6.4), COL, 0.3, true, false)
	var hi := W
	for k in e.size():
		var d: float = e[k]
		var big := k == 1 or k == 2
		_pier(t, d, _deck(d) - (1.0 if big else 9.6), 18.0 if big else 6.0, HALF + (3.0 if big else 1.0))
		if not big:
			continue
		var inward := 1.0 if k == 1 else -1.0
		var dd := d - inward * 6.0
		var u := _path_dir(P, C, dd)
		var sg := -1.0
		var c := _plan(dd, sg * (HALF + 4.0))
		var deck := _deck(dd)
		if str(lm.get("houses", "")) == "renaissance":
			var wall := Color(0.86, 0.82, 0.72)
			_box(t, c, u, 3.6, 3.6, deck - 1.0, deck + 13.0, wall)
			_box(t, c, u, 4.0, 4.0, deck + 12.4, deck + 13.4, wall.darkened(0.08))
			_pyramid(t, c, u, 4.1, 4.1, deck + 13.4, deck + 17.5, ROOF_TILE)
			for face in 4:
				var fu := u.rotated(PI / 2.0 * face)
				for y0: float in [deck + 3.0, deck + 8.0]:
					var wc := c + fu * 3.62
					_box(t, wc, fu.rotated(PI / 2.0), 0.9, 0.06, y0, y0 + 2.8, Color(0.2, 0.22, 0.25))
					_box(glow, wc + fu * 0.02, fu.rotated(PI / 2.0), 0.7, 0.04, y0 + 0.3, y0 + 2.4, Color(1.0, 0.85, 0.55))
			hi = maxf(hi, deck + 17.5)
		else:
			var wall := Color(0.82, 0.82, 0.8)
			_box(t, c, u, 3.2, 3.2, deck - 1.0, deck + 3.0, wall)
			_box(t, c, u, 3.6, 3.6, deck + 3.0, deck + 6.2, Color(0.3, 0.38, 0.44))  # the canted glass band
			_box(glow, c, u, 3.62, 3.62, deck + 3.6, deck + 5.6, Color(0.95, 0.9, 0.7))
			_box(t, c, u, 4.0, 4.0, deck + 6.2, deck + 6.9, wall)
			hi = maxf(hi, deck + 7.0)
	return hi


## The Hawthorne Bridge (and each of the Interstate's twins): Parker trusses, the lift span between towers rising over
## the deck, the machinery houses and trim in red. `off` sets a twin's line to one side of the path's.
func _hawthorne(t, lm: Dictionary, spans: Array, off: float, half: float) -> float:
	var trim := COL
	if lm.has("trim"):
		var tc: Array = lm["trim"]
		trim = Color(float(tc[0]), float(tc[1]), float(tc[2]))
	var tower := float(lm.get("tower", 50.0))
	var hi := W
	var e := _ends(spans)
	var lift_at := -1
	for k in spans.size():
		var sp: Array = spans[k]
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		var bot := func(d: float) -> float: return _deck(d) - 0.8
		var sideL := off - half
		var sideR := off + half
		if str(sp[2]) == "lift":
			lift_at = k
			var top := func(d: float) -> float: return _deck(d) + 11.0
			for side: float in [sideL, sideR]:
				_truss_side(t, d0 + 4.0, d1 - 4.0, side, bot, top, _panels(d0, d1, 9.0), COL, 0.32, false, true)
			_cross(t, d0 + 4.0, d1 - 4.0, sideL, sideR, top, _panels(d0, d1, 9.0), COL)
		else:
			var top := _parker(d0, d1, 9.0, 17.0, _flat(0.0))
			for side: float in [sideL, sideR]:
				_truss_side(t, d0, d1, side, bot, top, _panels(d0, d1, 8.6), COL, 0.32, false, true)
			_cross(t, d0, d1, sideL, sideR, top, _panels(d0, d1, 8.6), COL)
			hi = maxf(hi, _deck((d0 + d1) / 2.0) + 17.0)
	for k in e.size():
		var d: float = e[k]
		var c := _plan(d, off)
		_box(t, c, _path_dir(P, C, d), 3.5, half + 1.5, minf(s.ground(c.x, c.y), W) - 3.0, _deck(d) - 1.4, PIER)
	if lift_at >= 0:
		for d: float in [float(spans[lift_at][0]), float(spans[lift_at][1])]:
			var y1 := _deck(d) + tower
			_lift_tower(t, d, off - half - 0.3, off + half + 0.3, _deck(d) - 1.4, y1, COL, trim, 6.0)
			hi = maxf(hi, y1 + 5.0)
	# Red trim along the trusses' top chords' ends and the railings (the Hawthorne's).
	if lm.has("trim"):
		for sp in spans:
			for side: float in [off - half + 0.9, off + half - 0.9]:
				_b(t, _at(float(sp[0]) + 1.0, side, _deck(float(sp[0])) + 1.0), _at(float(sp[1]) - 1.0, side, _deck(float(sp[1])) + 1.0), 0.12, trim)
	return hi


## Struts across between two truss planes along their tops, with X bracing; and portals at the ends.
func _cross(t, d0: float, d1: float, sideL: float, sideR: float, top: Callable, n: int, col: Color) -> void:
	for k in range(1, n):
		var d := lerpf(d0, d1, float(k) / n)
		var y: float = top.call(d)
		_b(t, _at(d, sideL, y), _at(d, sideR, y), 0.28, col)
		if k < n - 1:
			var e := lerpf(d0, d1, float(k + 1) / n)
			var y2: float = top.call(e)
			_b(t, _at(d, sideL, y), _at(e, sideR, y2), 0.16, col)
			_b(t, _at(d, sideR, y), _at(e, sideL, y2), 0.16, col)
	for k: int in [1, n - 1]:
		var d := lerpf(d0, d1, float(k) / n)
		var y: float = top.call(d)
		_b(t, _at(d, sideL, y - 1.5), _at(d, sideR, y - 1.5), 0.3, col)


## The Marquam Bridge: two decks inside a cantilever truss, the upper on its top chord, the lower through it; deeper over
## the two river piers.
func _marquam(t, _lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var p1: float = e[1]
	var p2: float = e[2]
	var bot := func(d: float) -> float:
		var near := minf(absf(d - p1), absf(d - p2))
		return _low(d) - 1.6 - 7.0 * maxf(0.0, 1.0 - near / 40.0)
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		_truss(t, d0, d1, HALF + 0.4, bot, _flat(-0.5), _panels(d0, d1, 9.2), COL, 0.38, true, false)
	for k in e.size():
		var d: float = e[k]
		_pier(t, d, float(bot.call(d)) - 0.3, 9.0 if k in [1, 2] else 6.0)
	return _deck((p1 + p2) / 2.0)


## The Ross Island Bridge: a deck truss, deep over its two river piers, its lower chord arching between them and falling
## away toward its ends.
func _ross_island(t, _lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var p1: float = e[1]
	var p2: float = e[2]
	var bot := func(d: float) -> float:
		var depth: float
		if d >= p1 and d <= p2:
			var f := absf(d - (p1 + p2) / 2.0) / ((p2 - p1) / 2.0)
			depth = lerpf(6.0, 24.0, pow(f, 2.2))
		else:
			var near := minf(absf(d - p1), absf(d - p2))
			var arm: float = (p1 - float(e[0])) if d < p1 else (float(e[3]) - p2)
			depth = lerpf(24.0, 8.0, clampf(near / maxf(arm, 1.0), 0.0, 1.0))
		return _deck(d) - depth
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		_truss(t, d0, d1, HALF - 0.6, bot, _flat(-0.9), _panels(d0, d1, 8.3), COL, 0.34, true, false)
	for k in e.size():
		var d: float = e[k]
		_pier(t, d, float(bot.call(d)) - 0.3, 10.0 if k in [1, 2] else 6.0)
	return _deck((p1 + p2) / 2.0)


## Tilikum Crossing: two towers, each two white legs tapering to 55 m over the river, the stays from each leg's upper part
## fanning to the deck's edges both ways; blue-white lights along the deck's edges.
func _tilikum(t, lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var tower_top := W + float(lm.get("tower", 55.0))
	var side := HALF + 1.2
	for d: float in [float(e[1]), float(e[2])]:
		_pier(t, d, _deck(d) - 3.0, 12.0, side + 2.0, Color(0.86, 0.86, 0.84))
		for sg: float in [-1.0, 1.0]:
			var steps := 10
			for k in steps:
				var f0 := float(k) / steps
				var f1 := float(k + 1) / steps
				var c0 := _plan(d, sg * lerpf(side + 1.0, side - 0.4, f0))
				_box(t, c0, _path_dir(P, C, d), lerpf(2.6, 0.9, f0), lerpf(1.6, 0.7, f0), lerpf(_deck(d) - 3.0, tower_top, f0), lerpf(_deck(d) - 3.0, tower_top, f1), COL)
			for way: float in [-1.0, 1.0]:
				for k in 9:
					var y := lerpf(_deck(d) + 14.0, tower_top - 1.5, float(k) / 8.0)
					var dd := d + way * (14.0 + k * 11.5)
					_b(t, _at(d, sg * (side - 0.2), y), _at(dd, sg * (HALF - 0.3), _deck(dd) + 0.6), 0.09, Color(0.88, 0.88, 0.9))
	for sp in spans:
		for sg: float in [-1.0, 1.0]:
			var d := float(sp[0])
			while d < float(sp[1]):
				_box(glow, _plan(d, sg * (HALF - 0.1)), _path_dir(P, C, d), 0.2, 0.08, _deck(d) + 0.9, _deck(d) + 1.1, Color(0.6, 0.8, 1.0))
				d += 9.0
	for k: int in [0, 3]:
		_pier(t, float(e[k]), _deck(float(e[k])) - 2.4, 5.0, side, Color(0.86, 0.86, 0.84))
	return tower_top


## The Sellwood Bridge: three steel deck arches, two ribs each, columns from the ribs up to the deck.
func _sellwood(t, _lm: Dictionary, spans: Array) -> float:
	var e := _ends(spans)
	var rib := HALF - 2.5
	for sp in spans:
		var d0 := float(sp[0])
		var d1 := float(sp[1])
		var spring0 := maxf(W + 4.0, s.ground(_plan(d0, 0.0).x, _plan(d0, 0.0).y))
		var spring1 := maxf(W + 4.0, s.ground(_plan(d1, 0.0).x, _plan(d1, 0.0).y))
		var crown := minf(_deck(d0), _deck(d1)) - 2.8
		for sg: float in [-1.0, 1.0]:
			var prev := _at(d0, sg * rib, spring0)
			for q in range(1, 21):
				var f := float(q) / 20.0
				var d := lerpf(d0, d1, f)
				var y := lerpf(lerpf(spring0, spring1, f), crown, 1.0 - pow(2.0 * f - 1.0, 2.0))
				var p := _at(d, sg * rib, y)
				_b(t, prev, p, 1.0, COL)
				if q % 2 == 0 and q < 20 and _deck(d) - y > 1.5:
					_b(t, p, _at(d, sg * rib, _deck(d) - 0.8), 0.35, COL)
				prev = p
		for q in range(2, 19, 2):
			var f := float(q) / 20.0
			var d := lerpf(d0, d1, f)
			var y := lerpf(lerpf(spring0, spring1, f), crown, 1.0 - pow(2.0 * f - 1.0, 2.0))
			_b(t, _at(d, -rib, y), _at(d, rib, y), 0.35, COL)
	for d: float in e:
		_pier(t, d, W + 4.5, 8.0, HALF)
	return _deck(float(e[2]))


## The Oregon City Arch Bridge (1922): a steel arch cased in gunite, rising through the deck from its footings on the
## rock either side; hangers; a pylon at each end of the arch.
func _arch_bridge(t, _lm: Dictionary, spans: Array) -> float:
	var d0 := float(spans[0][0])
	var d1 := float(spans[0][1])
	var mid := (d0 + d1) / 2.0
	var spring := maxf(W + 5.0, minf(_deck(d0), _deck(d1)) - 14.0)
	var crown := _deck(mid) + 17.0
	var rib := HALF + 0.9
	for sg: float in [-1.0, 1.0]:
		var prev := _at(d0, sg * rib, spring)
		for q in range(1, 25):
			var f := float(q) / 24.0
			var d := lerpf(d0, d1, f)
			var y := lerpf(spring, crown, 1.0 - pow(2.0 * f - 1.0, 2.0))
			var p := _at(d, sg * rib, y)
			_b(t, prev, p, 1.1, COL)
			if q % 2 == 0 and y > _deck(d) + 1.5:
				_b(t, p, _at(d, sg * rib, _deck(d) - 0.4), 0.18, COL)
			prev = p
	for q in range(4, 21, 2):
		var f := float(q) / 24.0
		var d := lerpf(d0, d1, f)
		var y := lerpf(spring, crown, 1.0 - pow(2.0 * f - 1.0, 2.0))
		if y > _deck(d) + 5.5:
			_b(t, _at(d, -rib, y), _at(d, rib, y), 0.45, COL)
	for d: float in [d0, d1]:
		for sg: float in [-1.0, 1.0]:
			var c := _plan(d, sg * (rib + 1.5))
			_box(t, c, _path_dir(P, C, d), 1.4, 1.4, _deck(d) - 2.0, _deck(d) + 8.0, COL)
			_pyramid(t, c, _path_dir(P, C, d), 1.5, 1.5, _deck(d) + 8.0, _deck(d) + 9.5, COL)
	return crown


# ---------------------------------------------------------------- the city's landmarks

func _ax(lm: Dictionary) -> Vector2:
	return Vector2(float(lm["ax"][0]), float(lm["ax"][1])).normalized()


## Union Station's clock tower (1896): 46 m of brick, its clock on all four faces, "GO BY TRAIN" in red neon on two and
## "UNION STATION" on the others (since 1948), a pyramid roof of tile.
func _union_tower(t, lm: Dictionary, c: Vector2) -> float:
	var b := float(lm["base"])
	var u := _ax(lm)
	var h := float(lm.get("h", 46.0))
	var brick := Color(0.72, 0.56, 0.43)
	_box(t, c, u, 4.2, 4.2, b, b + h - 8.0, brick)
	_box(t, c, u, 4.6, 4.6, b + h - 14.0, b + h - 12.8, brick.lightened(0.15))
	_box(t, c, u, 3.9, 3.9, b + h - 12.8, b + h - 6.0, brick)
	_box(t, c, u, 4.5, 4.5, b + h - 6.0, b + h - 5.2, brick.lightened(0.15))
	_pyramid(t, c, u, 4.5, 4.5, b + h - 5.2, b + h + 4.0, Color(0.55, 0.3, 0.22))
	for face in 4:
		var fu := u.rotated(PI / 2.0 * face)
		var at := c + fu * 3.95
		# the clock
		_cylinder(t, at + fu * 0.05, 1.6, b + h - 10.5, b + h - 10.4, Color(0.95, 0.94, 0.88), 16)
		_box(glow, at + fu * 0.12, fu.rotated(PI / 2.0), 1.1, 0.04, b + h - 10.45, b + h - 10.35, Color(1.0, 0.95, 0.8))
		var words := "GO BY TRAIN" if face % 2 == 0 else "UNION STATION"
		_sign_text(words, Vector3(at.x + fu.x * 0.35, b + h - 17.0, at.y + fu.y * 0.35), fu, 64, Color(1.0, 0.2, 0.12))
	return b + h + 4.0


## The "Portland Oregon" sign on the White Stag Building's roof, toward the Burnside Bridge: its letters in white neon, a
## leaping stag above (in December its nose glows red), on a steel frame.
func _stag_sign(t, lm: Dictionary, c: Vector2) -> float:
	var b := float(lm["base"])
	var out := Vector2(float(lm["out"][0]), float(lm["out"][1])).normalized()
	var along := Vector2(-out.y, out.x)
	var steel := Color(0.3, 0.3, 0.32)
	for k in 5:
		var p := c + along * lerpf(-12.0, 12.0, k / 4.0)
		_b(t, _v(p, b), _v(p, b + 13.0), 0.22, steel)
		_b(t, _v(p, b), _v(p - out * 3.0, b + 7.0), 0.16, steel)
	_box(t, c - out * 0.3, along, 12.5, 0.25, b + 2.0, b + 9.5, Color(0.2, 0.2, 0.22))
	_sign_text("PORTLAND", Vector3(c.x + out.x * 0.1, b + 7.3, c.y + out.y * 0.1), out, 96, Color(1.0, 1.0, 0.95))
	_sign_text("OREGON", Vector3(c.x + out.x * 0.1, b + 3.9, c.y + out.y * 0.1), out, 80, Color(1.0, 0.92, 0.5))
	# the stag, leaping along the sign: body, neck, head, antlers, legs stretched fore and aft
	var s0 := c + along * 3.0 + out * 0.2
	var white := Color(1.0, 1.0, 0.96)
	var pts := {
		"rump": _v(s0 - along * 2.6, b + 11.2), "chest": _v(s0 + along * 1.6, b + 11.6), "head": _v(s0 + along * 3.4, b + 13.6),
		"nose": _v(s0 + along * 4.4, b + 13.3), "fore": _v(s0 + along * 4.4, b + 10.0), "hind": _v(s0 - along * 5.0, b + 10.4)}
	for pair in [["rump", "chest"], ["chest", "head"], ["head", "nose"], ["chest", "fore"], ["rump", "hind"]]:
		_box_beam(pts[pair[0]], pts[pair[1]], 0.18, white)
	var head: Vector3 = pts["head"]
	for k in 3:
		_box_beam(head, head + Vector3(0, 1.0 + k * 0.4, 0) - Vector3(along.x, 0, along.y) * (0.4 + k * 0.5), 0.08, white)
	var nose: Vector3 = pts["nose"]
	_box(glow, Vector2(nose.x, nose.z) + out * 0.1, along, 0.3, 0.12, nose.y - 0.25, nose.y + 0.25, Color(1.0, 0.1, 0.08))
	return b + 15.0


func _box_beam(a: Vector3, e: Vector3, r: float, col: Color) -> void:
	_beam(glow, a, e, r, col)


## Pioneer Courthouse Square: a block of red brick sunk in steps toward its south-east corner, the weather machine's
## column, and in December the city's Christmas tree (75 ft, lit).
func _pcsq(t, lm: Dictionary, c: Vector2) -> float:
	var b := float(lm["base"])
	var u := _ax(lm)
	var v := Vector2(-u.y, u.x)
	var brick := Color(0.62, 0.36, 0.3)
	_box(t, c, u, 30.0, 30.0, b - 0.4, b + 0.08, brick)
	# the amphitheatre steps, in quarter rings toward one corner
	var corner := c + u * 22.0 + v * 22.0
	for k in 8:
		var r0 := 6.0 + k * 2.2
		for q in 10:
			var a0 := PI + PI / 2.0 * q / 10.0
			var p := corner + (u * cos(a0 + PI / 40.0) + v * sin(a0 + PI / 40.0)) * (r0 + 1.1)
			_box(t, p, (u * cos(a0) + v * sin(a0)).rotated(PI / 2.0), 1.3, 1.1, b - 2.0, b - 2.0 + k * 0.28 + 0.3, brick.darkened(0.08 * (k % 2)))
	_cylinder(t, c - u * 18.0 + v * 18.0, 0.9, b, b + 7.6, Color(0.75, 0.74, 0.7), 12)
	_dome(t, c - u * 18.0 + v * 18.0, 1.3, b + 7.6, 1.3, Color(0.85, 0.75, 0.4), 12)
	# the tree
	var tc := c - u * 4.0
	_cylinder(t, tc, 0.5, b, b + 3.0, Color(0.35, 0.25, 0.18), 8)
	for k in 5:
		var y0 := b + 2.5 + k * 4.0
		_pyramid(t, tc, u, 5.6 - k * 1.0, 5.6 - k * 1.0, y0, y0 + 7.0, Color(0.1, 0.3, 0.16))
	for k in 60:
		var a0 := k * 2.4
		var y := b + 3.0 + float(k) / 60.0 * 19.0
		var r := 5.2 * (1.0 - (y - b - 3.0) / 21.0)
		_box(glow, tc + Vector2(cos(a0), sin(a0)) * r, u, 0.18, 0.18, y, y + 0.35, [Color(1.0, 0.85, 0.4), Color(1.0, 0.25, 0.2), Color(0.4, 0.7, 1.0)][k % 3])
	_box(glow, tc, u, 0.5, 0.5, b + 23.0, b + 24.2, Color(1.0, 0.9, 0.5))
	return b + 24.2


## The Chinatown Gateway (1986): five tiled roofs on red columns over NW 4th Avenue, guardian lions at its feet.
func _china_gate(t, lm: Dictionary, c: Vector2) -> float:
	var b := float(lm["base"])
	var u := _ax(lm)
	var v := Vector2(-u.y, u.x)
	var red := Color(0.72, 0.14, 0.12)
	var tile := Color(0.2, 0.42, 0.3)
	for x: float in [-9.0, -5.0, 5.0, 9.0]:
		_box(t, c + v * x, u, 0.45, 0.45, b, b + (9.5 if absf(x) < 6.0 else 7.0), red)
	_box(t, c, u, 0.5, 9.6, b + 6.8, b + 7.6, red)
	_box(t, c, u, 0.4, 5.4, b + 9.3, b + 10.1, red)
	_box(t, c, u, 0.35, 5.0, b + 7.6, b + 9.3, Color(0.85, 0.7, 0.3))  # the name board
	for roof in [[0.0, 5.8, 10.1, 12.2], [-7.0, 2.4, 7.6, 9.0], [7.0, 2.4, 7.6, 9.0]]:
		var rc := c + v * float(roof[0])
		_pyramid(t, rc, v, float(roof[1]) + 0.8, 2.4, float(roof[2]) + b, float(roof[3]) + b, tile, 0.4)
	for x: float in [-11.0, 11.0]:
		_box(t, c + v * x, u, 0.8, 0.6, b, b + 1.2, Color(0.75, 0.72, 0.66))
		_box(t, c + v * x, u, 0.6, 0.45, b + 1.2, b + 2.4, Color(0.75, 0.72, 0.66))
	return b + 12.2


## USS Blueback (SS-581, 1959): 66 m, her teardrop hull black, her sail with its diving planes; moored at OMSI.
func _submarine(t, lm: Dictionary, c: Vector2) -> float:
	var b := float(lm["base"])
	var u := _ax(lm)
	var black := Color(0.12, 0.12, 0.13)
	for k in 22:
		var f := float(k) / 21.0
		var r := 4.1 * sqrt(maxf(0.0, 1.0 - pow(2.0 * f - 1.0, 4.0))) + 0.3
		var p := c + u * lerpf(-33.0, 33.0, f)
		_box(t, p, u, 1.6, r, b - r * 0.55, b + r * 0.5, black)
	var sail := c + u * 9.0
	_box(t, sail, u, 4.5, 0.9, b + 1.5, b + 7.8, black)
	_box(t, sail + u * 1.5, u, 0.8, 4.0, b + 5.6, b + 6.0, black)
	_box(t, c - u * 31.0, u, 0.5, 2.2, b - 0.5, b + 2.6, black)
	_box(t, c - u * 31.0, u, 0.5, 0.25, b - 2.5, b + 3.8, black)
	return b + 7.8


## The aerial tram's tower (60 m, clad in steel panels and lit at night) and its two stations; the cars run in portland.gd.
func _tram(t, lm: Dictionary) -> float:
	var low := Vector3(float(lm["lower"][0]), float(lm["lower"][2]), float(lm["lower"][1]))
	var top := Vector3(float(lm["upper"][0]), float(lm["upper"][2]), float(lm["upper"][1]))
	var tw := Vector3(float(lm["tower"][0]), float(lm["tower"][2]), float(lm["tower"][1]))
	var u := Vector2(top.x - low.x, top.z - low.z).normalized()
	var steel := Color(0.72, 0.74, 0.76)
	# the tower: a slender tapering blade, wider across the line than along it
	var tb := float(lm["tower_base"])
	for k in 10:
		var f0 := k / 10.0
		var f1 := (k + 1) / 10.0
		_box(t, Vector2(tw.x, tw.z), u, lerpf(3.2, 1.6, f0), lerpf(7.0, 5.0, f0), lerpf(tb, tw.y, f0), lerpf(tb, tw.y, f1), steel)
	_box(t, Vector2(tw.x, tw.z), u, 2.2, 6.4, tw.y - 1.0, tw.y + 0.6, steel.darkened(0.2))
	_box(glow, Vector2(tw.x, tw.z) - u * 1.7, u, 0.06, 4.0, tb + 6.0, tw.y - 4.0, Color(0.5, 0.75, 1.0))
	# the stations: the lower beside South Moody, the upper a tower of its own beside the Kohler Pavilion
	var lb := float(lm["lower_base"])
	_box(t, Vector2(low.x, low.z) - u * 8.0, u, 10.0, 9.0, lb, low.y + 6.0, Color(0.8, 0.8, 0.78))
	var ub := float(lm["upper_base"])
	_box(t, Vector2(top.x, top.z) + u * 6.0, u, 9.0, 8.0, ub, top.y + 7.0, Color(0.6, 0.62, 0.64))
	# the track ropes, two pairs, sagging between the stations and over the tower
	for side: float in [-3.6, 3.6]:
		var nn := Vector3(-u.y, 0, u.x) * side
		for span in [[low, tw], [tw, top]]:
			var a: Vector3 = span[0]
			var e: Vector3 = span[1]
			var prev := a + nn + Vector3(0, 6.0, 0)
			for q in range(1, 13):
				var f := q / 12.0
				var p := a.lerp(e, f) + nn + Vector3(0, 6.0 - 9.0 * sin(PI * f), 0)
				_beam(t, prev, p, 0.07, Color(0.3, 0.3, 0.32))
				prev = p
	return maxf(top.y, tw.y)


## Willamette Falls: white water pouring over the horseshoe's crest to the river below, and the foam at its foot.
func _falls(t, lm: Dictionary) -> float:
	var raw: Array = lm["crest"]
	var foot := float(lm["foot"])
	var white := Color(0.93, 0.95, 0.97)
	var hi := foot
	for k in range(0, raw.size() - 5, 5):
		var a := Vector2(float(raw[k]), float(raw[k + 1]))
		var e := Vector2(float(raw[k + 5]), float(raw[k + 6]))
		if a.distance_to(e) > 40.0:
			continue
		var ya := float(raw[k + 2]) + 0.3
		var ye := float(raw[k + 7]) + 0.3
		var down := Vector2(float(raw[k + 3]), float(raw[k + 4])).normalized() * 7.0
		t.quad(_v(a, ya), _v(e, ye), _v(e + down, foot + 0.2), _v(a + down, foot + 0.2), white)
		t.quad(_v(a + down, foot + 0.4), _v(e + down, foot + 0.4), _v(e + down * 2.6, foot + 0.25), _v(a + down * 2.6, foot + 0.25), white.darkened(0.05))
		hi = maxf(hi, maxf(ya, ye))
	return hi
