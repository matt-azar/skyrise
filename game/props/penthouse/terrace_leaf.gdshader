shader_type spatial;
render_mode cull_disabled;
// Leaves and grass. The vertex color is the leaf's own color, and its alpha is
// how far the wind may push that point.

uniform float wind = 1.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.55;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + root.x * 0.3 + root.z * 0.2);
	float push = sin(TIME * 1.5 + at.x * 1.7 + at.z * 1.1) * 0.035 + sin(TIME * 4.1 + at.x * 6.0 + at.y * 5.0) * 0.007;
	vec3 way = (inverse(MODEL_MATRIX) * vec4(0.8, 0.0, 0.6, 0.0)).xyz;
	VERTEX += way * push * gust * wind * COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = gloss;
	SPECULAR = 0.3;
	// Lit from the side that is seen, whichever way a leaf is turned.
	NORMAL = dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL;
	BACKLIGHT = COLOR.rgb * 0.35;
}
