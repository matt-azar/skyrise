shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Petals made by MoonBloom. Each point knows the way from closed to open, so a
// flower opens without a skeleton: CUSTOM0 is the offset and the flower's turn
// to open (0 to 1), CUSTOM1 the change of its normal.

uniform vec3 glow_color : source_color = vec3(0.62, 0.77, 1.0);
uniform float gloss = 0.4;
uniform float strength = 2.2;
instance uniform float open = 0.0;
instance uniform float glow = 0.0;
instance uniform vec4 pulse = vec4(0.0); // A ring of extra light: middle and radius.

varying float extra;

void vertex() {
	float part = smoothstep(CUSTOM0.w * 0.55, CUSTOM0.w * 0.55 + 0.45, open);
	VERTEX += CUSTOM0.xyz * part;
	NORMAL = normalize(NORMAL + CUSTOM1.xyz * part);
	extra = part * (1.0 + 2.2 * smoothstep(0.12, 0.0, abs(distance(VERTEX, pulse.xyz) - pulse.w)) * step(0.001, pulse.w));
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.9 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat) + 0.4 * sin(beat * 2.3 + at.y), 0.3 * sin(beat * 1.7), cos(beat * 0.8));
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a * 0.03;
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = paint;
	ROUGHNESS = 1.0 - gloss;
	SPECULAR = 0.35;
	BACKLIGHT = paint * 0.4;
	EMISSION = paint * paint * glow_color * glow * extra * strength;
}
