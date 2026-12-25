shader_type spatial;
// The point: a light too sharp to look at, with fine rays. It always faces the eye.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "d95.gdshaderinc"

uniform float power = 1.0;
uniform float swell = 0.0; // After the touch.

varying vec3 at;

void vertex() {
	vec3 here = MODEL_MATRIX[3].xyz;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - here);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0) + vec3(0.0, 0.0, 0.001), to_eye) + vec3(1e-12));
	vec3 up = cross(to_eye, side);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 world = here + (side * VERTEX.x + up * VERTEX.y) * size;
	at = world - vec3(0.0, ground, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	if (is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float shimmer = 0.92 + 0.08 * sin(TIME * 7.0) * sin(TIME * 4.3);
	float rays = pow(abs(cloud(vec2(a * 26.0, TIME * 0.12))), 3.0) + 0.6 * pow(abs(cloud(vec2(a * 71.0, 9.0 - TIME * 0.09))), 4.0);
	float four = pow(max(1.0 - abs(p.x * p.y) * 260.0, 0.0), 2.0) * smoothstep(0.75, 0.0, r);
	float core = 0.00045 / (r * r + 0.00001);
	float light = min(core, 60.0) + rays * exp(-r * (6.5 - 3.0 * swell)) * (0.32 + swell) + four * 0.35 + exp(-r * 9.0) * 0.3 * swell;
	float fade = smoothstep(1.0, 0.55, r);
	ALBEDO = mix(vec3(1.0, 0.82, 0.56), vec3(1.0, 0.97, 0.92), smoothstep(0.25, 0.0, r)) * light * fade * shimmer * power;
}
