shader_type spatial;
// A voice that flies past, seen as a line of light: UV.x runs from the tail to the head.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shut = 0.0;
uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.90, 0.72);

varying float far;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	far = length(to);
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	float head = UV.x;
	at += normalize(cross(along, to)) * (UV.y * 2.0 - 1.0) * (0.02 + 0.16 * head * head + far * 0.0025);
	at.y += sin(head * 9.0 + TIME * 5.0) * 0.10 * (1.0 - head);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float tail = pow(UV.x, 3.0) * smoothstep(1.0, 0.97, UV.x);
	float light = tail * (pow(across, 6.0) * 3.0 + pow(across, 2.0) * 0.4) * (0.8 + 0.3 * sin(UV.x * 80.0 - TIME * 30.0));
	ALBEDO = color * light * strength;
	ALPHA = mix(0.55, 1.0, shut);
}
