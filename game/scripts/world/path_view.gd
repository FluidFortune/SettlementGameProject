extends MultiMeshInstance3D
## Footpaths worn into the grass: one flat patch of bare earth per worn ground
## cell, darker and wider the more it's walked. Overlapping patches read as
## a path. Redrawn when the simulation says the paths changed.

## Colours for trail, footpath, worn path (level 1..3), a cut wagon trail (4), a lane (5) and a stone walk's
## gravel (6; its edging stones are drawn apart). Grass is level 0.
const LEVEL_COLORS := [Color(0.36, 0.5, 0.26), Color(0.45, 0.48, 0.3), Color(0.5, 0.43, 0.3), Color(0.46, 0.37, 0.26), Color(0.42, 0.33, 0.23),
	Color(0.44, 0.35, 0.24), Color(0.6, 0.57, 0.5), Color(0.86, 0.8, 0.6), Color(0.33, 0.56, 0.2), Color(0.62, 0.61, 0.4),
	Color(0.52, 0.56, 0.32), Color(0.4, 0.49, 0.27)]
## 7: the line of a way staked out and not yet cut (a chalked string between the stakes). 8 and 9: a hay meadow's
## standing grass and its stubble once mown (step 48). 10: wild grass mown for hay, an 8 m cell; 11: grass the cattle
## have eaten down (step 49).
const LEVEL_RADIUS := [0.0, 0.5, 0.7, 0.85, 1.7, 1.3, 0.62, 0.14, 1.55, 1.55, 5.2, 5.2]
const STONE_COLOR := Color(0.62, 0.61, 0.58)
const STAKE_COLOR := Color(0.78, 0.68, 0.48)

## Edging stones of the stone walks, and the stakes along what's plotted and not yet cut (step 47).
var _stones: MultiMeshInstance3D
var _stakes: MultiMeshInstance3D


func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 10
	disc.rings = 1
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	disc.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = disc
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stones = _child_multimesh(_stone_mesh(), STONE_COLOR)
	_stakes = _child_multimesh(_stake_mesh(), STAKE_COLOR)


func _child_multimesh(mesh: Mesh, color: Color) -> MultiMeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	(mesh as PrimitiveMesh).material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _stone_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.16
	m.height = 0.16
	m.radial_segments = 6
	m.rings = 3
	return m


func _stake_mesh() -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.06, 0.55, 0.06)
	return m


## stones: [x, z, turn in degrees, size]; stakes: [x, z].
func redraw_extras(stones: Array, stakes: Array) -> void:
	_stones.multimesh.instance_count = stones.size()
	for i in stones.size():
		var st: Array = stones[i]
		var gy: float = ground.call(float(st[0]), float(st[1])) if ground.is_valid() else 0.0
		var k := float(st[3])
		var basis := Basis(Vector3.UP, deg_to_rad(float(st[2]))).scaled(Vector3(1.3 * k, 0.9 * k, 0.9 * k))
		_stones.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(float(st[0]), gy + 0.03, float(st[1]))))
	_stakes.multimesh.instance_count = stakes.size()
	for i in stakes.size():
		var sk: Array = stakes[i]
		var gy2: float = ground.call(float(sk[0]), float(sk[1])) if ground.is_valid() else 0.0
		_stakes.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(float(sk[0]), gy2 + 0.27, float(sk[1]))))


var _last_cells: Array = []
## Where each disc lies, by its place and level: the ground doesn't move, and with the mown and grazed grass of a
## valley (step 49) there are thousands to lay each day.
var _laid: Dictionary = {}
## Height of the ground at (x, z); paths lie on it.
var ground: Callable
var _snow := 0.0
const TRODDEN_SNOW := Color(0.76, 0.77, 0.8)


## 0..1: how snow-covered the ground is. Paths become trodden snow.
func set_snow(cover: float) -> void:
	if absf(cover - _snow) < 0.05:
		return
	_snow = cover
	redraw(_last_cells)


## cells: Array of [x, z, level index]
func redraw(cells: Array) -> void:
	_last_cells = cells
	multimesh.instance_count = cells.size()
	for i in cells.size():
		var c: Array = cells[i]
		var level := clampi(int(c[2]), 1, LEVEL_COLORS.size() - 1)
		var r: float = LEVEL_RADIUS[level]
		var x := float(c[0])
		var z := float(c[1])
		var key := Vector3i(roundi(x * 10.0), roundi(z * 10.0), level)
		var t: Transform3D
		if _laid.has(key):
			t = _laid[key]
		else:
			var gy: float = ground.call(x, z) if ground.is_valid() else 0.0
			# Laid on the slope, not flat: on a hillside flat patches read as steps (step 47: the lane down the bank).
			var n := Vector3.UP
			if ground.is_valid():
				n = Vector3(-(float(ground.call(x + 0.5, z)) - gy) / 0.5, 1.0, -(float(ground.call(x, z + 0.5)) - gy) / 0.5).normalized()
			var xa := (Vector3.RIGHT - n * n.x).normalized()
			var lift := 0.012 + 0.002 * (level - 10) if level >= 10 else 0.03 + 0.002 * level  # mown and grazed grass lie under the paths
			t = Transform3D(Basis(xa * r, n, xa.cross(n) * r), Vector3(x, gy + lift, z))
			if _laid.size() > 60000:
				_laid.clear()
			_laid[key] = t
		multimesh.set_instance_transform(i, t)
		multimesh.set_instance_color(i, (LEVEL_COLORS[level] as Color).lerp(TRODDEN_SNOW, _snow))
