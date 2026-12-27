shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted ceiling. The stars stay lit when everything else goes dark.
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

vec3 stars(vec2 p, float size, float many) {
	vec2 cell = floor(p);
	float pick = hash(cell);
	if (pick > many) {
		return vec3(0.0);
	}
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.7 + 0.15;
	float d = length(fract(p) - off);
	float shine = 0.65 + 0.35 * sin(TIME * (0.4 + pick * 9.0) + pick * 90.0);
	float soft = max(fwidth(p.x) + fwidth(p.y), 0.01);
	vec3 tint = mix(vec3(0.55, 0.75, 1.0), vec3(1.0, 0.75, 0.85), hash(cell + 1.3));
	return tint * smoothstep(size + soft, size - soft * 0.3, d) * shine * min(1.0, size / soft * 1.4);
}

void fragment() {
	vec2 p = UV;
	float band = exp(-pow((p.x + 0.35 * p.y * 0.4 + 14.0 + 1.6 * noise(p * 0.35)) / 1.9, 2.0));
	float dust = noise(p * 0.9) * 0.6 + noise(p * 2.3) * 0.3 + noise(p * 6.0) * 0.1;
	vec3 sky = vec3(0.006, 0.004, 0.022);
	sky += band * dust * mix(vec3(0.05, 0.015, 0.16), vec3(0.16, 0.02, 0.12), noise(p * 0.5 + 9.0));
	vec3 light = stars(p * 4.0, 0.045, 0.28) * 0.6 + stars(p * 1.7 + 4.0, 0.032, 0.5) * 1.3 + stars(p * 10.0, 0.07, 0.4 * band + 0.02) * 0.45;
	ALBEDO = sky * power + light * mix(1.35, 0.8, power);
}
