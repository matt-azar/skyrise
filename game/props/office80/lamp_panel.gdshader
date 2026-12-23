shader_type spatial;
// Panel lamps. Each lamp's alpha says how brightly it burns.

void fragment() {
	ALBEDO = COLOR.rgb * 0.25;
	ROUGHNESS = 0.3;
	EMISSION = COLOR.rgb * COLOR.a * 1.5;
}
