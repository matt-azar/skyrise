shader_type spatial;
// A neck of the hound. It is carved straight, 5 m along +Z, and is bent here along a curve through four points.
render_mode cull_disabled;
#include "b12_stone.gdshaderinc"

uniform vec3 from;
uniform vec3 out_of; // The two in the middle, which say how it leaves the shoulders and meets the head.
uniform vec3 into;
uniform vec3 to;
uniform vec3 up_from = vec3(0.0, 1.0, 0.0);
uniform vec3 up_to = vec3(0.0, 1.0, 0.0);
uniform float thick = 1.0;

const float LONG = 5.0;

void vertex() {
	float t = clamp(VERTEX.z / LONG, 0.0, 1.0);
	float s = 1.0 - t;
	vec3 middle = s * s * s * from + 3.0 * s * s * t * out_of + 3.0 * s * t * t * into + t * t * t * to;
	vec3 along = normalize(3.0 * s * s * (out_of - from) + 6.0 * s * t * (into - out_of) + 3.0 * t * t * (to - into));
	middle += along * (VERTEX.z - t * LONG);
	vec3 side = normalize(cross(mix(up_from, up_to, t), along) + vec3(1e-12));
	vec3 up = cross(along, side);
	inside = VERTEX;
	VERTEX = middle + (side * VERTEX.x + up * VERTEX.y) * thick;
	NORMAL = normalize(side * NORMAL.x + up * NORMAL.y + along * NORMAL.z);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	one = vec4(1.0);
	carved_at = inside;
	carved_normal = NORMAL;
	shape = 0.0;
	turn = mat3(1.0);
}

void fragment() {
	vec3 albedo;
	vec3 emission;
	vec3 normal;
	float roughness;
	stone(CAMERA_POSITION_WORLD, FRONT_FACING, COLOR, VIEW_MATRIX, albedo, emission, normal, roughness);
	ALBEDO = albedo;
	EMISSION = emission;
	NORMAL = normal;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
}
