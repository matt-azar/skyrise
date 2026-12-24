shader_type spatial;
// A wet handprint, drying from its edges.
render_mode depth_draw_never, shadows_disabled;

instance uniform float wet = 0.0;

float bar(vec2 p, vec2 a, vec2 b, float r) {
	vec2 q = p - a;
	vec2 d = b - a;
	return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.2, 0.2);
	float d = bar(p, vec2(-0.018, 0.03), vec2(-0.02, 0.0), 0.019);
	d = min(d, bar(p, vec2(0.012, 0.035), vec2(0.016, 0.004), 0.018));
	d = min(d, bar(p, vec2(-0.034, -0.022), vec2(-0.041, -0.062), 0.0078));
	d = min(d, bar(p, vec2(-0.011, -0.027), vec2(-0.0125, -0.076), 0.0082));
	d = min(d, bar(p, vec2(0.012, -0.024), vec2(0.0165, -0.068), 0.0076));
	d = min(d, bar(p, vec2(0.032, -0.013), vec2(0.043, -0.045), 0.0066));
	d = min(d, bar(p, vec2(-0.043, 0.018), vec2(-0.066, -0.012), 0.0085));
	d += (sin(p.x * 210.0 + p.y * 90.0) + sin(p.y * 260.0 - p.x * 130.0)) * 0.0012;
	d += (1.0 - wet) * 0.016;
	ALBEDO = vec3(0.012, 0.03, 0.03);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	ALPHA = smoothstep(0.0015, -0.0015, d) * 0.55 * smoothstep(0.0, 0.25, wet);
}
