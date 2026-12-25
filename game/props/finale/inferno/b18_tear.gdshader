shader_type spatial;
// Tears frozen to a crystal.
render_mode unshaded, cull_back, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float grown = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	VERTEX -= NORMAL * 0.02 * (1.0 - grown);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing + (texture(frost, at.xz * 3.0).rbr - 0.5) * 0.7);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(abs(1.0 - max(dot(n, view), 0.0)), 2.0);
	float glint = 0.0;
	for (int i = 0; i < 2; i++) {
		vec3 way = normalize((i == 0 ? finale_key_a.xyz : finale_key_b.xyz) - at);
		glint += pow(max(dot(n, normalize(view + way)), 0.0), 50.0);
	}
	vec3 light = finale_light(at, n, 1.0, vec2(1.0), 0.3);
	float inside = texture(cracks, at.xz * 2.3 + n.xz * 0.05).r;
	ALBEDO = light * (vec3(0.35, 0.55, 0.68) * (0.5 + inside) + vec3(0.7, 0.85, 0.95) * edge) + vec3(0.8, 0.9, 1.0) * glint * 0.8;
	ALPHA = clamp(0.42 + edge * 0.6 + glint + inside * 0.3, 0.0, 1.0) * smoothstep(0.0, 0.4, grown);
}
