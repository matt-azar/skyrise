shader_type spatial;
// White words on white paper. They shine only when the page is seen aslant.
render_mode unshaded, cull_disabled;

#include "bower_white.gdshaderinc"

uniform float slant = 1.0; // 0 for a card that can be read from anywhere.
uniform sampler2D words : source_color, filter_linear_mipmap_anisotropic;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float ink = 1.0 - texture(words, UV).r;
	float square = abs(dot(normalize(facing), normalize(CAMERA_POSITION_WORLD - at)));
	float seen = mix(0.62, smoothstep(0.82, 0.52, square), slant);
	vec3 color = vec3(0.83) * (1.0 - ink * (0.012 + 0.75 * seen));
	ALBEDO = white(color, normalize(facing), at);
}
