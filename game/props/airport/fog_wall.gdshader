shader_type spatial;
render_mode unshaded, fog_disabled;
// Fog past the end of a withdrawn bridge. It is flat, but moves in layers.

uniform vec3 near : source_color = vec3(0.40, 0.45, 0.52);
uniform vec3 far : source_color = vec3(0.20, 0.25, 0.34);

float chance(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float seen = 0.0;
	vec3 look = normalize(VIEW * mat3(VIEW_MATRIX));
	for (int i = 0; i < 4; i++) { // Each layer slides against the others as the eye moves.
		float deep = 0.6 + float(i) * 1.7;
		vec2 p = UV * vec2(2.2, 2.6) + look.xy * deep * 0.5;
		seen += cloud(p * (1.0 + float(i) * 0.35) + vec2(TIME * 0.05 * (1.0 + float(i) * 0.4), float(i) * 7.3 - TIME * 0.02)) * 0.25;
	}
	float blink = smoothstep(0.55, 1.0, sin(TIME * 2.1)) * exp(-length((UV + look.xy * 2.4 - vec2(0.62, 0.42)) * vec2(1.0, 1.25)) * 7.0);
	ALBEDO = mix(far, near, seen * (1.15 - UV.y * 0.45)) + vec3(0.7, 0.05, 0.03) * blink;
}
