shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_test_disabled;

// What one eye sees down a microscope.

uniform sampler2D slides : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 at = vec2(0.5);
uniform float zoom = 1.0;
uniform float blur = 0.0;

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float edge = length(from);
	vec2 place = clamp(at + from * 0.5 / zoom, 0.0, 1.0);
	vec3 seen = textureLod(slides, cell.xy + place * cell.zw, blur).rgb;
	seen.r = mix(seen.r, textureLod(slides, cell.xy + clamp(place + from * edge * 0.012, 0.0, 1.0) * cell.zw, blur).r, 0.7);
	seen *= 1.12 - 0.45 * edge * edge;
	ALBEDO = seen * smoothstep(0.93, 0.9, edge);
}
