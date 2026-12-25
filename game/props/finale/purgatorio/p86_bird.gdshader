shader_type spatial;
// Small birds. The points' alpha is 1 out at the tips of the wings, which beat.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

varying vec3 light;
varying vec3 color;

void vertex() {
	vec4 own = INSTANCE_CUSTOM; // Whether it flies, its moment and its kind.
	float beat = sin(TIME * 21.0 + own.g * 40.0) * smoothstep(-0.4, 0.5, sin(TIME * 1.7 + own.g * 9.0));
	float out = COLOR.a;
	VERTEX.x *= mix(1.0, mix(0.12, 1.0, own.r), out);
	VERTEX.y += out * abs(VERTEX.x) * (0.25 + 0.9 * beat) * own.r;
	VERTEX.z -= out * 0.035 * (1.0 - own.r);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	light = finale_light(at, n, 1.0, vec2(0.6, 0.8), 0.3);
	vec3 back = own.b < 0.35 ? vec3(0.06, 0.12, 0.30) : (own.b < 0.7 ? vec3(0.16, 0.10, 0.05) : vec3(0.42, 0.30, 0.04));
	vec3 breast = own.b < 0.35 ? vec3(0.62, 0.20, 0.07) : (own.b < 0.7 ? vec3(0.55, 0.12, 0.05) : vec3(0.70, 0.62, 0.20));
	color = mix(back, breast, smoothstep(0.2, -0.4, NORMAL.y) * (1.0 - out));
}

void fragment() {
	ALBEDO = color * light;
}
