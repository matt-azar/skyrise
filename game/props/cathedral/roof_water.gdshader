shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A falling stream. `flow` makes it thinner as the gutter empties.

uniform float flow = 1.0;

varying float high;

void vertex() {
	high = VERTEX.y;
	float wobble = sin(VERTEX.y * 21.0 + TIME * 17.0) * 0.12 + sin(VERTEX.y * 47.0 + TIME * 29.0) * 0.08;
	VERTEX += NORMAL * 0.026 * ((flow - 1.0) * 0.85 + wobble);
}

void fragment() {
	float streak = 0.5 + 0.5 * sin(high * 33.0 + TIME * 24.0 + NORMAL.x * 5.0);
	ALBEDO = mix(vec3(0.42, 0.52, 0.62), vec3(0.85, 0.92, 1.0), streak * 0.55);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = mix(0.45, 0.75, streak);
}
