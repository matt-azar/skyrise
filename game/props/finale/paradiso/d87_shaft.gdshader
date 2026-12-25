shader_type spatial;
// The light that falls from the opening, hardly there.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.8, 0.87, 1.0);
uniform float energy = 0.085;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float turn = UV.x * 6.2832;
	float streak = 0.55 + 0.25 * sin(turn * 7.0 + TIME * 0.07) + 0.2 * sin(turn * 17.0 - TIME * 0.05);
	float soft = pow(abs(dot(normalize(facing), normalize(CAMERA_POSITION_WORLD - at))), 1.6);
	ALBEDO = color * energy * streak * soft * smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALPHA = smoothstep(1.5, 6.0, distance(CAMERA_POSITION_WORLD, at));
}
