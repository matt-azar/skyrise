shader_type spatial;
// Floor and tile in the dry tunnel. The water above throws its moving light on
// them, and from outside the tank they fade with the water in between. Until
// the tunnel adopts it the water is dark, so baking sees only the color.
render_mode fog_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float picture_scale = 1.0;
uniform float roughness = 0.35;
uniform float shimmer = 0.5;

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec3 weight = pow(abs(normal), vec3(8.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 at = world * picture_scale;
	vec3 base = color * (texture(picture, at.zy).rgb * weight.x + texture(picture, at.xz).rgb * weight.y + texture(picture, at.xy).rgb * weight.z);
	float water = water_between(CAMERA_POSITION_WORLD, world);
	ALBEDO = base * exp(-murk * 1.6 * water);
	ROUGHNESS = roughness;
	SPECULAR = 0.4;
	EMISSION = veil(base * light_under(normal, world) * shimmer, world, CAMERA_POSITION_WORLD, water);
}
