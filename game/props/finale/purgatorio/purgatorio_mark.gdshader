shader_type spatial;
// One of the seven marks: a cut that is filled with light. The points' red is how near its middle they are,
// their green how far along it they are.
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.56);
uniform float strength = 1.0;
uniform float cut : hint_range(0.0, 1.0) = 1.0; // How much of it has been drawn.

void fragment() {
	float middle = pow(max(COLOR.r, 0.0), 1.4);
	float tip = smoothstep(0.12, 0.0, abs(COLOR.g - cut)) * step(cut, 0.999);
	float shown = 1.0 - smoothstep(cut - 0.02, cut + 0.02, COLOR.g);
	ALBEDO = (color * middle * 2.2 + vec3(1.0) * pow(max(COLOR.r, 0.0), 6.0) * 1.6) * (shown + tip * 2.0) * strength;
	ALPHA = 1.0;
}
