shader_type spatial;
// Chalk, wool, salt, marble and feathers in the white room.
render_mode unshaded, cull_disabled;

#include "bower_white.gdshaderinc"

uniform float stir = 0.0; // For cloth: how hard the air moves it.
uniform float beat = 0.0;
uniform float hang = 0.0; // 1 for a robe, 2 for a flag.
uniform float gloss = 0.0;
uniform float grain = 0.03;
uniform float flat_color = 0.0; // For meshes without colors in their points.

varying vec3 at;
varying vec3 facing;

void vertex() {
	if (hang > 1.5) {
		float free = COLOR.a;
		VERTEX.z += sin(free * 7.0 - TIME * 2.6) * 0.10 * free * (0.4 + stir) + sin(free * 13.0 - TIME * 3.9 + VERTEX.y * 3.0) * 0.03 * free;
		VERTEX.y -= free * free * 0.30 * (1.0 - stir * 0.7);
		NORMAL = normalize(NORMAL + vec3(cos(free * 7.0 - TIME * 2.6) * 0.5 * free, 0.0, 0.0));
	} else if (hang > 0.5) {
		float free = COLOR.a;
		VERTEX.z += free * (sin(beat * 11.0 - free * 6.0) * 0.20 + 0.05 * sin(beat * 23.0 + VERTEX.x * 8.0)) * stir;
		VERTEX.x += free * sin(beat * 7.0 - free * 4.0) * 0.04 * stir;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float speck(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 up = FRONT_FACING ? facing : -facing;
	float dust = 1.0 - grain * speck(floor(at * 260.0)) * smoothstep(7.0, 1.0, distance(at, CAMERA_POSITION_WORLD));
	vec3 back = normalize(CAMERA_POSITION_WORLD - at);
	float shine = pow(clamp(dot(up, normalize(back + vec3(-0.4, 0.8, 0.4))), 0.0, 1.0), 60.0) * gloss;
	vec3 color = flat_color > 0.0 ? vec3(flat_color) : COLOR.rgb;
	ALBEDO = white(color * dust + shine * 0.12, up, at);
}
