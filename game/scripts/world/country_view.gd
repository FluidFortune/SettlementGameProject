extends Node3D
## The land round the valley (step 61), drawn plainly: the ground of the eight squares about it, their woods, and
## the creek and the road going on beyond the valley's edge. It is scenery. It is built once from the terrain model
## the simulation shares, and nothing in it is worked out hour by hour; only the creek's level and the snow are
## shown on it as they are in the valley.
##
## The ground is a coarse grid (16 m). Fine squares (2 m, as the valley's own) stand in a ring round the valley, so
## that the two meet without a gap, and along the creek, so that its channel and banks are drawn; where a fine
## square lies against a coarse one its edge is kept straight between the coarse square's corners. Beyond the nine
## squares the land goes on in big squares (64 m) as far as the haze, so that the view never comes to an edge.

const Terrain = preload("res://scripts/simulation/terrain.gd")
const COARSE := 16.0
const FINE := 2.0  # the valley's own spacing (terrain_view.gd)
const APRON := 64.0  # the squares of the land beyond the nine
const APRON_OUT := 2496.0  # and how far out it is drawn: to where fair-weather haze has all but taken it
const CREEK_MARGIN := 2.5  # how far past the creek's banks its fine squares reach, at least
const COARSE_SQUARE := 0
const FINE_SQUARE := 1
const VALLEY := 2

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 snow_color : source_color = vec3(0.92, 0.93, 0.96);
uniform float snow_amount = 0.0;
varying vec3 world_normal;
void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float flatness = smoothstep(0.55, 0.85, normalize(world_normal).y);
	ALBEDO = mix(COLOR.rgb, snow_color, snow_amount * flatness);
	ROUGHNESS = 1.0;
}
"""
const ROAD := Color(0.42, 0.33, 0.23)
const TRODDEN_SNOW := Color(0.76, 0.77, 0.8)
const WATER_STEP_Z := 8.0
const WATER_STEP_OUT := 2.0
const WATER_MAX_OUT := 260.0
const ROAD_PIECE := 4.0  # the far road is laid on the drawn ground in pieces this long
const ROAD_LIFT := 0.3

var _terrain: Terrain
var _nx := 0
var _nz := 0
var _heights := PackedFloat32Array()  # the coarse grid's corners, as drawn
var _fine := PackedByteArray()  # each coarse square: COARSE_SQUARE, FINE_SQUARE or VALLEY
var _ground: MeshInstance3D
var _ground_mat: ShaderMaterial
var _woods: MultiMeshInstance3D
var _water: MeshInstance3D
var _water_mat: StandardMaterial3D
var _flood_mat: StandardMaterial3D
var _ice_mat: StandardMaterial3D
var _road: MeshInstance3D
var _road_mat: StandardMaterial3D
var _stage := -1.0
var _frozen := false
var _road_key := ""
var _cairns: MultiMeshInstance3D  # a cairn at each site somebody from the valley has stood on (step 62)
var _stakes: MultiMeshInstance3D  # and a surveyor's stake beside it once it is measured
var _marks_key := ""
## How many trees stand in the far woods, and how many triangles the ground is (for the write-up, and the checks).
var trees := 0
var ground_triangles := 0
var tree_places := PackedVector3Array()  # where each far tree stands (for the checks)


## woods: region.json, "country" → "woods". needles: the valley's own crown material, so the far woods whiten with
## the same snow.
func build(terrain: Terrain, woods: Dictionary, needles: Material) -> void:
	_terrain = terrain
	if not terrain.country_on:
		return
	_build_ground()
	_build_woods(woods, needles)
	_water_mat = _make_mat(Color(0.22, 0.42, 0.6, 0.9), 0.35)
	_flood_mat = _make_mat(Color(0.38, 0.4, 0.38, 0.92), 0.75)
	_ice_mat = _make_mat(Color(0.7, 0.8, 0.9, 1.0), 0.3)
	_water = MeshInstance3D.new()
	_water.name = "FarCreek"
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_color = ROAD
	_road_mat.roughness = 1.0
	_road_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_road = MeshInstance3D.new()
	_road.name = "FarRoad"
	_road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_road.material_override = _road_mat
	add_child(_road)


func _make_mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic_specular = 0.35
	return m


# --- The ground ------------------------------------------------------------------------------

func _build_ground() -> void:
	var t := _terrain
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_nx = int(round((t.country_max.x - t.country_min.x) / COARSE))
	_nz = int(round((t.country_max.y - t.country_min.y) / COARSE))
	var nx := _nx
	var nz := _nz
	# The valley's own squares of the coarse grid: [hi0, hi1) by [hj0, hj1).
	var hi0 := int(round((t.origin.x - t.country_min.x) / COARSE))
	var hj0 := int(round((t.origin.z - t.country_min.y) / COARSE))
	var hi1 := hi0 + int(round(t.size / COARSE))
	var hj1 := hj0 + int(round(t.size / COARSE))
	_heights = PackedFloat32Array()
	_heights.resize((nx + 1) * (nz + 1))
	var step := int(round(APRON / COARSE))
	for j in nz + 1:
		for i in nx + 1:
			var x := t.country_min.x + i * COARSE
			var z := t.country_min.y + j * COARSE
			var h := t.height(x, z)
			# On the outer edge of the nine squares the ground meets the land beyond them, which is drawn in bigger
			# squares: the edge is kept straight between their corners.
			if (i == 0 or i == nx) and j % step != 0:
				var j0 := j - j % step
				h = lerpf(t.height(x, t.country_min.y + j0 * COARSE), t.height(x, t.country_min.y + (j0 + step) * COARSE), float(j % step) / step)
			elif (j == 0 or j == nz) and i % step != 0:
				var i0 := i - i % step
				h = lerpf(t.height(t.country_min.x + i0 * COARSE, z), t.height(t.country_min.x + (i0 + step) * COARSE, z), float(i % step) / step)
			_heights[j * (nx + 1) + i] = h
	# Which squares are drawn fine (2 m, as the valley is): the ring round the valley, so the two meet without a
	# gap, and the squares the creek runs through, so its channel and banks are there to be seen.
	_fine = PackedByteArray()
	_fine.resize(nx * nz)
	var reach := t.channel_half_width + 1.5 + CREEK_MARGIN
	for j in nz:
		var z0 := t.country_min.y + j * COARSE
		var lo := INF
		var hi := -INF
		for q in 5:
			var cx := t.creek_x(z0 + COARSE * q / 4.0)
			lo = minf(lo, cx)
			hi = maxf(hi, cx)
		for i in nx:
			if i >= hi0 and i < hi1 and j >= hj0 and j < hj1:
				_fine[j * nx + i] = VALLEY
				continue
			var x0 := t.country_min.x + i * COARSE
			var in_ring: bool = i >= hi0 - 1 and i <= hi1 and j >= hj0 - 1 and j <= hj1
			var by_creek: bool = x0 + COARSE > lo - reach and x0 < hi + reach
			_fine[j * nx + i] = FINE_SQUARE if in_ring or by_creek else COARSE_SQUARE
	var count := 0
	for j in nz:
		for i in nx:
			var kind := _fine[j * nx + i]
			if kind == VALLEY:
				continue  # the valley draws itself
			var x0 := t.country_min.x + i * COARSE
			var z0 := t.country_min.y + j * COARSE
			if kind == COARSE_SQUARE:
				var h00 := _heights[j * (nx + 1) + i]
				var h10 := _heights[j * (nx + 1) + i + 1]
				var h11 := _heights[(j + 1) * (nx + 1) + i + 1]
				var h01 := _heights[(j + 1) * (nx + 1) + i]
				_quad(st, Vector3(x0, h00, z0), Vector3(x0 + COARSE, h10, z0), Vector3(x0 + COARSE, h11, z0 + COARSE), Vector3(x0, h01, z0 + COARSE))
				count += 2
				continue
			# A fine square. An edge of it that lies against a coarse square (or the land beyond the nine) is kept
			# straight between that square's corners, so the two meet; every other edge has the ground's own heights.
			var straight_w: bool = _coarse_at(i - 1, j)
			var straight_e: bool = _coarse_at(i + 1, j)
			var straight_n: bool = _coarse_at(i, j - 1)
			var straight_s: bool = _coarse_at(i, j + 1)
			var c00 := _heights[j * (nx + 1) + i]
			var c10 := _heights[j * (nx + 1) + i + 1]
			var c11 := _heights[(j + 1) * (nx + 1) + i + 1]
			var c01 := _heights[(j + 1) * (nx + 1) + i]
			var k := int(round(COARSE / FINE))
			var fh := PackedFloat32Array()
			fh.resize((k + 1) * (k + 1))
			for fj in k + 1:
				for fi in k + 1:
					var h := t.height(x0 + fi * FINE, z0 + fj * FINE)
					var u := float(fi) / k
					var v := float(fj) / k
					if (fi == 0 or fi == k) and (fj == 0 or fj == k):
						h = [c00, c10, c01, c11][(1 if fi == k else 0) + (2 if fj == k else 0)]
					elif fi == 0 and straight_w:
						h = lerpf(c00, c01, v)
					elif fi == k and straight_e:
						h = lerpf(c10, c11, v)
					elif fj == 0 and straight_n:
						h = lerpf(c00, c10, u)
					elif fj == k and straight_s:
						h = lerpf(c01, c11, u)
					fh[fj * (k + 1) + fi] = h
			for fj in k:
				for fi in k:
					var ax := x0 + fi * FINE
					var az := z0 + fj * FINE
					_quad(st, Vector3(ax, fh[fj * (k + 1) + fi], az), Vector3(ax + FINE, fh[fj * (k + 1) + fi + 1], az),
						Vector3(ax + FINE, fh[(fj + 1) * (k + 1) + fi + 1], az + FINE), Vector3(ax, fh[(fj + 1) * (k + 1) + fi], az + FINE))
					count += 2
	# The land beyond the nine squares, as far as the haze: big squares, no trees (the hillsides a darker green
	# for their woods). Nothing is ever done out there; it is so that the view never comes to an edge.
	var lo_a := t.country_min - Vector2(APRON_OUT, APRON_OUT)
	var na := int(round((t.country_max.x - t.country_min.x + 2.0 * APRON_OUT) / APRON))
	var inner0 := int(round(APRON_OUT / APRON))
	var inner1 := na - inner0
	var ah := PackedFloat32Array()
	ah.resize((na + 1) * (na + 1))
	for j in na + 1:
		for i in na + 1:
			ah[j * (na + 1) + i] = t.height(lo_a.x + i * APRON, lo_a.y + j * APRON)
	for j in na:
		for i in na:
			if i >= inner0 and i < inner1 and j >= inner0 and j < inner1:
				continue
			var ax := lo_a.x + i * APRON
			var az := lo_a.y + j * APRON
			_quad(st, Vector3(ax, ah[j * (na + 1) + i], az), Vector3(ax + APRON, ah[j * (na + 1) + i + 1], az),
				Vector3(ax + APRON, ah[(j + 1) * (na + 1) + i + 1], az + APRON), Vector3(ax, ah[(j + 1) * (na + 1) + i], az + APRON))
			count += 2
	st.index()
	st.generate_normals()
	_ground = MeshInstance3D.new()
	_ground.name = "FarGround"
	_ground.mesh = st.commit()
	_ground_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_ground_mat.shader = sh
	_ground.material_override = _ground_mat
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground)
	ground_triangles = count


## Whether the square at (i, j) of the coarse grid is drawn coarse: so a fine square beside it keeps that edge
## straight. Beyond the nine squares the land is drawn coarser still, and counts.
func _coarse_at(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return true
	return _fine[j * _nx + i] == COARSE_SQUARE


## The height of the ground as it is drawn at a point of the eight squares (the coarse squares are flat between
## their corners, which the ground itself is not): what the road is laid on, so that it is neither under the
## drawn ground nor over it.
func surface_height(x: float, z: float) -> float:
	var t := _terrain
	var fi := (x - t.country_min.x) / COARSE
	var fj := (z - t.country_min.y) / COARSE
	var i := clampi(int(floor(fi)), 0, _nx - 1)
	var j := clampi(int(floor(fj)), 0, _nz - 1)
	if _fine[j * _nx + i] != COARSE_SQUARE:
		return t.height(x, z)
	var u := clampf(fi - i, 0.0, 1.0)
	var v := clampf(fj - j, 0.0, 1.0)
	var a := _heights[j * (_nx + 1) + i]
	var b := _heights[j * (_nx + 1) + i + 1]
	var c := _heights[(j + 1) * (_nx + 1) + i + 1]
	var d := _heights[(j + 1) * (_nx + 1) + i]
	# as _quad cuts it: the corner-to-corner line runs from the north-west corner to the south-east
	if u >= v:
		return a + u * (b - a) + v * (c - b)
	return a + u * (c - d) + v * (d - a)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var pts := [a, b, c, d]
	for k in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = pts[k]
		st.set_color(_ground_color(p.x, p.z, p.y))
		st.add_vertex(p)


## The valley's own colours (terrain_view.gd), and the hillsides a shade darker where the woods stand thick.
func _ground_color(x: float, z: float, h: float) -> Color:
	var t := _terrain
	var d := t.distance_to_creek(x, z)
	var grass := Color(0.36, 0.5, 0.26)
	if d < t.channel_half_width + 0.3:
		return Color(0.34, 0.29, 0.22)
	if d < t.channel_half_width + 2.2:
		return Color(0.45, 0.4, 0.29)
	var above := h - t.bank_top(z)
	if above < 1.2:
		return grass.lerp(Color(0.32, 0.5, 0.25), 0.6)
	var c := grass.lerp(Color(0.5, 0.52, 0.3), clampf((above - 1.2) / 12.0, 0.0, 0.6))
	var far := smoothstep(0.0, t.blend_m * 2.0, t.beyond(x, z))
	# (beyond the nine squares no trees are drawn: the ground is given more of their colour instead)
	var out := maxf(maxf(t.country_min.x - x, x - t.country_max.x), maxf(t.country_min.y - z, z - t.country_max.y))
	var woods := 0.35 + 0.3 * smoothstep(0.0, 400.0, out)
	return c.lerp(Color(0.25, 0.37, 0.23), woods * far * clampf((d - t.floor_width(x, z)) / 120.0, 0.0, 1.0))


func set_snow(amount: float) -> void:
	if _ground_mat:
		_ground_mat.set_shader_parameter("snow_amount", amount)
	if _road_mat:
		_road_mat.albedo_color = ROAD.lerp(TRODDEN_SNOW, amount)


# --- The woods -------------------------------------------------------------------------------

func _build_woods(woods: Dictionary, needles: Material) -> void:
	var t := _terrain
	var r := RandomNumberGenerator.new()
	r.seed = int(woods.get("seed", 2028))
	var per_ha := float(woods.get("per_hectare", 24))
	var floor_share := float(woods.get("floor_share", 0.1))
	var span := t.country_max - t.country_min
	var area_ha := (span.x * span.y - t.size * t.size) / 10000.0
	var tries := int(area_ha * per_ha)
	var xforms: Array[Transform3D] = []
	for i in tries:
		var x := r.randf_range(t.country_min.x + 2.0, t.country_max.x - 2.0)
		var z := r.randf_range(t.country_min.y + 2.0, t.country_max.y - 2.0)
		var keep := r.randf()
		var s := r.randf_range(0.7, 1.35)
		var tall := r.randf_range(0.9, 1.2)
		var turn := r.randf_range(0.0, TAU)
		if t.beyond(x, z) <= 0.0:
			continue  # the valley has its own trees, each one counted
		var d := t.distance_to_creek(x, z)
		if d < t.channel_half_width + 4.0:
			continue
		if d < t.floor_width(x, z) and keep > floor_share:
			continue  # the valley floor is grass, with a tree here and there
		var basis := Basis(Vector3.UP, turn).scaled(Vector3(s, s * tall, s))
		xforms.append(Transform3D(basis, Vector3(x, surface_height(x, z), z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tree_mesh(needles)
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	_woods = MultiMeshInstance3D.new()
	_woods.name = "FarWoods"
	_woods.multimesh = mm
	_woods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_woods)
	trees = xforms.size()
	for xf in xforms:
		tree_places.append(xf.origin)


## One far tree: the valley's own tree (a trunk 3 m, a crown 5.5 m above it) with fewer sides.
func _tree_mesh(needles: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.33, 0.23, 0.14)
	bark.roughness = 1.0
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var b0 := Vector3(cos(a0) * 0.3, 0.0, sin(a0) * 0.3)
		var b1 := Vector3(cos(a1) * 0.3, 0.0, sin(a1) * 0.3)
		var t0 := Vector3(cos(a0) * 0.22, 3.0, sin(a0) * 0.22)
		var t1 := Vector3(cos(a1) * 0.22, 3.0, sin(a1) * 0.22)
		for p in [b0, t1, t0, b0, b1, t1]:
			trunk.add_vertex(p)
	trunk.generate_normals()
	trunk.commit(mesh)
	mesh.surface_set_material(0, bark)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	sides = 7
	var top := Vector3(0.0, 8.25, 0.0)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var c0 := Vector3(cos(a0) * 1.9, 2.75, sin(a0) * 1.9)
		var c1 := Vector3(cos(a1) * 1.9, 2.75, sin(a1) * 1.9)
		for p in [c0, c1, top]:
			crown.add_vertex(p)
	crown.generate_normals()
	crown.commit(mesh)
	mesh.surface_set_material(1, needles)
	return mesh


# --- The creek beyond the valley -------------------------------------------------------------

## The creek's level above its bed, as in the valley, shown on its reaches above and below it. Rebuilt only when
## the level has moved a hand's breadth or the ice has come or gone.
func show_level(stage: float, frozen: bool) -> void:
	if _water == null:
		return
	if absf(stage - _stage) < 0.1 and frozen == _frozen:
		return
	_stage = stage
	_frozen = frozen
	var t := _terrain
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for reach in [[t.country_min.y, t.origin.z], [t.origin.z + t.size, t.country_max.y]]:
		var rows: Array = []
		var z: float = reach[0]
		while z <= float(reach[1]) + 0.01:
			var level := t.bed(z) + stage
			var cx := t.creek_x(z)
			rows.append([z, level, _edge(cx, z, level, -1.0), _edge(cx, z, level, 1.0)])
			z += WATER_STEP_Z
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			var p1 := Vector3(a[2], a[1], a[0])
			var p2 := Vector3(a[3], a[1], a[0])
			var p3 := Vector3(b[3], b[1], b[0])
			var p4 := Vector3(b[2], b[1], b[0])
			for p in [p1, p2, p3, p1, p3, p4]:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	_water.mesh = st.commit()
	if frozen:
		_water.material_override = _ice_mat
	elif stage > t.bank_height:
		_water.material_override = _flood_mat
	else:
		_water.material_override = _water_mat


## How far the water reaches across the valley on one side (as water_view.gd, in longer strides: the meadows below
## are wide, and when the creek is over its banks they are under it).
func _edge(cx: float, z: float, level: float, side: float) -> float:
	var t := _terrain
	var out := t.channel_half_width * 0.6
	if t.height(cx + side * (t.channel_half_width + 2.0), z) > level:
		# within its banks: the same narrow search as in the valley
		while out < t.channel_half_width + 2.0:
			if t.height(cx + side * (out + 0.5), z) > level:
				break
			out += 0.5
		return cx + side * (out + 0.15)
	out = t.channel_half_width + 2.0
	while out < WATER_MAX_OUT:
		if t.height(cx + side * (out + WATER_STEP_OUT), z) > level:
			break
		out += WATER_STEP_OUT
	return cx + side * (out + 0.15)


# --- The road beyond the valley --------------------------------------------------------------

## The marks people have left in the country (step 62): a cairn where somebody from the valley has stood on a site,
## and a surveyor's stake beside it once it is measured. marks: [{"x", "z", "measured"}], for sites in the eight
## squares. Nothing marks a site that has only been heard of. key: made again only when it changes.
func show_marks(marks: Array, key: String) -> void:
	if key == _marks_key:
		return
	_marks_key = key
	for old in [_cairns, _stakes]:
		if old != null:
			remove_child(old)
			old.queue_free()
	_cairns = null
	_stakes = null
	if marks.is_empty():
		return
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.56, 0.55, 0.52)
	stone.roughness = 1.0
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.82, 0.74, 0.55)
	wood.roughness = 1.0
	var cairn := CylinderMesh.new()
	cairn.top_radius = 0.18
	cairn.bottom_radius = 0.75
	cairn.height = 1.3
	cairn.radial_segments = 7
	cairn.rings = 1
	cairn.material = stone
	var stake := BoxMesh.new()
	stake.size = Vector3(0.12, 1.9, 0.12)
	stake.material = wood
	# (a cairn at each site seen, a surveyor's stake beside it once it is measured; and, since step 63, a stake by
	# itself where each piece of the meadows below was marked)
	var cairns: Array = marks.filter(func(m): return not bool(m.get("piece", false)))
	var measured: Array = marks.filter(func(m): return bool(m.get("measured", false)) or bool(m.get("piece", false)))
	for pair in [[cairn, cairns, 0.65, Vector3.ZERO], [stake, measured, 0.95, Vector3(1.1, 0.0, 0.4)]]:
		var list: Array = pair[1]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = list.size()
		for i in list.size():
			var x := float(list[i]["x"]) + (pair[3] as Vector3).x
			var z := float(list[i]["z"]) + (pair[3] as Vector3).z
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, surface_height(x, z) + float(pair[2]), z)))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
		if pair[0] == cairn:
			_cairns = inst
		else:
			_stakes = inst


## The road going on from the two ends of the valley's own (lines: arrays of Vector2, x and z, each beginning at
## the valley's edge). Nothing is drawn until the valley's road is cut. key: redrawn only when it changes.
func show_road(lines: Array, key: String) -> void:
	if _road == null or key == _road_key:
		return
	_road_key = key
	if lines.is_empty():
		_road.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := 1.7
	for line in lines:
		var pts: Array = line
		for i in pts.size() - 1:
			var from: Vector2 = pts[i]
			var to: Vector2 = pts[i + 1]
			var pieces := maxi(int(ceil(from.distance_to(to) / ROAD_PIECE)), 1)
			var across := Vector2(-(to - from).normalized().y, (to - from).normalized().x) * half
			for q in pieces:
				var a := from.lerp(to, float(q) / pieces)
				var b := from.lerp(to, float(q + 1) / pieces)
				var v: Array = []
				for c in [a + across, a - across, b - across, b + across]:  # (clockwise from above: its face is up)
					v.append(Vector3(c.x, surface_height(c.x, c.y) + ROAD_LIFT, c.y))
				for k in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v[k])
	_road.mesh = st.commit()
