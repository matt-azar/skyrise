shader_type spatial;
// The surface of a bath: clear, faintly green, never quite still.
render_mode cull_disabled, shadows_disabled;

uniform float stir = 1.0;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz * 26.0;
	float t = TIME * 1.6;
	vec2 slope = vec2(cos(at.x + t) + 0.6 * cos(at.x * 1.7 - at.y * 1.3 - t * 1.4), cos(at.y * 1.1 - t * 0.9) + 0.6 * cos(at.y * 1.9 + at.x + t * 1.2));
	vec3 up = normalize(vec3(-slope.x, 40.0 / max(stir, 0.05), -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = vec3(0.36, 0.52, 0.48);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	ALPHA = 0.5;
}
