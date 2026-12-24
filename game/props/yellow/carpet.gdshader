shader_type spatial;
render_mode unshaded;
// Tan carpet that has been damp for a long time, laid in strips 3.6 m wide.

#include "res://game/props/yellow/light.gdshaderinc"

uniform sampler2D pile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap, repeat_enable;
uniform vec3 color_low : source_color = vec3(0.37, 0.315, 0.21);
uniform vec3 color_high : source_color = vec3(0.69, 0.605, 0.43);
uniform vec3 fleck : source_color = vec3(0.50, 0.40, 0.20);

varying vec3 world;
varying vec3 out_of;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 at = world.xz;
	bool looping = in_loop(world);
	vec3 loops = texture(pile, at).rgb;
	vec3 slow = texture(stains, looping ? at / vec2(6.0, 7.0) : at / 11.3 + 0.17).rgb;
	vec3 mid = texture(stains, looping ? at / vec2(3.0, 3.5) + 0.4 : (at + slow.rg * 0.6) / 4.1).rgb;
	vec3 fine = texture(stains, looping ? at / 1.0 : at / 1.13).rgb;
	float depth = loops.g;
	vec3 color = mix(color_low, color_high, clamp(loops.r + (depth - 0.45) * 0.55, 0.0, 1.0));
	color = mix(color, fleck, abs(loops.b - 0.5) * 0.7);
	color *= mix(0.86, 1.06, mid.r * 0.5 + slow.r * 0.5) * mix(0.95, 1.04, fine.b);
	// Damp: big dark places with a paler rim where they dried once.
	float level = slow.g * 0.62 + mid.g * 0.30 + fine.g * 0.08;
	float worn = 1.0 - kept(world);
	float wet = smoothstep(0.59, 0.74, level) * worn;
	float rim = smoothstep(0.55, 0.595, level) * (1.0 - smoothstep(0.60, 0.64, level));
	float old = smoothstep(0.44, 0.47, mid.g) * (1.0 - smoothstep(0.47, 0.60, mid.g));
	color *= mix(vec3(1.0), vec3(0.66, 0.60, 0.50), wet * 0.85);
	color *= 1.0 - (0.10 * rim + 0.06 * old) * worn;
	// Strips, and the line where they meet.
	if (!looping) {
		float strip = at.x / 3.6 + 0.31;
		float number = floor(strip);
		color *= mix(0.965, 1.03, hash1(number));
		float join = (0.5 - abs(fract(strip) - 0.5)) * 3.6;
		color *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.006 + fwidth(at.x), join)) * (1.0 - smoothstep(0.01, 0.05, fwidth(at.x)));
	}
	vec3 light = room_light(world, out_of);
	// Wet pile shines a little toward the far tubes.
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	float graze = pow(1.0 - abs(eye.y), 4.0);
	vec2 beyond = at + normalize(eye.xz + 0.0001) * 1.6;
	vec3 shine = light_map(beyond).r * tube_color * graze * wet * 0.16 * (0.5 + depth);
	ALBEDO = color * light + shine;
}
