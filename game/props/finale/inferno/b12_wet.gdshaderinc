// What the shaders of the rain share: water on everything, and the one light seen in it.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

float b12_grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float b12_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(b12_grain(i), b12_grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(b12_grain(floor(i + vec2(0, 1) + 0.5)), b12_grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float b12_cloud3(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	float low = floor(p.y);
	float f = fract(p.y);
	return mix(b12_cloud(p.xz + low * 17.3), b12_cloud(p.xz + (low + 1.0) * 17.3), f * f * (3.0 - 2.0 * f));
}

// What a wet surface sees when it looks along a direction: dark air, and the light at the far end.
vec3 b12_air(vec3 at, vec3 dir) {
	float c = max(dot(dir, normalize(finale_key_a.xyz - vec3(0.0, 2.5, 0.0) - at)), 0.0);
	return finale_sky.rgb * mix(0.1, 0.7, dir.y * 0.5 + 0.5) + finale_key_a_color.rgb * (pow(abs(c), 4.0) * 0.035 + pow(abs(c), 22.0) * 0.16)
			+ finale_key_b_color.rgb * pow(max(dot(dir, normalize(finale_key_b.xyz - at)), 0.0), 3.0) * 0.16;
}

// Rings of raindrops on water, as a slope. One cell is one drop at a time.
vec2 b12_rings(vec2 p, float time) {
	vec2 sum = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (1.0 + float(k) * 0.63) + float(k) * 3.7;
		vec2 cell = floor(q);
		float beat = time * 1.15 + b12_grain(cell + float(k) * 19.0) * 7.0;
		vec2 seed = cell + floor(beat) * vec2(3.1, 7.7);
		float life = fract(beat);
		vec2 d = fract(q) - 0.5 - (vec2(b12_grain(seed), b12_grain(seed + 5.5)) - 0.5) * 0.4;
		float far = length(d) + 0.0001;
		float wave = far - life * 0.34;
		sum += d / far * sin(wave * 62.0) * exp(-wave * wave * 900.0) * (1.0 - life) * smoothstep(0.42, 0.25, far);
	}
	return sum;
}

// How far the eye has grown used to the light, from 0 out in the field to 1 in the last hall.
float b12_used(vec3 eye) {
	return smoothstep(finale_key_a.z + 26.0, finale_key_a.z + 13.0, eye.z);
}

// The light caught in the rain of the last hall, behind the hound. It lies on whatever is seen through that rain.
vec3 b12_haze(vec3 eye, vec3 at) {
	vec3 to = at - eye;
	float far = length(to);
	float edge = finale_key_a.z + 17.0; // The hall begins there.
	float through = far * clamp((edge - at.z) / max(max(eye.z, edge) - at.z, 0.01), 0.0, 1.0);
	float c = max(dot(to / far, normalize(finale_key_a.xyz - vec3(0.0, 3.0, 0.0) - eye)), 0.0);
	return finale_key_a_color.rgb * vec3(0.9, 0.95, 0.85) * mix(0.046, 0.013, b12_used(eye)) * (0.25 + 0.75 * pow(abs(c), 5.0)) * (1.0 - exp(-through * mix(0.022, 0.06, clamp((eye.z - edge) / 12.0, 0.0, 1.0))));
}
