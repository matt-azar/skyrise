shader_type canvas_item;
#include "res://game/finale/finale_grain.gdshaderinc"
// Over the whole view: the glow of the fire close up, and the white of going in and out.

uniform float heat = 0.0;
uniform float white = 0.0;
uniform float wide = 1.78;

float lump(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(floor(i + vec2(1, 0) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(0, 1) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(1, 1) + 0.5), vec2(127.1, 311.7)))) * 43758.55);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = length(p * vec2(0.8, 0.85));
	vec2 q = vec2(p.x * wide * 2.2, p.y * 1.6 + TIME * 1.9);
	float lick = lump(q + lump(q * 2.0)) * 0.65 + lump(q * 2.7 + vec2(0.0, TIME)) * 0.35;
	float glow = smoothstep(1.25 - heat * 0.75, 1.5, edge + lick * 0.45) * heat;
	vec3 color = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.78, 0.42), lick * heat);
	COLOR = vec4(mix(color, vec3(1.0, 0.96, 0.88), white), max(glow * 0.75, white));
}
