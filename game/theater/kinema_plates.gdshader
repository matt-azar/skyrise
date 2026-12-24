shader_type spatial;
render_mode unshaded, shadows_disabled;
// Twelve photographs in a row with a light that runs along them, or the ground
// glass that shows one at a time.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float glass = 0.0;
uniform float at = 11.0; // Which photograph is lit. The twelfth is the mare at rest.
uniform float shine = 0.0;
uniform float dim = 0.4;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float index = glass > 0.5 ? floor(at) : floor(UV2.x + 0.5);
	vec2 inside = clamp(UV, 0.004, 0.996);
	vec3 color = texture(sheet, (vec2(mod(index, 4.0), floor(index / 4.0)) + inside) / vec2(4.0, 3.0)).rgb;
	vec2 out_by = UV - vec2(0.5, 0.45);
	float glow;
	if (glass > 0.5) {
		color = pow(color, vec3(1.25)) * vec3(1.35, 1.2, 0.95);
		color *= 0.9 + 0.16 * grain(UV * vec2(420.0, 262.0));
		glow = mix(0.04, 1.35 * exp(-dot(out_by, out_by) * 2.6), shine);
	} else {
		float behind = at > 10.99 || index > 10.5 ? abs(at - index) * 9.0 : mod(floor(at) - index, 11.0);
		glow = dim + shine * 0.95 * exp(-behind * 1.5) * (1.15 - dot(out_by, out_by));
	}
	ALBEDO = color * glow;
}
