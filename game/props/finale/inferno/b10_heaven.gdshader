shader_type spatial;
// What hangs over Limbo in place of a sky, always as far away as can be. Over the wood it is dark. On the
// river a pale light stands behind the castle, low over the water. Over the lawn it is a high pale cloud with
// light in it, and no sun.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 high : source_color = vec3(0.75, 0.95, 0.8);
uniform vec3 low : source_color = vec3(0.1, 0.16, 0.13);
uniform float bright = 1.0;
uniform vec3 haze : source_color = vec3(0.3);
uniform float hazy = 0.0; // How far the fog hides what is low.
uniform float crossing = 0.0; // On the river, or in sight of it.
uniform vec3 pale : source_color = vec3(0.62, 0.8, 0.64); // The light beyond it.
uniform vec3 dark : source_color = vec3(0.035, 0.05, 0.045);
uniform float dawn = 1.0;

varying vec3 way;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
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

float layer_bend(vec3 w, float t) {
	return cloud(vec2(w.x * 13.0, w.y * 20.0 + t * 3.0)) * 2.5;
}

void vertex() {
	way = normalize(VERTEX);
	vec4 there = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * VERTEX, 1.0);
	POSITION = vec4(there.xy, there.w * 0.00001, there.w); // Behind everything.
}

void fragment() {
	vec3 w = normalize(way);
	vec2 p = w.xz / (abs(w.y) + 0.22) * 2.1;
	float t = TIME * 0.012;
	float thick = cloud(p + t + cloud(p * 1.9 - t) * 1.2) * 0.5 + cloud(p * 2.7 - t * 2.0) * 0.28 + cloud(p * 6.1 + t) * 0.14 + cloud(p * 13.0) * 0.08;
	float up = smoothstep(-0.02, 0.75, w.y);
	vec3 color = mix(low, high, clamp(up * 1.05 * (0.45 + 0.9 * thick), 0.0, 1.0));
	color += high * pow(max(up, 0.0), 3.0) * smoothstep(0.45, 0.75, thick) * 0.7;
	color *= bright;
	// Long clouds lie before the light.
	float toward = max(w.z / max(length(w.xz), 0.001), 0.0);
	float layer = cloud(vec2(w.x * 3.0 + t, w.y * 17.0 + cloud(vec2(w.x * 5.0 - t, w.y * 6.0)) * 2.0)) * 0.5 + cloud(vec2(w.x * 9.0 - t * 2.0, w.y * 41.0 + layer_bend(w, t))) * 0.3 + cloud(vec2(w.x * 27.0 + t, w.y * 90.0)) * 0.2;
	float light = pow(abs(toward), 5.0) * exp(-max(w.y - 0.1, 0.0) * 5.5) * 1.15 + 0.12 * pow(abs(toward), 1.5) * exp(-max(w.y, 0.0) * 2.5);
	light *= mix(0.55, 1.25, smoothstep(0.25, 0.7, layer));
	color = mix(color, mix(dark, pale, clamp(light * dawn, 0.0, 1.3)), crossing);
	ALBEDO = mix(color, haze, hazy * smoothstep(0.22, -0.01, w.y));
}
