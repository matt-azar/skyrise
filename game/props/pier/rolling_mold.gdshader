shader_type spatial;
// Small parts cast by PierRollingMold: paint, roughness, metal and glow come with
// each corner. Dirt gathers in patches that stay on the part when it moves.

uniform float wear : hint_range(0.0, 1.0) = 0.3;

varying vec3 at;

float dice(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float patches(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(dice(cell), dice(floor(cell + vec3(1, 0, 0) + 0.5)), f.x), mix(dice(floor(cell + vec3(0, 1, 0) + 0.5)), dice(floor(cell + vec3(1, 1, 0) + 0.5)), f.x), f.y),
		mix(mix(dice(floor(cell + vec3(0, 0, 1) + 0.5)), dice(floor(cell + vec3(1, 0, 1) + 0.5)), f.x), mix(dice(floor(cell + vec3(0, 1, 1) + 0.5)), dice(floor(cell + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float grime = smoothstep(0.42, 0.8, patches(at * 38.0) * 0.6 + patches(at * 120.0) * 0.4) * wear;
	ALBEDO = mix(COLOR.rgb, COLOR.rgb * vec3(0.42, 0.3, 0.2), grime);
	ROUGHNESS = mix(UV.x, 0.95, grime);
	METALLIC = UV.y * (1.0 - grime);
	EMISSION = COLOR.rgb * COLOR.a * 8.0;
}
