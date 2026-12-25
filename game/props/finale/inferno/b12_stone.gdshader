shader_type spatial;
render_mode cull_disabled;
#include "b12_stone.gdshaderinc"

uniform bool crowd = false; // Then each one's light is in its custom data.

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	one = crowd ? INSTANCE_CUSTOM : vec4(1.0);
	carved_at = VERTEX;
	carved_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	turn = mat3(MODEL_MATRIX);
	inside = VERTEX + (crowd ? vec3(INSTANCE_CUSTOM.z * 40.0) : vec3(0.0));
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
