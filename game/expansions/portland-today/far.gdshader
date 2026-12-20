shader_type spatial;
// The land beyond the region, drawn behind it (portland.gd): lit by the scene's sun, sunk by the Earth's curve as seen
// from the camera (with the air's usual bending, an Earth 7,330 km round), and hazed with distance toward the sky.
render_mode unshaded, cull_disabled, skip_vertex_transform;

uniform vec3 sun_dir = vec3(0.3, 0.8, 0.2);
uniform vec3 sun_col = vec3(1.0);
uniform vec3 ambient = vec3(0.45, 0.48, 0.52);
uniform vec3 haze_col = vec3(0.72, 0.78, 0.86);
uniform float haze_per_km = 0.0055;

varying vec3 col;
varying float haze;
varying vec3 nrm;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(w.xz - CAMERA_POSITION_WORLD.xz);
	w.y -= d * d / (2.0 * 7.33e6);
	haze = 1.0 - exp(-d * 0.001 * haze_per_km);
	col = COLOR.rgb;
	nrm = NORMAL;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float lit = max(dot(normalize(nrm), normalize(sun_dir)), 0.0);
	vec3 c = col * (ambient + sun_col * lit);
	ALBEDO = mix(c, haze_col, clamp(haze, 0.0, 1.0));
}
