shader_type spatial;
render_mode unshaded;
// The glass of nine television sets.

uniform sampler2D show : source_color, filter_linear, repeat_disable;
uniform float joined = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 bend = p * (1.0 + 0.045 * dot(p.yx, p.yx));
	vec2 whole = bend * 0.5 + 0.5;
	vec2 share = UV2 + (bend - p) / 6.0;
	vec2 inside = step(abs(bend), vec2(1.0));
	vec3 c = texture(show, mix(whole, share, joined)).rgb;
	c *= 0.85 + 0.15 * sin(UV.y * 700.0);
	c *= 1.25 - 0.35 * dot(p, p) * 0.5;
	c += vec3(0.05, 0.06, 0.08) * smoothstep(0.5, 0.0, length(p - vec2(-0.55, -0.6)));
	ALBEDO = c * inside.x * inside.y;
}
