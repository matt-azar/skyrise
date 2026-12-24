shader_type spatial;
render_mode unshaded;
// The lens of a ceiling light: two tubes behind ribbed plastic that has yellowed.
// INSTANCE_CUSTOM: how bright, whether it is the failing one, and a seed.

#include "res://game/props/yellow/light.gdshaderinc"

uniform sampler2D stains : filter_linear_mipmap, repeat_enable;

varying vec3 own;
varying vec3 kind;
varying float down;
varying vec3 world;

void vertex() {
	own = VERTEX;
	kind = INSTANCE_CUSTOM.xyz;
	down = -NORMAL.y;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float on = kind.x * mix(1.0, failing, kind.y);
	vec2 at = own.xz; // Metres, 1.2 by 0.6.
	float edge = min(0.6 - abs(at.x), 0.3 - abs(at.y));
	float tube = exp(-pow((abs(at.y) - 0.135) / 0.085, 2.0));
	float ends = smoothstep(0.60, 0.42, abs(at.x)); // Old tubes darken at the ends.
	vec2 cell = abs(fract(at / 0.016) - 0.5);
	float px = fwidth(at.x) / 0.016;
	float ribs = mix(1.0, 0.80 + 0.55 * (cell.x + cell.y) * 0.8, 1.0 - smoothstep(0.2, 0.9, px));
	float dust = texture(stains, at * vec2(0.6, 0.9) + kind.z * 5.0).g;
	vec3 lit = mix(vec3(1.0, 0.93, 0.70), vec3(1.0, 0.985, 0.90), tube) * (0.80 + 0.75 * tube) * mix(0.62, 1.0, ends);
	vec3 dark = vec3(0.72, 0.68, 0.50) * (0.8 + 0.2 * tube) * room_light(world, vec3(0.0, -1.0, 0.0));
	vec3 color = mix(dark, lit * 1.75, clamp(on, 0.0, 1.2));
	color *= ribs * mix(0.86, 1.0, dust) * mix(0.75, 1.0, smoothstep(0.02, 0.10, edge));
	float frame = 1.0 - smoothstep(0.022, 0.024, edge);
	color = mix(color, vec3(0.80, 0.76, 0.60) * (room_light(world, vec3(0.0, -1.0, 0.0)) + 0.3 * on), max(frame, step(down, 0.5)));
	ALBEDO = color;
}
