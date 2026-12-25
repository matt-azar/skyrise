shader_type spatial;
// One number wheel of a pump, seen through its slot.
render_mode specular_schlick_ggx;

uniform sampler2D digits : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float turn = 0.0; // 0 to 10.

void fragment() {
	// Held in, since a pixel on the edge can read past it, and asin() then makes the glow burst.
	float curve = clamp((UV.y - 0.5) * 2.0, -1.0, 1.0);
	vec2 at = vec2(UV.x, (turn + 0.5 + asin(curve * 0.85) * 0.52) / 10.0);
	vec3 seen = texture(digits, at).rgb * (1.0 - curve * curve * 0.75);
	ALBEDO = seen;
	EMISSION = seen * 0.55;
	ROUGHNESS = 0.4;
}
