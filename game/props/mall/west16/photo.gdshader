shader_type spatial;
// A photograph on paper: printed too dark or too warm if the machine was, still
// coming up in its tray, or an orange negative.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 cut = vec4(0.0, 0.0, 1.0, 1.0); // Where on the sheet, for those that share one.
uniform float border = 0.04;
uniform float shape = 1.333; // Width by height of the paper.
uniform float warm = 0.0;
uniform float dark = 0.0;
uniform float grey = 0.0;
uniform float negative = 0.0;
uniform float come_up = 1.0;
uniform float glow = 0.12;
uniform vec3 paper : source_color = vec3(0.95, 0.94, 0.9);
uniform vec3 safelight : source_color = vec3(1.0);

void fragment() {
	vec2 edge = vec2(border / shape, border);
	vec2 at = (UV - edge) / (1.0 - 2.0 * edge);
	vec3 c = texture(picture, cut.xy + clamp(at, 0.003, 0.997) * cut.zw).rgb;
	c *= vec3(1.0 + warm * 0.55, 1.0 + warm * 0.06, 1.0 - warm * 0.6);
	c = pow(clamp(c, 0.0, 1.0), vec3(exp2(dark * 1.5))) * (1.0 - max(dark, 0.0) * 0.4);
	float light = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(clamp((light - 0.04) * 1.25, 0.0, 1.0)), grey);
	c = mix(c, vec3(1.0, 0.62, 0.34) * (1.05 - c * vec3(0.95, 0.85, 0.8)), negative);
	c = mix(paper, c, come_up);
	float inside = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	c = mix(mix(paper, vec3(0.02), negative), c, inside) * safelight;
	ALBEDO = c;
	ROUGHNESS = 0.35;
	EMISSION = c * glow;
}
