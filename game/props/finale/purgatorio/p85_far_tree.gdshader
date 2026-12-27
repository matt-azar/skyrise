shader_type spatial;
// Pines and cypresses on the terraces of the mountain, seen from afar. INSTANCE_CUSTOM: which, 1, tone.
render_mode unshaded, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 low : source_color = vec3(0.9, 0.7, 0.5);
uniform vec3 band : source_color = vec3(1.0, 0.6, 0.3);
uniform float band_bright = 0.5;

varying vec3 at;
varying vec3 facing;
varying flat float tone;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tone = INSTANCE_CUSTOM.z;
}

float grain(vec3 p) {
	p = fract(floor(p) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 view = -to / far;
	vec3 n = normalize(facing);
	vec3 fine = at * vec3(6.5, 3.2, 6.5) + 400.0; // Sprays stand upright.
	float leaf = clamp((cloud(fine) * 0.6 + cloud(fine * 2.3) * 0.4 - 0.5) * 1.9 + 0.5, 0.0, 1.0);
	if (abs(dot(n, view)) < 0.42 && leaf < 0.52) {
		discard; // A ragged edge.
	}
	n = normalize(n + (vec3(cloud(fine + 7.0), leaf, cloud(fine + 19.0)) - 0.5) * 0.9);
	vec3 color = COLOR.g < 0.5 ? vec3(0.20, 0.14, 0.09) : mix(vec3(0.060, 0.078, 0.028), vec3(0.125, 0.130, 0.040), tone) * (0.7 + 0.6 * leaf);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * COLOR.r;
	light += finale_key_a_color.rgb * clamp((dot(n, sun_way) + 0.15) / 1.15, 0.0, 1.0) * smoothstep(0.35, 0.8, COLOR.r);
	vec3 lit = color * light;
	float toward = dot(normalize(to.xz + vec2(1e-12)), normalize(sun_way.xz + vec2(1e-12))) * 0.5 + 0.5;
	vec3 air = low + band * band_bright * (0.12 + 0.88 * toward * toward * toward);
	ALBEDO = mix(lit, air * 0.86, 0.72 * (1.0 - exp(-max(far - 22.0, 0.0) / 170.0)));
}
