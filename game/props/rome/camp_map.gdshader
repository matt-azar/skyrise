shader_type spatial;
// The generals' map. The painted sea rises over its own shallows and falls again.

uniform sampler2D chart : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D deep : hint_default_black, filter_linear;
uniform float tide = 0.0; // 0 is dry paint, 1 the flood.
uniform vec2 route[2]; // From where the ship leaves to where it lands.

float wave(vec2 p) {
	return sin(p.x * 90.0 + TIME * 1.1) * sin(p.y * 70.0 - TIME * 0.8) * 0.5 + sin((p.x + p.y) * 160.0 + TIME * 1.7) * 0.25;
}

void fragment() {
	vec3 paper = texture(chart, UV).rgb;
	float depth = texture(deep, UV).r;
	float level = 1.02 - tide * 0.98 + wave(UV) * 0.012;
	float wet = smoothstep(level - 0.01, level + 0.03, depth) * step(0.004, depth);
	float foam = smoothstep(0.05, 0.0, abs(depth - level - 0.01)) * step(0.004, depth) * step(0.02, tide);
	vec3 water = mix(vec3(0.07, 0.17, 0.19), vec3(0.015, 0.05, 0.085), smoothstep(level, level + 0.6, depth));
	ALBEDO = mix(paper, water + paper * 0.12, wet * 0.86) + foam * 0.16;
	ROUGHNESS = mix(0.9, 0.12, wet);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(wave(UV) * 0.1 * wet, 0.0, wave(UV.yx) * 0.1 * wet, 0.0)).xyz);
}
