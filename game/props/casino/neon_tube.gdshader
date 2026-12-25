shader_type spatial;
render_mode shadows_disabled;
// Glass tubes of a neon sign, all in one mesh. COLOR is the gas, UV.x tells which steps or
// groups the tube is lit in, one bit for each, and UV.y how much it flickers.
#include "neon_light.gdshaderinc"
#include "neon_pass.gdshaderinc"

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 hot = mix(gas, vec3(1.0, 0.95, 0.88), 0.45 * pow(face, 4.0));
	ALBEDO = mix(vec3(0.5, 0.5, 0.47), gas, 0.18) * (1.0 - lit * 0.8);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = hot * lit * 2.7;
}
