shader_type sky;
#include "res://game/finale/finale_clock.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"
// What hangs over Malebolge: smoke the color of lead, with a pale light behind it.

uniform vec3 low : source_color = vec3(0.10, 0.105, 0.12);
uniform vec3 high : source_color = vec3(0.55, 0.58, 0.62);
uniform vec3 toward = vec3(-0.40, 0.42, -0.60);

// Worked out in whole numbers, so that neighboring cells agree on every card.
float grain(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) >> 8u) / 16777216.0;
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void sky() {
	vec3 w = EYEDIR;
	vec2 p = w.xz / (abs(w.y) + 0.28) * 1.7;
	float t = finale_clock * 0.01;
	float thick = cloud(p + t + cloud(p * 1.7 - t) * 1.4) * 0.5 + cloud(p * 2.9 - t * 2.0) * 0.28 + cloud(p * 6.3 + t) * 0.15 + cloud(p * 13.0) * 0.07;
	float near = max(dot(w, normalize(toward)), 0.0);
	float up = smoothstep(0.05, 0.6, w.y);
	vec3 color = mix(low, high * 0.35, up * thick * 0.8);
	color += high * pow(abs(near), 4.0) * smoothstep(0.28, 0.72, thick) * 2.2 * up;
	color += high * pow(abs(near), 30.0) * 1.4 * up;
	COLOR = color;
}
