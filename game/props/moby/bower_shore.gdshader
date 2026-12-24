shader_type spatial;
// Sand around the still pool, with the light of the water moving on it.

uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float net(vec2 p, float time) {
	p += vec2(sin(p.y * 1.7 + time * 0.5), cos(p.x * 1.5 - time * 0.4)) * 0.5;
	float n = abs(sin(p.x * 2.1 + time * 0.3) + sin(p.y * 2.6 - time * 0.35) + sin((p.x + p.y) * 1.6 + time * 0.2));
	return pow(clamp(1.0 - n * 0.55, 0.0, 1.0), 3.0);
}

void fragment() {
	vec3 color = texture(sand, at.xz * 0.35).rgb * vec3(1.25, 1.5, 1.5);
	ALBEDO = color;
	NORMAL_MAP = texture(relief, at.xz * 0.35).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	float away = length(at.xz - vec2(-14.0, -8.0));
	float glow = exp(-max(away - 3.3, 0.0) * 0.42) * smoothstep(3.42, 3.7, away);
	EMISSION = color * vec3(0.30, 0.75, 0.72) * (net(at.xz * 1.1, TIME) * 0.9 + 0.12) * glow;
}
