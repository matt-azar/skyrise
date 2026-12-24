shader_type spatial;
// The ground of the bower, "with a gorgeous carpet on it, whereof the ground-vine tendrils
// formed the warp and woof, and the living flowers the figures".

#include "bower_sun.gdshaderinc"

uniform sampler2D carpet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = texture(carpet, world.xz * 0.25).rgb;
	ALBEDO = color * 1.15;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	EMISSION = color * (SUN_COLOR * sunlight(world, 0.0) * 2.4 + 0.09);
}
