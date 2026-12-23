shader_type spatial;
// Beetle shells whose color turns with the angle, like oil on water. Each copy
// gives its two colors through COLOR and INSTANCE_CUSTOM.
render_mode cull_back;

varying vec3 near_color;
varying vec3 far_color;

varying vec3 at;

void vertex() {

	near_color = COLOR.rgb;
	far_color = INSTANCE_CUSTOM.rgb * step(0.06, COLOR.r + COLOR.g + COLOR.b);
	at = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ribs = 0.86 + 0.14 * sin(at.x * 150.0);
	vec3 shine = mix(far_color, near_color, smoothstep(0.35, 0.95, facing));
	ALBEDO = shine * ribs;
	METALLIC = 0.75;
	ROUGHNESS = 0.28;
	EMISSION = shine * ribs * 0.12;
}
