shader_type spatial;
render_mode unshaded;
// The window of the moon box: oiled linen with a flame behind it, and the edge of a shutter.

uniform float phase = 0.5;
uniform float lit = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float across = sqrt(max(1.0 - p.y * p.y, 0.0));
	float edge = cos(phase * 6.28318) * across;
	float open = phase < 0.5 ? smoothstep(edge - 0.02, edge + 0.02, p.x) : smoothstep(edge + 0.02, edge - 0.02, -p.x * -1.0 - 0.0 + 2.0 * edge * 0.0);
	open = phase < 0.5 ? open : smoothstep(-edge + 0.02, -edge - 0.02, p.x);
	float weave = 0.93 + 0.07 * sin(UV.x * 380.0) * sin(UV.y * 380.0);
	float seas = 0.82 + 0.18 * sin(p.x * 5.0 + sin(p.y * 4.0) * 1.7) * sin(p.y * 6.0 + 1.0);
	vec3 linen = vec3(1.0, 0.90, 0.68) * weave * seas * mix(0.16, 1.15 - d * 0.35 + 0.03 * sin(TIME * 6.0), lit);
	if (d > 1.0) {
		discard;
	}
	ALBEDO = mix(vec3(0.02, 0.018, 0.016), linen, open);
}
