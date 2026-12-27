shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A chasuble in the color of the day. tools/cathedral/cloister_finds.py made its map from a scan: red is how
// light the cloth is, green where the gold bands and the cross lie, and blue the lining.

uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform vec3 cloth : source_color = vec3(0.8, 0.78, 0.7);

void fragment() {
	vec3 at = texture(map, UV).rgb;
	float gold = smoothstep(0.3, 0.7, at.g);
	float lining = smoothstep(0.3, 0.7, at.b);
	vec3 plain = mix(cloth, cloth * 0.55 + vec3(0.03, 0.025, 0.018), lining) * (0.35 + at.r * 1.05);
	vec3 band = mix(vec3(0.20, 0.09, 0.02), vec3(0.76, 0.49, 0.16), at.r);
	ALBEDO = mix(plain, band, gold);
	METALLIC = 0.55 * gold;
	ROUGHNESS = mix(0.72, 0.42, gold);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
}
