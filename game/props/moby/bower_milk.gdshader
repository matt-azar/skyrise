shader_type spatial;
// "a midnight sea of milky whiteness", 2.5 m across.
render_mode unshaded;

#include "bower_white.gdshaderinc"

uniform float swell = 0.2;
uniform float clock = 0.0;

varying vec3 at;
varying vec3 facing;

float sea(vec2 p) {
	float wave = sin(dot(p, vec2(0.94, 0.34)) * 7.0 - clock * 1.5) * 0.55 + sin(dot(p, vec2(0.6, -0.8)) * 11.0 - clock * 1.9 + 1.0) * 0.25 + sin(dot(p, vec2(0.99, 0.1)) * 19.0 - clock * 2.6) * 0.12;
	return wave * smoothstep(1.27, 0.85, length(p)) * 0.055 * swell;
}

void vertex() {
	vec2 p = VERTEX.xz;
	VERTEX.y += sea(p);
	float e = 0.02;
	facing = normalize(vec3(sea(p - vec2(e, 0)) - sea(p + vec2(e, 0)), 2.0 * e, sea(p - vec2(0, e)) - sea(p + vec2(0, e))));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 up = normalize(facing);
	vec3 back = normalize(CAMERA_POSITION_WORLD - at);
	float shine = pow(clamp(dot(up, normalize(back + vec3(-0.5, 0.9, 0.3))), 0.0, 1.0), 40.0);
	vec3 color = vec3(0.83, 0.83, 0.81) * (0.80 + 0.35 * (up.y - 0.75) - 0.32 * up.x) + shine * 0.10;
	ALBEDO = white(color, vec3(0.0, 1.0, 0.0), at);
}
