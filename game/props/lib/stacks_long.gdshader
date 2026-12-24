shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/props/lib/stacks_long.gdshaderinc"

// The iron of the long range, painted in its vertices. Alpha over 0.9 is plain,
// 0.5 a glass floor, 0.1 a bulb.

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - mouth;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 color = COLOR.rgb;
	if (COLOR.a < 0.2) {
		float along = floor((-at.z) / 2.4) * 2.4 + 1.2;
		ALBEDO = mix(vec3(0.05, 0.045, 0.035), vec3(2.6, 2.0, 1.25), burning(along) * lit);
	} else {
		if (COLOR.a < 0.6) {
			vec2 q = abs(fract(at.xz / 0.1) - 0.5);
			float fine = clamp(1.5 - max(fwidth(at.x), fwidth(at.z)) / 0.03, 0.0, 1.0);
			float lens = 1.0 - smoothstep(0.38, 0.44, length(q));
			color = mix(color * 0.55, mix(vec3(0.02, 0.03, 0.028), color, lens), fine);
		} else {
			color *= 0.9 + 0.1 * sin(at.y * 31.0) * sin(at.z * TAU / 0.6);
		}
		ALBEDO = color * light_at(at, n);
	}
}
