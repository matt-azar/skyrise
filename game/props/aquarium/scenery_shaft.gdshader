shader_type spatial;
// Slanting beams of light from the surface. UV.y is 0 at the top.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform float strength = 0.16;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = UV.x * 2.0 - 1.0;
	float edge = 1.0 - across * across;
	float slow = 0.55 + 0.45 * sin(TIME * 0.23 + UV2.x * 6.3);
	float lines = 0.6 + 0.4 * sin(UV.x * 17.0 + TIME * 0.4 + UV2.x * 20.0) * sin(UV.x * 7.0 - TIME * 0.27);
	float water = water_between(CAMERA_POSITION_WORLD, world);
	ALBEDO = mix(water_color, vec3(1.0), 0.25) * light_color * light_power * edge * edge * slow * lines
			* pow(1.0 - UV.y, 1.4) * smoothstep(0.0, 0.05, UV.y) * strength * exp(-murk * water);
}
