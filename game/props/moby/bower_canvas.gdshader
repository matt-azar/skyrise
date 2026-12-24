shader_type spatial;
// White paint on a white canvas. By day it is nearly nothing. When the lamp is low its light
// comes from the side and finds every edge of the brush.
render_mode unshaded;

#include "bower_white.gdshaderinc"

uniform sampler2D paint : filter_linear_mipmap;
uniform vec2 texel = vec2(0.005, 0.005);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float thick = texture(paint, UV).r;
	float side = texture(paint, UV - vec2(texel.x, 0.0)).r - texture(paint, UV + vec2(texel.x, 0.0)).r;
	float over = texture(paint, UV - vec2(0.0, texel.y)).r - texture(paint, UV + vec2(0.0, texel.y)).r;
	float weave = 0.012 * sin(UV.x * 900.0) * sin(UV.y * 1100.0);
	vec3 color = vec3(0.80 + weave) + thick * 0.015 - (side + over) * 0.035;
	vec3 day = white(color, facing, at);
	vec3 night = vec3(0.10, 0.11, 0.13) + vec3(0.62, 0.60, 0.54) * thick * 0.75 + vec3(0.9) * (side * 0.8 + over * 0.45);
	ALBEDO = mix(day, max(night, vec3(0.03)), dusk);
}
