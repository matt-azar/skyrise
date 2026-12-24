shader_type spatial;
// A treadmill's belt, moving by `gone` meters. The seam comes round once a belt.

uniform float gone = 0.0;
uniform vec2 size = vec2(0.52, 1.5);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = vec2(UV.x * size.x, UV.y * size.y - gone);
	float blur = clamp(fwidth(at.y) * 60.0, 0.0, 1.0);
	float weave = mix(hash(floor(at * vec2(260.0, 260.0))), 0.5, blur);
	vec3 color = vec3(0.045, 0.048, 0.056) * (0.8 + 0.5 * weave);
	float edge = min(UV.x, 1.0 - UV.x) * size.x;
	color = mix(color, vec3(0.86, 0.47, 0.05), step(0.028, edge) * step(edge, 0.04));
	float seam = mod(at.y, 3.1);
	color = mix(color, vec3(0.2), step(seam, 0.022));
	float mark = mod(at.y, 0.775);
	color = mix(color, vec3(0.62, 0.6, 0.55), step(abs(UV.x - 0.5) * size.x, 0.045) * step(mark, 0.05) * step(0.2, seam));
	ALBEDO = color;
	ROUGHNESS = 0.82;
}
