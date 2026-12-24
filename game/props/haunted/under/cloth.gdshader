shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Washing that sways from its line. `fill` puts somebody in it.

uniform sampler2D cut : source_color, filter_linear_mipmap;
uniform bool is_cut = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform float high = 1.0;
uniform float sway = 0.25;
uniform float fill = 0.0;
uniform float own = 0.0;

float push(vec2 at) {
	float down = clamp(0.5 - at.y / high, 0.0, 1.0);
	float swing = sin(TIME * 1.1 + own) * 0.09 + sin(TIME * 1.9 + own * 2.0 + at.x * 3.0) * 0.045;
	float body = sqrt(max(1.0 - pow(at.x / mix(0.2, 0.34, down), 2.0), 0.0)) * 0.17 * smoothstep(0.0, 0.12, down);
	return swing * sway * down * down + sin(at.x * 17.0 + own) * 0.014 * down + body * fill;
}

void vertex() {
	float e = 0.01;
	float here = push(VERTEX.xy);
	NORMAL = normalize(vec3(here - push(VERTEX.xy + vec2(e, 0.0)), here - push(VERTEX.xy + vec2(0.0, e)), e));
	VERTEX.z += here;
	VERTEX.x += fill * sin(TIME * 0.7) * 0.03 * (0.5 - VERTEX.y / high);
}

void fragment() {
	vec4 color = is_cut ? texture(cut, UV) * tint : tint;
	if (is_cut && color.a < 0.5) { discard; }
	ALBEDO = color.rgb;
	ROUGHNESS = 0.95;
	BACKLIGHT = color.rgb * 0.25;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
