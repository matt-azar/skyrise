shader_type spatial;
// Sprays of olive leaves, drawn on flat pieces: green above, silver below, and the sun comes through them.
// The points' colors: how open, how much sun, a number for each spray, and how far it moves.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform vec3 green : source_color = vec3(0.36, 0.40, 0.20);
uniform vec3 silver : source_color = vec3(0.56, 0.60, 0.46);

varying vec3 at;
varying vec3 facing;

uniform float bark = 0.0; // 1 for the wood.

const float PAIRS = 11.0;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 at_rest = at;
	float gust = sin(TIME * 0.9 + at.x * 0.35 + at.z * 0.22) + 0.5 * sin(TIME * 2.1 + at.x * 1.1 - at.z * 0.7);
	float shiver = sin(TIME * 6.0 + COLOR.b * 40.0) * 0.012 * (0.7 + 0.3 * gust);
	at += (vec3(-0.035, -0.008, 0.012) * gust + vec3(shiver, shiver * 0.8, -shiver)) * COLOR.a * (1.0 - bark);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (finale_detail < 0.25) { // The same, without the work of turning the whole matrix round for each point.
		at_rest = at - at_rest;
		VERTEX += vec3(dot(MODEL_MATRIX[0].xyz, at_rest) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, at_rest) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, at_rest) / dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	} else {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	// Leaves in pairs along a stalk, and one at its end.
	float t = UV.x;
	float s = (UV.y - 0.5) * 2.0;
	float side = s < 0.0 ? 0.5 : 0.0;
	float best = 0.0;
	float vein = 1.0;
	float own = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = floor(t * PAIRS - side - abs(s) * 2.9) + float(i);
		vec2 root = vec2((k + side) / PAIRS, 0.0);
		vec2 q = vec2(t - root.x, abs(s) * 0.62) ;
		vec2 way = normalize(vec2(0.62, 0.78));
		float along = dot(q, way) / 0.58;
		float across = abs(dot(q, vec2(-way.y, way.x))) / 0.040;
		float inside = (k < 0.0 || k > PAIRS - 2.0) ? 0.0 : 1.0 - across - pow(abs(along * 2.0 - 1.0), 2.4);
		if (inside > best) {
			best = inside;
			vein = smoothstep(0.0, 0.16, across);
			own = fract(k * 0.37 + side + COLOR.b * 7.0);
		}
	}
	float last = 1.0 - abs(s) * 0.62 / 0.045 - pow(abs((t - 0.80) / 0.20 * 2.0 - 1.0), 2.4);
	best = max(best, last);
	float stalk = step(abs(s), 0.045) * step(t, 0.85);
	if (bark < 0.5 && best < 0.04 && stalk < 0.5) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 sun = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	vec3 top = green * mix(0.75, 1.3, own) * mix(1.25, 1.0, vein);
	vec3 color = mix(top, silver * mix(0.8, 1.1, own), FRONT_FACING ? step(0.7, own) * 0.35 : 0.62);
	color = mix(color, vec3(0.20, 0.17, 0.12), step(best, 0.04));
	float sees = COLOR.g;
	if (bark > 0.5) {
		vec3 grain_ = vec3(UV.x * 5.0, UV.y * 0.16, 0.2);
		vec3 a = textureLod(smoke_noise, grain_, 0.0).rgb;
		vec3 b = textureLod(smoke_noise, grain_ * vec3(3.0, 2.2, 1.0) + 0.3, 0.0).rgb;
		float ridge = a.r * 0.6 + b.r * 0.4;
		float before = textureLod(smoke_noise, grain_ + vec3(0.03, 0.0, 0.0), 0.0).r * 0.6 + textureLod(smoke_noise, grain_ * vec3(3.0, 2.2, 1.0) + vec3(0.35, 0.3, 0.3), 0.0).r * 0.4;
		vec3 round_ = normalize(cross(n, vec3(0.0, 1.0, 0.0)) + vec3(0.0001));
		n = normalize(n + round_ * (before - ridge) * 3.2);
		color = mix(vec3(0.050, 0.040, 0.030), vec3(0.33, 0.28, 0.21), smoothstep(0.30, 0.68, ridge)) * mix(vec3(1.0), vec3(0.80, 0.95, 0.72), smoothstep(0.5, 0.7, b.g) * 0.7);
		sees = 0.72;
	}
	vec3 light = finale_light(at, n, COLOR.r, vec2(sees, 0.3), bark > 0.5 ? 0.1 : 0.45);
	light += (1.0 - bark) * finale_key_a_color.rgb * COLOR.g * (0.45 * pow(max(dot(-view, sun), 0.0), 2.0) + 0.10);
	float glint = pow(max(dot(normalize(n + (own - 0.5) * 0.8), normalize(view + sun)), 0.0), 22.0) * COLOR.g * 0.16 * (1.0 - bark);
	vec3 made = (color * light + finale_key_a_color.rgb * glint) * smoke_shade(at);
	ALBEDO = color;
	float clear_ = 1.0;
	if (smoke_thick > 0.001) {
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
		made = made * smoke.a + smoke.rgb;
		ALBEDO *= smoke.a;
		clear_ = smoke.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2 * clear_;
	EMISSION = made;
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), clear_);
}
