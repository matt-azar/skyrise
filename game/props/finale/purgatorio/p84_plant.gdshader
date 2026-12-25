shader_type spatial;
// Dry grass, broom, thyme and cypresses. The points' red is how light a leaf is, green how far up it is, and blue 1 on flowers.
render_mode cull_disabled;
#include "p84.gdshaderinc"

uniform vec3 root : source_color = vec3(0.16, 0.13, 0.08);
uniform vec3 tip : source_color = vec3(0.62, 0.52, 0.33);
uniform vec3 flower : source_color = vec3(0.92, 0.72, 0.18);
uniform float sways = 0.06;
uniform float slow = 1.0;
uniform float solid = 0.0; // 1 for what is dense, and lit by its shape.

varying vec3 at;
varying vec3 facing;
varying vec4 mine;

void vertex() {
	vec3 stand = MODEL_MATRIX[3].xyz;
	mine = INSTANCE_CUSTOM;
	float wind = 0.6 + 0.6 * sin(TIME * 0.55 - stand.x * 0.35 + stand.z * 0.25) + 0.35 * sin(TIME * 2.1 * slow + stand.x * 2.3 + stand.z * 1.7);
	float bend = COLOR.g * COLOR.g * sways * wind;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(0.81, -0.12, -0.58) * bend;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL + vec3(0.0, 0.001, 0.0));
	mine.r *= p84_last(at.y - base);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	normal = normalize(mix(vec3(0.0, 0.8, 0.0) + normal * 0.6, normal, solid));
	vec3 color = mix(root, tip * mix(0.7, 1.2, mine.b), COLOR.g) * mix(0.3, 1.0, COLOR.r);
	color = mix(color, flower, step(0.6, COLOR.b));
	vec3 way = normalize(finale_key_a.xyz);
	float through = pow(max(dot(-view, way), 0.0), 3.0) * (1.0 - solid) * mine.r * COLOR.g; // The last light behind the blades.
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = color * (finale_light(at, normal, mix(0.55, 1.0, COLOR.g), mine.rg, 0.35) + p84_warm(at, normal) + finale_key_a_color.rgb * through * 0.8);
}
