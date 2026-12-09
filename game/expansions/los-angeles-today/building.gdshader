shader_type spatial;
// The city's buildings: their own colour, with windows, shopfronts and glass drawn on the walls by
// what kind of building each is (UV2.x: 0 blank, 1 a house, 2 shopfronts and windows above, 3 an
// office or tower's glass, 4 flats or a hotel). UV is (metres along the wall, metres above its foot).
// Roofs have UV2.x = 0. At night some windows are lit.
render_mode cull_disabled;
uniform float night = 0.0;
varying vec2 wall;
varying float kind;

// Kept to small numbers: a GPU's sin() loses its digits on big ones, and the windows would speckle.
float hash(vec2 p) { p = mod(p, vec2(61.0, 53.0)); return fract(sin(dot(p, vec2(12.9898, 78.233))) * 437.5453); }

void vertex() {
	wall = UV;
	kind = UV2.x;
}

void fragment() {
	vec3 base = COLOR.rgb;
	ALBEDO = base;
	ROUGHNESS = 0.88;
	if (kind > 0.5) {
		float x = wall.x;
		float y = wall.y;
		float storey = kind > 2.5 && kind < 3.5 ? 3.8 : (kind > 3.5 ? 3.1 : 3.0);
		float bay = kind > 2.5 && kind < 3.5 ? 1.5 : (kind > 3.5 ? 3.2 : 4.0);
		float fy = fract(y / storey);
		float fx = fract(x / bay);
		bool win = false;
		bool shop = false;
		if (kind < 1.5) {
			win = y > 0.9 && y < 7.5 && fy > 0.32 && fy < 0.78 && fract(x / 4.5) > 0.3 && fract(x / 4.5) < 0.68;
		} else if (kind < 2.5) {
			shop = y > 0.25 && y < 3.4 && fract(x / 6.0) > 0.05;
			win = !shop && y > 4.2 && fy > 0.3 && fy < 0.8 && fx > 0.25 && fx < 0.75;
		} else if (kind < 3.5) {
			win = y > 0.4 && fy > 0.1 && fy < 0.93 && fx > 0.07;
		} else {
			win = y > 0.9 && fy > 0.3 && fy < 0.78 && fx > 0.28 && fx < 0.72;
		}
		if (win || shop) {
			vec3 glass = kind > 2.5 && kind < 3.5 ? mix(base * 0.55, vec3(0.32, 0.42, 0.5), 0.5) : vec3(0.14, 0.17, 0.2);
			if (shop) glass = vec3(0.22, 0.26, 0.28);
			ALBEDO = glass;
			ROUGHNESS = 0.25;
			METALLIC = 0.2;
			float h = hash(vec2(floor(x / bay), floor(y / storey)) + floor(COLOR.rg * 7.0));
			float lit = shop ? 1.0 : step(0.7, h);
			EMISSION = night * lit * (shop ? vec3(1.0, 0.92, 0.75) : vec3(1.0, 0.84, 0.55)) * 0.55;
		} else if (kind > 0.5 && kind < 2.5 && abs(fy - 0.0) < 0.03 && y > 3.0) {
			ALBEDO = base * 0.85;
		}
	}
}
