shader_type spatial;
// Somebody seen in the pool: turned over at the water, and drawn only where the water is.
render_mode cull_front, unshaded, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p81_livid.gdshaderinc"

uniform float level_at = 0.0; // How high the water stands, in the world.
uniform vec4 pool = vec4(0.0, 0.0, 1.0, 1.0); // Its middle (x, z) in the world, half its length and half its width.
uniform float turned = 0.0;
uniform vec2 plan = vec2(0.0); // Its middle in the plan, which its outline depends on.
uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap;
uniform float bright = 1.0;

varying vec3 at; // As it stands, not as it is mirrored.
varying vec3 seen;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seen = vec3(at.x, 2.0 * level_at - at.y, at.z);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(seen, 1.0);
}

void fragment() {
	vec3 to = seen - CAMERA_POSITION_WORLD;
	float share = (level_at - CAMERA_POSITION_WORLD.y) / to.y;
	vec3 on = CAMERA_POSITION_WORLD + to * share;
	vec2 q = on.xz - pool.xy;
	vec2 r = vec2(q.x * cos(turned) + q.y * sin(turned), q.y * cos(turned) - q.x * sin(turned));
	float around = atan(r.y, r.x);
	float away = length(r / pool.zw) + 0.12 * sin(around * 3.0 + plan.x) + 0.07 * sin(around * 5.0 + plan.y);
	if (share < 0.0 || share > 1.0 || away > 1.02) {
		discard;
	}
	// It lies on the water, a hair nearer than it, and nearer still where it is really near.
	vec4 there = PROJECTION_MATRIX * VIEW_MATRIX * vec4(on, 1.0);
	DEPTH = there.z / there.w * (1.004 + 0.05 / (1.0 + length(to) * 0.2));
	vec3 normal = normalize(FRONT_FACING ? -facing : facing);
	vec3 color = livid(at, 0.55, 0.4, 0.45, 0.8) * bright * mix(0.32, 1.12, COLOR.r);
	vec3 light = finale_light(at, normal, COLOR.r, vec2(1.0), 0.2);
	float edge = 0.04 + 0.96 * pow(1.0 - clamp(-normalize(to).y, 0.0, 1.0), 5.0);
	ALBEDO = mix(vec3(0.05, 0.06, 0.08), color * light * 1.5, clamp(edge * 0.9 + 0.55, 0.0, 1.0));
}
