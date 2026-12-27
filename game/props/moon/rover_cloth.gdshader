shader_type spatial;
// Webbing, quilted covers and the driver's suit, with the color in the mesh's points.

#include "res://game/props/moon/rover_shine.gdshaderinc"

uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float depth = 1.0;
uniform float through = 0.0; // How much sunlight comes through from behind: flags and signs are thin.

void fragment() {
	vec3 marks = texture(wear, UV * 0.35).rgb;
	NORMAL_MAP = texture(weave, UV).xyz;
	NORMAL_MAP_DEPTH = depth;
	vec3 cloth = clamp(COLOR.rgb, 0.0, 1.0) * (0.80 + 0.35 * marks.r);
	ALBEDO = cloth;
	ROUGHNESS = 0.9;
	SPECULAR = 0.3;
	EMISSION = cloth * surroundings(vec3(0.0, NORMAL.y, 0.0), 1.0) * 0.06;
	BACKLIGHT = cloth * through;
}
