shader_type canvas_item;
#include "res://game/finale/finale_grain.gdshaderinc"
// What falling and the cloud do to the eyes: the light narrows, or there is nothing but light.
uniform float narrow : hint_range(0.0, 1.0) = 0.0;
uniform float white : hint_range(0.0, 1.0) = 0.0;

float chance(vec2 q) {
	return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.55);
}

float cloud(vec2 q) {
	if (grain_is_read()) {
		return grain_read(q);
	}
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.6, 1.0);
	float r = length(q);
	float dark = smoothstep(mix(1.3, 0.16, narrow), mix(1.9, 0.72, narrow), r) * smoothstep(0.0, 0.2, narrow);
	float a = atan(q.y, q.x);
	float body = cloud(q * 3.0 + vec2(0.0, TIME * 0.5)) * 0.6 + cloud(q * 7.0 + vec2(3.0, TIME * 0.9)) * 0.4;
	// The facets of adamant: thin rays that come from above.
	float rays = pow(abs(cloud(vec2(atan(q.x, q.y + 0.9) * 26.0, TIME * 0.25))), 3.0);
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (body * 0.9 + r * 0.8 + TIME * 0.06 + vec3(0.0, 0.36, 0.64)));
	vec3 pearl = mix(vec3(0.86, 0.89, 0.97), vec3(1.0), body) * mix(vec3(1.0), film + 0.5, 0.09) + rays * 0.12;
	float cover = clamp(white * (0.6 + 0.55 * body), 0.0, 1.0);
	COLOR = vec4(mix(vec3(0.02, 0.035, 0.11), pearl, cover / max(cover + dark * (1.0 - cover), 0.001)), max(cover, dark * 0.96));
}
