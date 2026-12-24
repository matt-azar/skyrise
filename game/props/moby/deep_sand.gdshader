shader_type spatial;
// The sea bed: rippled sand and silt, with lights where feet have just been.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"
#include "deep_sand.gdshaderinc"

uniform vec4 steps[8]; // Where feet came down, and how bright that spot still is: x, z, 0, light

varying vec3 world;
varying vec3 way_up;
varying vec3 lit;
varying vec3 lean;
varying vec3 haze;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way_up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 mostly;
	lit = lit_by(world, way_up, mostly);
	lean = mostly;
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	haze = air(CAMERA_POSITION_WORLD, to / max(far, 0.001), far);
}

void fragment() {
	float far = distance(world, CAMERA_POSITION_WORLD);
	vec3 color = sand_color(world, normalize(way_up), lit, lean, far);
	float glow = ringing(world) * 0.9;
	for (int i = 0; i < 8; i++) {
		vec2 off = world.xz - steps[i].xy;
		glow += steps[i].w * exp(-dot(off, off) * 26.0);
	}
	if (glow > 0.003) {
		float bits = 0.3 + 1.1 * smoothstep(0.5, 0.75, texture(grain, world.xz * 2.7).r) + 1.4 * smoothstep(0.6, 0.72, texture(grain, world.xz * 7.3).r);
		color += vec3(0.03, 0.30, 0.33) * glow * bits;
	}
	ALBEDO = dither(color * kept(far) + haze, FRAGCOORD.xy);
}
