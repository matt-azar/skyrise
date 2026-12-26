shader_type spatial;
// A small bright cloud that hangs about the mountain. It turns to the eye.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 light : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 shade : source_color = vec3(0.58, 0.66, 0.78);
uniform float bright = 1.3;

varying float which;
varying float far;

void vertex() {
	which = INSTANCE_CUSTOM.r;
	vec3 middle = MODEL_MATRIX[3].xyz + vec3(-TIME * (0.5 + which), 0.0, 0.0);
	vec3 to = CAMERA_POSITION_WORLD - middle;
	far = length(to);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	vec3 up = normalize(cross(to, side) + vec3(1e-12));
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 there = middle + side * VERTEX.x * size.x + up * VERTEX.y * size.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(there, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	vec2 p = UV * vec2(0.62, 0.30) + vec2(which * 7.0, which * 3.3);
	float form = 1.0 - length(vec2(q.x, q.y > -0.25 ? (q.y + 0.25) * 0.9 : (q.y + 0.25) * 2.4));
	if (finale_detail < 0.25 && form + fwidth(form) < 0.0) { // Outside it nothing is read on Low.
		discard;
	}
	float body = texture(clouds, p + TIME * 0.0006).g * 0.6 + texture(clouds, p * 2.4 - TIME * 0.001).g * 0.28 + texture(clouds, p * 6.0).b * 0.12;
	float much = smoothstep(0.30, 0.62, body * 0.75 + form * 0.75 - 0.12) * smoothstep(0.0, 0.22, form);
	float before = texture(clouds, p + vec2(0.018, -0.022)).g;
	float relief = clamp(0.55 + (texture(clouds, p).g - before) * 1.8 + q.y * 0.42, 0.0, 1.0);
	ALBEDO = mix(shade, light * bright, relief);
	ALPHA = much * 0.92 * smoothstep(30.0, 90.0, far);
}
