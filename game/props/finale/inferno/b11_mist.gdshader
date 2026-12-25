shader_type spatial;
// One skin of the bright mist in the middle of the shaft. Several stand inside one another, and what
// flies between them is pale or dark by how many of them are in front of it.
// Its points are on a tube: UV.x goes round, and `high` is how high they are over the entrance.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_clouds.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.27, 0.25, 0.36);
uniform vec3 bright : source_color = vec3(0.92, 0.9, 1.0);
uniform float strength = 1.0;
uniform float thick = 0.5;
uniform float turned = 0.0;
uniform float twist = 0.25; // How far it winds in each meter of height, in radians.
uniform float seed = 0.0;
uniform vec4 flash = vec4(0.0); // Lightning inside it: where, and how strong.

varying vec3 at;
varying vec3 facing;
varying float high;

void vertex() {
	high = VERTEX.y;
	VERTEX.xz += vec2(sin(high * 0.33 + turned), cos(high * 0.41 + turned * 1.3)) * 0.5;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float wound = UV.x * TAU - high * twist + turned; // The same all along a streak.
	vec2 circle = vec2(cos(wound), sin(wound));
	vec4 broad = clouds(vec3(circle.x * 3.1 + seed, high * 0.10 + TIME * 0.05, circle.y * 3.1));
	vec4 fine = clouds(vec3(circle.x * 9.0, high * 0.16 + seed - TIME * 0.11, circle.y * 9.0) + broad.yzw * 1.6);
	// On the far side the streaks run the other way, so there it is only cloud.
	float body = FRONT_FACING ? broad.x : broad.x * 0.62 + fine.x * 0.38;
	float across = abs(dot(normalize(facing), normalize(CAMERA_POSITION_WORLD - at)));
	float ends = smoothstep(-13.5, -6.0, high) * (1.0 - smoothstep(24.0, 30.0, high));
	float light = smoothstep(0.32, 0.78, body);
	vec3 color = mix(dark, bright, light) * strength * (0.8 + 0.8 * smoothstep(4.0, 27.0, high));
	vec3 off = at - flash.xyz;
	color += bright * flash.w * exp(-dot(off, off) * 0.035) * (0.35 + 1.1 * fine.y);
	ALBEDO = color;
	ALPHA = clamp(thick * mix(0.18, 1.0, smoothstep(0.28, 0.72, body)) * pow(abs(across), 2.4) * ends, 0.0, 1.0);
}
