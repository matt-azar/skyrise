shader_type spatial;
// Everything sculpted: the points carry their color, with the shade of the folds in it.
// Their texture coordinates are roughness and metal. Cloth has a nap that catches the light.

varying vec3 at;

float dice(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float cloth = smoothstep(0.93, 1.0, UV.x);
	float near = clamp(1.6 + VERTEX.z, 0.0, 1.0); // Too fine to see from farther off.
	float nap = mix(0.5, dice(floor(at * 1100.0)), near);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * (1.0 + cloth * ((nap - 0.5) * 0.35 + edge * edge * 0.45));
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
}
