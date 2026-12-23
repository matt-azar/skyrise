shader_type spatial;
// The angler's line: a thin bar bent between three places.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform vec3 from;
uniform vec3 over;
uniform vec3 to;
uniform vec3 skin_color : source_color = vec3(0.16, 0.12, 0.11);

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	float t = VERTEX.y;
	vec3 at = mix(mix(from, over, t), mix(over, to, t), t);
	vec3 along = normalize(mix(over - from, to - over, t));
	vec3 side = normalize(cross(along, vec3(0.31, 0.2, 0.93)));
	vec3 out_way = side * NORMAL.x + cross(along, side) * NORMAL.z;
	VERTEX = at + out_way * 0.0042 * (1.1 - t * 0.7);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = mat3(MODEL_MATRIX) * out_way;
}

void fragment() {
	ALBEDO = underwater(skin_color, normalize(normal_out), world, CAMERA_POSITION_WORLD, vec3(0.0));
}
