shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A sheet of colored glass standing against the light, or a picture with a lamp behind it.

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0);
uniform float glow = 1.0;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0); // The part of the picture to show
uniform float streaks = 1.0; // How strongly the sheet's streaks show
uniform bool open = false; // Black surrounds are left out
uniform bool round = false;

void fragment() {
	vec3 seen = texture(sheet, cell.xy + UV * cell.zw).rgb;
	if ((open && max(seen.r, max(seen.g, seen.b)) < 0.0035) || (round && distance(UV, vec2(0.5)) > 0.497)) {
		discard;
	}
	ALBEDO = mix(vec3(0.6), seen, streaks) * color * glow;
}
