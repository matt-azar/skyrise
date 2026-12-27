// Strands of hair that run along y. The answer is how much one stands out, from 0 to 1.
#include "res://game/finale/finale_grain.gdshaderinc"
float hair_grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float hair_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hair_grain(i), hair_grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hair_grain(floor(i + vec2(0, 1) + 0.5)), hair_grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float hair_strands(vec2 p, float fine) {
	float x = p.x + hair_cloud(p * vec2(2.3, 1.1)) * 0.26 + hair_cloud(p * vec2(8.0, 2.6)) * 0.07;
	float lock_ = hair_cloud(vec2(x * 9.0, p.y * 1.1 + 4.0));
	float wide = hair_cloud(vec2(x * 34.0, p.y * 1.7));
	float thin = hair_cloud(vec2(x * 85.0 + 7.0, p.y * 2.6));
	float hair = hair_cloud(vec2(x * 210.0 + 3.0, p.y * 4.0));
	// Tufts lie over one another. Each is dark at its root and thins out at its tip.
	float tuft = 0.0;
	for (int i = 0; i < 2; i++) {
		float wide_ = i == 0 ? 11.0 : 19.0;
		float which = floor(x * wide_);
		float over = fract(p.y * (i == 0 ? 1.5 : 2.4) + hair_grain(vec2(which, float(i) * 9.0)) + abs(fract(x * wide_) - 0.5) * 0.5);
		float shade = smoothstep(0.0, 0.10, over) * (1.0 - 0.55 * over) * (1.0 - 1.3 * abs(fract(x * wide_) - 0.5) * over);
		tuft += shade * 0.5;
	}
	lock_ = mix(lock_, tuft * 1.35, 0.62);
	return clamp(lock_ * 0.42 + mix(0.29, wide * 0.30 + mix(0.14, thin * 0.18 + hair * 0.10, fine), clamp(fine * 2.0, 0.0, 1.0)), 0.0, 1.0);
}
