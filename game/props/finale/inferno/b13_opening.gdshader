shader_type spatial;
// The brightness at the top of the shaft that the light comes down.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.6);
uniform float strength = 0.45;

float wave(vec2 p) {
	return sin(p.x + sin(p.y * 1.3 + TIME * 0.05)) * sin(p.y * 0.9 + sin(p.x * 0.8 - TIME * 0.04));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float cloudy = 0.7 + 0.2 * wave(q * 4.0) + 0.1 * wave(q * 11.0 + 3.0);
	ALBEDO = color * strength * cloudy * (1.0 - smoothstep(0.3, 0.95, r));
}
