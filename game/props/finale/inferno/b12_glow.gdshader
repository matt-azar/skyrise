shader_type spatial;
// The one light of the place, low behind the rain at the far end.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_add;
#include "b12_wet.gdshaderinc"

uniform vec3 color : source_color = vec3(0.72, 0.66, 0.40);
uniform float strength = 1.0;

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, 1.0);
	p.y += 0.05;
	float r = length(p * vec2(0.9, 1.15));
	float veil = b12_cloud(vec2(UV.x * 34.0, UV.y * 3.0 - TIME * 1.1)) * 0.35 + b12_cloud(UV * vec2(5.0, 7.0) - vec2(TIME * 0.04, TIME * 0.1)) * 0.65;
	float light = pow(clamp(1.0 - r, 0.0, 1.0), 1.8) * (0.3 + 0.9 * veil) + pow(clamp(1.0 - r * 2.6, 0.0, 1.0), 2.0) * 0.7;
	ALBEDO = color * light * strength;
}
