shader_type spatial;
// Red, white and blue stripes that climb.

void fragment() {
	float turn = fract(UV.x + UV.y * 1.6);
	vec3 paint = turn < 0.25 ? vec3(0.42, 0.03, 0.03) : (turn > 0.5 && turn < 0.75 ? vec3(0.05, 0.09, 0.28) : vec3(0.75, 0.71, 0.62));
	ALBEDO = paint;
	EMISSION = paint * 0.35;
	ROUGHNESS = 0.2;
}
