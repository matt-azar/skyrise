shader_type spatial;
// Water in the white room's bathroom: clear, pale blue, never quite still.
render_mode cull_disabled, shadows_disabled;

uniform float stir = 1.0;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz * 22.0;
	float t = TIME * 1.3;
	vec2 slope = vec2(cos(at.x + t) + 0.5 * cos(at.x * 1.8 - at.y * 1.2 - t * 1.3), cos(at.y * 1.1 - t * 0.8) + 0.5 * cos(at.y * 1.7 + at.x + t * 1.1));
	vec3 up = normalize(vec3(-slope.x, 34.0 / max(stir, 0.05), -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = vec3(0.42, 0.6, 0.68);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	ALPHA = 0.5;
}
