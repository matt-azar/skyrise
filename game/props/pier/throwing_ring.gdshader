shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, fog_disabled;
// A thin chalk circle where the player aims, and a dot in its middle.
uniform float radius = 0.4; // Of half the square it is drawn on.
uniform float strength = 0.6;

void fragment() {
	float from = length(UV - 0.5) * 2.0;
	float soft = fwidth(from);
	float line = 1.0 - smoothstep(soft * 0.7, soft * 1.9, abs(from - radius));
	float dot = 1.0 - smoothstep(0.022, 0.022 + soft * 1.5, from);
	ALBEDO = vec3(1.0, 0.94, 0.82);
	ALPHA = max(line * 0.75, dot) * strength;
}
