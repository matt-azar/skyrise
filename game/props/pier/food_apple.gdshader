shader_type spatial;
// An apple on its side of a candy coat: what has been dipped is red and glassy, and bites show the inside.
#include "food_bites.gdshaderinc"
uniform float coats[16]; // How thick the candy is, going round.
uniform vec3 skin : source_color = vec3(0.55, 0.6, 0.27);
varying float gone;
varying float up;

vec3 surface(float a, float t, out float lost) {
	float slope = PI * t;
	float angle = a * TAU;
	float far = 0.041 * sin(slope) * (1.0 + 0.1 * smoothstep(0.3, 0.8, t)) * (1.0 + 0.025 * sin(angle * 5.0) * (1.0 - t));
	float y = 0.036 - 0.036 * cos(slope) - 0.013 * exp(-(1.0 - t) * (1.0 - t) * 90.0) + 0.006 * exp(-t * t * 120.0);
	vec2 way = vec2(sin(angle), cos(angle));
	float left = bitten(far, y, way);
	lost = far - left;
	return vec3(way.x * left, y, way.y * left);
}

void vertex() {
	float none, lost;
	VERTEX = surface(UV.x, UV.y, lost);
	gone = lost;
	vec3 round_ = surface(UV.x + 0.01, UV.y, none) - surface(UV.x - 0.01, UV.y, none);
	vec3 rise = surface(UV.x, min(UV.y + 0.02, 0.99), none) - surface(UV.x, max(UV.y - 0.02, 0.01), none);
	vec3 out_ = cross(round_, rise);
	NORMAL = length(out_) > 1e-9 ? normalize(out_) : vec3(0.0, UV.y > 0.5 ? 1.0 : -1.0, 0.0);
	up = UV.y;
}

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void fragment() {
	float place = fract(UV.x) * 16.0;
	int from = int(place) % 16;
	float coat = mix(coats[from], coats[(from + 1) % 16], smoothstep(0.0, 1.0, fract(place)));
	float edge = 0.94 + 0.03 * sin(UV.x * TAU * 3.0) + 0.015 * sin(UV.x * TAU * 7.0); // The candy stops short of the stem.
	float candy = smoothstep(0.25, 0.4, coat) * step(up, edge);
	float speck = step(0.93, chance(floor(vec2(UV.x * 70.0, up * 40.0))));
	vec3 color = mix(skin * (1.0 + 0.25 * speck), vec3(0.36, 0.012, 0.015), candy * mix(0.75, 1.0, coat));
	float bite = smoothstep(0.0006, 0.0014, gone);
	color = mix(color, vec3(0.78, 0.68, 0.42), bite);
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.5, 0.07, candy), 0.75, bite);
	SPECULAR = mix(0.5, 0.85, candy * (1.0 - bite));
	EMISSION = vec3(0.10, 0.004, 0.004) * candy * (1.0 - bite);
}
