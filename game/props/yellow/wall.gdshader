shader_type spatial;
render_mode unshaded;
// Old striped wallpaper in rolls 0.6 m wide, with damp rising from the carpet and
// running down from the ceiling. Placed by the world, so walls join without a seam.

#include "res://game/props/yellow/light.gdshaderinc"
#include "res://game/props/yellow/base.gdshaderinc"

uniform sampler2D paper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap, repeat_enable;
uniform vec3 dark : source_color = vec3(0.67, 0.585, 0.31);
uniform vec3 pale : source_color = vec3(0.88, 0.81, 0.545);
uniform vec3 stain : source_color = vec3(0.46, 0.35, 0.16);
uniform vec3 base : source_color = vec3(0.29, 0.227, 0.149); // The strip along the floor.
uniform vec3 tint = vec3(1.0);

varying vec3 world;
varying vec3 out_of;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	bool across = abs(out_of.x) > 0.5;
	bool flat_top = abs(out_of.y) > 0.5;
	float along = across ? world.z : world.x;
	float high = flat_top ? 1.1 : world.y - ground;
	vec2 at = vec2(along, flat_top ? world.z : high);
	bool looping = in_loop(world);
	vec2 uv = vec2(at.x, -at.y) / 0.6;
	float roll = floor(uv.x);
	if (looping) {
		roll = mod(roll, 10.0);
	}
	float seed = roll + (across ? 57.0 : 0.0) + floor((across ? world.x : world.z) * 1.7 + 0.5) * 13.0;
	if (looping) {
		seed = roll + (across ? 57.0 : 0.0) + sign(across ? out_of.x : out_of.z) * 13.0;
	}
	uv.y += floor(hash1(seed + 3.0) * 3.0 - 1.0) * 0.012; // Not everybody hangs paper well.
	vec3 print = texture(paper, uv).rgb;
	float above = texture(paper, uv - vec2(0.0, 0.0035)).g;
	float relief = (print.g - above) * 0.35;

	// Slow stains, at scales that never fall together.
	vec2 far = looping ? at / vec2(6.0, 5.0) : at / vec2(8.3, 6.1) + vec2(across ? 0.37 : 0.0, floor(seed / 13.0) * 0.113);
	vec2 near = looping ? at / vec2(2.0, 1.9) : at / vec2(2.3, 1.9) + 0.21;
	vec3 slow = texture(stains, far).rgb;
	vec3 fine = texture(stains, near).rgb;
	float mottled = slow.r * 0.6 + fine.r * 0.4;

	float worn = 1.0 - kept(world - out_of * 0.2) * kept(world + out_of * 0.2);
	vec3 color = mix(dark, pale, print.r * 0.95 + 0.05);
	color *= mix(0.93, 1.05, hash1(seed)) * mix(0.86, 1.06, mottled);
	color = mix(color, color * vec3(0.95, 1.0, 0.86), fine.g * 0.5);

	// Damp from below, with a tide line.
	float reach = 0.10 + 0.75 * smoothstep(0.55, 1.0, slow.g) + 0.10 * fine.g;
	float wet = 1.0 - smoothstep(reach - 0.16, reach + 0.01, high);
	float line = smoothstep(reach - 0.05, reach - 0.012, high) * (1.0 - smoothstep(reach - 0.012, reach + 0.012, high));
	color = mix(color, color * stain * 2.0, wet * 0.30 * smoothstep(0.5, 0.8, slow.g + 0.25 * fine.r) * worn);
	color = mix(color, stain, line * 0.24 * smoothstep(0.60, 0.8, slow.g) * worn);
	// Runs from above.
	float leak = smoothstep(0.80, 0.99, texture(stains, vec2(looping ? along / 3.0 : along / 3.7 + 0.13 * floor(seed / 13.0), 0.31)).g);
	float run = texture(stains, vec2(looping ? along : along * 1.07, high * 0.05)).b;
	float fall = smoothstep(CEILING - 2.0 * leak * (0.4 + run), CEILING + 0.05, high);
	color = mix(color, color * stain * 1.9, leak * fall * (0.30 + 0.45 * run) * worn);
	// Hands and shoulders, all along.
	color *= 1.0 - 0.07 * smoothstep(0.55, 1.0, fine.b) * (1.0 - smoothstep(0.25, 0.5, abs(high - 1.15)));

	// Joins between rolls, a few of them lifting.
	float edge = (fract(uv.x) - 0.5) * 0.6;
	float join = 0.3 - abs(edge);
	float px = max(fwidth(along), 0.0004);
	float lifted = step(0.72, hash1(roll + sign(edge) * 0.5 + seed)) * smoothstep(0.35, 0.9, fine.g);
	color *= 1.0 - (0.22 + 0.35 * lifted) * (1.0 - smoothstep(0.0, 0.0012 + px, join)) * (1.0 - smoothstep(0.004, 0.02, px));
	relief += lifted * 0.10 * (1.0 - smoothstep(0.0, 0.010, join));

	if (high < 0.09) { // So the cut ends of walls match the strip beside them.
		ALBEDO = base_strip(world, out_of, along, high, px, normalize(world - CAMERA_POSITION_WORLD), base, stains);
	} else {
		ALBEDO = color * tint * room_light(world, out_of) * (1.0 + relief);
	}
}
