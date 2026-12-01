extends RefCounted
## A preview of a finer look (owner, 30 Nov: "what the game would look like with a higher quality rendering").
## Not the game's default: tools/playthrough_shots.gd ("look") applies it to compare the same moment both ways.
## Everything here works in the GL Compatibility renderer; under Forward+ it also turns on ambient occlusion and
## indirect light (SSAO, SSIL), which Compatibility doesn't have.

const TERRAIN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 snow_color : source_color = vec3(0.92, 0.93, 0.96);
uniform float snow_amount = 0.0;
varying vec3 world_normal;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize(world_normal);
	float flatness = smoothstep(0.55, 0.85, n.y);
	float big = fbm(world_pos.xz * 0.018);
	float mid = fbm(world_pos.xz * 0.14 + 17.0);
	float fine = noise(world_pos.xz * 1.9);
	vec3 c = COLOR.rgb;
	c *= 0.8 + 0.36 * big;
	c = mix(c, c * vec3(1.12, 1.06, 0.74), smoothstep(0.52, 0.72, mid) * 0.55);
	c *= 0.88 + 0.24 * fine;
	vec3 rock = vec3(0.47, 0.45, 0.41) * (0.8 + 0.35 * mid);
	c = mix(rock, c, smoothstep(0.6, 0.82, n.y));
	ALBEDO = mix(c, snow_color, snow_amount * flatness);
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
}
"""

const NEEDLE_SHADER := """
shader_type spatial;
uniform vec3 base_color : source_color = vec3(0.12, 0.29, 0.15);
varying float shade;
varying vec3 tint;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float r = h(o.xz);
	tint = mix(vec3(0.78, 0.9, 0.8), vec3(1.2, 1.1, 0.8), r);
	float edge = length(VERTEX.xz);
	shade = clamp(0.55 + 0.55 * (VERTEX.y + 2.75) / 5.5, 0.0, 1.1) * mix(0.7, 1.05, clamp(edge / 1.6, 0.0, 1.0));
}
void fragment() {
	ALBEDO = base_color * tint * shade;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
"""


## A conifer in three tiers instead of one cone: same height and footprint as the plain crown (centred, 5.5 m tall).
static func conifer_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in [[1.95, 3.2, -1.15], [1.5, 2.8, 0.35], [1.0, 2.3, 1.6]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = float(tier[0])
		cone.height = float(tier[1])
		cone.radial_segments = 14
		cone.rings = 1
		st.append_from(cone, 0, Transform3D(Basis(), Vector3(0, float(tier[2]), 0)))
	st.generate_normals()
	return st.commit()


static func apply(main: Node3D) -> void:
	var vp := main.get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	var forward := RenderingServer.get_rendering_device() != null
	if forward:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	# Light and air.
	var env: Environment = main._env
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.2
	env.fog_light_color = Color(0.7, 0.77, 0.86)
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.15
	env.fog_density = 0.0008
	if forward:
		env.ssao_enabled = true
		env.ssao_radius = 1.6
		env.ssao_intensity = 1.6
		env.ssil_enabled = true
		env.ssil_radius = 4.0
	var sky: ProceduralSkyMaterial = main._sky_mat
	main._sky_top = Color(0.24, 0.44, 0.78)
	main._sky_horizon = Color(0.66, 0.75, 0.86)
	sky.sky_top_color = main._sky_top
	sky.sky_horizon_color = main._sky_horizon
	sky.ground_horizon_color = Color(0.6, 0.66, 0.7)
	sky.ground_bottom_color = Color(0.22, 0.25, 0.2)
	sky.sky_curve = 0.12
	sky.sun_angle_max = 18.0
	var sun: DirectionalLight3D = main._sun
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 420.0
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.6
	sun.light_color = Color(1.0, 0.95, 0.86)
	# The ground: colour that varies over metres and over tens of metres, dry patches, bare rock on the steep.
	var tv = main._terrain_view
	if tv and tv._mat:
		var sh := Shader.new()
		sh.code = TERRAIN_SHADER
		tv._mat.shader = sh
	# The creek: clearer, with a sheen.
	var wv = main._water_view
	if wv:
		wv._water.albedo_color = Color(0.15, 0.33, 0.45, 0.8)
		wv._water.roughness = 0.08
		wv._water.metallic_specular = 0.8
	# Trees: three tiers, each tree its own shade, darker low and inside.
	var needles := ShaderMaterial.new()
	var nsh := Shader.new()
	nsh.code = NEEDLE_SHADER
	needles.shader = nsh
	var crown := conifer_mesh()
	var trees: Node = main.get_node_or_null("Trees")
	if trees:
		for t in trees.get_children():
			for part in t.get_children():
				if part is MeshInstance3D and (part as MeshInstance3D).material_override == main._needles_mat:
					(part as MeshInstance3D).mesh = crown
					(part as MeshInstance3D).material_override = needles
	var extra := main.get_node_or_null("ExtraCrowns") as MultiMeshInstance3D
	if extra:
		extra.multimesh.mesh = crown
		extra.material_override = needles
