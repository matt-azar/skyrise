shader_type spatial;
// The bath of sperm: milk and pearl, turning slowly, with rings around two hands.
uniform vec2 hands[2];
uniform vec2 grip = vec2(0.0);
uniform float clear : hint_range(0.0, 1.0) = 0.0; // Once every lump is gone.
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float height(vec2 p) {
	float all = noise(p * 5.0 + vec2(TIME * 0.12, -TIME * 0.07)) * 0.5;
	for (int i = 0; i < 2; i++) {
		float far = distance(p, hands[i]);
		all += sin(far * 60.0 - TIME * 4.0) * 0.16 * exp(-far * 9.0) * (0.35 + grip[i]);
	}
	return all;
}

void vertex() { at = VERTEX.xz; }

void fragment() {
	vec2 bend = vec2(noise(at * 3.0 + TIME * 0.05), noise(at * 3.0 + 9.0 - TIME * 0.04)) - 0.5;
	float swirl = noise(at * 7.0 + bend * 5.0) * 0.6 + noise(at * 18.0 + bend * 9.0) * 0.4;
	float step = 0.004;
	float here = height(at);
	vec3 slope = vec3(here - height(at + vec2(step, 0.0)), 0.16, here - height(at + vec2(0.0, step)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(slope), 0.0)).xyz);
	vec3 milk = mix(vec3(0.6, 0.53, 0.41), vec3(0.76, 0.71, 0.6), swirl);
	vec3 limpid = mix(vec3(0.62, 0.5, 0.3), vec3(0.75, 0.63, 0.42), swirl);
	ALBEDO = mix(milk, limpid, clear * 0.75);
	EMISSION = ALBEDO * 0.07;
	ROUGHNESS = 0.24;
	SPECULAR = 0.55;
}
