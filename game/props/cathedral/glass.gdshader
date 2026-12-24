shader_type spatial;
render_mode cull_disabled, unshaded;
// Stained glass with the dusk behind it. It lights nothing by itself: the floor's data has the light.

uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool painted = false;
uniform vec2 size = vec2(1.9, 3.0); // Meters
uniform float glow = 1.0;

vec3 lozenges(vec2 at) {
	vec2 p = at * vec2(6.0, 4.0);
	vec2 q = vec2(p.x + p.y, p.x - p.y);
	vec2 cell = floor(q);
	float pick = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = pick < 0.5 ? vec3(0.03, 0.09, 0.42) : pick < 0.72 ? vec3(0.08, 0.2, 0.55) : pick < 0.86 ? vec3(0.45, 0.03, 0.06) : vec3(0.55, 0.33, 0.06);
	vec2 edge = min(fract(q), 1.0 - fract(q));
	return color * smoothstep(0.02, 0.07, min(edge.x, edge.y));
}

void fragment() {
	vec2 at = FRONT_FACING ? UV : vec2(UV.x, UV.y);
	vec3 color = painted ? texture(painting, at).rgb : lozenges(at * size);
	ALBEDO = color * glow * (0.75 + 0.35 * (1.0 - UV.y)); // The sky is brighter up high.
}
