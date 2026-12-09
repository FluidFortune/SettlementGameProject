extends RefCounted
## Lines on the map. A road, a ramp, a freeway section or a monorail beam is a line of points
## (x, z in metres). These are the sums the scenario does on such lines; none of it knows about
## drawing. "Right" is the right-hand side of the way the line is heading.


## The line a record follows: its "pts" if it has them, else straight from "a" to "b".
static func of(rec: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if rec.has("pts"):
		for q in rec["pts"]:
			out.append(Vector2(float(q[0]), float(q[1])))
	else:
		out.append(Vector2(float(rec["a"][0]), float(rec["a"][1])))
		out.append(Vector2(float(rec["b"][0]), float(rec["b"][1])))
	return out


## The line as it is written into a record (and the save).
static func to_list(p: PackedVector2Array) -> Array:
	var out: Array = []
	for q in p:
		out.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
	return out


static func length(p: PackedVector2Array) -> float:
	var total := 0.0
	for i in p.size() - 1:
		total += p[i].distance_to(p[i + 1])
	return total


## [the point a distance along the line, the heading there].
static func locate(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := p.size()
	if n == 0:
		return PackedVector2Array([Vector2.ZERO, Vector2(1, 0)])
	if n == 1:
		return PackedVector2Array([p[0], Vector2(1, 0)])
	var left := maxf(d, 0.0)
	var dir := Vector2(1, 0)
	for i in n - 1:
		var seg := p[i].distance_to(p[i + 1])
		if seg > 0.0001:
			dir = (p[i + 1] - p[i]) / seg
		if left <= seg or i == n - 2:
			return PackedVector2Array([p[i] + dir * minf(left, seg), dir])
		left -= seg
	return PackedVector2Array([p[n - 1], dir])


static func at(p: PackedVector2Array, d: float) -> Vector2:
	return locate(p, d)[0]


## The right-hand normal a distance along the line.
static func normal_at(p: PackedVector2Array, d: float) -> Vector2:
	var dir := locate(p, d)[1]
	return Vector2(-dir.y, dir.x)


## The stretch of the line between two distances along it (back to front if d1 < d0).
static func slice(p: PackedVector2Array, d0: float, d1: float) -> PackedVector2Array:
	var total := length(p)
	var flip := d1 < d0
	var lo := clampf(minf(d0, d1), 0.0, total)
	var hi := clampf(maxf(d0, d1), 0.0, total)
	var out := PackedVector2Array()
	out.append(at(p, lo))
	var cum := 0.0
	for i in p.size() - 1:
		cum += p[i].distance_to(p[i + 1])
		if cum > lo + 0.01 and cum < hi - 0.01:
			out.append(p[i + 1])
	out.append(at(p, hi))
	if flip:
		out.reverse()
	return out


static func reversed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.reverse()
	return out


## The nearest place on the line to a point: (distance along, how far off, which side: +1 right, -1 left).
static func nearest(p: PackedVector2Array, q: Vector2) -> Vector3:
	var best := Vector3(0.0, INF, 1.0)
	var cum := 0.0
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		var off := c.distance_to(q)
		if off < best.y:
			var dir := (b - a).normalized()
			best = Vector3(cum + a.distance_to(c), off, 1.0 if (q - c).dot(Vector2(-dir.y, dir.x)) >= 0.0 else -1.0)
		cum += a.distance_to(b)
	return best


## The line moved sideways (to the right when off > 0). For lines that bend gently.
static func offset(p: PackedVector2Array, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var t := Vector2.ZERO
		if i > 0:
			t += (p[i] - p[i - 1]).normalized()
		if i < n - 1:
			t += (p[i + 1] - p[i]).normalized()
		t = t.normalized()
		out.append(p[i] + Vector2(-t.y, t.x) * off)
	return out


## Places along the line no more than `step` apart, for drawing: {"p": positions, "n": right-hand
## normals (a corner's is the average of its two legs'), "s": distance along}.
static func stations(p: PackedVector2Array, step: float) -> Dictionary:
	var pos := PackedVector2Array()
	var nor := PackedVector2Array()
	var along := PackedFloat32Array()
	var cum := 0.0
	var last := Vector2(0, 1)
	var first := true
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		var seg := a.distance_to(b)
		if seg < 0.001:
			continue
		var dir := (b - a) / seg
		var normal := Vector2(-dir.y, dir.x)
		var corner := normal if first else (last + normal).normalized()
		if corner == Vector2.ZERO:
			corner = normal
		var parts := maxi(1, ceili(seg / step))
		for k in parts:
			pos.append(a + dir * (seg * k / parts))
			nor.append(corner if k == 0 else normal)
			along.append(cum + seg * k / parts)
		cum += seg
		last = normal
		first = false
	if p.size() > 0:
		pos.append(p[p.size() - 1])
		nor.append(last)
		along.append(cum)
	return {"p": pos, "n": nor, "s": along}


## The same line with its corners rounded. Each corner is cut back along both legs (never more
## than half a leg) and joined by a curve; `radius` is the bend it aims for. A big radius and
## short legs give one long winding curve; a small one keeps the legs straight.
static func smooth(pts: PackedVector2Array, radius: float, step := 6.0) -> PackedVector2Array:
	var n := pts.size()
	if n < 3:
		return pts.duplicate()
	var out := PackedVector2Array()
	out.append(pts[0])
	for i in range(1, n - 1):
		var v := pts[i]
		var cut := _corner(pts[i - 1], v, pts[i + 1], radius)
		if cut.x <= 0.0:
			out.append(v)
			continue
		var t1 := v + (pts[i - 1] - v).normalized() * cut.x
		var t2 := v + (pts[i + 1] - v).normalized() * cut.x
		var parts := maxi(2, ceili(cut.x * 2.0 / step))
		for k in parts + 1:
			var f := float(k) / parts
			out.append(t1.lerp(v, f).lerp(v.lerp(t2, f), f))
	out.append(pts[n - 1])
	return out


## The tightest bend `smooth` would make of these points, as a radius in metres (INF if it's straight).
static func tightest(pts: PackedVector2Array, radius: float) -> float:
	var worst := INF
	for i in range(1, pts.size() - 1):
		var cut := _corner(pts[i - 1], pts[i], pts[i + 1], radius)
		if cut.x > 0.0:
			worst = minf(worst, cut.y)
	return worst


## For one corner: (how far it's cut back along each leg, the radius at the tightest of the curve).
static func _corner(prev: Vector2, v: Vector2, next: Vector2, radius: float) -> Vector2:
	var l1 := v.distance_to(prev)
	var l2 := v.distance_to(next)
	if l1 < 0.5 or l2 < 0.5:
		return Vector2.ZERO
	var inside := acos(clampf(((prev - v) / l1).dot((next - v) / l2), -1.0, 1.0))  # PI is straight on
	if inside > PI - 0.02:
		return Vector2.ZERO
	var half := inside / 2.0
	var cut := minf(radius / maxf(tan(half), 0.001), minf(l1, l2) * 0.5)
	return Vector2(cut, cut * tan(half) * sin(half))


## Where two lines cross: (distance along a, distance along b, the sine of the angle between them).
static func crossings(a: PackedVector2Array, b: PackedVector2Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ca := 0.0
	for i in a.size() - 1:
		var cb := 0.0
		for j in b.size() - 1:
			var x: Variant = Geometry2D.segment_intersects_segment(a[i], a[i + 1], b[j], b[j + 1])
			if x != null:
				var pt: Vector2 = x
				var da := ca + a[i].distance_to(pt)
				var again := false
				for o in out:
					if absf(o.x - da) < 1.0:
						again = true
				if not again:
					var sine := absf((a[i + 1] - a[i]).normalized().cross((b[j + 1] - b[j]).normalized()))
					out.append(Vector3(da, cb + b[j].distance_to(pt), sine))
			cb += b[j].distance_to(b[j + 1])
		ca += a[i].distance_to(a[i + 1])
	return out


## The box around the line, grown by a margin.
static func bounds(p: PackedVector2Array, grow: float) -> Rect2:
	if p.is_empty():
		return Rect2()
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r.grow(grow)
