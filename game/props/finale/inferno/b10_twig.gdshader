shader_type spatial;
// Bare branches at the ends of the boughs, almost black against the light.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.2);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	ALBEDO = color;
	EMISSION = color * finale_light(at, normalize(facing), 0.7, vec2(0.8, 0.5), 0.1);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
