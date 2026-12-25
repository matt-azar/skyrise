shader_type spatial;
// The shadow that a runner throws on the track or, with `wall`, on the ground of the relief: the same body, laid flat
// along the light. Each place is darkened once.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 83;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "p83_runner.gdshaderinc"

uniform bool wall = false;
uniform float behind = 31.71; // The ground of the relief, from the middle.

varying vec3 at;
varying float far;
varying flat float ground;
varying flat float strength;

void vertex() {
	int one;
	int two;
	float share;
	p83_frames(INSTANCE_CUSTOM.x, one, two, share);
	int id = int(UV.x + 0.5);
	vec3 here = mix(p83_place(id, one), p83_place(id, two), share);
	here.x *= INSTANCE_CUSTOM.y;
	vec3 body = (MODEL_MATRIX * vec4(here, 1.0)).xyz;
	ground = MODEL_MATRIX[3].y;
	float sun = dot(finale_key_a_color.rgb, vec3(0.333));
	float moon = dot(finale_key_b_color.rgb, vec3(0.333));
	vec3 way = sun >= moon ? finale_key_a.xyz : finale_key_b.xyz;
	float around = dot(finale_sky.rgb + finale_ground.rgb, vec3(0.1667));
	strength = clamp(max(sun, moon) / (max(sun, moon) + around * 2.0), 0.0, 1.0) * smoothstep(0.02, 0.12, way.y)
			* smoothstep(-0.1, 0.2, dot(normalize(body.xz + vec2(1e-12)), way.xz));
	way.y = max(way.y, 0.05);
	if (wall) {
		vec2 d = -way.xz;
		float a = dot(d, d);
		float b = dot(body.xz, d);
		float c = dot(body.xz, body.xz) - (behind + 0.012) * (behind + 0.012);
		float inside = b * b - a * c;
		far = inside > 0.0 && b < 0.0 ? (-b - sqrt(max(inside, 0.0))) / a : 40.0;
	} else {
		far = (body.y - ground - 0.02) / way.y;
	}
	far = max(far, 0.0);
	at = body - way * min(far, 12.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float r = length(at.xz);
	if (far > 11.0 || (wall ? at.y < ground : r < behind)) {
		discard;
	}
	float dark = strength * 0.72 * p83_bars(at) * (1.0 - smoothstep(5.0, 11.0, far));
	ALBEDO = mix(vec3(1.0), vec3(0.34, 0.37, 0.52), dark);
}
