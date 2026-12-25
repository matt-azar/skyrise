shader_type spatial;
// A small flame that only shut eyes see: what each of the people keeps. The mesh is a quad that turns to the eye.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shut = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.30);
uniform float bright = 1.0;
uniform float reach = 0.07;

varying float mine;
varying float far;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	mine = fract(sin(dot(at.xz, vec2(12.99, 78.23))) * 43758.55);
	vec3 to = CAMERA_POSITION_WORLD - at;
	far = length(to);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	float size = length(MODEL_MATRIX[0].xyz);
	at += (side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q.y = -q.y;
	float flick = sin(TIME * (1.3 + mine) + mine * 40.0) * 0.5 + 0.5;
	q.x += 0.10 * sin(q.y * 3.0 + TIME * 1.7 + mine * 20.0) * (q.y + 1.0);
	float body = exp(-dot(q * vec2(4.2 + q.y * 1.6, 2.3), q * vec2(4.2 + q.y * 1.6, 2.3)));
	float halo = exp(-dot(q, q) * 3.0) * 0.16 * (1.0 - smoothstep(0.7, 1.0, length(q)));
	float light = (body * 0.8 + halo) * (0.75 + 0.4 * flick) * exp(-far * reach);
	ALBEDO = mix(color, vec3(1.0, 0.93, 0.8), body * body) * light * bright;
	ALPHA = shut;
}
