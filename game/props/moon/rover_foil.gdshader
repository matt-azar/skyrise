shader_type spatial;
// Crinkled foil. The creases are a real sheet's, and each catches the sun, the ground or the black sky.

#include "res://game/props/moon/rover_shine.gdshaderinc"

uniform sampler2D creases : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float depth = 1.7;

void fragment() {
	// Twice, at different sizes, so that no repeat shows.
	vec2 fine = texture(creases, UV).xy * 2.0 - 1.0;
	vec2 broad = texture(creases, UV * 0.37 + 0.31).xy * 2.0 - 1.0;
	vec2 lean = (fine * 0.8 + broad * 0.75) * depth;
	vec3 n = normalize(NORMAL + TANGENT * lean.x + BINORMAL * lean.y);
	NORMAL = n;
	vec3 foil = clamp(COLOR.rgb, 0.0, 1.0);
	ALBEDO = foil;
	METALLIC = 0.7;
	ROUGHNESS = 0.27;
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	EMISSION = surroundings(way, 0.10) * mix(foil, foil * foil * 1.6, 0.35) * 1.15;
}
