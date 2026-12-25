shader_type spatial;
// Tufts of grass. Their light is worked out where they stand, once for each point.
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
#include "p86_day.gdshaderinc"

varying vec3 color;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 ground = ground_at(VERTEX.xz);
	float up = UV.y;
	VERTEX.y -= up * 0.10 * ground.g;
	VERTEX += windy(VERTEX, 0.13, TIME) * up * up;
	float tone = INSTANCE_CUSTOM.a;
	vec3 deep = mix(vec3(0.040, 0.085, 0.014), vec3(0.060, 0.100, 0.018), tone);
	vec3 tip = mix(vec3(0.110, 0.270, 0.040), vec3(0.240, 0.340, 0.055), fract(tone * 7.0 + COLOR.r));
	vec3 grass = mix(deep, tip, up);
	float sunny = sun_at(vec3(VERTEX.x, top, VERTEX.z), 0.0);
	vec3 view = normalize(VERTEX - CAMERA_POSITION_WORLD);
	float through = pow(max(dot(view, finale_key_b.xyz), 0.0), 2.0);
	float open = ground.b * mix(0.35, 1.0, up);
	vec3 light = finale_sky.rgb * open * open * 1.1 + finale_key_b_color.rgb * sunny * mix(0.12, 0.62, up) * (0.65 + 0.9 * through) + finale_key(finale_key_a, finale_key_a_color.rgb, VERTEX, vec3(0.0, 1.0, 0.0), 0.5) * mix(0.2, 0.8, up);
	color = grass * light * mix(vec3(1.0), vec3(1.15, 1.1, 0.8), through * sunny);
}

void fragment() {
	ALBEDO = color;
}
