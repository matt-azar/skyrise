shader_type spatial;
// The water in the font. A touch at `touched` seconds sends rings out from `at`.

uniform float touched = -100.0;
uniform vec2 at = vec2(0.0);
uniform float clock = 0.0;
varying vec2 flat_at;

void vertex() {
	flat_at = VERTEX.xz;
}

void fragment() {
	float since = clock - touched;
	vec2 out_from = flat_at - at;
	float far = max(length(out_from), 0.001);
	float front = since * 0.22;
	float ring = sin((far - front) * 95.0) * smoothstep(0.14, 0.0, abs(far - front)) * exp(-since * 0.9);
	float back = sin((far + front - 0.7) * 95.0) * smoothstep(0.1, 0.0, abs(far + front - 0.7)) * exp(-since * 0.9) * 0.6;
	vec2 slope = out_from / far * (ring + back) * 0.35;
	slope += vec2(sin(flat_at.x * 9.0 + TIME * 0.5), cos(flat_at.y * 8.0 + TIME * 0.4)) * 0.012;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x, 1.0, slope.y)), 0.0)).xyz);
	ALBEDO = vec3(0.05, 0.10, 0.17);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	float glint = pow(max(0.0, 1.0 - abs(slope.x * 6.0 - 0.3)), 8.0) * smoothstep(0.02, 0.2, length(slope));
	EMISSION = vec3(0.02, 0.04, 0.09) + vec3(1.0, 0.65, 0.3) * glint * 0.25;
}
