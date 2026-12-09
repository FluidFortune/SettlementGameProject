extends RefCounted
## Collects coloured triangles (boxes, roofs, prisms) into one mesh: the scenario draws with simple shapes.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()

## One triangle, facing the way its normal points. The corners are put in the order the renderer
## takes for a front (clockwise, seen from in front): given the other way round, the light would
## fall on the wrong side, which is how every road came to be drawn nearly black at first.
func tri(a: Vector3, b: Vector3, d: Vector3, nn: Vector3, col: Color) -> void:
	if (b - a).cross(d - a).dot(nn) > 0.0:
		var swap := b
		b = d
		d = swap
	v.append(a); v.append(b); v.append(d)
	n.append(nn); n.append(nn); n.append(nn)
	c.append(col); c.append(col); c.append(col)

func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3, col: Color) -> void:
	tri(p0, p1, p2, nn, col)
	tri(p0, p2, p3, nn, col)

func tri_out(a: Vector3, b: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	var nn := (b - a).cross(d - a).normalized()
	if nn.dot(out) < 0.0:
		nn = -nn
	tri(a, b, d, nn, col)

## A box by its centre and a basis.
func box_b(ctr: Vector3, size: Vector3, bs: Basis, col: Color) -> void:
	var h := size / 2.0
	var x := bs.x * h.x
	var y := bs.y * h.y
	var z := bs.z * h.z
	var p := [ctr - x - y - z, ctr + x - y - z, ctr + x + y - z, ctr - x + y - z,
		ctr - x - y + z, ctr + x - y + z, ctr + x + y + z, ctr - x + y + z]
	quad(p[3], p[2], p[6], p[7], bs.y.normalized(), col)
	quad(p[0], p[1], p[2], p[3], -bs.z.normalized(), col)
	quad(p[4], p[7], p[6], p[5], bs.z.normalized(), col)
	quad(p[0], p[3], p[7], p[4], -bs.x.normalized(), col)
	quad(p[1], p[5], p[6], p[2], bs.x.normalized(), col)

## A box standing on a point, turned by yaw.
func box(cb: Vector3, size: Vector3, yaw: float, col: Color) -> void:
	box_b(cb + Vector3(0, size.y / 2.0, 0), size, Basis(Vector3.UP, yaw), col)

## A gable roof whose ridge runs along local x, sitting on cb (the top of the walls).
func gable(cb: Vector3, w: float, d: float, rh: float, yaw: float, col: Color) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var hx := w / 2.0 + 0.4
	var hz := d / 2.0 + 0.5
	var a := cb + bs * Vector3(-hx, 0, -hz)
	var b := cb + bs * Vector3(hx, 0, -hz)
	var e := cb + bs * Vector3(hx, 0, hz)
	var f := cb + bs * Vector3(-hx, 0, hz)
	var r0 := cb + bs * Vector3(-hx, rh, 0)
	var r1 := cb + bs * Vector3(hx, rh, 0)
	var up_back := bs * Vector3(0, hz, -rh)
	var up_front := bs * Vector3(0, hz, rh)
	tri_out(a, b, r1, up_back, col); tri_out(a, r1, r0, up_back, col)
	tri_out(f, e, r1, up_front, col); tri_out(f, r1, r0, up_front, col)
	var wall := col.lightened(0.0)
	tri_out(a, f, r0, bs * Vector3(-1, 0, 0), wall)
	tri_out(b, e, r1, bs * Vector3(1, 0, 0), wall)

## A many-sided prism (a tank, a silo, a bandstand), with a top.
func prism(cb: Vector3, radius: float, h: float, sides: int, col: Color, cap := true) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := cb + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := cb + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var out := Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0))
		quad(p0, p1, p1 + Vector3(0, h, 0), p0 + Vector3(0, h, 0), out, col)
		if cap:
			tri(cb + Vector3(0, h, 0), p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP, col)

func cone(cb: Vector3, radius: float, h: float, sides: int, col: Color) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := cb + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := cb + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		tri_out(p0, p1, cb + Vector3(0, h, 0), Vector3(cos((a0 + a1) / 2.0), 0.3, sin((a0 + a1) / 2.0)), col)

func commit(mat: Material, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.material_override = mat
	if v.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = m
	return mi


## A length of slab between two cross-sections: l and r are its left and right edges on the map at
## each end, with the height of its top and bottom there. `under` draws the underside too.
func span(l0: Vector2, r0: Vector2, l1: Vector2, r1: Vector2, top0: float, top1: float, bot0: float, bot1: float, col: Color, under := false) -> void:
	var a := Vector3(l0.x, top0, l0.y)
	var b := Vector3(r0.x, top0, r0.y)
	var c2 := Vector3(r1.x, top1, r1.y)
	var d := Vector3(l1.x, top1, l1.y)
	quad(a, b, c2, d, Vector3.UP, col)
	var a_low := Vector3(l0.x, bot0, l0.y)
	var b_low := Vector3(r0.x, bot0, r0.y)
	var c_low := Vector3(r1.x, bot1, r1.y)
	var d_low := Vector3(l1.x, bot1, l1.y)
	var out_left := Vector3(l0.x - r0.x, 0.0, l0.y - r0.y).normalized()
	var side := col.darkened(0.1)
	quad(a_low, a, d, d_low, out_left, side)
	quad(b_low, b, c2, c_low, -out_left, side)
	if under:
		quad(a_low, b_low, c_low, d_low, Vector3.DOWN, col.darkened(0.25))
