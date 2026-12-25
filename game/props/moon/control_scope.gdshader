shader_type spatial;
render_mode unshaded;
// The radar: a sweep that lights the land around the base and lets it fade.

uniform sampler2D land : filter_linear_mipmap, repeat_disable;
uniform float reach = 100.0; // Meters from the middle to the edge.
uniform float sweep = 0.0; // Radians.
uniform vec4 marks[8]; // x, z in meters, size, and 1 for one that moves.
uniform float power = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 at = p * reach;
	float echo = texture(land, at / 615.0 + 0.5).r;
	float angle = atan(p.x, -p.y);
	float behind = fract((sweep - angle) / TAU);
	float glow = pow(1.0 - behind, 2.2);
	float shown = echo * (0.10 + 1.15 * glow);
	for (int i = 0; i < 8; i++) {
		if (marks[i].z > 0.0) {
			float near = length(at - marks[i].xy) / (reach * 0.022 * marks[i].z);
			shown += (1.0 - smoothstep(0.6, 1.0, near)) * (0.25 + 1.6 * glow);
			if (marks[i].w > 0.5) { shown += (1.0 - smoothstep(0.08, 0.2, abs(near - 2.0))) * 0.7; }
		}
	}
	float ring = 1.0 - smoothstep(0.0, 0.012, abs(fract(r * 4.0 + 0.5) - 0.5) / 4.0);
	shown += ring * 0.14;
	shown += (1.0 - smoothstep(0.0, 0.006, min(abs(p.x), abs(p.y)))) * 0.08;
	shown += smoothstep(0.018, 0.0, behind) * 0.35;
	shown *= smoothstep(1.0, 0.94, r) * power;
	ALBEDO = vec3(0.10, 1.0, 0.34) * shown + vec3(0.004, 0.02, 0.01);
}
