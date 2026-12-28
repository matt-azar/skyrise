shader_type spatial;
// Single coins on top of the drifts. A copy's own data say what metal it is of: red from old gold to bright, green for silver.
#include "b13_glint.gdshaderinc"

varying vec3 at;
varying vec3 facing;
varying flat vec4 mine;

void vertex() {
	mine = INSTANCE_CUSTOM;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize((FRONT_FACING ? facing : -facing) + vec3(0.0, 1e-5, 0.0));
	vec3 color = mix(vec3(0.22, 0.10, 0.02), vec3(0.62, 0.36, 0.09), clamp(mine.r, 0.0, 1.0));
	color = mix(color, vec3(0.30, 0.28, 0.24), step(0.5, mine.g));
	ALBEDO = color;
	METALLIC = 0.25;
	ROUGHNESS = 0.38;
	SPECULAR = 0.6;
	EMISSION = color * vec3(1.0, 0.84, 0.6) * b13_glint(at, n, CAMERA_POSITION_WORLD, 46.0) * 3.2;
}
