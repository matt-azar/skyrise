shader_type spatial;
render_mode unshaded, world_vertex_coords, shadows_disabled;
#include "p86_day.gdshaderinc"

uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 moss : source_color = vec4(0.16, 0.22, 0.05, 1.0);

varying vec3 at;
varying vec3 facing;
varying float sunny;

void vertex() {
	VERTEX += windy(VERTEX, COLOR.g * 0.10, TIME) * COLOR.g;
	at = VERTEX;
	facing = NORMAL;
	sunny = sun_at(at, 3.0);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 bump = texture(bark_normal, UV).xyz * 2.0 - 1.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.001), n) + vec3(1e-12));
	n = normalize(n + (side * bump.x - vec3(0.0, 1.0, 0.0) * bump.y) * 1.1);
	vec3 color = texture(bark, UV).rgb * tint.rgb;
	float green = smoothstep(0.45, 0.75, -n.x * 0.35 + 0.42 * texture(bark, UV * 0.23).g + 0.35 * exp(-(at.y - top) * 0.5));
	color = mix(color, moss.rgb * (0.6 + color.g * 2.0), green * 0.7);
	float open = COLOR.r;
	ALBEDO = color * finale_light(at, n, open, vec2(open * 0.8, mix(0.25, 1.0, sunny) * smoothstep(0.2, 0.8, open)), 0.12);
}
