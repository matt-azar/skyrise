shader_type spatial;
// A slate with a chalk drawing that comes on from left to right as it is written, or
// goes as it is wiped.

uniform sampler2D drawing : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float shown = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	vec3 chalk = texture(drawing, UV).rgb;
	float edge = UV.x * 0.86 + 0.14 * soft(UV * vec2(9.0, 14.0));
	float on = 1.0 - smoothstep(shown * 1.03 - 0.02, shown * 1.03, edge);
	float haze = soft(UV * vec2(3.0, 5.0)) * soft(UV * vec2(11.0, 7.0) + 3.0);
	ALBEDO = vec3(0.035, 0.040, 0.044) + haze * 0.035 + chalk * (0.06 + 0.86 * on);
	ROUGHNESS = 0.92;
	EMISSION = chalk * on * 0.05;
}
