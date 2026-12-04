extends Node3D
## A land claim on the ground: a dashed line along its bounds, following the
## terrain, and its corners — stakes while it's only stepped out, corner stones
## or oak posts once the bounds are walked and marked. Also used as the preview
## while you redraw a claim.

## Height of the ground at (x, z).
var ground: Callable

var _line: MeshInstance3D
var _corners: Node3D
var _key := ""


func _ready() -> void:
	_line = MeshInstance3D.new()
	add_child(_line)
	_corners = Node3D.new()
	add_child(_corners)


## corners: four points around the edge. kind: "claimed", "marked", "ok" or "bad"
## (the last two are the preview colours). corner_kind: "stones", "posts" or "".
func show_claim(corners: Array, kind: String, corner_kind := "", show_line := true) -> void:
	var key := "%s|%s|%s|%s" % [str(corners), kind, corner_kind, show_line]
	if key == _key:
		return
	_key = key
	_line.visible = show_line
	if show_line:
		_line.mesh = _dashed(corners, 2.0, 0.7 if kind == "ok" or kind == "bad" else (1.1 if kind.begins_with("plat") else 0.45))
		_line.material_override = _line_material(kind)
	for c in _corners.get_children():
		_corners.remove_child(c)
		c.queue_free()
	if kind == "ok" or kind == "bad":
		return
	for p in corners:
		_corner(p, corner_kind if kind.ends_with("marked") else "stake")


## Separate segments ([x1, z1, x2, z2] each) in the same dashes: the summer pasture's edge, cell by cell (step 53).
func show_segments(segs: Array, kind: String, show_line := true) -> void:
	var key := "segs|%d|%s|%s|%s" % [segs.size(), str(segs.front()) if not segs.is_empty() else "", kind, show_line]
	if key == _key:
		return
	_key = key
	_line.visible = show_line
	if not show_line:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg in segs:
		_dash_line(st, Vector3(float(sg[0]), 0.0, float(sg[1])), Vector3(float(sg[2]), 0.0, float(sg[3])), 2.0, 1.0)
	_line.mesh = st.commit()
	_line.material_override = _line_material(kind)


func _dash_line(st: SurfaceTool, a: Vector3, b: Vector3, dash: float, width: float) -> void:
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := along.length()
	if length < 0.1:
		return
	var dir := along / length
	var side := Vector3(-dir.z, 0.0, dir.x) * (width / 2.0)
	var t := 0.0
	while t < length:
		var t2 := minf(t + dash, length)
		var p1 := a + dir * t
		var p2 := a + dir * t2
		var y1 := _y(p1.x, p1.z) + 0.07
		var y2 := _y(p2.x, p2.z) + 0.07
		var v1 := Vector3(p1.x, y1, p1.z) - side
		var v2 := Vector3(p1.x, y1, p1.z) + side
		var v3 := Vector3(p2.x, y2, p2.z) + side
		var v4 := Vector3(p2.x, y2, p2.z) - side
		for v in [v1, v2, v3, v1, v3, v4]:
			st.add_vertex(v)
		t += dash * 2.0


func _y(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else 0.0


## A flat ribbon a little above the ground, in 2 m dashes with 2 m gaps.
func _dashed(corners: Array, dash: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := width / 2.0
	for i in corners.size():
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % corners.size()]
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var length := along.length()
		if length < 0.1:
			continue
		var dir := along / length
		var side := Vector3(-dir.z, 0.0, dir.x) * half_w
		var t := 0.0
		while t < length:
			var t2 := minf(t + dash, length)
			var p1 := a + dir * t
			var p2 := a + dir * t2
			var y1 := _y(p1.x, p1.z) + 0.07
			var y2 := _y(p2.x, p2.z) + 0.07
			var v1 := Vector3(p1.x, y1, p1.z) - side
			var v2 := Vector3(p1.x, y1, p1.z) + side
			var v3 := Vector3(p2.x, y2, p2.z) + side
			var v4 := Vector3(p2.x, y2, p2.z) - side
			for v in [v1, v2, v3, v1, v3, v4]:
				st.add_vertex(v)
			t += dash * 2.0
	return st.commit()


func _line_material(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match kind:
		"marked":
			m.albedo_color = Color(0.95, 0.93, 0.85, 0.75)
		"other_marked":
			m.albedo_color = Color(0.6, 0.78, 1.0, 0.75)
		"other_claimed":
			m.albedo_color = Color(0.55, 0.7, 1.0, 0.6)
		"ok":
			m.albedo_color = Color(0.35, 1.0, 0.45, 0.85)
		"easement":
			m.albedo_color = Color(0.85, 0.45, 1.0, 0.8)
		"plat":
			m.albedo_color = Color(1.0, 0.95, 0.75, 0.75)
		"plat_school":
			m.albedo_color = Color(1.0, 0.95, 0.55, 0.8)
		"pasture":
			m.albedo_color = Color(0.86, 0.5, 0.22, 0.85)  # the summer pasture's edge, blazed (step 53)
		"bad":
			m.albedo_color = Color(1.0, 0.3, 0.25, 0.85)
		_:
			m.albedo_color = Color(1.0, 0.85, 0.35, 0.7)
	return m


func _corner(p: Vector3, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	match kind:
		"stones":
			var box := BoxMesh.new()
			box.size = Vector3(0.45, 0.6, 0.35)
			mi.mesh = box
			mat.albedo_color = Color(0.55, 0.55, 0.52)
			mi.position = Vector3(p.x, _y(p.x, p.z) + 0.25, p.z)
		"posts":
			var post := BoxMesh.new()
			post.size = Vector3(0.18, 1.2, 0.18)
			mi.mesh = post
			mat.albedo_color = Color(0.42, 0.3, 0.18)
			mi.position = Vector3(p.x, _y(p.x, p.z) + 0.6, p.z)
		_:
			# A stake with a scrap of cloth: stepped out, not yet marked.
			var stake := BoxMesh.new()
			stake.size = Vector3(0.08, 0.9, 0.08)
			mi.mesh = stake
			mat.albedo_color = Color(0.6, 0.45, 0.28)
			mi.position = Vector3(p.x, _y(p.x, p.z) + 0.45, p.z)
			var flag := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.25, 0.15, 0.02)
			flag.mesh = fm
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = Color(0.85, 0.2, 0.15)
			flag.material_override = fmat
			flag.position = Vector3(0.14, 0.35, 0)
			mi.add_child(flag)
	mi.material_override = mat
	_corners.add_child(mi)
