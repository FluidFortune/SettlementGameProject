extends MeshInstance3D
## The creek's water surface at its current level. Where the level is above
## the banks, the water spreads across the low ground: that's the flood.
## Rebuilt when the level changes; frozen water turns to ice.

const Terrain = preload("res://scripts/simulation/terrain.gd")
const STEP_Z := 2.0
const STEP_OUT := 0.5
const MAX_OUT := 70.0

var _terrain: Terrain
var _stage := -1.0
var _frozen := false
var _water: StandardMaterial3D
var _flood: StandardMaterial3D
var _ice: StandardMaterial3D


func setup(terrain: Terrain) -> void:
	_terrain = terrain
	_water = _make_mat(Color(0.22, 0.42, 0.6, 0.9), 0.35)
	_flood = _make_mat(Color(0.38, 0.4, 0.38, 0.92), 0.75)
	_ice = _make_mat(Color(0.7, 0.8, 0.9, 1.0), 0.3)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic_specular = 0.35
	return m


func show_level(stage: float, frozen: bool) -> void:
	if absf(stage - _stage) < 0.02 and frozen == _frozen:
		return
	_stage = stage
	_frozen = frozen
	var t := _terrain
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var z := t.origin.z
	while z <= t.origin.z + t.size + 0.01:
		var level := t.bed(z) + stage
		var cx := t.creek_x(z)
		rows.append([z, level, _edge(cx, z, level, -1.0), _edge(cx, z, level, 1.0)])
		z += STEP_Z
	for r in rows.size() - 1:
		var a: Array = rows[r]
		var b: Array = rows[r + 1]
		var p1 := Vector3(a[2], a[1], a[0])
		var p2 := Vector3(a[3], a[1], a[0])
		var p3 := Vector3(b[3], b[1], b[0])
		var p4 := Vector3(b[2], b[1], b[0])
		for p in [p1, p2, p3, p1, p3, p4]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	mesh = st.commit()
	if frozen:
		material_override = _ice
	elif stage > t.bank_height:
		material_override = _flood
	else:
		material_override = _water


## How far the water reaches across the valley on one side: out from the
## channel until the ground rises above the water.
func _edge(cx: float, z: float, level: float, side: float) -> float:
	var out := _terrain.channel_half_width * 0.6
	while out < MAX_OUT:
		if _terrain.height(cx + side * (out + STEP_OUT), z) > level:
			break
		out += STEP_OUT
	return cx + side * (out + 0.15)
