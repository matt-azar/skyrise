shader_type spatial;
// The silver light above, engraved with circles.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.93, 0.95, 1.0);
uniform float energy = 2.3;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float rings = 0.0;
	for (int i = 1; i < 8; i++) {
		float x = abs(r - float(i) * 0.125);
		rings += smoothstep(0.004 + fwidth(r), 0.002, x);
	}
	float rays = pow(abs(cos(a * 18.0)), 40.0) * smoothstep(0.25, 0.3, r);
	float sheen = 0.5 + 0.5 * cos(a * 2.0 + r * 3.0 + TIME * 0.05);
	vec3 silver = color * mix(1.25, 0.62, smoothstep(0.0, 1.0, r)) * mix(0.9, 1.08, sheen);
	silver = mix(silver, silver * vec3(0.8, 0.84, 0.95), clamp(rings + rays * 0.5, 0.0, 1.0));
	ALBEDO = silver * energy;
}
