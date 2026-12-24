shader_type spatial;
// The drum's black wall. Its slits blur into a gray veil when it spins.
render_mode cull_disabled, depth_draw_opaque;

uniform float smooth_by = 0.0;
uniform float turned = 0.0;

void fragment() {
	float down = UV.y * 2.0; // A cylinder's side uses half of the picture.
	float slit = step(abs(fract(UV.x * 12.0) - 0.5), 0.07) * step(down, 0.46) * step(0.08, down);
	float veil = step(down, 0.46) * step(0.08, down) * 0.62;
	ALBEDO = vec3(0.012, 0.016, 0.014);
	if (down > 0.95 || down < 0.03) {
		ALBEDO = vec3(0.45, 0.32, 0.13);
	}
	ROUGHNESS = 0.45;
	ALPHA = 1.0 - mix(slit, veil, smooth_by);
}
