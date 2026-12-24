// Lit liquid in a glass tube. Colors drift along it, and bubbles rise along UV.y (meters).
shader_type spatial;

uniform float level = 0.0;

const vec3 PINK = vec3(1.0, 0.10, 0.30);
const vec3 BUTTER = vec3(1.0, 0.42, 0.04);
const vec3 TURQUOISE = vec3(0.03, 0.72, 0.66);
const vec3 VIOLET = vec3(0.42, 0.13, 0.95);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bubbles(vec2 uv, float columns, float tall, float speed) {
	float column = floor(uv.x * columns);
	vec2 p = vec2(uv.x * columns, uv.y / tall - TIME * speed * (0.7 + 0.6 * hash(vec2(column, 3.0))));
	vec2 cell = floor(p);
	float chance = hash(cell);
	vec2 off = fract(p) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.4;
	float radius = 0.12 + 0.18 * chance;
	float d = length(off);
	return step(0.35, chance) * (smoothstep(radius, radius - 0.07, d) - 0.6 * smoothstep(radius - 0.05, radius - 0.14, d));
}

void fragment() {
	float place = fract(UV.y * 0.42 - TIME * 0.045) * 4.0;
	vec3 color = mix(PINK, BUTTER, smoothstep(0.1, 0.9, place));
	color = mix(color, TURQUOISE, smoothstep(1.1, 1.9, place));
	color = mix(color, VIOLET, smoothstep(2.1, 2.9, place));
	color = mix(color, PINK, smoothstep(3.1, 3.9, place));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bright = bubbles(UV, 6.0, 0.04, 2.0) + 0.6 * bubbles(UV + vec2(0.37, 0.61), 10.0, 0.022, 3.0);
	ALBEDO = color * 0.05;
	ROUGHNESS = 0.12;
	SPECULAR = 0.25;
	EMISSION = (color * (0.3 + 0.7 * facing * facing) + (color * 0.6 + 0.25) * bright) * (1.5 + level * 0.9);
}
