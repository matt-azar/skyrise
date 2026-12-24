shader_type spatial;
// A window cut from paper: a frame, a cross, and glass that is lit or not.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 q = abs(UV - 0.5);
	float sash = max(step(0.42, q.x), step(0.445, q.y));
	sash = max(sash, max(step(q.x, 0.022), step(abs(UV.y - 0.42), 0.016)));
	vec3 paper = vec3(0.34, 0.30, 0.23) * (0.85 + 0.2 * fract(tint.a * 37.0));
	ALBEDO = mix(tint.rgb, paper, sash);
	ROUGHNESS = 0.95;
	EMISSION = tint.rgb * (1.0 - sash) * step(0.5, tint.r) * 0.35;
}
