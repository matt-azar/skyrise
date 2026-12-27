shader_type spatial;
// The brook that has gnawed its way down: thin, quick and clear, with the light of the opening in it.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec4 rings[4]; // x, z, seconds since, strength.
uniform float wake = 0.0; // How much of the clear light has come.

varying vec3 at;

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

float height(vec2 uv, vec2 p) {
	// UV runs along the brook in meters.
	float h = cloud(vec2(uv.x * 5.0, uv.y * 1.6 - TIME * 1.9)) * 0.5 + cloud(vec2(uv.x * 11.0 + 3.0, uv.y * 4.0 - TIME * 3.4)) * 0.28 + cloud(p * 3.0 + TIME * 0.4) * 0.3;
	for (int i = 0; i < 4; i++) {
		float r = distance(p, rings[i].xy) - rings[i].z * 0.8;
		h += rings[i].w * sin(r * 16.0) * exp(-abs(r) * 4.0) * exp(-rings[i].z * 1.1);
	}
	return h;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float e = 0.03;
	float h = height(UV, at.xz);
	vec3 normal = normalize(vec3(h - height(UV + vec2(e, 0.0), at.xz + vec2(e, 0.0)), 0.16, h - height(UV + vec2(0.0, e), at.xz + vec2(0.0, e))));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float mirror = 0.03 + 0.97 * pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
	vec3 way = normalize(finale_key_a.xyz - at);
	float glint = pow(max(dot(normal, normalize(view + way)), 0.0), 130.0) * 2.4 + pow(max(dot(normal, normalize(view + way)), 0.0), 18.0) * 0.12;
	float foam = smoothstep(0.62, 0.8, h) * 0.4;
	vec3 color = finale_key_a_color.rgb * (glint + foam * 0.05) + finale_sky.rgb * vec3(1.0, 0.8, 0.62) * (mirror * 1.1 + foam * 0.7) + vec3(0.02, 0.05, 0.06) * 0.4;
	float alpha = clamp(0.35 + mirror * 0.5 + foam + glint, 0.0, 1.0);
	ALBEDO = color / alpha;
	ALPHA = alpha * COLOR.a;
}
