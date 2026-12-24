shader_type spatial;
// The craft's legs and its ramp, which stand in the hangar's light.

uniform float shade = 1.0;
uniform float metal = 0.0;
uniform float ripples = 0.0; // The ramp's, which catch the sole of a shoe.
uniform float glow = 0.4;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 pearl = mix(vec3(0.52, 0.51, 0.55), vec3(0.62, 0.55, 0.70), rim * rim) * shade;
	vec3 light = vec3(0.0);
	if (ripples > 0.0) {
		// Low waves across, bowed like the rings of a shell.
		float down = length(place.zy);
		float at = (down + 0.22 * place.x * place.x) * 9.0;
		float w = fwidth(at);
		float soft = 1.0 - smoothstep(0.25, 0.8, w);
		float wave = sin(at * TAU);
		vec3 along = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, -0.5, 0.87, 0.0)).xyz);
		NORMAL = normalize(NORMAL + along * wave * 0.28 * soft * ripples);
		pearl *= 1.0 - 0.28 * smoothstep(0.55, 1.0, -cos(at * TAU + 0.6)) * soft;
		float edge = abs(abs(place.x) - 0.60);
		light = vec3(0.62, 0.50, 1.0) * (exp(-edge / 0.008) * 0.9 + exp(-edge / 0.06) * 0.12) * (0.35 + glow) * smoothstep(2.62, 2.3, down);
	}
	ALBEDO = pearl;
	METALLIC = metal;
	ROUGHNESS = 0.42;
	EMISSION = vec3(0.62, 0.50, 1.0) * pow(rim, 3.0) * 0.10 + light;
}
