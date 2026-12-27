shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Incense: a card of smoke that turns to the camera.
uniform float amount = 0.0;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 look = CAMERA_POSITION_WORLD - middle;
	vec3 side = normalize(vec3(look.z, 0.0, -look.x));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(middle + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y;
	float bend = (value(vec2(up * 3.0 - TIME * 0.5, 1.0)) - 0.5) * up * 0.7;
	float away = abs(UV.x - 0.5 + bend) / (0.06 + 0.3 * up);
	float curl = value(vec2(UV.x * 5.0 + bend * 4.0, up * 6.0 - TIME * 0.9));
	ALBEDO = vec3(0.45, 0.45, 0.48);
	ALPHA = amount * smoothstep(1.0, 0.1, away) * curl * smoothstep(0.0, 0.06, up) * smoothstep(1.0, 0.4, up) * 0.55;
}
