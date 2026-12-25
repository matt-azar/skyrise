shader_type spatial;
// The splendor round the angel, and the shafts of sun over the terrace. The quad turns to the eye.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.74, 0.42);

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = normalize(CAMERA_POSITION_WORLD - at);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	at += (side * VERTEX.x + cross(to, side) * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float rays = 0.55 + 0.25 * sin(a * 13.0 + TIME * 0.11) * sin(a * 7.0 - TIME * 0.07) + 0.2 * sin(a * 29.0 - TIME * 0.05);
	float ring = exp(-pow(abs((r - 0.55) * 14.0), 2.0)) * 0.10;
	ALBEDO = color * (exp(-r * 5.5) * 0.75 + exp(-r * 2.6) * 0.20 * rays + ring * rays) * smoothstep(1.0, 0.7, r) * strength;
	ALPHA = 1.0;
}
