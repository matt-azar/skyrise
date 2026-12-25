shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves from tools/cathedral/cloister_garden.py. The point's color is the paint, and its alpha is
// how far it moves in a draft. A thirsty plant hangs over and goes the color of straw.

instance uniform float thirst = 0.0;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.8 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat) + 0.4 * sin(beat * 2.3 + at.y), 0.3 * sin(beat * 1.7), cos(beat * 0.8));
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a * 0.012;
	float high = max(VERTEX.y, 0.0);
	float way = at.x * 2.3 + at.z * 3.1; // Changes slowly, or it would tear leaves apart.
	VERTEX.xz += vec2(cos(way), sin(way)) * high * high * 0.7 * thirst;
	VERTEX.y -= high * 0.26 * thirst;
}

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2)) * (FRONT_FACING ? 1.0 : 1.15);
	float gray = dot(paint, vec3(0.3, 0.6, 0.1));
	ALBEDO = mix(paint, vec3(1.15, 0.95, 0.5) * (gray * 0.75 + 0.01), thirst * 0.5);
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
	BACKLIGHT = ALBEDO * 0.5;
}
