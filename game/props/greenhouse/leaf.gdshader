shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves made by Flora. The vertex color is the paint, and its alpha is how far
// the point moves in a draft.

uniform float gloss : hint_range(0.0, 1.0) = 0.45;
uniform float sway = 1.0;
uniform float glow = 0.0;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.9 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat) + 0.4 * sin(beat * 2.3 + at.y), 0.3 * sin(beat * 1.7), cos(beat * 0.8));
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a * sway * 0.03;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (FRONT_FACING ? 1.0 : 1.15);
	ROUGHNESS = 1.0 - gloss;
	SPECULAR = 0.35;
	BACKLIGHT = ALBEDO * 0.55;
	EMISSION = ALBEDO * glow;
}
