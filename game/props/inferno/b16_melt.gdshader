shader_type spatial;
// Slag that runs in the channel: plates of black crust that drift, and fire between them. UV: meters across and downstream.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float speed = 0.16;

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

vec2 chance(vec2 cell) {
	return textureLod(finale_grain, (cell + 0.5) / GRAIN_DOTS, 0.0).rg;
}

// How far it is to the seam between two plates.
float seams(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 best = vec2(0.0);
	float near = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 to = vec2(float(x), float(y)) + 0.15 + 0.7 * chance(cell + vec2(float(x), float(y))) - f;
			float d = dot(to, to);
			if (d < near) {
				near = d;
				best = to;
			}
		}
	}
	float edge = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 to = vec2(float(x), float(y)) + 0.15 + 0.7 * chance(cell + vec2(float(x), float(y))) - f;
			if (dot(to - best, to - best) > 0.0001) {
				edge = min(edge, dot(0.5 * (to + best), normalize(to - best)));
			}
		}
	}
	return edge;
}

void fragment() {
	float side = abs(UV.x - 0.5) * 2.0; // 1 at the lips, where it is colder.
	vec2 p = vec2(UV.x, UV.y - TIME * speed);
	float fine = soft(p * 11.0);
	vec2 bent = p + (vec2(soft(p * 3.1), soft(p * 3.1 + 40.0)) - 0.5) * 0.36;
	float seam = seams(bent * vec2(2.7, 1.9));
	float small = seams(bent * vec2(7.0, 5.6) + 31.0);
	float open = soft(p * vec2(1.3, 0.55) + 71.0) * (1.0 - side * 0.45); // Where the plates have drifted apart.
	float wide = mix(0.035, 0.30, smoothstep(0.34, 0.75, open));
	float heat = smoothstep(wide, wide * 0.12, seam) + 0.22 * smoothstep(0.07, 0.0, small) * smoothstep(0.3, 0.6, open);
	heat *= (0.8 + 0.4 * fine) * (0.88 + 0.12 * sin(TIME * 1.1 + UV.y * 1.3)) * (1.0 - 0.4 * side);
	vec3 crust = vec3(0.016, 0.008, 0.007) * (0.5 + 1.3 * fine) + vec3(0.30, 0.016, 0.002) * smoothstep(wide + 0.22, wide, seam);
	vec3 color = mix(crust, vec3(1.0, 0.070, 0.006), smoothstep(0.05, 0.45, heat));
	color = mix(color, vec3(1.7, 0.36, 0.035), smoothstep(0.45, 0.85, heat));
	color = mix(color, vec3(2.4, 1.0, 0.22), smoothstep(0.9, 1.15, heat));
	ALBEDO = color;
}
