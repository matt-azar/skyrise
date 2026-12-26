shader_type spatial;
// Bare branches at the ends of the boughs, almost black against the light.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.2);

uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 own; // Where on the bough, which grows along its z.
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 grown = texture(bark, vec2(own.x + own.y * 0.7, own.z * 0.6 + own.y * 0.3) * 2.6).rgb;
	vec3 base = color * mix(vec3(0.35), vec3(1.7), clamp(grown * 1.6, 0.0, 1.0));
	ALBEDO = base;
	EMISSION = base * finale_light(at, normalize(facing), 0.7, vec2(0.8, 0.5), 0.1);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
