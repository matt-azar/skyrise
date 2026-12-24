shader_type spatial;
// A numbered ball: colored all over or in a stripe, with its number in two white spots.

uniform sampler2D numbers : filter_linear_mipmap; // Four rows of four cells.
uniform vec3 paint : source_color = vec3(1.0);
uniform int number = 0;
varying vec3 place;

void vertex() {
	place = normalize(VERTEX);
}

void fragment() {
	vec3 way = normalize(place);
	vec3 ivory = vec3(0.86, 0.81, 0.68);
	float soft = fwidth(way.y) + 0.004;
	float band = number > 8 ? 1.0 - smoothstep(0.5 - soft, 0.5 + soft, abs(way.y)) : 1.0;
	vec3 color = number == 0 ? ivory : mix(ivory, paint, band);
	if (number > 0) {
		float edge = length(way.xy);
		float side = step(0.0, way.z);
		float spot = 1.0 - smoothstep(0.42 - soft, 0.42 + soft, edge);
		vec2 cell = vec2(float(number % 4), float(number / 4));
		vec2 at = vec2(side > 0.5 ? way.x : -way.x, -way.y) / 0.42 * 0.5 + 0.5;
		float ink = texture(numbers, (cell + clamp(at, 0.02, 0.98)) / 4.0).a;
		color = mix(color, mix(ivory, vec3(0.03), ink), spot);
	}
	ALBEDO = color;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
