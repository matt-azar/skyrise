shader_type spatial;
// The light of the pool, moving on the floor and the wall across from the windows.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

#include "pool_water.gdshaderinc"

uniform vec4 windows_a = vec4(-10.0, -7.0, -4.0, -1.35); // Where along the wall the light comes from
uniform float half_wide = 1.3;
uniform bool along_x = false; // The north corridor

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	float along = along_x ? at.x : at.z;
	float off = along_x ? -12.7 - at.z : 10.4 - at.x; // Meters from the glass
	float spread = off * 0.5 + 0.12;
	float lit = 0.0;
	for (int i = 0; i < 4; i++) {
		float wide = i == 3 && !along_x ? 0.5 : half_wide;
		float d = abs(along - windows_a[i]) - wide;
		lit += 1.0 - smoothstep(-spread, spread, d);
	}
	vec2 p = vec2(along, off * 0.8 + at.y * 0.9);
	float line = net(p * 0.62, 1.0);
	float fall = 1.0 / (0.8 + off * 0.55) * smoothstep(3.6, 2.0, at.y);
	ALBEDO = vec3(0.06, 0.40, 0.62) * min(lit, 1.4) * (0.10 + 0.5 * line * line) * fall * (0.35 + lamps * 0.65);
}
