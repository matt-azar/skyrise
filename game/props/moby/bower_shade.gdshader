shader_type spatial;
// Shadows of other things. Each sheet of the MultiMesh takes one of eight from a picture.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

#include "bower_white.gdshaderinc"

uniform sampler2D shapes : filter_linear_mipmap;

varying vec3 at;
varying flat float cell;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cell = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 uv = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + clamp(UV, 0.004, 0.996)) / vec2(4.0, 2.0);
	float dark = texture(shapes, uv).r;
	ALBEDO = vec3(0.30, 0.32, 0.36) * mix(1.0, 0.2, dusk);
	// They stay when the things have gone.
	ALPHA = dark * mix(0.30, 0.13, blank) * (1.0 - 0.6 * dusk);
}
