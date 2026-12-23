shader_type spatial;
// The city's cars, drawn many at once. Each was last placed by the simulation at time t0 (INSTANCE_CUSTOM.y)
// going v m/s (x); until it's placed again the car is carried on along its heading (its local -Z),
// no further than the simulation said it could go (z). w picks its paint. Far cars aren't drawn.
render_mode cull_disabled;
uniform float now = 0.0;
uniform float reach = 2600.0;
varying float paint;
varying float glass;

const vec3 PAINTS[10] = vec3[](vec3(0.92, 0.92, 0.92), vec3(0.08, 0.08, 0.09), vec3(0.55, 0.56, 0.58), vec3(0.72, 0.73, 0.75),
	vec3(0.16, 0.25, 0.5), vec3(0.6, 0.08, 0.08), vec3(0.86, 0.85, 0.82), vec3(0.22, 0.22, 0.25), vec3(0.38, 0.43, 0.48), vec3(0.7, 0.55, 0.3));

void vertex() {
	float go = clamp(INSTANCE_CUSTOM.x * (now - INSTANCE_CUSTOM.y), 0.0, INSTANCE_CUSTOM.z);
	VERTEX.z -= go;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	if (distance(at, eye) > reach) {
		VERTEX = vec3(0.0);
	}
	paint = INSTANCE_CUSTOM.w;
	glass = 1.0 - COLOR.r;
}

void fragment() {
	// (Rounded, not cut down: between a triangle's corners a paint of 5 can arrive as 4.9999995, and cut down that is
	// paint 4. In the Forward+ renderer cars came out speckled with the next colour down: red with blue, 22 Dec.)
	vec3 body = PAINTS[int(clamp(round(paint), 0.0, 9.0))];
	ALBEDO = mix(body, vec3(0.12, 0.15, 0.18), glass);
	ROUGHNESS = mix(0.45, 0.15, glass);
	METALLIC = 0.3;
}
