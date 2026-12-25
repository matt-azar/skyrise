shader_type spatial;
render_mode unshaded, cull_disabled;
// The open pages of a painted book. Its picture's alpha is half where gold leaf lies: tools/finale/d90_book.py.
#include "d90_light.gdshaderinc"

uniform sampler2D page : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	vec4 seen = texture(page, UV);
	float leaf = clamp((1.0 - seen.a) * 2.0, 0.0, 1.0);
	// The leaf stands a little proud of the page, burnished round.
	vec3 color = mix(seen.rgb, vec3(1.0, 0.50, 0.12), leaf);
	float open = clamp(COLOR.r, 0.0, 1.0);
	vec3 sent = d90_shade(at, n, view, color, leaf * 0.8, mix(0.75, 0.3, leaf), open);
	ALBEDO = sent + seen.rgb * 0.16 * open; // Parchment holds light, so that it can be read in the half shade.
}
