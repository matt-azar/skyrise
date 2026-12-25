shader_type spatial;
// Pines and cypresses on the terraces of the mountain, seen from afar. INSTANCE_CUSTOM: which, 1, tone.
render_mode unshaded, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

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

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 view = -to / far;
	vec3 n = normalize(facing);
	float leaf = grain(at * 2.6);
	if (abs(dot(n, view)) < 0.34 && leaf < 0.55) {
		discard; // A ragged edge.
	}
	n = normalize(n + (vec3(grain(at * 2.6 + 7.0), leaf, grain(at * 2.6 + 19.0)) - 0.5) * 0.9);
	vec3 color = COLOR.g < 0.5 ? vec3(0.20, 0.14, 0.09) : mix(vec3(0.060, 0.078, 0.028), vec3(0.125, 0.130, 0.040), tone) * (0.7 + 0.6 * leaf);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * COLOR.r;
	light += finale_key_a_color.rgb * clamp((dot(n, sun_way) + 0.15) / 1.15, 0.0, 1.0) * smoothstep(0.35, 0.8, COLOR.r);
	vec3 lit = color * light;
	float toward = dot(normalize(to.xz), normalize(sun_way.xz)) * 0.5 + 0.5;
	vec3 air = low + band * band_bright * (0.12 + 0.88 * toward * toward * toward);
	ALBEDO = mix(lit, air * 0.86, 0.72 * (1.0 - exp(-max(far - 22.0, 0.0) / 170.0)));
}
