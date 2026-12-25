shader_type spatial;
// A thin fall of water, twisting as it comes down. It glints instead of being see-through.
render_mode unshaded, shadows_disabled;

varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX.xz *= 1.0 + 0.35 * sin(VERTEX.y * 38.0 + TIME * 17.0) + 0.2 * sin(VERTEX.y * 71.0 + TIME * 29.0);
	VERTEX.x += 0.004 * sin(VERTEX.y * 9.0 + TIME * 6.0);
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float glint = smoothstep(0.6, 1.0, sin(at.y * 44.0 + TIME * 21.0) * 0.5 + 0.5);
	ALBEDO = mix(vec3(0.035, 0.045, 0.05), vec3(0.62, 0.46, 0.30), clamp(edge * 0.5 + glint * 0.55, 0.0, 1.0));
}
