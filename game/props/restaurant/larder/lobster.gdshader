shader_type spatial;
// A lobster under water. The first texture coordinate says what a point belongs to:
// 0 is the shell, 1 to 8 its legs, and 9 its feelers. The second is how far along it is.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://game/props/aquarium/water.gdshaderinc"

uniform float steps = 0.0; // How far it has walked.

varying vec3 world;
varying vec3 normal_out;

void vertex() {
	vec3 at = VERTEX;
	if (UV.x > 8.5) {
		at.z += sin(TIME * 0.9 + at.x * 7.0 + UV.x * 5.0) * 0.022 * UV.y * UV.y;
		at.y += cos(TIME * 0.7 + UV.x * 9.0) * 0.02 * UV.y * UV.y;
	} else if (UV.x > 0.5) {
		float pace = steps + UV.x * 2.4;
		at.x += cos(pace) * 0.013 * UV.y;
		at.y += max(sin(pace), 0.0) * 0.011 * UV.y;
	}
	VERTEX = at;
	world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec3 way = normalize(CAMERA_POSITION_WORLD - world);
	float shine = pow(max(dot(normal, normalize(way + vec3(0.1, 1.0, 0.0))), 0.0), 24.0) * 0.12;
	ALBEDO = underwater(pow(COLOR.rgb, vec3(2.2)), normal, world, CAMERA_POSITION_WORLD, vec3(shine));
}
