shader_type spatial;
// A spiral of two colors. INSTANCE_CUSTOM is the second color, and its alpha the spin.
varying vec3 place;
varying vec4 other;

void vertex() {
	place = VERTEX;
	other = INSTANCE_CUSTOM;
}

void fragment() {
	float r = length(place.xy) / 0.062;
	float turn = atan(place.y, place.x) + other.a;
	float wave = sin(turn * 3.0 + r * 9.0);
	float line = smoothstep(-0.12, 0.12, wave);
	ALBEDO = mix(COLOR.rgb, other.rgb, line) * (0.9 + 0.1 * smoothstep(1.02, 0.9, r));
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
