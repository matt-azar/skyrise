shader_type spatial;
render_mode cull_back, shadows_disabled;
// A zoetrope's tin wall. Slow, its slots are slots. Fast, they are a veil.

#include "res://game/theater/kinema_spin.gdshaderinc"
uniform vec4 paint : source_color = vec4(0.27, 0.045, 0.05, 1.0);
uniform vec4 trim : source_color = vec4(0.83, 0.58, 0.27, 1.0);
uniform float inside = 0.0;
uniform float slots = 12.0;
uniform vec2 opening = vec2(0.07, 0.46); // From the top, in parts of the height.
uniform float wide = 0.075; // Half a slot, in parts of the space between two.

void fragment() {
	float spin = UV.x + turn;
	float across = abs(fract(spin * slots) - 0.5);
	float edge = fwidth(UV.x * slots);
	float high = step(opening.x, UV.y) * step(UV.y, opening.y);
	float hole = (1.0 - smoothstep(wide - edge, wide + edge, across)) * high;
	float open = mix(hole, 0.62 * smoothstep(opening.x - 0.01, opening.x + 0.02, UV.y) * smoothstep(opening.y + 0.01, opening.y - 0.02, UV.y), veil);
	float band = max(1.0 - smoothstep(0.018, 0.024, UV.y), smoothstep(0.945, 0.952, UV.y));
	band = max(band, 1.0 - smoothstep(0.006, 0.010, abs(UV.y - 0.54)));
	// A row of painted diamonds under the slots.
	vec2 cell = vec2(abs(fract(spin * slots * 2.0) - 0.5) * 2.0, abs(UV.y - 0.745) * 8.0);
	float diamond = (1.0 - smoothstep(0.46, 0.54, cell.x * 1.3 + cell.y)) * (1.0 - veil * 0.75);
	float gold = clamp(max(band, diamond), 0.0, 1.0) * (1.0 - inside);
	ALBEDO = mix(paint.rgb, trim.rgb, gold) * (1.0 - inside * 0.9);
	METALLIC = 0.6 * gold;
	ROUGHNESS = 0.38 + inside * 0.5;
	ALPHA = 1.0 - open;
}
