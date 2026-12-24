shader_type spatial;
// The doubloon. It makes its own light: "untouchable and immaculate to any foulness,
// it still preserved its Quito glow".
render_mode unshaded;

uniform sampler2D normals : filter_linear_mipmap_anisotropic;
uniform sampler2D tones : filter_linear_mipmap_anisotropic;
uniform sampler2D normals_you : filter_linear_mipmap_anisotropic;
uniform sampler2D tones_you : filter_linear_mipmap_anisotropic;
/// 1 when the reader is the player.
uniform float you = 0.0;
/// Where the light falls from, in the coin's own directions.
uniform vec3 light = vec3(-0.5, 0.6, 0.6);
uniform float level = 0.55;

varying vec3 eye;

void vertex() {
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}

vec3 slope(sampler2D from, vec2 at) {
	vec2 flat_ = texture(from, at).xy * 2.0 - 1.0;
	return vec3(flat_, sqrt(max(0.0, 1.0 - dot(flat_, flat_))));
}

void fragment() {
	vec3 n = normalize(mix(slope(normals, UV), slope(normals_you, UV), you));
	vec3 tone = mix(texture(tones, UV).rgb, texture(tones_you, UV).rgb, you);
	vec3 way = normalize(light);
	vec3 look = normalize(eye);
	vec3 gold = vec3(0.92, 0.58, 0.16);
	float lit = clamp(dot(n, way), 0.0, 1.0);
	float shine = pow(clamp(dot(n, normalize(way + look)), 0.0, 1.0), 26.0);
	float second = pow(clamp(dot(reflect(-look, n), normalize(vec3(0.7, -0.35, 0.6))), 0.0, 1.0), 5.0);
	float sky = 0.5 + 0.5 * n.y;
	vec3 color = gold * (0.10 + 0.10 * sky + 0.62 * lit) * (1.0 - 0.62 * tone.r);
	color += vec3(1.0, 0.8, 0.45) * shine * (0.35 + 0.5 * tone.g);
	color += gold * second * 0.22;
	color *= level;
	color += vec3(1.6, 0.85, 0.3) * tone.b * you * (0.8 + 0.2 * sin(TIME * 0.7));
	ALBEDO = color;
}
