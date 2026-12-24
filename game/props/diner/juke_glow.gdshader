// The lit card behind the records: a burst of rays with stars, and a slow tide of color.
shader_type spatial;
render_mode unshaded;

uniform float level = 0.0;
uniform float wide = 1.5;

void fragment() {
	vec2 p = (UV - vec2(0.5, 1.0)) * vec2(wide, 1.0);
	float angle = atan(p.x, -p.y);
	float far = length(p);
	float ray = smoothstep(-0.12, 0.12, sin(angle * 18.0));
	vec3 cream = vec3(1.0, 0.72, 0.36);
	vec3 tide = mix(vec3(0.95, 0.14, 0.26), vec3(0.05, 0.55, 0.55), 0.5 + 0.5 * sin(TIME * 0.21 + far * 2.0));
	vec3 color = mix(tide, cream, ray * 0.75);
	vec2 grid = UV * vec2(wide, 1.0) * 6.0;
	vec2 cell = floor(grid);
	vec2 off = abs(fract(grid) - 0.5);
	float chance = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	float glint = smoothstep(0.012, 0.0, off.x * off.y) * smoothstep(0.38, 0.0, max(off.x, off.y)) * step(0.72, chance);
	color += glint * (0.5 + 0.5 * sin(TIME * 1.7 + chance * 40.0));
	ALBEDO = color * (0.34 + 0.3 * level) * (1.0 - 0.45 * far);
}
