shader_type spatial;
// Thick glass in a window of the Well. From the dry side it is only a gleam.
// From the water, whatever is behind it fades with the water in between.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "well_water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 camera = CAMERA_POSITION_WORLD;
	bool wet = all(greaterThan(camera, box_min)) && all(lessThan(camera, box_max));
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	float round_edge = smoothstep(0.36, 0.5, length(UV - 0.5));
	vec2 p = UV - 0.5;
	float streak = smoothstep(0.05, 0.0, abs(p.x + p.y * 0.6 + 0.16)) * 0.05 + smoothstep(0.02, 0.0, abs(p.x + p.y * 0.6 + 0.06)) * 0.03;
	if (wet) {
		float water = inside_box(camera, world, box_min, box_max);
		float lost = 1.0 - exp(-murk * 1.4 * water);
		vec3 fog = well_water(vec3(0.0), vec3(0.0, 1.0, 0.0), world, camera, vec3(0.0)) / max(1.0 - exp(-murk * 1.7 * water), 0.05);
		ALBEDO = fog;
		ALPHA = clamp(lost + round_edge * 0.2, 0.0, 1.0);
	} else {
		ALBEDO = vec3(0.35, 0.55, 0.6) * (0.4 + round_edge);
		ALPHA = clamp(edge * 0.25 + round_edge * 0.16 + streak, 0.0, 1.0);
	}
}
