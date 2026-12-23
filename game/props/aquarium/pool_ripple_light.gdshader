shader_type spatial;
// Light thrown by moving water, added to whatever is behind it.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.75, 0.93, 0.9);
uniform float strength = 0.2;
uniform float spread = 1.0;
uniform vec2 size = vec2(4.0, 3.0);

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float light = caustic(at / spread + vec2(3.7, 1.3));
	light = pow(light, 1.6) * 0.9 + light * 0.15;
	// Fades to nothing at the edges, so the plane is never seen.
	vec2 edge = abs(UV - 0.5) * 2.0;
	float fade = smoothstep(1.0, 0.35, edge.x) * smoothstep(1.0, 0.35, edge.y);
	ALBEDO = color * light * strength * fade;
}
