shader_type spatial;
// Water in a small glass globe, with flakes that whirl after a shake and then
// settle. One see-through layer: the flakes are found by walking the ray.
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec3 tint : source_color = vec3(0.3, 0.65, 0.7);
uniform float shaken = 0.0; // 1 just after a shake, falling to 0.
uniform float radius = 0.045;

varying vec3 inside;
varying vec3 eye;

void vertex() {
	inside = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 hash(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec3 way = normalize(inside - eye);
	float flakes = 0.0;
	float along = 0.0;
	float span = 2.0 * max(-dot(way, inside), 0.0);
	if (shaken > 0.004) {
		for (int i = 0; i < 6; i++) {
			vec3 p = (inside + way * span * (float(i) + 0.5) / 6.0) / radius;
			float turn = TIME * (0.6 + shaken * 3.0) * (1.4 - length(p.xz) * 0.7);
			p.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p.xz;
			p.y += TIME * 0.35 - shaken * sin(TIME * 2.0 + p.x * 3.0) * 0.5;
			vec3 cell = floor(p * 4.5);
			vec3 spot = fract(p * 4.5) - 0.2 - hash(cell) * 0.6;
			float there = step(hash(cell + 7.0).x, 0.25 + 0.6 * shaken);
			flakes += there * smoothstep(0.17, 0.08, length(spot));
		}
	}
	flakes = min(flakes, 1.0) * smoothstep(0.0, 0.25, shaken);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(tint, vec3(1.0, 0.98, 0.9), max(flakes, edge * 0.4));
	EMISSION = vec3(0.9, 0.95, 0.85) * flakes * 0.35 + tint * 0.05;
	ROUGHNESS = 0.03;
	SPECULAR = 0.6;
	ALPHA = clamp(0.12 + edge * 0.5 + flakes * 0.85, 0.0, 1.0);
}
