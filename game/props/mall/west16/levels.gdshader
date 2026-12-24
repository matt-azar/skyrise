shader_type spatial;
render_mode unshaded;
// Rows of little lamps that follow the music.

uniform float levels[14];

void fragment() {
	vec2 grid = UV * vec2(14.0, 12.0);
	vec2 cell = floor(grid);
	vec2 inside = abs(fract(grid) - 0.5);
	float lamp = step(inside.x, 0.38) * step(inside.y, 0.3);
	float height = (11.0 - cell.y + 0.5) / 12.0;
	float on = step(height, levels[clamp(int(cell.x), 0, 13)]);
	vec3 tint = mix(vec3(0.1, 0.9, 0.8), vec3(1.0, 0.35, 0.65), smoothstep(0.35, 0.85, height));
	ALBEDO = lamp * tint * mix(0.07, 1.5, on) + vec3(0.008, 0.008, 0.012);
}
