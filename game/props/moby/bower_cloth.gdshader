shader_type spatial;
// The mat on the loom. Each row of the picture is a row of woof, in two dots: the ground yarn,
// the figure's yarn and how the sword struck; then where the figure begins and ends.
render_mode cull_disabled;

#include "bower_sun.gdshaderinc"

uniform sampler2D rows : filter_nearest, repeat_disable;
uniform float count = 48.0;
uniform float woven = 0.0;
uniform vec4 next_row = vec4(-1.0); // From, to and yarn of the row on the shuttle.
uniform float ground = 0.0;
uniform vec3 yarns[5] : source_color;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	const float WARP = 44.0;
	float warp = UV.x * WARP;
	float strand = abs(fract(warp) - 0.5) * 2.0;
	float number = floor(warp);
	vec3 rope = yarns[0] * (0.75 + 0.25 * fract(sin(number * 7.7) * 91.0));
	float up = (1.0 - UV.y) * count; // Rows are laid from the bottom.
	vec4 look = texelFetch(rows, ivec2(0, int(clamp(up, 0.0, count - 1.0))), 0);
	up += (look.b - 0.5) * 0.9 * (UV.x - 0.5); // Struck slantingly, or crookedly
	float row = floor(up);
	if (row < woven) {
		look = texelFetch(rows, ivec2(0, int(clamp(row, 0.0, count - 1.0))), 0);
		vec2 ends = texelFetch(rows, ivec2(1, int(clamp(row, 0.0, count - 1.0))), 0).rg;
		int yarn = int((UV.x > ends.x && UV.x < ends.y ? look.g : look.r) * 255.0 + 0.5);
		vec3 color = yarns[clamp(yarn, 0, 4)];
		float across = abs(fract(up) - 0.5) * 2.0;
		bool over = mod(number + row, 2.0) < 0.5;
		float round_ = over ? sqrt(max(1.0 - across * across * 0.95, 0.0)) * (0.7 + 0.3 * (1.0 - strand)) : 0.35 + 0.2 * (1.0 - strand);
		ALBEDO = mix(rope, color, over ? 1.0 : 0.72) * (0.35 + 0.75 * round_);
	} else if (row < woven + 1.0 && UV.x > next_row.x && UV.x < next_row.y) {
		// What the shuttle is about to do
		if (abs(fract(up) - 0.5) > 0.22) {
			discard;
		}
		ALBEDO = yarns[clamp(int(next_row.z), 0, 4)] * 0.9;
	} else {
		if (strand > 0.42) {
			discard;
		}
		ALBEDO = rope * (1.05 - strand * 1.2);
	}
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = ALBEDO * (SUN_COLOR * sunlight(world, world.y - ground) * 0.8 + 0.10);
}
