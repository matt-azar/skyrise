shader_type spatial;
// One bulb of the scoreboard. Its instance color is its light; black is off.

void fragment() {
	float lit = max(COLOR.r, max(COLOR.g, COLOR.b));
	float middle = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.11, 0.115, 0.13), COLOR.rgb * 0.5, lit);
	EMISSION = COLOR.rgb * mix(1.1, 3.4, middle * middle);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}
