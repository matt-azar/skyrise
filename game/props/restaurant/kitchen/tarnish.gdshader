shader_type spatial;
// Silver under tarnish. The mask says how much is left, seen from straight above the piece.

uniform sampler2D tarnish : filter_linear, repeat_disable;
uniform vec2 reach = vec2(0.3, 0.2); // Half the size of the piece.

varying vec3 at;

float speckle(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float left = texture(tarnish, at.xz / reach * 0.5 + 0.5).r;
	float cloud = sin(at.x * 41.0 + sin(at.z * 53.0) * 2.0) * sin(at.z * 37.0 + sin(at.x * 29.0) * 2.0) * 0.5 + 0.5;
	left = clamp(left * (0.75 + 0.35 * cloud + 0.1 * speckle(at.xz * 900.0)), 0.0, 1.0);
	ALBEDO = mix(vec3(0.93, 0.92, 0.89), mix(vec3(0.16, 0.11, 0.07), vec3(0.3, 0.21, 0.2), cloud), left);
	METALLIC = mix(1.0, 0.55, left);
	ROUGHNESS = mix(0.04, 0.62, left);
}
