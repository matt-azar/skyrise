shader_type spatial;
// The floor under the knot: bands of colored marble laced through one another round a star of seven points.
#include "res://game/finale/finale_light.gdshaderinc"

uniform float wide = 4.0; // Of the whole, in meters from the middle.
uniform sampler3D smoke_noise : repeat_enable, filter_linear;
uniform vec2 seen = vec2(1.0);

varying vec3 at;
varying vec2 here;

const vec3 WHITE = vec3(0.80, 0.75, 0.67);
const vec3 BLACK = vec3(0.045, 0.042, 0.050);
const vec3 RED = vec3(0.30, 0.055, 0.040);
const vec3 GREEN = vec3(0.075, 0.17, 0.11);
const vec3 GOLD = vec3(0.62, 0.38, 0.10);

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	here = VERTEX.xz;
}

float band(float x, float soft) {
	return smoothstep(soft, -soft, x);
}

// Two waves that cross over and under, `count` times round.
vec3 laced(float r, float a, float middle, float high, float count, vec3 ground, vec3 one, vec3 other, float soft) {
	vec3 color = ground;
	float w = a * count;
	for (int k = 0; k < 2; k++) {
		bool upper = (k == 0) == (sin(w * 2.0 + 0.001) > 0.0);
		float s = upper ? 1.0 : -1.0;
		float off = abs(r - middle - s * sin(w) * high);
		float slope = sqrt(1.0 + pow(abs(high * count * cos(w) / max(r, 0.1)), 2.0));
		off /= slope;
		color = mix(color, BLACK, band(off - 0.088, soft));
		color = mix(color, WHITE, band(off - 0.074, soft));
		color = mix(color, upper ? one : other, band(off - 0.046, soft));
	}
	return color;
}

void fragment() {
	float r = length(here);
	float a = atan(here.y, here.x);
	float soft = max(fwidth(r), 0.0012);
	vec3 color = WHITE;
	// The star.
	float seventh = TAU / 7.0;
	float f = abs(mod(a + seventh * 0.5, seventh) - seventh * 0.5);
	float star = r * cos(f - 1.02) - 0.50;
	color = mix(GREEN, WHITE, band(r - 1.30, soft));
	color = mix(color, BLACK, band(star - 0.05, soft));
	color = mix(color, mix(GOLD, RED, step(0.0, sin(a * 7.0))), band(star, soft));
	color = mix(color, WHITE, band(r - 0.30, soft));
	color = mix(color, RED, band(r - 0.25, soft));
	// Rings, and lace between them.
	color = mix(color, BLACK, step(1.30, r));
	color = mix(color, WHITE, step(1.36, r));
	if (r > 1.44) {
		color = laced(r, a, 1.80, 0.20, 7.0, BLACK, RED, GOLD, soft);
	}
	color = mix(color, WHITE, step(2.16, r));
	color = mix(color, RED, step(2.24, r) * step(r, 2.32));
	if (r > 2.40) {
		// Tiles set on edge.
		float n = 42.0;
		vec2 q = vec2(fract(a / TAU * n) - 0.5, (r - 2.62) / 0.44);
		float d = abs(q.x) + abs(q.y) - 0.42;
		color = mix(mix(GREEN, WHITE, step(0.0, sin(a * n * 0.5))), BLACK, band(d, 0.03));
		color = mix(color, GOLD, band(d + 0.17, 0.03));
	}
	color = mix(color, WHITE, step(2.86, r));
	if (r > 2.92) {
		color = laced(r, a, 3.36, 0.27, 14.0, GREEN, WHITE * 0.8, RED, soft);
	}
	color = mix(color, WHITE, step(3.80, r));
	color = mix(color, BLACK, step(3.86, r) * step(r, 3.93));
	vec3 vein = texture(smoke_noise, at * 0.35).rgb;
	vec3 fine = texture(smoke_noise, at * 1.9).rgb;
	// Small stones with worn joints between them.
	vec2 cell = vec2(r / 0.055, a * floor(r / 0.055 + 0.5) * 0.9);
	cell.y = a * max(round(floor(cell.x) * 5.6), 6.0) / TAU;
	vec2 into = abs(fract(cell) - 0.5);
	float joint = smoothstep(0.40, 0.49, max(into.x, into.y)) * exp(-distance(CAMERA_POSITION_WORLD, at) * 0.22);
	float tile = fract(sin(dot(floor(cell), vec2(12.99, 78.23))) * 43758.5);
	color *= (0.72 + 0.5 * vein.r) * (0.86 + 0.28 * tile) * (1.0 - 0.45 * joint);
	color = mix(color, vec3(0.30, 0.26, 0.21), smoothstep(0.60, 0.95, vein.g) * 0.5);
	vec3 n = normalize(vec3((tile - 0.5) * 0.07, 1.0, (fract(tile * 7.0) - 0.5) * 0.07));
	vec3 light = finale_light(at, n, 0.85, seen, 0.1);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 sun = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float gloss = pow(max(dot(n, normalize(view + sun)), 0.0), 70.0) * seen.x;
	float edge = 0.04 + 0.5 * pow(abs(1.0 - max(dot(n, view), 0.0)), 5.0);
	ALBEDO = color;
	ROUGHNESS = 0.35 + 0.3 * fine.r;
	SPECULAR = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * gloss * 0.3 + finale_sky.rgb * edge * 0.6;
	ALPHA = smoothstep(wide, wide - 0.05, r + 0.10 * (vein.r - 0.5) + 0.05 * fine.r);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
