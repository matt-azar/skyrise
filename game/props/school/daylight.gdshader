shader_type spatial;
render_mode unshaded, shadows_disabled;

// Frosted glass with a low sun on it, and leaves that move a little too evenly.

uniform vec3 warm : source_color = vec3(1.0, 0.77, 0.45);
uniform vec3 pale : source_color = vec3(1.0, 0.93, 0.78);
uniform float power = 1.0;

varying vec3 spot;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = vec2(spot.x + spot.z, mod(spot.y, 4.0));
	vec2 sway = vec2(sin(TIME * 0.7 + at.y * 1.3) * 0.05, sin(TIME * 0.45) * 0.02);
	float leaves = soft(at * vec2(3.2, 3.8) + sway * 5.0) * 0.65 + soft(at * 9.0 + sway * 16.0) * 0.35;
	float shade = smoothstep(0.42, 0.66, leaves) * smoothstep(0.6, 2.9, at.y);
	vec3 light = mix(warm, pale, smoothstep(1.0, 3.2, at.y));
	light *= mix(1.0, 0.62, shade);
	ALBEDO = light * power;
}
