shader_type spatial;
// A day's dust on the court. `left` is white where nobody has swept.

render_mode depth_draw_never;

uniform sampler2D left : filter_linear, repeat_disable;

varying vec2 spot;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float drift(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(cell), chance(floor(cell + vec2(1.0, 0.0) + 0.5)), f.x), mix(chance(floor(cell + vec2(0.0, 1.0) + 0.5)), chance(floor(cell + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	float dust = texture(left, UV).r;
	float thick = 0.35 + 0.65 * drift(spot * 0.7) * (0.6 + 0.4 * drift(spot * 5.0));
	vec2 edge = smoothstep(vec2(0.0), vec2(0.04, 0.015), min(UV, 1.0 - UV));
	ALBEDO = vec3(0.74, 0.7, 0.64);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = dust * thick * edge.x * edge.y * 0.065;
}
