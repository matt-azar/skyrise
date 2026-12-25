shader_type spatial;
// Petals on the wind, always round the eye, and thicker over the car: "a cloud of flowers".
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 middle; // Of the cloud, in the world. The last petals belong to it.
uniform float cloud = 1.0;
uniform vec3 cloud_size = vec3(6.0, 4.6, 6.0);
uniform float blossom = 0.0; // 1 for those of the tree, which are all in the cloud and have its colors.
uniform float lie = 0.0; // Over 0 they have fallen: each lies where its instance is, once this has passed it.

varying vec3 tint;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME;
	bool belongs = own.a > 0.55 || blossom > 0.5;
	vec3 size = belongs ? cloud_size : vec3(26.0, 6.0, 26.0);
	vec3 drift = belongs ? vec3(-0.35, -0.45, 0.10) : vec3(-0.75, -0.16, 0.12);
	vec3 from = belongs ? middle : CAMERA_POSITION_WORLD;
	vec3 p = own.rgb * size + drift * t + vec3(sin(t * 0.9 + own.a * 60.0), 0.4 * sin(t * 1.3 + own.a * 90.0), cos(t * 0.8 + own.a * 40.0)) * 0.35;
	p = mod(p - from + size * 0.5, size) - size * 0.5;
	float edge = max(max(abs(p.x) / size.x, abs(p.z) / size.z), abs(p.y) / size.y) * 2.0;
	float a = t * (1.0 + own.a) + own.a * 50.0;
	mat3 spin = mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a * 0.7), sin(a * 0.7)), vec3(0.0, -sin(a * 0.7), cos(a * 0.7)));
	vec3 there = from + p + spin * VERTEX * (belongs ? 1.3 * cloud : 1.0) * smoothstep(1.0, 0.8, edge) * smoothstep(0.3, 1.0, length(p));
	vec3 n = spin * vec3(0.0, 0.0, 1.0);
	float pick = fract(own.a * 17.0);
	tint = pick < 0.4 ? vec3(0.85, 0.42, 0.50) : (pick < 0.75 ? vec3(0.90, 0.85, 0.80) : vec3(0.42, 0.20, 0.55));
	tint *= finale_sky.rgb * 1.2 + finale_key_b_color.rgb * (0.12 + 0.35 * abs(dot(n, finale_key_b.xyz)));
	if (blossom > 0.5) {
		tint = mix(vec3(0.44, 0.20, 0.62), vec3(0.86, 0.36, 0.62), pick);
		tint *= finale_sky.rgb * 1.2 + finale_key_b_color.rgb * (0.15 + 0.35 * abs(dot(n, finale_key_b.xyz)));
	}
	if (lie > 0.0) {
		there = (MODEL_MATRIX * vec4(VERTEX * smoothstep(own.r, own.r + 0.05, lie), 1.0)).xyz;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(there, 1.0);
}

void fragment() {
	if (length((UV - 0.5) * vec2(1.0, 1.35)) > 0.46) {
		discard;
	}
	ALBEDO = tint;
}
