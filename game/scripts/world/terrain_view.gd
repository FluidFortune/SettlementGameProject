extends MeshInstance3D
## Draws the zone's ground from the shared terrain model: a height-mapped
## grid, coloured by what the ground is (creek bed, muddy banks, floodplain
## grass, drier hillsides), and whitened by snow.

const Terrain = preload("res://scripts/simulation/terrain.gd")
const SPACING := 2.0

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

var _mat: ShaderMaterial


func build(terrain: Terrain) -> void:
	var n := int(terrain.size / SPACING) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			var x := terrain.origin.x + i * SPACING
			var z := terrain.origin.z + j * SPACING
			heights[j * n + i] = terrain.height(x, z)
	for j in n - 1:
		for i in n - 1:
			var quad := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var pts: Array[Vector3] = []
			var cols: Array[Color] = []
			for q in quad:
				var x: float = terrain.origin.x + float(q[0]) * SPACING
				var z: float = terrain.origin.z + float(q[1]) * SPACING
				var h: float = heights[q[1] * n + q[0]]
				pts.append(Vector3(x, h, z))
				cols.append(_ground_color(terrain, x, z, h))
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_color(cols[k])
				st.add_vertex(pts[k])
	st.generate_normals()
	mesh = st.commit()
	if _mat == null:
		_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SHADER
		_mat.shader = sh
	material_override = _mat


func set_snow(amount: float) -> void:
	if _mat:
		_mat.set_shader_parameter("snow_amount", amount)


func _ground_color(terrain: Terrain, x: float, z: float, h: float) -> Color:
	var d := terrain.distance_to_creek(x, z)
	var grass := Color(0.36, 0.5, 0.26)
	if d < terrain.channel_half_width + 0.3:
		return Color(0.34, 0.29, 0.22)  # creek bed
	if d < terrain.channel_half_width + 2.2:
		return Color(0.45, 0.4, 0.29)  # muddy banks
	var above := h - terrain.bank_top(z)
	if above < 1.2:
		return grass.lerp(Color(0.32, 0.5, 0.25), 0.6)  # lush floodplain
	# Higher, drier ground is a little more yellow-green.
	return grass.lerp(Color(0.5, 0.52, 0.3), clampf((above - 1.2) / 12.0, 0.0, 0.6))
