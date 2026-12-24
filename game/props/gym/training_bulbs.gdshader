shader_type spatial;
// A board of little round bulbs. `dots` says how bright and what color each one is.

uniform sampler2D dots : source_color, filter_nearest, repeat_disable;
uniform vec2 grid = vec2(40.0, 9.0);
uniform vec3 off_color : source_color = vec3(0.10, 0.075, 0.05);
uniform vec3 back_color : source_color = vec3(0.022, 0.022, 0.028);
uniform float glow = 2.6;

void fragment() {
	vec2 at = UV * grid;
	vec2 inside = fract(at) - 0.5;
	vec3 lit = texture(dots, (floor(at) + 0.5) / grid).rgb;
	float far = clamp(length(fwidth(at)) * 1.1, 0.0, 1.0);
	float soft = max(fwidth(inside.x) + fwidth(inside.y), 0.02);
	soft = min(soft, 0.5);
	float bulb = 1.0 - smoothstep(0.40 - soft, 0.40 + soft, length(inside));
	bulb = mix(bulb, 0.55, smoothstep(0.5, 1.0, far));
	float hot = 1.0 - smoothstep(0.0, 0.4, length(inside));
	float on = max(lit.r, max(lit.g, lit.b));
	ALBEDO = mix(back_color, off_color, bulb);
	EMISSION = lit * bulb * (0.65 + 0.7 * hot) * glow * step(0.02, on);
	ROUGHNESS = mix(0.85, 0.2, bulb);
}
