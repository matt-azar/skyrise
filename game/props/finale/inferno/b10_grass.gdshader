shader_type spatial;
// The green enamel of the lawn: blades and flowers, darker at the root.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 root : source_color = vec3(0.03, 0.06, 0.03);
uniform vec3 tip : source_color = vec3(0.24, 0.33, 0.19);
uniform float tall = 0.3;

varying vec3 at;
varying float up;
varying float tone;

void vertex() {
	up = clamp(VERTEX.y / tall, 0.0, 1.0);
	vec3 base = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(base.xz, vec2(12.9, 78.2))) * 43758.5);
	float sway = sin(TIME * 0.7 + base.x * 0.6 + base.z * 0.4) * 0.05 + sin(TIME * 1.7 + base.x * 2.1) * 0.02;
	VERTEX.x += sway * up * up;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = mix(root, tip * mix(0.75, 1.25, tone), COLOR.r > 0.5 ? up : 1.0) * (COLOR.r > 0.5 ? vec3(1.0) : vec3(2.2, 1.9, 2.4));
	ALBEDO = color;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	EMISSION = color * finale_light(at, normalize(vec3(0.0, 1.0, 0.0) + view * 0.4), mix(0.6, 1.0, up), vec2(1.0), 0.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
}
