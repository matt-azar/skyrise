shader_type spatial;
render_mode cull_disabled;
// A drinking fountain's arc of water. UV.y runs along it.

uniform float flow = 0.0;

void fragment() {
	float ripple = sin(UV.y * 60.0 - TIME * 38.0) * 0.5 + 0.5;
	ALBEDO = vec3(0.75, 0.84, 0.88);
	EMISSION = vec3(0.10, 0.12, 0.13) * ripple;
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	ALPHA = (0.28 + 0.25 * ripple) * step(UV.y, flow);
}
