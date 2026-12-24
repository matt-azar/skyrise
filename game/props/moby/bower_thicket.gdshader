shader_type spatial;
// The painted leaves on the bower's walls. UVs are meters.

#include "bower_sun.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = vec2(UV.x / 8.0, 1.0 - UV.y / 5.5);
	at += vec2(sin(TIME * 0.7 + UV.y * 2.0 + UV.x), cos(TIME * 0.6 + UV.x * 2.3)) * 0.0012;
	vec3 color = texture(leaves, at).rgb;
	ALBEDO = color * 0.9;
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	float sun = sunlight(world, world.y - ground) * (0.4 + 0.6 * smoothstep(0.0, 5.0, UV.y));
	EMISSION = color * (SUN_COLOR * sun * 1.1 + vec3(0.12, 0.15, 0.08));
}
