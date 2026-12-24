shader_type spatial;
// Leaves, vines and trunks. A point's alpha is how far it stirs.
render_mode cull_disabled;

#include "bower_sun.gdshaderinc"

uniform float ground = 0.0;
uniform float glow = 1.0;

varying vec3 world;
varying vec3 facing;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float stir = COLOR.a;
	vec3 move = vec3(sin(TIME * 1.1 + at.x * 1.7 + at.y), 0.4 * sin(TIME * 1.7 + at.z * 3.1), sin(TIME * 0.9 + at.z * 1.9 + at.y * 1.3));
	move += 0.35 * vec3(sin(TIME * 3.3 + at.z * 9.0), sin(TIME * 2.9 + at.x * 11.0), 0.0);
	VERTEX += move * stir * 0.022;
	// Nothing grows through the walls at x = 8 and -8 into the rooms beside.
	float past = abs(at.x) < 9.5 ? at.x - clamp(at.x, -7.86, 7.86) : 0.0;
	VERTEX -= inverse(mat3(MODEL_MATRIX)) * vec3(past, 0.0, 0.0);
	at.x -= past;
	world = at;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	float sun = sunlight(world, world.y - ground);
	// Leaves glow when the sun is behind them.
	float through = 0.45 + 0.55 * abs(facing.y);
	EMISSION = COLOR.rgb * (SUN_COLOR * sun * 1.25 * through + vec3(0.10, 0.12, 0.05)) * glow;
}
