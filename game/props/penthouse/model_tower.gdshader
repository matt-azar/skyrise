shader_type spatial;
// The 1:100 tower. Windows are drawn, not built, and only one level is lit.
// Vertex height gives the level, so the drawing always matches the building.

uniform float lit_level = 80.0;
uniform float whole = 0.0; // 0 lights one window, 1 the whole level.
uniform float storey = 0.04;
uniform float lobby = 0.08;

varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = VERTEX;
	out_way = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float band(float x, float a, float b, float w) {
	return clamp((min(x + w, b) - max(x - w, a)) / (2.0 * w), 0.0, 1.0);
}

void fragment() {
	vec3 stone = vec3(0.56, 0.49, 0.37);
	ALBEDO = stone;
	ROUGHNESS = 0.6;
	if (abs(out_way.y) < 0.5) {
		bool front = abs(out_way.z) > 0.5;
		float along = front ? at.x : at.z;
		float level = at.y < lobby ? 1.0 : floor((at.y - lobby) / storey) + 2.0;
		float up = at.y < lobby ? at.y / lobby : fract((at.y - lobby) / storey);
		float bay = 0.02;
		float cell = floor(along / bay);
		float across = fract(along / bay);
		vec2 w = max(vec2(fwidth(along / bay), fwidth(at.y / storey)) * 0.5, vec2(0.001));
		float sheer = 1.0 - smoothstep(0.25, 0.6, max(w.x, w.y));
		float pane = band(across, 0.2, 0.8, w.x) * band(up, 0.22, 0.86, w.y);
		// Every fourth pier runs unbroken from the street to the crown, in brass.
		float rib = band(fract(along / (bay * 4.0)), 0.0, 0.05, w.x * 0.25);
		pane *= 1.0 - rib;
		vec3 glass = vec3(0.025, 0.035, 0.045) * (0.7 + 0.8 * hash(vec2(cell, level)));
		float shade = 0.86 + 0.14 * step(0.86, up) * sheer;
		ALBEDO = mix(stone * shade, glass, pane);
		ALBEDO = mix(ALBEDO, vec3(0.66, 0.47, 0.22), rib * 0.8);
		METALLIC = rib * 0.8;
		ROUGHNESS = mix(0.6, 0.15, pane);
		float here = 1.0 - step(0.5, abs(level - lit_level));
		float only = front && at.z > 0.0 && abs(cell - 3.0) < 0.5 ? 1.0 : 0.0;
		EMISSION = vec3(1.0, 0.66, 0.3) * pane * here * mix(only, 1.0, whole) * (2.2 + 2.0 * (1.0 - whole)) * (0.75 + 0.5 * hash(vec2(cell, 3.0)));
	}
}
