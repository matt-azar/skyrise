shader_type spatial;
// Lapped boards on the outside of a house, by height.

uniform vec3 paint : source_color = vec3(0.8, 0.75, 0.6);
uniform float board = 0.125;

varying vec3 at;
varying vec3 out_way;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float lap = at.y / board;
	float soft = fwidth(lap);
	float f = fract(lap);
	float row = floor(lap);
	float shade = smoothstep(0.86 - soft, 0.97, f) * clamp(1.0 - soft * 1.4, 0.0, 1.0);
	float along = at.x + at.z;
	float joint = 1.0 - smoothstep(0.002, 0.006 + fwidth(along), abs(fract(along / 3.6 + hash(row)) - 0.5) * 3.6);
	vec3 color = paint * (0.96 + 0.07 * hash(row + 9.0));
	color *= 1.0 - 0.5 * shade - 0.22 * joint;
	color *= 0.95 + 0.05 * smoothstep(0.0, 1.2, fract(at.y / 200.0) * 200.0);
	ALBEDO = color;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	if (abs(out_way.y) < 0.5) { // Each board leans out toward its lower edge.
		vec3 leaning = normalize(out_way + vec3(0.0, -0.16 * clamp(1.0 - soft, 0.0, 1.0), 0.0));
		NORMAL = normalize((VIEW_MATRIX * vec4(leaning, 0.0)).xyz);
	}
}
