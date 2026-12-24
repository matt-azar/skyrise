shader_type spatial;
// Old printed china: a row of patterns from china.jpg, with cracks, staples and chips over it.
// COLOR.a is how much of the pattern shows instead of COLOR.rgb. UV2 goes once round the piece.
uniform sampler2D china : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float pattern = 0.0;
instance uniform float mend = 0.0; // Turns the cracks, so no two pieces broke alike.
instance uniform float broken = 1.0;
instance uniform float rattle = 0.0; // Meters, for shelves of plates.
varying float own;

void vertex() {
	own = pattern + INSTANCE_CUSTOM.x * 8.0;
	float phase = float(INSTANCE_ID) * 2.4;
	VERTEX += NORMAL * 0.0 + vec3(sin(TIME * 71.0 + phase), abs(sin(TIME * 53.0 + phase * 1.7)), sin(TIME * 63.0 + phase * 0.6)) * rattle;
}

void fragment() {
	vec3 printed = texture(china, vec2(UV.x, (floor(own + 0.5) + clamp(UV.y, 0.012, 0.988)) / 8.0)).rgb;
	vec3 color = mix(COLOR.rgb, printed, COLOR.a);
	vec3 hurt = texture(cracks, UV2 + vec2(mend, 0.0)).rgb * broken;
	color = mix(color, vec3(0.42, 0.33, 0.24), smoothstep(0.35, 0.6, hurt.b));
	color = mix(color, vec3(0.05, 0.032, 0.02), hurt.r * 0.9);
	float staple = smoothstep(0.35, 0.65, hurt.g);
	color = mix(color, vec3(0.34, 0.29, 0.22), staple);
	ALBEDO = color;
	float gilt = step(4.0, UV.y);
	METALLIC = max(staple * 0.8, gilt * 0.45);
	ROUGHNESS = mix(mix(mix(0.24, 0.42, gilt), 0.45, staple), 0.95, smoothstep(0.35, 0.6, hurt.b));
	SPECULAR = 0.5;
}
