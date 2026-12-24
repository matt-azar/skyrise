shader_type spatial;
// Two glass negatives on a light table, one over the other.
render_mode unshaded;

uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform vec2 under = vec2(0.0);
uniform vec2 over = vec2(1.0, 0.0);
uniform vec2 slide = vec2(0.5, 0.0);
uniform float printed = 0.0; // 0 is negative and 1 is how it prints.

float cell(vec2 which, vec2 at) {
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) return 0.0;
	vec2 inside = vec2(0.075, 0.055) + at * vec2(0.85, 0.77);
	return dot(texture(sheet, (which + inside) / vec2(8.0, 3.0)).rgb, vec3(0.3, 0.6, 0.1));
}

void fragment() {
	float sitter = cell(under, UV);
	vec2 at = (UV - slide) * 1.25;
	float mask = smoothstep(0.52, 0.2, length((at - vec2(0.5, 0.45)) * vec2(1.25, 1.0)));
	float visitor = cell(over, at) * mask * 0.62;
	float light = 1.0 - (1.0 - sitter) * (1.0 - visitor);
	float edge = step(0.0, at.x) * step(0.0, at.y) * step(at.x, 1.0) * step(at.y, 1.0);
	float rim = edge * (1.0 - step(0.012, at.x) * step(0.012, at.y) * step(at.x, 0.988) * step(at.y, 0.988));
	vec3 negative = mix(vec3(1.0, 0.93, 0.78), vec3(0.05, 0.05, 0.06), light) * (1.0 - 0.1 * edge) - rim * 0.25;
	vec3 print = mix(vec3(0.10, 0.06, 0.035), vec3(0.94, 0.85, 0.7), light);
	ALBEDO = mix(negative, print, printed);
}
