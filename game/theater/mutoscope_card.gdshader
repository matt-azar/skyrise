shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// One picture card out of a sheet of them, or the edges of a whole stack.

uniform sampler2D sheet : source_color, filter_linear;
uniform vec2 grid = vec2(16.0, 12.0);
uniform int card = 0;
uniform float lamp = 0.0;
uniform float edges = 0.0;
uniform float shift = 0.0;

void fragment() {
	vec3 paper = vec3(0.93, 0.8, 0.56);
	vec3 color;
	if (edges > 0.5) {
		float line = fract((UV.y + shift * 0.1) * 10.0);
		color = paper * mix(0.12, 0.5, line * line) * (1.0 - abs(UV.y - 0.5));
	} else {
		vec2 inset = (UV - 0.5) * 1.04 + 0.5;
		vec2 cell = vec2(float(card % int(grid.x)), float(card / int(grid.x)));
		float tone = texture(sheet, (cell + clamp(inset, 0.012, 0.988)) / grid).r;
		vec2 out_by = abs(inset - 0.5);
		tone = pow(tone, 1.35) * 1.1;
		float inside = step(max(out_by.x, out_by.y), 0.488);
		color = paper * mix(0.45, tone * 1.15, inside);
		if (!FRONT_FACING) {
			color = paper * 0.07;
		}
		float far = length((UV - vec2(0.5, 0.35)) * vec2(1.0, 0.9));
		color *= 1.15 - far * 0.95;
	}
	ALBEDO = color * mix(0.004, 1.5, lamp);
}
