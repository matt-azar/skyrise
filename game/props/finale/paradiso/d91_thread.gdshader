shader_type spatial;
// The circle about the beams: fine gold wire with stars on it, and light that runs round.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 gold : source_color = vec3(1.0, 0.66, 0.28);
uniform float energy = 1.0;

varying float along;

void vertex() {
	along = UV.x;
}

void fragment() {
	float run = pow(0.5 + 0.5 * sin(along * 6.2832 * 4.0 - TIME * 0.35), 6.0);
	ALBEDO = gold * energy * (0.75 + 0.9 * run) * mix(0.55, 1.2, clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
