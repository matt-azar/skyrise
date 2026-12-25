shader_type spatial;
// Old paper. Held to the light it shows the lines of the mold it was made in, and the maker's mark.

uniform sampler2D marks : filter_linear_mipmap, repeat_disable; // Seven in a row
uniform sampler2D parchment : source_color, filter_linear_mipmap, repeat_enable;
uniform float which = 0.0;
uniform float through = 0.0; // 1 when it lies on the lit glass
uniform vec3 tint : source_color = vec3(0.9, 0.85, 0.72);

void fragment() {
	vec3 skin = texture(parchment, UV * 0.6 + which * 0.17).rgb * tint;
	float laid = 0.5 + 0.5 * sin(UV.y * 520.0);
	float chain = smoothstep(0.03, 0.0, abs(fract(UV.x * 6.0) - 0.5));
	float mark = texture(marks, vec2((clamp((UV.x - 0.5) * 1.25 + 0.5, 0.0, 1.0) + which) / 7.0, clamp((UV.y - 0.5) * 1.25 + 0.5, 0.0, 1.0))).r;
	float cloud = texture(parchment, UV * 0.9 + 0.3).g;
	vec3 lit = vec3(1.0, 0.86, 0.6) * (0.42 + 0.22 * cloud + 0.05 * laid + 0.1 * chain + 0.5 * mark);
	ALBEDO = skin * (1.0 - through);
	EMISSION = lit * through + skin * 0.1 * (1.0 - through);
	ROUGHNESS = 0.9;
}
