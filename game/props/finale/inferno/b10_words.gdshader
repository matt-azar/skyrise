shader_type spatial;
// The words over the gate, cut into the stone. The picture holds how deep each place is.
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D depth : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.6);

varying vec3 at;
varying vec3 facing;
varying vec3 along;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0));
	along = normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
}

void fragment() {
	vec2 e = 1.4 / vec2(textureSize(depth, 0));
	float here = texture(depth, UV).r;
	float dx = texture(depth, UV + vec2(e.x, 0.0)).r - texture(depth, UV - vec2(e.x, 0.0)).r;
	float dy = texture(depth, UV - vec2(0.0, e.y)).r - texture(depth, UV + vec2(0.0, e.y)).r;
	vec3 stone = texture(rock_color, at.xy / 3.0).rgb * mix(vec3(0.7), vec3(1.3), texture(rock_color, at.yx * 0.11).r);
	vec3 bent = normalize(facing - along * (dx * 3.4 + (stone.r - 0.4) * 0.3) - vec3(0.0, dy * 3.4 + (stone.g - 0.4) * 0.3, 0.0));
	vec3 color = stone * tint * mix(0.07, 1.0, here);
	ALBEDO = color;
	EMISSION = color * finale_light(at, bent, mix(0.4, 0.95, here), vec2(1.0), 0.05);
	ROUGHNESS = 0.9;
}
