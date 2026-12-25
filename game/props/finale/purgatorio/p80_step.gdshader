shader_type spatial;
// The three steps before Peter's gate: 0 white and polished like a mirror, 1 dark, burnt and cracked, 2 red as blood.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"
#include "purgatorio_sky.gdshaderinc"

uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int kind = 0;
uniform float touched = 0.0; // Light that wakes in the first when somebody touches it.
uniform vec3 touched_at;
uniform vec2 seen = vec2(0.15, 0.8);

varying vec3 at;
varying vec3 facing;
varying vec3 own;

vec2 dice(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.55);
}

float cracks(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float one = 8.0;
	float two = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + dice(floor(i + g + 0.5)) - f);
			if (d < one) {
				two = one;
				one = d;
			} else if (d < two) {
				two = d;
			}
		}
	}
	return two - one;
}

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec2 p = abs(n.y) > 0.6 ? own.xz : vec2(own.x, own.y);
	vec3 grain = texture(marble, p * 0.5 + float(kind) * 0.3).rgb;
	vec3 color = grain * vec3(1.1, 1.08, 1.05);
	float gloss = 0.9;
	if (kind == 1) {
		vec2 bent = p + (texture(marble, p * 0.9).rg - 0.5) * 0.35;
		float split = cracks(bent * vec2(2.2, 3.1));
		float off = finale_detail < 0.25 ? smoothstep(5.0, 8.0, distance(CAMERA_POSITION_WORLD, at)) : 0.0; // On Low the finer cracks are only seen from near.
		if (off < 1.0) {
			split = min(split, cracks(bent * vec2(5.5, 6.5) + 4.0) + 0.05 + off);
		}
		color = mix(vec3(0.030, 0.020, 0.036), vec3(0.115, 0.075, 0.125), grain.g * grain.g) * (0.5 + 0.9 * smoothstep(0.0, 0.12, split));
		color *= smoothstep(0.0, 0.035, split) * 0.9 + 0.1;
		n = normalize(n + vec3(grain.r - 0.75, 0.0, grain.g - 0.75) * 0.5);
		gloss = 0.12 * smoothstep(0.02, 0.1, split);
	} else if (kind == 2) {
		float speck = smoothstep(0.62, 0.8, dice(floor(p * 260.0)).x) * 0.4 + smoothstep(0.93, 0.95, dice(floor(p * 110.0)).y) * 0.6;
		color = mix(vec3(0.21, 0.012, 0.012), vec3(0.46, 0.13, 0.10), speck) * (0.6 + 0.6 * grain.g);
		gloss = 0.55;
	}
	float open = COLOR.r;
	vec3 light = finale_light(at, n, open, seen, 0.15);
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	vec3 thrown = reflect(way, n);
	thrown.y = abs(thrown.y);
	float slant = pow(abs(1.0 - max(dot(-way, n), 0.0)), 4.0);
	vec3 shown = mix(color * light, purgatorio_sky(thrown, finale_detail < 0.25 && kind != 0 ? 0.0 : 1.0) * mix(vec3(1.0), color, 0.4), gloss * mix(0.16, 0.95, slant));
	if (kind == 0) {
		float ring = distance(at, touched_at);
		shown += vec3(1.0, 0.86, 0.56) * touched * (exp(-ring * ring * 5.0) + exp(-pow(abs((ring - (1.0 - touched) * 2.2) * 5.0), 2.0)) * 0.6);
	}
	ALBEDO = color;
	ROUGHNESS = mix(0.9, 0.08, gloss);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = open;
	EMISSION = shown;
}
