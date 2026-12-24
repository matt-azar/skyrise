shader_type spatial;
// The pool from the deck: thin color, and the painted sky in it at a slant.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

#include "pool_water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec2 slope = lean(at.xz);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 look = normalize(at - eye);
	vec3 back = reflect(look, up);
	back.y = abs(back.y) + 0.02;
	float mirror = 0.03 + 0.97 * pow(1.0 - clamp(dot(-look, up), 0.0, 1.0), 4.0);
	vec2 hit = at.xz + back.xz * min(5.2 / back.y, 30.0);
	vec3 dusk = mix(vec3(0.60, 0.24, 0.20), vec3(0.10, 0.06, 0.19), smoothstep(0.03, 0.42, back.y));
	vec3 sky = mix(dusk, night(hit, 1.0), smoothstep(0.25, 0.6, back.y));
	float glint = pow(max(dot(back, normalize(vec3(0.35, 0.55, -0.75))), 0.0), 700.0);
	ALBEDO = mix(vec3(0.02, 0.30, 0.34), sky + vec3(1.0, 0.75, 0.45) * glint * 1.5, clamp(mirror * 1.5, 0.0, 1.0));
	ALPHA = clamp(mirror + 0.08 + glint * 0.6, 0.0, 0.92);
}
