shader_type spatial;
// The glass of an arcade machine: the game's picture on a curved tube.
render_mode unshaded, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec2 dots = vec2(320.0, 240.0);
uniform float curve : hint_range(0.0, 0.2) = 0.05;
uniform float lines : hint_range(0.0, 1.0) = 0.35;
uniform float glow : hint_range(0.5, 4.0) = 2.0;

void fragment() {
	vec2 across = UV * 2.0 - 1.0;
	across *= 1.0 + curve * across.yx * across.yx;
	vec2 at = across * 0.5 + 0.5;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.012), at) * smoothstep(vec2(0.0), vec2(0.012), 1.0 - at);
	vec3 color = texture(picture, at).rgb;
	// Scan lines fade out before they are too fine to show.
	float fine = fwidth(at.y * dots.y);
	float beam = 0.5 + 0.5 * cos(at.y * dots.y * TAU + PI);
	color *= 1.0 - lines * (1.0 - beam) * (1.0 - smoothstep(0.25, 0.6, fine));
	color *= 1.0 - 0.28 * dot(across, across) * step(0.001, curve);
	ALBEDO = (color * glow + vec3(0.004, 0.005, 0.007)) * edge.x * edge.y;
}
