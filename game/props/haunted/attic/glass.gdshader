shader_type spatial;
// A plate camera's ground glass: the view, upside down, dim at the corners.
render_mode unshaded, shadows_disabled;

uniform sampler2D view : source_color, filter_linear;
uniform float awake = 0.0;
uniform float gain = 2.4;

void fragment() {
	vec2 at = vec2(1.0 - UV.x, 1.0 - UV.y);
	float gray = dot(texture(view, at).rgb, vec3(0.35, 0.5, 0.15)) * gain;
	gray = gray / (1.0 + gray * 0.45);
	float round = 1.0 - smoothstep(0.25, 0.78, distance(UV, vec2(0.5)) * 1.1);
	vec2 rule = abs(fract(UV * vec2(4.0, 3.0)) - 0.5);
	float lines = 1.0 - 0.22 * step(0.488, max(rule.x, rule.y));
	float grain = fract(sin(dot(floor(UV * vec2(380.0, 290.0)), vec2(12.9, 78.2))) * 43758.5);
	ALBEDO = mix(vec3(0.012, 0.012, 0.01), vec3(0.95, 0.86, 0.66) * gray * round * lines * (0.9 + 0.12 * grain), awake);
}
