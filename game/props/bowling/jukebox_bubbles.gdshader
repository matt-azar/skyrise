// Lit liquid in a glass tube, with bubbles rising along UV.y (metres).
shader_type spatial;

uniform float level = 0.0;
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bubbles(vec2 uv, float columns, float tall, float speed) {
	float column = floor(uv.x * columns);
	vec2 p = vec2(uv.x * columns, uv.y / tall - TIME * power * speed * (0.7 + 0.6 * hash(vec2(column, 3.0))));
	vec2 cell = floor(p);
	float chance = hash(cell);
	vec2 off = fract(p) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.4;
	float radius = 0.13 + 0.16 * chance;
	float d = length(off);
	float ring = smoothstep(radius, radius - 0.06, d) - 0.55 * smoothstep(radius - 0.05, radius - 0.13, d);
	return step(0.35, chance) * ring;
}

void fragment() {
	vec3 teal = vec3(0.04, 0.62, 0.58);
	vec3 tangerine = vec3(1.0, 0.24, 0.05);
	vec3 amber = vec3(1.0, 0.55, 0.12);
	float drift = 0.5 + 0.5 * sin(UV.y * 2.6 - TIME * 0.25 * power);
	vec3 color = mix(mix(tangerine, amber, smoothstep(0.0, 0.5, drift)), teal, smoothstep(0.55, 0.95, drift));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bright = bubbles(UV, 6.0, 0.036, 2.4) + 0.6 * bubbles(UV + vec2(0.37, 0.61), 9.0, 0.021, 3.4);
	ALBEDO = color * 0.25;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	float glow = mix(0.05, 0.75 + level * 0.9, power);
	EMISSION = (color * (0.35 + 0.65 * facing) + (color * 0.6 + 0.4) * bright * 1.1) * glow;
}
