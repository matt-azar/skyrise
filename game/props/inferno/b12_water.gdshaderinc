// Water in B12: soft noise, the rings of drops in it and the candles it mirrors.
#include "res://game/finale/finale_grain.gdshaderinc"

float wet_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wet_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wet_hash(floor(i + 0.5)), wet_hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(wet_hash(floor(i + vec2(0.0, 1.0) + 0.5)), wet_hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

// The slope of the water where drops fall into it.
vec2 wet_rings(vec2 p, float time) {
	vec2 slope = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 2.1 : 3.3) + float(layer) * 7.3;
		vec2 cell = floor(q);
		float beat = time * (layer == 0 ? 0.8 : 1.05) + wet_hash(cell) * 7.0;
		vec2 at = vec2(wet_hash(cell + floor(beat) * 3.1 + 0.5), wet_hash(cell + floor(beat) * 5.7 + 9.5)) * 0.5 + 0.25;
		vec2 away = fract(q) - at;
		float far = max(length(away), 0.001);
		float age = fract(beat);
		float ring = sin((far - age * 0.5) * 62.0) * exp(-pow((far - age * 0.42) * 13.0, 2.0)) * (1.0 - age) * (1.0 - age);
		slope += away / far * ring * smoothstep(0.5, 0.3, max(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)));
	}
	return slope;
}
