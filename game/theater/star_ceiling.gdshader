shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// An evening sky: a warm rim, deep blue above, and lamps for stars.

uniform vec2 size = vec2(11.8, 23.2);
uniform float falling = 0.0; // Seconds since stars began to fall, or 0.
uniform float day = 1.0; // The house lights.

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float stars(vec2 at, float cell, float radius, float share) {
	vec2 square = floor(at / cell);
	vec2 luck = hash(square + cell * 17.0);
	vec2 other = hash(square + 41.0);
	if (other.x > share) {
		return 0.0;
	}
	vec2 middle = (square + 0.2 + luck * 0.6) * cell;
	float soft = max(fwidth(at.x) + fwidth(at.y), 0.001);
	float size_of = radius * (0.6 + other.y);
	float seen = smoothstep(size_of + soft, size_of - soft * 0.3, length(at - middle)) * min(1.0, size_of / soft + 0.25);
	return seen * (0.75 + 0.25 * sin(TIME * (0.4 + luck.x * 1.7) + luck.y * 40.0)) * (0.35 + 0.65 * other.y);
}

// Streaks, each with its own moment and path.
float streaks(vec2 at) {
	float total = 0.0;
	for (int i = 0; i < 16; i++) {
		vec2 luck = hash(vec2(float(i), 3.0));
		vec2 other = hash(vec2(float(i), 9.0));
		float age = (falling - float(i) * 0.75 - luck.x) / 1.3;
		if (age < 0.0 || age > 1.0) {
			continue;
		}
		vec2 way = normalize(vec2(other.x - 0.5, 1.0));
		vec2 head = vec2(luck.y * size.x, other.y * size.y * 0.6) + way * age * 7.0;
		vec2 from = head - at;
		float behind = dot(from, way);
		float aside = length(from - way * behind);
		total += step(0.0, behind) * smoothstep(1.8, 0.0, behind) * smoothstep(0.03, 0.0, aside) * sin(age * 3.14159);
	}
	return total;
}

void fragment() {
	vec2 at = UV * size;
	vec2 rim = min(at, size - at);
	float inside = min(rim.x, rim.y);
	float height = smoothstep(0.0, 3.2, inside);
	vec3 dusk = mix(vec3(0.085, 0.03, 0.022), vec3(0.008, 0.014, 0.04), height);
	vec3 sky = dusk * mix(0.12, 1.0, day);
	float night = mix(0.6, 0.3, day);
	float lamps = stars(at, 0.55, 0.006, 0.6) * 0.7 + stars(at + 3.7, 1.7, 0.012, 0.6);
	ALBEDO = sky + vec3(1.0, 0.86, 0.62) * (lamps * night + (falling > 0.0 ? streaks(at) * 1.6 : 0.0)) * height * 0.9;
}
