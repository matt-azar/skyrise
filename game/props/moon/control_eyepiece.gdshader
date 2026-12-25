shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, fog_disabled;
// The round view in the telescope's eyepiece, held right in front of the eye.

#include "res://game/props/moon/control_sky.gdshaderinc"

uniform vec2 sheet = vec2(3.0, 1.2); // The quad, in radii of the round view.

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * sheet * vec2(1.0, -1.0);
	float r = length(p);
	vec3 color = vec3(0.0);
	if (r < 1.02) {
		color = sky_at(p * (1.0 + 0.02 * r * r));
		color *= smoothstep(1.0, 0.97, r) * (1.0 - 0.18 * r * r);
		// A faint red cross, to steer by.
		float line = min(abs(p.x), abs(p.y));
		color += vec3(0.5, 0.06, 0.03) * smoothstep(0.0022, 0.0008, line) * step(0.06, r) * step(r, 0.16) * 0.8;
	}
	color += vec3(0.030, 0.034, 0.034) * smoothstep(0.045, 0.0, abs(r - 1.03)); // The rim catches a little.
	ALBEDO = color;
}
