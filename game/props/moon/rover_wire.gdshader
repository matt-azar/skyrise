shader_type spatial;
// Woven wire: the tires and the dish. The gaps are cut out near by and close far away, where
// single wires can't be seen and would only shimmer.
render_mode cull_disabled;

#include "res://game/props/moon/rover_shine.gdshaderinc"

uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable; // How the wire leans, and how near its middle is.

void fragment() {
	vec3 wire = texture(weave, UV).rgb;
	vec2 step = fwidth(UV) * 512.0;
	float far = smoothstep(14.0, 34.0, max(step.x, step.y));
	if (wire.b < mix(0.42, 0.0, far)) {
		discard;
	}
	vec2 lean = (wire.rg * 2.0 - 1.0) * (1.0 - far);
	vec3 n = normalize(NORMAL + (TANGENT * lean.x + BINORMAL * lean.y) * 1.1);
	NORMAL = n;
	vec3 metal = clamp(COLOR.rgb, 0.0, 1.0);
	float open = mix(1.0, 0.62, far); // Closed up, it is as dark as wire and gaps together.
	ALBEDO = metal * open * (0.55 + 0.6 * wire.b);
	METALLIC = COLOR.a * 0.55;
	ROUGHNESS = 0.42;
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	EMISSION = surroundings(way, 0.4) * metal * 0.55 * open;
}
