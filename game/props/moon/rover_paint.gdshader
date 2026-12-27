shader_type spatial;
// Painted and bare metal, cloth straps and rubber: the color comes from the mesh's points, and how much
// is metal from their alpha. Dust is already in the colors.

#include "res://game/props/moon/rover_shine.gdshaderinc"

uniform sampler2D wear : filter_linear_mipmap, repeat_enable; // Smudges, grain and scratches.
uniform float through = 0.0; // How much sunlight comes through from behind: flags and signs are thin.

void fragment() {
	vec3 marks = texture(wear, UV).rgb;
	float metal = clamp(COLOR.a, 0.0, 1.0);
	float rough = clamp(mix(0.60, 0.30, metal) + (marks.r - 0.5) * 0.35 - marks.b * 0.08, 0.12, 1.0);
	vec3 paint = clamp(COLOR.rgb, 0.0, 1.0) * (0.86 + 0.28 * marks.g) * (1.0 + marks.b * 0.25 * metal);
	ALBEDO = paint * mix(1.0, 0.8, metal);
	METALLIC = metal * 0.55; // The rest is mirrored below.
	ROUGHNESS = rough;
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = surroundings(way, rough) * mix(vec3(0.05 + 0.3 * edge), paint * 0.9 + 0.1 * edge, metal);
	AO = 1.0;
	BACKLIGHT = paint * through;
}
