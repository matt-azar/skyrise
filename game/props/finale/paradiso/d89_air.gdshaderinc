// What all of 89 shares: the note waves that run out from the instrument, and what polished
// things mirror. D89Hall keeps the notes. finale_light.gdshaderinc must be included first.
#include "res://game/finale/finale_grain.gdshaderinc"

const int WAVES = 6;
const float WAVE_SPEED = 13.0; // Meters a second.

uniform vec4 waves[6]; // Color, and seconds since the string was touched, or -1.
uniform sampler2D stone_grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

vec3 grain3(vec3 p, vec3 w) {
	return texture(stone_grain, p.zy).rgb * w.x + texture(stone_grain, p.xz).rgb * w.y + texture(stone_grain, p.xy).rgb * w.z;
}

float luck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft_noise(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(luck(i), luck(floor(i + vec2(1, 0) + 0.5)), f.x), mix(luck(floor(i + vec2(0, 1) + 0.5)), luck(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// The light of the notes at `far` meters from the instrument: a bright front, and a glow behind it.
vec3 waves_at(float far) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < WAVES; i++) {
		float age = waves[i].w;
		if (age < 0.0) continue;
		float behind = age * WAVE_SPEED - far;
		float front = exp(-pow(abs(behind * 0.75), 2.0));
		float after = step(0.0, behind) * exp(-behind * 0.09);
		sum += waves[i].rgb * (front + after * 0.55) * exp(-age * 0.55);
	}
	return sum;
}

// What stands round a polished thing: pale floor, rose petals with gold rims, lapis above.
vec3 surroundings(vec3 way) {
	float turn = atan(way.x, -way.z);
	float up = way.y;
	vec3 low = vec3(0.55, 0.27, 0.22);
	vec3 rose = mix(vec3(0.34, 0.05, 0.09), vec3(0.95, 0.46, 0.38), smoothstep(-0.05, 0.6, up + 0.12 * abs(cos(turn * 5.0))));
	float rim = exp(-pow(abs((up - 0.34 - 0.16 * abs(cos(turn * 4.0))) * 22.0), 2.0)) + 0.6 * exp(-pow(abs((up - 0.12 - 0.08 * abs(cos(turn * 6.0))) * 40.0), 2.0));
	vec3 sky = vec3(0.05, 0.1, 0.42);
	vec3 seen = mix(low, rose, smoothstep(-0.12, 0.02, up));
	seen = mix(seen, sky, smoothstep(0.42, 0.62, up));
	seen += vec3(1.5, 0.95, 0.45) * rim;
	seen += vec3(2.6, 1.9, 1.3) * smoothstep(0.90, 0.995, up); // The turning lights overhead.
	return seen;
}
