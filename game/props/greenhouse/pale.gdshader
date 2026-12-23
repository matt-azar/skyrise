shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_always;
// Plants raised with the lamps off: thin as wax paper, with a little light of
// their own. The vertex color works as in leaf.gdshader.

uniform float glow = 0.75;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.5 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat), 0.3 * sin(beat * 1.7), cos(beat * 0.8));
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a * 0.03;
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = paint;
	ROUGHNESS = 0.35;
	SPECULAR = 0.5;
	BACKLIGHT = paint * 0.8;
	EMISSION = paint * vec3(0.72, 0.9, 1.0) * glow * (0.35 + edge * edge);
	ALPHA = 0.55 + 0.4 * edge;
}
