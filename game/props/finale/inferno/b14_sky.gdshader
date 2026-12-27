shader_type sky;
#include "res://game/finale/finale_clock.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"
// Night over the marsh: smoke that hangs low, lit from beneath by the city in the north. The lower half is its likeness in the water.

uniform float kindled = 0.0;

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

float smoke(vec2 p) {
	return cloud(p) * 0.5 + cloud(p * 2.1 + 3.7) * 0.27 + cloud(p * 4.3 + 9.1) * 0.15 + cloud(p * 8.9 + 1.3) * 0.08;
}

void sky() {
	float up = abs(EYEDIR.y);
	vec2 flat_ = normalize(EYEDIR.xz + vec2(0.0001));
	float toward = max(-flat_.y, 0.0);
	float red = pow(abs(toward), 9.0) * exp(-up * 6.0) + 0.07 * pow(abs(toward), 2.0) * exp(-up * 2.6);
	vec3 air = vec3(0.0088, 0.0165, 0.0108) * (0.55 + 1.5 * exp(-up * 6.0)) + vec3(0.215, 0.0125, 0.0030) * red * (0.55 + 0.35 * kindled);
	vec2 p = EYEDIR.xz / (up + 0.16) * 0.9;
	vec2 drift = vec2(finale_clock * 0.006, -finale_clock * 0.004);
	float body = smoke(p + drift + smoke(p * 0.7 - drift) * 0.9);
	float edge = smoke(p + drift + vec2(0.0, -0.12) + smoke(p * 0.7 - drift + vec2(0.0, -0.05)) * 0.9);
	float under = clamp((body - edge) * 5.0 + 0.35, 0.0, 1.6); // The side of each roll that is turned to the fire.
	float high = smoothstep(0.02, 0.35, up);
	vec3 rolls = vec3(0.012, 0.0215, 0.0145) * smoothstep(0.35, 0.75, body) + vec3(0.20, 0.013, 0.0035) * under * smoothstep(0.3, 0.7, body) * (pow(abs(toward), 5.0) * exp(-up * 2.6) + 0.018) * (1.0 + kindled * 0.6);
	COLOR = air * mix(1.0, 0.45 + 0.9 * body, high) + rolls * high;
}
