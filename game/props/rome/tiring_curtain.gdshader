shader_type spatial;
render_mode cull_disabled;
// Half of the toy theater's curtain. UV.x runs from the side it is tied to (0) to the
// middle of the stage (1), and `open` draws it aside.
uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform float side = 1.0; // -1 for the left half.
uniform float wide = 1.05;
uniform float glow = 0.1;
varying float fold;

void vertex() {
	float drawn = mix(1.0, 0.2, open);
	float from_tie = (UV.y - 0.62) * 4.0;
	float waist = 1.0 - 0.42 * smoothstep(0.35, 1.0, open) * exp(-from_tie * from_tie);
	float phase = UV.x * 62.0;
	float deep = mix(0.012, 0.03, open);
	VERTEX.x = side * wide * (1.0 - UV.x * drawn * waist);
	VERTEX.z = sin(phase) * deep + sin(phase * 0.43 + 1.0) * deep * 0.6 + sin(TIME * 0.7 + UV.x * 6.0) * 0.004 * UV.y;
	float slope = cos(phase) * deep * 62.0 / (wide * drawn * waist);
	// The right half is the plane turned inside out, so its normal gets turned round again later.
	NORMAL = normalize(vec3(slope * side, 0.0, 1.0)) * -side;
	fold = sin(phase);
}

void fragment() {
	float edge = step(0.93, UV.y);
	vec3 cloth = mix(vec3(0.16, 0.004, 0.008), vec3(0.42, 0.018, 0.022), 0.5 + 0.5 * fold);
	vec3 gold = vec3(0.62, 0.36, 0.08) * (0.65 + 0.35 * sin(UV.x * 700.0));
	ALBEDO = mix(cloth, gold, max(edge, smoothstep(0.985, 0.99, UV.x)));
	ROUGHNESS = mix(0.85, 0.45, edge);
	EMISSION = ALBEDO * glow;
}
