shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://game/props/pier/fun_house_maze.gdshaderinc"
// The maze's clear panes: a faint reflection, and the dirt that gives them away.
varying flat vec2 about;

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	about = UV;
}

void fragment() {
	float dust;
	vec3 seen = pane_color(int(about.x + 0.5), about.y, dust);
	float shine = 0.09 + 0.8 * pow(1.0 - abs(dot(normalize(place - eye).xz, normal_of(int(about.x + 0.5)))), 4.0);
	dust *= 0.35;
	ALPHA = clamp(shine + dust, 0.0, 1.0);
	ALBEDO = mix(seen, dust_color(place), dust / (shine + dust));
}
