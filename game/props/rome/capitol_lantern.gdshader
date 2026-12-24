shader_type spatial;
render_mode cull_disabled;
// A bronze drum pierced with walking men, for the side of a cylinder. The fire is inside.

uniform sampler2D men : filter_linear_mipmap, repeat_enable;
uniform float lit = 0.0;

void fragment() {
	vec2 at = vec2(UV.x, UV.y * 2.0);
	float hole = texture(men, at).r;
	float low = smoothstep(1.0, 0.1, at.y);
	float flutter = 0.86 + 0.14 * sin(TIME * 9.0 + sin(TIME * 5.3) * 2.0 + UV.x * 12.0);
	ALBEDO = mix(vec3(0.3, 0.2, 0.105), vec3(0.02, 0.012, 0.008), hole);
	METALLIC = 0.8 * (1.0 - hole);
	ROUGHNESS = 0.45;
	EMISSION = hole * lit * flutter * mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.62, 0.2), at.y) * 3.2;
}
