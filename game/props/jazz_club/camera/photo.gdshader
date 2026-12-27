shader_type spatial;
// A black and white photograph on fiber paper: how much light it had, how far it came up in
// the tray, stains, grain and a border. Or the negative it was made from.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 levels = vec2(0.0, 1.0);
uniform vec2 border = vec2(0.045, 0.055);
uniform float rough_edge = 0.0; // An untrimmed sheet has a dark, uneven rim.
uniform float dark = 0.0; // In stops, 0 is right.
uniform float pale = 0.0;
uniform float fog = 0.0;
uniform float stain = 0.0;
uniform float wet = 0.0;
uniform float negative = 0.0;
uniform float glow = 0.1;
uniform vec3 beam : source_color = vec3(1.0); // What the enlarger throws a negative with.
uniform vec3 paper : source_color = vec3(0.93, 0.91, 0.85);
uniform float seed = 0.0;
uniform vec3 toned : source_color = vec3(1.0); // Sepia or blue, strongest in the middle grays.
uniform bool upside_down = false;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed * 0.137);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = (UV - border) / (1.0 - 2.0 * border);
	if (upside_down) {
		at = 1.0 - at;
	}
	vec2 inner = clamp(at, 0.002, 0.998);
	vec3 seen = texture(picture, inner).rgb;
	// Back to the brightness on the screen, in which the levels are counted.
	float v = pow(dot(seen, vec3(0.3, 0.59, 0.11)), 1.0 / 2.2);
	v = clamp((v - levels.x) / (levels.y - levels.x), 0.0, 1.15);
	vec2 off = at - 0.5;
	v *= 1.0 - dot(off, off) * 0.55;
	// Grain, coarser in the middle grays. It fades before it would shimmer.
	vec2 dots = UV * vec2(620.0, 496.0);
	float far = clamp(1.2 - fwidth(dots.x) * 0.45, 0.0, 1.0);
	float grain = (noise(dots) + noise(dots * 0.53 + 7.0) - 1.0) * far;
	v += grain * 0.13 * (0.35 + 1.3 * v * (1.0 - v) * 2.0);
	float film = clamp(v, 0.0, 1.0);
	// The paper's curve: deep blacks, open middle, soft whites.
	float x = clamp(v * exp2(-dark * 1.15), 0.0, 1.4);
	float printed = smoothstep(-0.03, 1.06, pow(x, 0.86));
	printed = mix(printed, 1.0, pale);
	printed *= 1.0 - fog;
	float inside = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	float rim = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y) * 0.8);
	float ragged = rough_edge * smoothstep(0.016, 0.008, rim + (noise(UV * 34.0) - 0.5) * 0.012) * (1.0 - pale);
	float tone = mix(1.0 - fog * 0.97, printed, inside);
	tone = mix(tone, 0.12, ragged);
	vec3 color = mix(vec3(0.022, 0.020, 0.021), paper, tone * tone * 0.35 + tone * 0.65);
	color *= mix(vec3(1.0), toned * 1.25, step(0.5, inside) * smoothstep(0.0, 0.25, tone) * (1.0 - tone * 0.65) * step(toned.g, 0.99));
	float blot = smoothstep(0.35, 0.8, noise(UV * 5.0) * 0.7 + noise(UV * 13.0) * 0.4);
	color = mix(color, color * vec3(0.86, 0.66, 0.38), stain * blot);
	vec3 plate = mix(vec3(0.05), vec3(0.75, 0.77, 0.78), 1.0 - film) * beam;
	color = mix(color, mix(vec3(0.015), plate, inside), negative);
	ALBEDO = color;
	ROUGHNESS = mix(0.42, 0.06, wet);
	SPECULAR = mix(0.4, 0.6, wet);
	EMISSION = color * glow;
}
