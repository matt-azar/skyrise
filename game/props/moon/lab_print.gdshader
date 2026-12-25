shader_type spatial;
// A picture that came over the radio, line by line: on the tube, or burned into paper.
render_mode specular_disabled;

uniform sampler2D photo : source_color, filter_linear, repeat_disable;
uniform float lines = 0.0;      // How much of it has arrived, 0 to 1.
uniform float dust = 1.0;       // On the lens.
uniform bool on_tube = false;
uniform float seed = 0.0;

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(12.9898, 78.233)) + seed) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * vec2(300.0, 225.0));
	vec2 at = (cell + 0.5) / vec2(300.0, 225.0);
	float slip = (hash(vec2(cell.y, 3.0)) - 0.5) * 0.006 * step(0.965, hash(vec2(cell.y, 9.0))) * 8.0;
	float seen = dot(texture(photo, at + vec2(slip, 0.0)).rgb, vec3(0.3, 0.59, 0.11));
	seen = pow(clamp(seen * 1.25, 0.0, 1.0), 0.85);
	float smear = dust * smoothstep(0.75, 0.1, length((at - vec2(0.68, 0.4)) * vec2(1.0, 1.6)));
	seen = mix(seen, 0.42 + 0.1 * hash(floor(at * 40.0)), smear * 0.75);
	seen += (hash(cell) - 0.5) * 0.13;
	seen *= 0.9 + 0.1 * step(0.5, fract(UV.y * 112.5));
	// The little crosses that things are measured by.
	vec2 cross_at = abs(fract(at * vec2(4.0, 3.0)) - 0.5) / vec2(4.0, 3.0) * vec2(300.0, 225.0);
	seen = mix(seen, 0.95, step(min(cross_at.x, cross_at.y), 0.5) * step(max(cross_at.x, cross_at.y), 3.5) * 0.7);
	float here = step(UV.y, lines);
	if (on_tube) {
		float beam = smoothstep(0.02, 0.0, abs(UV.y - lines)) * step(0.001, lines) * step(lines, 0.999);
		vec3 green = vec3(0.55, 1.0, 0.62);
		ALBEDO = vec3(0.02, 0.03, 0.025);
		EMISSION = green * (seen * here * 0.75 + beam * 0.8 + 0.015);
	} else {
		ALBEDO = mix(vec3(0.07, 0.065, 0.06), vec3(0.88, 0.86, 0.8), clamp(seen, 0.0, 1.0));
	}
	ROUGHNESS = 0.6;
}
