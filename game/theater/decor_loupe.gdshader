shader_type spatial;
render_mode unshaded, shadows_disabled;
// The glass of the loupe: the film under it, larger, bent at the rim.

uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform vec2 middle = vec2(0.5); // On the sheet.
uniform vec2 across = vec2(0.2); // How much of the sheet the glass would cover.
uniform float power = 2.6;

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float out_by = length(from);
	vec2 bent = from * (1.0 + 0.35 * pow(out_by, 4.0));
	vec2 at = middle + bent * 0.5 * across / power;
	float fringe = 0.012 * out_by * out_by;
	vec3 seen;
	seen.r = texture(sheet, middle + (at - middle) * (1.0 + fringe)).r;
	seen.g = texture(sheet, at).g;
	seen.b = texture(sheet, middle + (at - middle) * (1.0 - fringe)).b;
	seen *= smoothstep(1.02, 0.8, out_by);
	seen += vec3(0.12) * smoothstep(0.3, 0.0, length(from - vec2(-0.45, -0.5)));
	ALBEDO = seen * 0.95;
}
