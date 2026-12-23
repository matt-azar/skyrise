shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Thick parts of plants, made by GreenhouseFlesh. UV and UV2.x hold the color of
// the far side, UV2.y how much of the glow a point takes, and the vertex
// color's alpha how far it moves.

instance uniform float lit = 0.0;
instance uniform float tremble = 0.0;
instance uniform float sway = 0.4;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.9 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat), 0.3 * sin(beat * 1.7), cos(beat * 0.8)) * sway * 0.03;
	push += vec3(sin(TIME * 71.0 + at.y * 40.0), sin(TIME * 83.0 + at.x * 50.0), cos(TIME * 64.0 + at.y * 30.0)) * tremble * 0.012;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a;
}

void fragment() {
	vec3 paint = FRONT_FACING ? COLOR.rgb : vec3(UV, UV2.x);
	ALBEDO = pow(paint, vec3(2.2));
	ROUGHNESS = 0.48;
	SPECULAR = 0.4;
	BACKLIGHT = ALBEDO * 0.45;
	EMISSION = ALBEDO * lit * UV2.y;
}
