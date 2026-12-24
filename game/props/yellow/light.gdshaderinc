// The light on the thirteenth floor. YellowLight draws it from above, as a map of the
// whole floor: red is the tubes, green is lamps, blue is how open the place is, and
// alpha is the one tube that is going. No part of it depends on real lights, so a wall
// that moves is lit like one that doesn't.

uniform sampler2D light_a : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D light_b : hint_default_white, filter_linear, repeat_disable;
uniform float light_mix = 0.0;
uniform float failing = 1.0;
uniform float ground = 52.0;
uniform vec3 tube_color : source_color = vec3(1.0, 0.972, 0.83);
uniform vec3 lamp_color : source_color = vec3(1.0, 0.86, 0.66);

const vec2 PLATE = vec2(40.0, 30.0);
const float CEILING = 2.7;

vec4 light_map(vec2 at) {
	vec2 uv = at / PLATE + 0.5;
	return mix(texture(light_a, uv), texture(light_b, uv), light_mix);
}

// Light arriving at a surface. Everything glows a little from everything else, so walls
// get most of what the floor gets and the ceiling lives on what the carpet gives back.
vec3 room_light(vec3 world, vec3 normal) {
	vec4 here = light_map(world.xz + normal.xz * 0.22);
	float high = clamp((world.y - ground) / CEILING, 0.0, 1.0);
	float side = 0.70 + 0.10 * smoothstep(0.0, 0.5, high) - 0.13 * smoothstep(0.80, 1.0, high);
	float shape = normal.y > 0.0 ? mix(side, 1.0, normal.y) : mix(side, 0.60, -normal.y);
	// Corners are a little darker, on walls as on the carpet.
	float open = here.b;
	shape *= open * mix(1.0, smoothstep(-0.05, 0.10, high), 0.22 * (1.0 - abs(normal.y)));
	float tubes = here.r + here.a * failing;
	return (tubes * tube_color + here.g * lamp_color * mix(1.15, 0.7, high)) * shape + vec3(0.022, 0.022, 0.019);
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// The one room that has been kept as it should be.
float kept(vec3 world) {
	return step(14.5, world.x) * step(world.z, -8.95);
}

// In the corridor that does not end, everything repeats with every turn of it.
bool in_loop(vec3 world) {
	return world.z < -11.85 && abs(world.x) < 12.05;
}
