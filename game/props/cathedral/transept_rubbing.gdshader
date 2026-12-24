shader_type spatial;
// Paper over a brass. Wax takes on what stands proud, wherever it was rubbed.
uniform sampler2D plate : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wax : filter_linear, repeat_disable;
uniform vec3 color : source_color = vec3(0.03, 0.027, 0.03);
uniform float glow = 0.12;

void fragment() {
	float proud = smoothstep(0.35, 0.62, texture(plate, UV).g);
	float rubbed = texture(wax, UV).r;
	vec2 cell = floor(UV * vec2(420.0, 945.0));
	float tooth = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float soft = fract(sin(dot(floor(cell / 3.0), vec2(26.65, 9.13))) * 23421.631);
	float need = 0.12 + 0.5 * tooth * tooth + 0.16 * soft; // The paper's tooth shows until the wax is thick.
	float taken = smoothstep(need, need + 0.25, rubbed) * mix(0.1, 1.0, proud);
	vec3 paper = vec3(0.77, 0.71, 0.58) * (0.95 + 0.05 * soft);
	ALBEDO = mix(paper, color, taken * 0.94);
	EMISSION = ALBEDO * glow;
	ROUGHNESS = mix(0.95, 0.55, taken);
}
