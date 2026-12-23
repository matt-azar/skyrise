shader_type spatial;
// The top of the touch pool. Only what it reflects is drawn: everything under
// it already looks wet and bent.
render_mode blend_premul_alpha, depth_draw_never, shadows_disabled;

#include "pool_ripples.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.10, 0.34, 0.34);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 slope = lean(world.xz, TIME);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.03;
	SPECULAR = 0.16;
	// Lamps and windows, broken up by the ripples.
	vec3 back = reflect(normalize(world - CAMERA_POSITION_WORLD), up);
	float lamp = smoothstep(0.988, 0.998, dot(back, normalize(vec3(-0.25, 1.0, -0.42))));
	lamp += smoothstep(0.985, 0.998, dot(back, normalize(vec3(0.5, 1.0, -0.7))));
	// The meniscus is a bright line along the tiles.
	float rim = smoothstep(0.985, 1.0, UV.x);
	EMISSION = vec3(0.75, 0.95, 0.92) * (lamp * 0.15 + rim * 0.12) + tint * edge * 0.5;
	ALPHA = clamp(0.02 + edge * 0.6 + lamp * 0.12, 0.0, 0.8);
}
