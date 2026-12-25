shader_type spatial;
render_mode unshaded, shadows_disabled;
// A lens over a picture: it shows a small part of it, larger, bent at the rim.

uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec2 at = vec2(0.5); // The middle of the lens, on the picture
uniform vec2 reach = vec2(0.03); // How much of the picture it takes in, each way
uniform float glow = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	vec2 bent = p * (0.86 + 0.34 * r * r * r);
	vec3 color = texture(painting, at + bent * reach).rgb * glow;
	color += vec3(0.10) * smoothstep(0.35, 0.0, length(p - vec2(-0.45, -0.55)));
	ALBEDO = color * smoothstep(1.0, 0.93, r);
}
