shader_type spatial;
// Fog on a mirror. `drawn` is where fingers have been, and `amount` how fogged it is.
render_mode shadows_disabled, depth_draw_never;

uniform sampler2D drawn : filter_linear;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;

void fragment() {
	float grain = texture(waves, UV * vec2(3.0, 1.7)).r;
	float beads = texture(waves, UV * vec2(34.0, 20.0)).g;
	float finger = texture(drawn, UV).r;
	// Drops run from the ends of the strokes.
	float edge = min(min(UV.x, 1.0 - UV.x) * 2.0, min(UV.y, 1.0 - UV.y));
	float fog = clamp(amount * 1.5 - (1.0 - smoothstep(0.0, 0.25, edge)) * 0.25 - grain * 0.3, 0.0, 1.0);
	ALBEDO = vec3(0.76, 0.81, 0.8) * (0.9 + 0.1 * beads);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALPHA = clamp(fog * 0.86 * (1.0 - finger * 0.88), 0.0, 1.0);
}
