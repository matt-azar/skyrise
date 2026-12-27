shader_type spatial;
// One of the fires. Its likeness in the water has to be solid for the water to show it, so it has holes instead of a thin edge.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float strength = 1.0;
uniform float seed = 0.0;
uniform float thin = 1.0; // How much of its light the air lets through.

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

void vertex() { // It turns to the camera about the upright, and keeps being upside down if it was.
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - middle) + vec3(1e-12));
	float wide = length(MODEL_MATRIX[0].xyz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(middle + side * VERTEX.x * wide + MODEL_MATRIX[1].xyz * VERTEX.y, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y); // y from the foot up.
	float t = TIME * 1.5 + seed;
	float wind = (cloud(vec2(p.y * 2.2 - t, seed)) - 0.5) * 0.5 * p.y + (cloud(vec2(p.y * 5.0 - t * 1.8, seed + 4.0)) - 0.5) * 0.25 * p.y;
	float x = p.x + wind;
	float width = 0.34 * pow(max(1.0 - p.y / max(strength, 0.05), 0.0), 0.75) * smoothstep(-0.12, 0.16, p.y);
	float lick = cloud(vec2(x * 7.0 + seed, p.y * 3.6 - t * 2.0)) * 0.65 + cloud(vec2(x * 15.0, p.y * 8.0 - t * 3.1)) * 0.35;
	float body = 1.0 - abs(x) / max(width, 0.001) + (lick - 0.55) * 1.7 * (0.35 + p.y);
	if (body < 0.0 || strength < 0.03) {
		discard;
	}
	float heat = clamp(body * 0.75 + (0.45 - p.y) * 0.5, 0.0, 1.0);
	vec3 color = mix(vec3(0.80, 0.018, 0.002), vec3(2.5, 0.20, 0.014), smoothstep(0.05, 0.6, heat));
	ALBEDO = mix(color, vec3(3.2, 0.72, 0.09), smoothstep(0.6, 1.0, heat)) * (0.6 + 0.4 * smoothstep(0.0, 0.2, body)) * thin;
}
