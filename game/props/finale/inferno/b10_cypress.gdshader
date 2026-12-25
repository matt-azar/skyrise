shader_type spatial;
// A cypress, or ivy: almost black, with the light only on the outermost sprays.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.17, 0.22, 0.16);
uniform float sways = 1.0;

varying vec3 at;
varying vec3 facing;
varying float open;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 0.6 + foot.x * 0.7 + foot.z * 0.3) * 0.12 + sin(TIME * 1.9 + at.y * 1.3 + foot.x) * 0.025;
	VERTEX.x += sways * sway * VERTEX.y * VERTEX.y;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	open = COLOR.r;
}

void fragment() {
	vec3 leaf = color * mix(0.12, 1.0, open);
	ALBEDO = leaf;
	EMISSION = leaf * finale_light(at, normalize(facing), 0.35 + 0.5 * open, vec2(0.9), 0.1);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(facing), 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
