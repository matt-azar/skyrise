shader_type spatial;
// What is seen in an open doorway: lapis with gold dust in it, that drifts.
render_mode unshaded, fog_disabled;
#include "d93_light.gdshaderinc"

void fragment() {
	vec2 p = UV * vec2(1.5, 2.4);
	float smoke = d93_cloud(vec3(p * 1.6 + vec2(0.0, TIME * 0.05), TIME * 0.06)) * 0.6 + d93_cloud(vec3(p * 4.1 - vec2(TIME * 0.03, 0.0), TIME * 0.09)) * 0.4;
	vec3 color = mix(D93_LAPIS * 0.45, vec3(0.022, 0.055, 0.25), smoothstep(0.3, 0.9, smoke));
	for (int i = 0; i < 3; i++) {
		vec2 q = p * (9.0 + float(i) * 6.0) + vec2(float(i) * 3.7, TIME * (0.06 + 0.05 * float(i)));
		vec2 cell = floor(q);
		vec2 off = fract(q) - 0.5 - (vec2(d93_grain(vec3(cell, 1.0)), d93_grain(vec3(cell, 2.0))) - 0.5) * 0.6;
		color += vec3(1.5, 1.05, 0.45) * smoothstep(0.13, 0.0, length(off)) * step(0.62, d93_grain(vec3(cell, 5.0))) * (0.5 + 0.5 * sin(TIME * 1.3 + d93_grain(vec3(cell, 9.0)) * 40.0));
	}
	ALBEDO = color;
}
