shader_type spatial;
// A pool ball, painted from its number. The number sits in a pale spot on two
// opposite sides, and a stripe is a band around both.

uniform sampler2D numbers : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 paint : source_color = vec3(1.0);
instance uniform int number = 0;

const vec3 IVORY = vec3(0.87, 0.78, 0.59);
const float SPOT = 0.50;
const float STRIPE = 0.56;

varying vec3 around;

void vertex() {
	around = NORMAL;
}

void fragment() {
	vec3 way = normalize(around);
	float soft = fwidth(way.y) + 0.001;
	vec3 color = number == 0 ? IVORY : paint;
	if (number > 8) {
		color = mix(paint, IVORY, smoothstep(STRIPE - soft, STRIPE + soft, abs(way.y)));
	}
	float side = way.z >= 0.0 ? 1.0 : -1.0;
	vec2 on_spot = vec2(way.x * side, way.y);
	float from_middle = length(on_spot);
	if (number == 0) {
		// Two small dots show how the cue ball spins.
		color = mix(vec3(0.62, 0.05, 0.03), color, smoothstep(0.10 - soft, 0.10 + soft, from_middle));
	} else {
		color = mix(IVORY, color, smoothstep(SPOT - soft, SPOT + soft, from_middle));
		vec2 place = on_spot / SPOT * 0.62 + 0.5;
		vec2 cell = vec2(float((number - 1) % 4), float((number - 1) / 4));
		vec2 grid = vec2(4.0);
		// Sampled outside the branch so that the sizes of mipmaps stay right.
		float ink = textureGrad(numbers, (cell + vec2(place.x, 1.0 - place.y)) / grid, dFdx(on_spot) * 0.3, dFdy(on_spot) * 0.3).r;
		color = mix(color, vec3(0.012), ink * (1.0 - smoothstep(SPOT * 0.75, SPOT * 0.8, from_middle)));
	}
	ALBEDO = color;
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
	CLEARCOAT = 0.4;
	CLEARCOAT_ROUGHNESS = 0.05;
}
