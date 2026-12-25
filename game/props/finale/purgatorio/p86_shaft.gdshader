shader_type spatial;
// The low sun between the trees: long soft beams with motes in them.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float strength = 0.075;

varying vec3 at;
varying float soft;

void vertex() {
	// The beam lies along Z and turns about itself to face the eye.
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 way = normalize(MODEL_MATRIX[2].xyz);
	vec3 from = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * VERTEX.z;
	vec3 side = normalize(cross(way, CAMERA_POSITION_WORLD - from) + vec3(1e-12));
	at = from + side * VERTEX.x * length(MODEL_MATRIX[0].xyz);
	soft = smoothstep(1.5, 7.0, distance(at, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float streak = 0.65 + 0.35 * sin(UV.x * 17.0 + at.z * 0.3) * sin(UV.x * 41.0 + 1.0);
	float ends = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.6, UV.y);
	float body = exp(-across * across * 4.0) * (1.0 - across) * streak * ends;
	ALBEDO = finale_key_b_color.rgb * body * soft * strength * (0.85 + 0.15 * sin(TIME * 0.4 + at.x));
}
