shader_type spatial;
// A steel bar that bends under what is on it.

uniform float bend = 0.0;

void vertex() {
	VERTEX.y -= bend * VERTEX.x * VERTEX.x;
	NORMAL = normalize(NORMAL + vec3(2.0 * bend * VERTEX.x * NORMAL.y, 0.0, 0.0));
}

void fragment() {
	float grip = step(0.12, abs(UV2.x)) * step(abs(UV2.x), 0.56);
	ALBEDO = vec3(0.62) * mix(1.0, 0.82, grip);
	METALLIC = 1.0;
	ROUGHNESS = mix(0.22, 0.42, grip);
}
