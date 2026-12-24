shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Painted paper scenery. The candles along the front are worked out here, so the paper
// needs no real lights. The back cloth is one long roll: `roll` winds the next picture up.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D next_paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float roll : hint_range(0.0, 1.0) = 0.0;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // Where in the picture, as x, y, width and height.
uniform vec3 light = vec3(1.0);
uniform float flash = 0.0;
uniform float far = 0.0; // Paper at the back gets less of the candles.

void fragment() {
	vec2 at = UV;
	at.y += roll;
	vec4 color;
	float seam = 1.0;
	if (at.y < 1.0) {
		color = texture(paint, part.xy + at * part.zw);
	} else {
		at.y -= 1.0;
		color = texture(next_paint, part.xy + at * part.zw);
	}
	if (roll > 0.0 && roll < 1.0) { // The batten between the two.
		seam = smoothstep(0.0, 0.012, abs(UV.y + roll - 1.0));
	}
	if (color.a < 0.5) {
		discard;
	}
	float up = 1.0 - UV.y;
	float glow = mix(1.12, 0.74, smoothstep(0.0, 1.0, up)) - far * 0.18;
	glow *= 1.0 + 0.025 * sin(TIME * 7.3 + UV.x * 5.0) * sin(TIME * 3.1);
	ALBEDO = color.rgb * mix(vec3(0.3), vec3(1.0), seam) * (light * glow + vec3(0.75, 0.85, 1.0) * flash);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.12, 0.1, 0.08) * light;
	}
}
