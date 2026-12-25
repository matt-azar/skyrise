shader_type spatial;
// The light that falls where somebody is meant to kneel. An open cone, seen from both sides.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.93, 0.78);
uniform float strength = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float thick = pow(abs(dot(normalize(facing), view)), 2.2);
	float a = UV.x * TAU;
	float streaks = 0.7 + 0.3 * sin(a * 7.0 + TIME * 0.12) * sin(a * 13.0 - TIME * 0.09);
	float near = smoothstep(0.8, 3.5, distance(CAMERA_POSITION_WORLD, at));
	ALBEDO = color * strength;
	ALPHA = clamp(thick * streaks * near * mix(0.05, 0.16, pow(abs(UV.y), 2.0)) * smoothstep(0.0, 0.25, UV.y), 0.0, 1.0);
}
