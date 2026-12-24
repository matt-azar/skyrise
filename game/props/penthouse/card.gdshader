shader_type spatial;
render_mode cull_disabled;
// One card out of the sheet. Its number comes with the instance; the underside is the back.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 lift : source_color = vec4(1.0, 0.75, 0.42, 1.0);
varying flat vec4 card;

void vertex() {
	card = INSTANCE_CUSTOM;
}

void fragment() {
	float number = floor(card.x + 0.5);
	vec2 cell = FRONT_FACING ? vec2(mod(number, 13.0), floor(number / 13.0)) : vec2(0.0, 4.0);
	vec2 at = clamp(UV, 0.004, 0.996);
	// Rounded corners.
	vec2 edge = (abs(UV - 0.5) - 0.5) * vec2(0.063, 0.088) + 0.004;
	if (length(max(edge, 0.0)) > 0.004) {
		discard;
	}
	ALBEDO = texture(sheet, (cell + at) / vec2(13.0, 5.0)).rgb;
	ROUGHNESS = 0.45;
	// A little glow of their own keeps them readable, as on papers.
	EMISSION = ALBEDO * 0.1 + lift.rgb * card.y * 0.16;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
