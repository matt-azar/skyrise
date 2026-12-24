shader_type spatial;
// The skeleton: ivory in the points' colors, pores from a picture, and the sun's spots.

#include "bower_sun.gdshaderinc"

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap_anisotropic;
uniform float carved = 0.0;
uniform float ground = 0.0; // The floor's height in the world.
uniform float sunny = 1.0;

varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 part = abs(facing);
	part = part * part;
	part /= part.x + part.y + part.z;
	float pores = texture(grain, world.zy * 0.9).r * part.x + texture(grain, world.xz * 0.9).r * part.y + texture(grain, world.xy * 0.9).r * part.z;
	vec3 color = COLOR.rgb * (0.62 + 0.62 * pores);
	if (carved > 0.5) {
		float cut = texture(carving, UV).r;
		color *= 1.0 - 0.72 * cut;
	}
	ALBEDO = color;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	float sun = sunlight(world, world.y - ground) * clamp(facing.y * 0.6 + 0.5, 0.12, 1.0);
	EMISSION = color * SUN_COLOR * sun * 0.9 * sunny + color * 0.03;
}
