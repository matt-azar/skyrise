shader_type spatial;
// The Porthole's thick glass, from either side.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "pool_water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float rim = smoothstep(0.06, 0.0, min(UV.x, 1.0 - UV.x)) + smoothstep(0.03, 0.0, min(UV.y, 1.0 - UV.y));
	bool dry = FRONT_FACING;
	float water = dry ? 0.0 : water_between(eye, at);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.06;
	SPECULAR = dry ? 0.4 : 0.0;
	EMISSION = dry ? vec3(0.05, 0.26, 0.30) * (0.5 + rim) : DEEP * 0.8;
	ALPHA = dry ? clamp(0.06 + edge * 0.35 + rim * 0.35, 0.0, 0.8) : clamp(0.35 + water * 0.12, 0.0, 0.9);
}
