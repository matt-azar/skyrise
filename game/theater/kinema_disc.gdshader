shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A phenakistiscope disc: its plain back, or its picture when hung up to be seen.

#include "res://game/theater/kinema_spin.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float painted = 0.0;
uniform float slots = 10.0;
uniform float first = 0.0; // Where the first slot is, in turns clockwise from the top of the picture.
uniform float peeking = 0.0; // Someone's eye is right behind it.

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float far = length(place);
	float soft = fwidth(far);
	float around = atan(place.x, -place.y) / TAU;
	around = painted > 0.5 ? around : turn - around;
	vec2 slot = vec2(abs(fract((around - first) * slots) - 0.5), far);
	slot.x = (0.5 - slot.x) / slots * TAU * far;
	float hole = step(slot.x, 0.021) * step(0.858, far) * step(far, 0.95);
	float ring = smoothstep(mix(0.85, 0.70, peeking), 0.86, far) * smoothstep(0.965, 0.945, far);
	float open = mix(hole, ring * mix(0.35, 0.8, peeking), veil * (1.0 - painted));
	vec3 card = vec3(0.10, 0.125, 0.105) * (0.9 + 0.1 * sin(far * 260.0));
	card = mix(card, vec3(0.62, 0.42, 0.18), smoothstep(0.006, 0.003, abs(far - 0.82)) + smoothstep(0.006, 0.003, abs(far - 0.20)));
	if (painted > 0.5) {
		card = texture(sheet, UV).rgb * vec3(0.95, 0.88, 0.76);
	}
	ALBEDO = card;
	ROUGHNESS = 0.85;
	EMISSION = card * painted * 0.12;
	ALPHA = (1.0 - open) * (1.0 - smoothstep(0.985 - soft, 0.985 + soft, far));
}
