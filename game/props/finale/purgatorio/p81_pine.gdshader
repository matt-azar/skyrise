shader_type spatial;
// The needles of the bent pine. Red is how open a place is, alpha how far out on its blade.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float sunlit = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float gust = sin(TIME * 1.9 + at.x * 1.4 + at.z) * 0.5 + sin(TIME * 5.3 + at.x * 6.0 + at.y * 4.0) * 0.25;
	VERTEX += vec3(-0.018, 0.010, 0.008) * gust * smoothstep(0.6, 2.2, VERTEX.y) * (0.5 + COLOR.a);
}

void fragment() {
	vec3 color = mix(vec3(0.045, 0.075, 0.065), vec3(0.17, 0.22, 0.16), COLOR.a * COLOR.r);
	color = mix(color, color * vec3(1.5, 1.15, 0.6), sunlit * 0.7);
	ALBEDO = color;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	float through = pow(max(dot(normalize(at - CAMERA_POSITION_WORLD), normalize(finale_key_a.xyz)), 0.0), 3.0);
	EMISSION = color * (finale_light(at, facing, COLOR.r, vec2(1.0), 0.5) + finale_key_a_color.rgb * through * 0.7);
}
