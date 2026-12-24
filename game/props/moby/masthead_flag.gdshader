shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Signal flags on a halyard, lifting a little in a wind that nobody else feels.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat vec2 cell;
varying flat float seen;
varying float fold;

void vertex() {
	float n = floor(INSTANCE_CUSTOM.r + 0.5);
	cell = vec2(mod(n, 8.0), floor(n / 8.0));
	seen = INSTANCE_CUSTOM.b;
	float t = UV.x;
	float phase = TIME * 3.4 - t * 6.5 + INSTANCE_CUSTOM.g;
	float lift = 0.55 + 0.3 * sin(TIME * 0.7 + INSTANCE_CUSTOM.g * 0.5);
	VERTEX.z += sin(phase) * 0.055 * t + sin(phase * 0.53 + UV.y * 2.0) * 0.03 * t;
	VERTEX.x *= 0.86 + 0.1 * lift;
	VERTEX.y -= t * t * 0.1 * (1.0 - lift);
	fold = cos(phase) * t;
	NORMAL = normalize(vec3(-0.6 * fold, 0.0, 1.0));
}

void fragment() {
	if (seen < 0.5) {
		discard;
	}
	vec2 uv = (cell + clamp(UV, vec2(0.02), vec2(0.98))) / vec2(8.0, 4.0);
	vec3 paint = texture(sheet, uv).rgb;
	ALBEDO = paint * (0.92 + 0.12 * fold);
	ROUGHNESS = 0.95;
	EMISSION = paint * vec3(0.16, 0.18, 0.21);
	BACKLIGHT = paint * 0.4;
}
