shader_type spatial;
render_mode unshaded;
// A dropped ceiling: 0.6 m tiles in a painted grid. Tiles have been swapped, sagged
// and leaked on, each in its own way.

#include "res://game/props/yellow/light.gdshaderinc"

uniform sampler2D tile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap, repeat_enable;
uniform vec3 face : source_color = vec3(0.90, 0.86, 0.70);
uniform vec3 bar : source_color = vec3(0.88, 0.85, 0.72);
uniform vec3 stain : source_color = vec3(0.52, 0.36, 0.16);

varying vec3 world;
varying vec3 out_of;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 at = world.xz;
	bool looping = in_loop(world);
	vec2 number = floor(at / 0.6);
	if (looping) {
		number.x = mod(number.x, 10.0);
	}
	float pick = hash2(number);
	float other = hash2(number + 71.0);
	vec2 part = fract(at / 0.6) - 0.5;
	vec2 turned = pick > 0.5 ? part.yx : part; // Tiles are laid either way round.
	vec3 board = texture(tile, turned * 0.5 + vec2(pick, other) * 7.0).rgb;
	float above = texture(tile, turned * 0.5 + vec2(pick, other) * 7.0 + vec2(0.002, 0.003)).g;
	vec3 color = face * (board.r * 1.22) * mix(0.90, 1.05, other);
	color = mix(color, color * vec3(1.0, 0.95, 0.82), pick * 0.6);
	if (other > 0.93) {
		color *= vec3(1.08, 1.10, 1.16); // A new one.
	}
	// Leaks. They cross from tile to tile, but each tile drinks its own amount.
	vec3 slow = texture(stains, looping ? at / vec2(6.0, 7.0) + 0.3 : at / 9.1 + 0.53).rgb;
	vec3 mid = texture(stains, looping ? at / vec2(3.0, 3.5) : at / 4.3).rgb;
	float level = slow.g * 0.55 + mid.r * 0.40 + pick * 0.16 - 0.09;
	float worn = 1.0 - kept(world);
	float drunk = smoothstep(0.64, 0.86, level) * worn;
	float ring = smoothstep(0.655, 0.685, level) * (1.0 - smoothstep(0.685, 0.74, level)) * worn;
	float ring2 = smoothstep(0.76, 0.785, level) * (1.0 - smoothstep(0.785, 0.84, level)) * worn;
	if (other > 0.93) {
		drunk = 0.0;
		ring = 0.0;
		ring2 = 0.0;
	}
	color = mix(color, color * stain * 2.0, drunk * 0.38);
	color = mix(color, color * stain * 1.6, ring * 0.42 + ring2 * 0.34);
	// The grid, and the shadow each tile's edge falls into.
	vec2 edge = (0.5 - abs(part)) * 0.6;
	float to_bar = min(edge.x, edge.y);
	float px = fwidth(at.x) + fwidth(at.y);
	float on_bar = 1.0 - smoothstep(0.0115 - px * 0.3, 0.0125 + px * 0.6, to_bar);
	float gap = smoothstep(0.011, 0.0125, to_bar) * (1.0 - smoothstep(0.0135, 0.020 + px, to_bar));
	color *= 1.0 - 0.38 * gap * (1.0 - smoothstep(0.01, 0.05, px));
	color = mix(color, bar * mix(0.93, 1.0, mid.b) * 0.97, on_bar);
	// Sag: the light catches one side of a tile.
	float sag = (hash2(number + 9.0) - 0.4) * 0.16;
	float shade = 1.0 + sag * (part.x + part.y) * 1.2 + (above - board.g) * 0.25;
	shade = mix(shade, 1.0 + 0.10 * smoothstep(0.004, 0.012, to_bar) * (1.0 - smoothstep(0.004, 0.02, px)), on_bar); // Its rounded edges.
	ALBEDO = color * room_light(world, out_of) * shade;
}
