shader_type spatial;
// The river, and the stream before the castle: black water that gives back the light of the fog.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 mirrored : source_color = vec3(0.3, 0.4, 0.35); // What the water mirrors: the fog.
uniform float bright = 1.0;
uniform vec4 boat = vec4(0.0, 0.0, 0.0, 0.0); // x, z, how fast, and the strength of its wake.
uniform float hull = 0.0; // 1 while the boat is there: no water stands in it.
uniform vec4 rings[6]; // x, z, seconds since, strength.
uniform float calm = 1.0;
uniform vec3 pale = vec3(0.0); // The light behind the castle, and how much of it comes over the water.
uniform vec3 walls = vec3(0.0); // The castle in it.
uniform float shore = 0.0; // Where the castle stands, as z in the world. 0 for none.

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

float height(vec2 p) {
	float h = cloud(p * 0.35 + vec2(TIME * 0.05, TIME * 0.12)) * 1.6 + cloud(p * 1.1 + vec2(-TIME * 0.12, TIME * 0.2)) * 0.6 + cloud(p * vec2(3.4, 2.6) + vec2(TIME * 0.3, TIME * 0.17)) * 0.18;
	h *= calm;
	for (int i = 0; i < 6; i++) {
		float r = distance(p, rings[i].xy);
		float t = rings[i].z;
		h += rings[i].w * sin((r - t * 0.9) * 11.0) * exp(-abs(r - t * 0.9) * 2.5) * exp(-t * 0.9) * 0.5;
	}
	vec2 q = p - boat.xy;
	float side = abs(q.x) - 0.9 - max(-q.y - 2.0, 0.0) * 0.33 - max(q.y - 2.5, 0.0) * -0.6;
	h += boat.w * exp(-side * side * 7.0) * exp(-max(-q.y, 0.0) * 0.12) * step(q.y, 4.0) * 0.9;
	return h;
}

// What stands over the far shore, seen along a mirrored ray: the walls, each higher than the last, and the light behind.
vec3 across(vec3 from, vec3 back) {
	float side = max(back.z, 0.0) / max(length(back.xz), 0.001);
	vec3 seen = pale * pow(abs(side), 5.0) * exp(-max(back.y - 0.07, 0.0) * 4.2);
	if (back.z < 0.02) {
		return seen;
	}
	for (int i = 0; i < 3; i++) {
		float t = (shore + float(i) * 11.0 - from.z) / back.z;
		vec2 hit = from.xy + back.xy * t - vec2(0.0, from.y);
		float top = 8.0 + float(i) * 3.6 + 2.4 * step(abs(abs(hit.x) - 4.6), 1.7);
		if (t > 0.0 && abs(hit.x) < 34.0 && hit.y < top) {
			float gate = step(length(vec2(hit.x, max(hit.y - 5.0, 0.0))), 1.5);
			return walls * (0.6 + 0.2 * float(i)) * mix(1.0, 1.7, smoothstep(top - 1.2, top, hit.y)) * mix(1.0, 1.9, gate);
		}
	}
	return seen;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 inside = at.xz - boat.xy;
	if (hull > 0.5 && abs(inside.x) < 0.8 * sqrt(max(1.0 - pow(abs(inside.y / 3.6), 2.6), 0.0))) {
		discard;
	}
	float far = distance(CAMERA_POSITION_WORLD, at);
	float e = 0.05 + far * 0.004;
	float h = height(at.xz);
	vec3 normal = normalize(vec3(h - height(at.xz + vec2(e, 0.0)), e * (7.0 + far * 0.25), h - height(at.xz + vec2(0.0, e))));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
	vec3 back = reflect(-view, normal);
	float sky = 0.35 + 0.65 * smoothstep(-0.05, 0.5, 1.0 - back.y);
	vec3 color = mirrored * bright * sky * (0.03 + 0.97 * edge);
	if (shore != 0.0) {
		color += across(at, back) * (0.04 + 0.96 * edge);
	}
	for (int i = 0; i < 2; i++) {
		vec4 key = i == 0 ? finale_key_a : finale_key_b;
		vec3 lit = i == 0 ? finale_key_a_color.rgb : finale_key_b_color.rgb;
		vec3 way = key.xyz - at;
		float fades = clamp(1.0 - length(way) / max(key.w * 1.5, 0.01), 0.0, 1.0);
		color += lit * pow(max(dot(normalize(way), back), 0.0), 140.0) * fades * 0.16;
	}
	ALBEDO = vec3(0.004, 0.006, 0.006);
	EMISSION = color;
	ROUGHNESS = 0.08;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
}
