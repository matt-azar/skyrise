shader_type spatial;
// Things in the touch pool, seen through its moving surface. One shader for
// all of them: each uniform below is one creature's way of moving.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "pool_ripples.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float picture_scale = 0.0;
uniform float sway = 0.0; // Weed: how far the loose parts move, in meters.
uniform float flap = 0.0; // Skates: how far the edge of a wing moves.
uniform float beat = 0.0; // Skates: where in the stroke they are.
uniform float hug = 0.0; // Stars: arms bending down around what they hold.
uniform vec3 below : source_color = vec3(0.0); // Stars: the color underneath.
uniform float walking = 0.0; // Crabs: how far the legs swing.
uniform float closed = 0.0; // Anemones: 0 open to 1 drawn in.
uniform float dry = 0.0; // 1 while lifted out, lit by the room instead.

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	vec3 at = VERTEX;
	if (sway > 0.0) {
		float loose = COLOR.a < 0.999 ? COLOR.a * sway : 0.0;
		at.x += sin(TIME * 0.9 + at.z * 3.0 + at.x * 2.0) * loose;
		at.z += cos(TIME * 0.7 + at.x * 4.0) * loose;
	}
	if (flap > 0.0) {
		float wide = min(UV.x, 1.0);
		at.y += sin(beat - UV.y * 5.0) * wide * wide * flap;
		at.x += UV.y > 1.0 ? sin(beat * 0.5 - UV.y * 3.0) * (UV.y - 1.0) * 0.03 : 0.0;
	}
	if (hug != 0.0) {
		float out_there = length(at.xz);
		at.y -= out_there * out_there * hug * 5.0;
	}
	if (walking > 0.0 && UV.x > 0.5) {
		float step = TIME * 13.0 + UV.x * 2.2;
		at.z += sin(step) * 0.008 * UV.y * walking;
		at.y += max(cos(step), 0.0) * 0.006 * UV.y * walking;
	}
	if (closed > 0.0) {
		float along = UV.x;
		vec3 drawn_in = vec3(at.x * 0.42, 0.05 + along * 0.016, at.z * 0.42);
		if (along > 0.0) {
			drawn_in.xz *= 1.0 - along * 0.75;
		} else {
			drawn_in = at * vec3(1.1, 0.72, 1.1);
		}
		at = mix(at, drawn_in, closed);
	}
	world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	vec2 moved = bent(world, CAMERA_POSITION_WORLD, TIME);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world - vec3(moved.x, 0.0, moved.y), 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 base = color * COLOR.rgb * COLOR.rgb * 2.0;
	base = mix(base, below * COLOR.rgb * COLOR.rgb * 2.0, below == vec3(0.0) ? 0.0 : UV.x);
	vec3 normal = normalize(normal_out);
	if (picture_scale > 0.0) {
		vec3 w = pow(abs(normal), vec3(6.0));
		w /= w.x + w.y + w.z;
		vec3 p = world * picture_scale;
		base *= texture(picture, p.zy).rgb * w.x + texture(picture, p.xz).rgb * w.y + texture(picture, p.xy).rgb * w.z;
	}
	vec3 way = normalize(CAMERA_POSITION_WORLD - world);
	// A wet shine from the lamp overhead.
	float glint = pow(max(dot(normal, normalize(way + vec3(0.1, 1.0, 0.15))), 0.0), 50.0) * 0.16;
	vec3 lit = underwater(base, normal, world, CAMERA_POSITION_WORLD, vec3(glint) * light_color * light_power);
	ALBEDO = lit * mix(1.0, 0.8, dry);
}
