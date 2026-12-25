shader_type spatial;
// A thin clear stream. Past the brink, where UV.y is above 1, it goes up and comes apart in beads.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

varying vec3 at;
varying vec3 facing;

float chance(vec2 q) {
	return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.55);
}

float cloud(vec2 q) {
	if (grain_is_read()) {
		return grain_read(q);
	}
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float meters = UV2.x;
	vec2 q = vec2(UV.x * 4.0, meters * 1.9 - TIME * 0.95);
	float wave = cloud(q) * 0.6 + cloud(q * vec2(2.0, 2.3) + 5.0) * 0.4;
	float next = cloud(q + vec2(0.12, 0.0)) * 0.6 + cloud((q + vec2(0.12, 0.0)) * vec2(2.0, 2.3) + 5.0) * 0.4;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	n = normalize(n * sign(dot(n, view)) + vec3((next - wave) * 1.7, 0.0, (wave - 0.5) * 0.7));
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 seen = reflect(-view, n);
	vec3 sky = mix(vec3(0.1, 0.16, 0.38), vec3(0.95, 0.98, 1.05), smoothstep(0.2, 0.95, seen.y));
	float glint = pow(max(dot(n, normalize(view + normalize(finale_key_a.xyz - at))), 0.0), 70.0) * 2.0;
	float foam = smoothstep(0.56, 0.92, wave);
	ALBEDO = mix(vec3(0.16, 0.27, 0.36), sky, 0.25 + edge * 0.75) + vec3(glint) + vec3(0.6, 0.66, 0.7) * foam * 0.5;
	float bank = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float free = clamp(UV.y - 1.0, 0.0, 1.0);
	float torn = smoothstep(free * 1.15 - 0.16, free * 1.15 + 0.12, wave * 1.25) * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x) * smoothstep(1.0, 0.75, free);
	float whole = mix(bank, torn, smoothstep(0.0, 0.12, free));
	ALPHA = clamp(whole * mix(0.5, 0.95, edge + foam * 0.4 + free), 0.0, 1.0);
}
