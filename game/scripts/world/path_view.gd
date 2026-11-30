extends MultiMeshInstance3D
## Footpaths worn into the grass: one flat patch of bare earth per worn ground
## cell, darker and wider the more it's walked. Overlapping patches read as
## a path. Redrawn when the simulation says the paths changed.

## Colours for trail, footpath, worn path (level 1..3) and a cut wagon trail (4).
## Grass is level 0.
const LEVEL_COLORS := [Color(0.36, 0.5, 0.26), Color(0.45, 0.48, 0.3), Color(0.5, 0.43, 0.3), Color(0.46, 0.37, 0.26), Color(0.42, 0.33, 0.23)]
const LEVEL_RADIUS := [0.0, 0.5, 0.7, 0.85, 1.7]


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


var _last_cells: Array = []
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
		var gy: float = ground.call(float(c[0]), float(c[1])) if ground.is_valid() else 0.0
		var t := Transform3D(Basis().scaled(Vector3(r, 1.0, r)), Vector3(float(c[0]), gy + 0.03 + 0.002 * level, float(c[1])))
		multimesh.set_instance_transform(i, t)
		multimesh.set_instance_color(i, (LEVEL_COLORS[level] as Color).lerp(TRODDEN_SNOW, _snow))
