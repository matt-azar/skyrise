shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/props/pier/fun_house_maze.gdshaderinc"
// Everything solid in the maze. UV2.x says what it is: 0 floor, 1 boards, 2 post, 3 mirror, 4 ceiling.
// UV holds the middle of a post, or the way and number of a pane's line.
varying flat vec2 about;
varying flat float part;

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	about = UV;
	part = UV2.x;
}

void fragment() {
	vec3 rd = normalize(place - eye);
	float far = distance(place, eye);
	if (part < 0.5) {
		ALBEDO = floor_color(place, far);
	} else if (part < 1.5) {
		ALBEDO = board_color(place, place.x + place.z, far);
	} else if (part < 2.5) {
		ALBEDO = post_color(place, about, normalize(place.xz - about), rd);
	} else if (part < 3.5) {
		float dust;
		vec3 seen = pane_color(int(about.x + 0.5), about.y, dust);
		ALBEDO = mix(seen * vec3(0.88, 0.94, 0.89), dust_color(place), dust);
	} else {
		ALBEDO = vec3(0.012, 0.014, 0.022) * power;
	}
}
