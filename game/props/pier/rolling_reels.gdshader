shader_type spatial;
// The part of a score drum that shows in its window. Which figure is in the
// middle comes in the custom data, and may be between two.

uniform sampler2D strip : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying float stands;

void vertex() {
	stands = INSTANCE_CUSTOM.x;
}

void fragment() {
	ALBEDO = texture(strip, vec2(UV.x, (stands + 0.5 - UV.y) / 10.0)).rgb * mix(1.0, 0.25, smoothstep(0.38, 0.66, abs(UV.y)));
	ROUGHNESS = 0.6;
}
