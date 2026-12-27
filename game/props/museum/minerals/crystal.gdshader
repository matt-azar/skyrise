shader_type spatial;
// Looks like clear, colored crystal without any see-through sorting: the light
// inside comes from where the eye's ray would bend to. COLOR.r is 0 at a
// crystal's cloudy root and 1 at its clear tip.

uniform vec3 deep : source_color = vec3(0.1, 0.03, 0.2);
uniform vec3 pale : source_color = vec3(0.7, 0.5, 0.95);
uniform float glow = 0.35;
uniform float cloudy = 0.4;
uniform float grain = 30.0; // Flaws for each meter.

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mist(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 bent = (INV_VIEW_MATRIX * vec4(refract(-VIEW, NORMAL, 0.65), 0.0)).xyz;
	float planes = abs(sin(dot(bent, vec3(5.1, 3.3, 4.7)) + COLOR.g * 9.0)) * abs(sin(dot(bent, vec3(-3.7, 6.1, 2.9)) + COLOR.g * 5.0));
	float flaws = mist((spot + bent * 0.03) * grain);
	float inside = clamp(planes * 0.75 + flaws * 0.45 - 0.1 + edge * 0.5, 0.0, 1.0);
	vec3 tint = mix(deep, pale, inside * inside);
	float root = (1.0 - COLOR.r) * cloudy;
	tint = mix(tint, mix(pale, vec3(0.75), 0.4) * (0.35 + flaws * 0.4), root);
	ALBEDO = tint * 0.7;
	EMISSION = tint * glow * (0.35 + planes + edge);
	ROUGHNESS = mix(0.06, 0.45, root);
	SPECULAR = 0.75;
}
