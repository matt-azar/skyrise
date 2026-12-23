shader_type spatial;
// The gulper eel: a mouth that can become a balloon, and a long tail with a
// light at the end. UV is around and along, UV2.x the part: 0 mouth, 1 tail.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "soft_deep_skin.gdshaderinc"

uniform float open = 0.0;
uniform float wave = 0.0;
uniform float turning = 0.0; // Bends the tail as it turns.
uniform vec3 tail_color : source_color = vec3(1.0, 0.25, 0.45);
uniform float tail_power = 1.0;

varying vec3 world;
varying vec3 normal_out;
varying vec2 around;
varying float part;

vec3 mouth(vec2 at) {
	float a = at.x * TAU;
	float v = at.y;
	// Shut: a long flat snout.
	float width = 0.036 * mix(0.35, 1.0, smoothstep(0.0, 0.55, v)) * (1.0 - 0.25 * smoothstep(0.6, 1.0, v));
	vec3 shut = vec3(width * sin(a), 0.026 * cos(a) * mix(0.3, 1.0, smoothstep(0.0, 0.7, v)), mix(0.2, -0.05, v));
	// Open: a bag, flat above, with a wide round way in.
	float turn = mix(0.98, PI, pow(v, 0.85));
	float big = 0.185;
	vec3 wide = vec3(sin(turn) * sin(a) * 1.02, sin(turn) * cos(a), cos(turn) * 1.12) * big;
	wide.y = wide.y > 0.0 ? wide.y * 0.42 : wide.y * 1.25;
	// The lower jaw reaches out in front.
	wide.z += 0.05 * (1.0 - v) * -cos(a);
	wide += vec3(0.0, -0.028, 0.105);
	float folds = sin(a * 14.0) * 0.004 * smoothstep(0.1, 0.5, v) * (1.0 - v);
	wide *= 1.0 + folds * 6.0;
	wide = mix(wide, shut, smoothstep(0.8, 1.0, v));
	float amount = clamp(open * 1.35 - v * 0.35, 0.0, 1.15);
	return mix(shut, wide, amount);
}

vec3 tail(vec2 at) {
	float a = at.x * TAU;
	float s = at.y;
	float thick = mix(0.027, 0.0025, pow(s, 0.65));
	float amount = s * s * 0.09 + s * 0.015;
	vec3 middle = vec3(sin(wave - s * 7.5) * amount + turning * s * s * 0.3, sin(wave * 0.6 - s * 5.0) * amount * 0.35, -0.035 - s * 0.78);
	float blade = 1.0 + 0.9 * smoothstep(0.05, 0.3, s) * (1.0 - s); // A low fin above and below.
	return middle + vec3(sin(a) * thick, cos(a) * thick * blade, 0.0);
}

void vertex() {
	around = UV;
	part = UV2.x;
	vec3 at;
	vec3 u;
	vec3 v;
	const float NEAR = 0.01;
	if (part < 0.5) {
		at = mouth(UV);
		u = mouth(UV + vec2(NEAR, 0.0)) - mouth(UV - vec2(NEAR, 0.0));
		v = mouth(vec2(UV.x, min(UV.y + NEAR, 1.0))) - mouth(vec2(UV.x, max(UV.y - NEAR, 0.0)));
	} else {
		at = tail(UV);
		u = tail(UV + vec2(NEAR, 0.0)) - tail(UV - vec2(NEAR, 0.0));
		v = tail(vec2(UV.x, min(UV.y + NEAR, 1.0))) - tail(vec2(UV.x, max(UV.y - NEAR, 0.0)));
	}
	VERTEX = at;
	NORMAL = normalize(cross(u, v) + vec3(0.0, 0.0000001, 0.0));
	world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - world);
	bool behind = dot(normal, to_camera) < 0.0;
	if (behind) {
		normal = -normal;
	}
	vec3 shine = deep_shine(normal, world, CAMERA_POSITION_WORLD);
	vec3 color = skin_color * (0.7 + 0.6 * cloud(vec3(around * vec2(30.0, 60.0), part)));
	if (part < 0.5) {
		// Stretched thin, the skin lets its own light through between the folds.
		float folds = 0.5 + 0.5 * sin(around.x * TAU * 14.0);
		float veins = smoothstep(0.1, 0.0, abs(cloud(vec3(around.x * 26.0, around.y * 9.0, 2.0)) - 0.5));
		float stretch = clamp(open, 0.0, 1.0) * smoothstep(1.0, 0.6, around.y);
		shine += mix(vec3(0.11, 0.035, 0.12), vec3(0.03, 0.07, 0.16), around.y) * stretch * (0.45 + 0.5 * folds + 0.5 * veins) * (behind ? 0.7 : 1.0);
		shine += vec3(0.25, 0.42, 0.55) * smoothstep(0.035, 0.0, around.y) * (0.12 + 0.6 * stretch) * seen;
	} else {
		float line = smoothstep(0.05, 0.02, abs(abs(around.x - 0.5) - 0.25));
		float dots = step(0.5, sin(around.y * 170.0)) * line * (1.0 - around.y);
		shine += vec3(0.25, 0.6, 0.8) * dots * 0.32 * seen;
		float tip = smoothstep(0.93, 0.99, around.y);
		shine += tail_color * (tip * 2.4 + 0.22 * smoothstep(0.7, 1.0, around.y)) * tail_power;
	}
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD, shine);
}
