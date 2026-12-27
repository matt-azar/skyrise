shader_type spatial;
render_mode fog_disabled;
// Boiling pitch: black, thick and shining. Bubbles swell up, stand and sink back. Also the filth of the second ditch.
#include "res://game/finale/finale_light.gdshaderinc"
#include "b17_ditch.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.02, 0.018, 0.016);
uniform vec3 skin : source_color = vec3(0.10, 0.085, 0.07);
uniform float boils = 1.0;
uniform float shine = 1.0;
uniform vec4 struck = vec4(0.0, 0.0, 0.0, 100.0); // Where a stone fell in, and how many seconds ago.

varying vec3 at;

vec2 rand(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.55);
}

float smooth_noise(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(i).x, rand(floor(i + vec2(1, 0) + 0.5)).x, f.x), mix(rand(floor(i + vec2(0, 1) + 0.5)).x, rand(floor(i + vec2(1, 1) + 0.5)).x, f.x), f.y);
}

// How high the surface stands: slow folds, and domes that grow and burst.
float high(vec2 p) {
	float t = TIME;
	vec2 bend = vec2(smooth_noise(p * 0.35 + t * 0.05), smooth_noise(p * 0.35 - t * 0.04 + 9.0));
	float h = smooth_noise(p * 0.8 + bend * 3.0) * 0.5 + smooth_noise(p * 2.3 + bend * 4.0 + t * 0.06) * 0.2;
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 0.75 : 1.9) + float(k) * 4.7;
		vec2 cell = floor(q);
		for (int j = 0; j < 9; j++) {
			vec2 c = floor(cell + vec2(float(j % 3) - 1.0, float(j / 3) - 1.0) + 0.5);
			vec2 r = rand(c);
			float life = fract(t * (0.10 + 0.12 * r.x) * boils + r.y * 7.0);
			float size = 0.42 * smoothstep(0.0, 0.75, life) * step(life, 0.86) * step(0.45, r.x);
			float far = length(q - c - 0.25 - 0.5 * r);
			h += sqrt(max(size * size - far * far, 0.0)) * (k == 0 ? 1.0 : 0.45);
			// The ring that a burst one leaves.
			float gone = (life - 0.86) / 0.14;
			h += step(0.0, gone) * step(0.45, r.x) * 0.10 * (1.0 - gone) * exp(-pow(abs((far - 0.42 - gone * 0.35) / 0.07), 2.0));
		}
	}
	float ring_ = length(p - struck.xz);
	h += 0.45 * sin(ring_ * 5.0 - struck.w * 6.0) * exp(-ring_ * 0.35 - struck.w * 0.8) * smoothstep(struck.w * 2.2 + 0.4, struck.w * 2.2, ring_);
	return h;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float far = distance(CAMERA_POSITION_WORLD, at);
	float e = 0.05 + far * 0.002;
	float h = high(p);
	vec3 n = normalize(vec3(h - high(p + vec2(e, 0.0)), e * 1.6, h - high(p + vec2(0.0, e))));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), smoothstep(30.0, 110.0, far) * 0.8));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 low = ditch_light(at + vec3(0.0, 0.6, 0.0), vec3(0.0, 1.0, 0.0));
	vec3 back = reflect(-view, n);
	float edge = 0.04 + 0.96 * pow(abs(1.0 - max(dot(n, view), 0.0)), 5.0);
	vec3 above = mix(low * 0.9, finale_sky.rgb * 1.4, smoothstep(0.1, 0.8, back.y));
	vec3 way = normalize(finale_key_a.xyz - at);
	float spot = pow(max(dot(back, way), 0.0), 60.0) + 0.25 * pow(max(dot(back, way), 0.0), 9.0);
	vec3 base = mix(deep, skin, smoothstep(0.35, 0.95, h));
	ALBEDO = base * 0.3 * exp(-far * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
	EMISSION = pit_veil(base * (finale_light(at, n, 0.8, vec2(0.6, 0.4), 0.2) + low) + shine * (above * edge * 1.2 + low * 0.10 * smoothstep(0.55, 1.0, h) + finale_key_a_color.rgb * spot * 0.16), CAMERA_POSITION_WORLD, at);
}
