shader_type spatial;
// The player's own hands on the rungs. Light comes through them more and more.
render_mode ambient_light_disabled, cull_back, depth_draw_always;
#include "d93_light.gdshaderinc"

uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform float light_through : hint_range(0.0, 1.0) = 0.0;

varying vec3 own;
varying vec3 at;
varying vec3 facing;
varying float gilt;

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float grain = d93_cloud(own * 260.0) * 0.6 + d93_cloud(own * 90.0) * 0.4;
	float warm = smoothstep(0.03, 0.11, own.y) * 0.5 + d93_cloud(own * 34.0) * 0.5; // Redder at the knuckles.
	vec3 skin = mix(vec3(0.60, 0.37, 0.24), vec3(0.62, 0.29, 0.19), warm * 0.7) * mix(0.88, 1.08, grain);
	float rim = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.5);
	vec3 bent = normalize(n + (vec3(grain) - 0.5) * 0.10);
	ALBEDO = skin * mix(1.0, 0.5, light_through);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	gilt = 0.0;
	EMISSION = skin * d93_around(bent, COLOR.r) + vec3(0.50, 0.12, 0.04) * (1.0 - COLOR.r) * 0.10
			+ rim * vec3(1.0, 0.80, 0.52) * (0.22 + light_through * 0.8) * COLOR.r
			+ mix(vec3(0.0), vec3(1.05, 0.74, 0.44), light_through * 0.55);
	ROUGHNESS = 0.6;
	float arm = length(own);
	ALPHA = shown * smoothstep(0.335, 0.20, arm);
}

#include "d93_sun.gdshaderinc"
