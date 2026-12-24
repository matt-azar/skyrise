shader_type spatial;
// White lacquer and two red bands round the neck, by height above the base.

uniform float cosmic : hint_range(0.0, 1.0) = 0.0;

varying float height;

float band(float low, float high) {
	float soft = max(fwidth(height), 0.0002);
	return smoothstep(low - soft, low + soft, height) - smoothstep(high - soft, high + soft, height);
}

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float red = max(band(0.2485, 0.2605), band(0.274, 0.286));
	vec3 color = mix(vec3(0.86, 0.84, 0.79), vec3(0.62, 0.035, 0.03), red);
	color = mix(color, vec3(0.16, 0.13, 0.1), band(-0.01, 0.006));
	ALBEDO = color;
	ROUGHNESS = 0.18;
	EMISSION = cosmic * mix(vec3(0.42, 0.5, 1.0), vec3(1.0, 0.05, 0.25), red) * 0.9;
}
