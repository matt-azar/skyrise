shader_type spatial;
// A cobweb in a corner at UV (0, 0): threads out from it, and sagging rounds.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform float seed = 1.0;
uniform float thick = 1.0;

float line(float d, float w) {
	float soft = fwidth(d) + 0.0001;
	return clamp((w - abs(d)) / soft + 0.5, 0.0, 1.0) * min(1.0, w / soft);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x) / (PI * 0.5);
	float spokes = 7.0;
	float s = a * spokes + 0.25 * sin(floor(a * spokes) * 4.0 + seed);
	float f = fract(s);
	float cell = floor(s);
	float edge = 0.92 - 0.25 * fract(sin(cell * 12.9 + seed * 7.0) * 437.5);
	float spoke = line((min(f, 1.0 - f)) * r / spokes * 1.57, 0.0022 * thick);
	float sag = r + 0.055 * sin(f * PI) * r; // Each round hangs toward the corner.
	float rings = sag * 11.0 + 0.3 * sin(cell * 3.0 + seed);
	float rf = fract(rings);
	float gone = step(0.18, fract(sin(floor(rings) * 5.3 + cell * 9.1 + seed) * 91.7));
	float round_ = line(min(rf, 1.0 - rf) / 11.0, 0.0016 * thick) * gone;
	float dust = 0.05 * (1.0 - smoothstep(0.0, 0.7, r));
	ALBEDO = vec3(0.72, 0.7, 0.66);
	ROUGHNESS = 1.0;
	ALPHA = (max(spoke, round_) * 0.5 + dust) * step(r, edge);
}
