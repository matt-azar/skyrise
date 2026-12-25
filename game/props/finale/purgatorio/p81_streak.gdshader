shader_type spatial;
// A voice that flies past, seen as a line of light: UV.x runs from the tail to the head. UV2.x is 1 for the glow round the head.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shut = 0.0;
uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.90, 0.72);

varying float far;
varying float glow;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	far = length(to);
	glow = UV2.x;
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	float head = UV.x;
	at += normalize(cross(along, to) + vec3(1e-12)) * (UV.y * 2.0 - 1.0) * (0.02 + 0.30 * head * head * sqrt(max(1.0 - head, 0.0)) + far * 0.0025);
	at.y += sin(head * 9.0 + TIME * 5.0) * 0.10 * (1.0 - head);
	if (glow > 0.5) {
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
		at = MODEL_MATRIX[3].xyz - along * 0.12 + (right * (UV.x * 2.0 - 1.0) + cross(normalize(to), right) * (UV.y * 2.0 - 1.0)) * (0.55 + far * 0.006);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float tail = pow(abs(UV.x), 3.0) * smoothstep(1.0, 0.94, UV.x);
	float light = tail * (pow(abs(across), 6.0) * 3.0 + pow(abs(across), 2.0) * 0.4) * (0.88 + 0.12 * sin(UV.x * 60.0 - TIME * 30.0));
	if (glow > 0.5) {
		float r = length(UV * 2.0 - 1.0);
		light = (exp(-r * r * 60.0) * 2.5 + exp(-r * 4.5) * 0.5) * smoothstep(1.0, 0.7, r);
	}
	ALBEDO = color * light * strength;
	ALPHA = mix(0.55, 1.0, shut);
}
