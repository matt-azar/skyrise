shader_type spatial;
// The top of the still pool. It draws only what it reflects.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;

#include "bower_water.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 slope = lean(at.xz, TIME);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	float edge = 0.02 + 0.98 * pow(1.0 - clamp(dot(up, -look), 0.0, 1.0), 5.0);
	vec3 back = reflect(look, up);
	// It reflects a gray sky that isn't there.
	float sky = smoothstep(0.0, 0.9, back.y);
	vec3 color = mix(vec3(0.012, 0.035, 0.040), vec3(0.16, 0.27, 0.27), sky);
	float glint = smoothstep(0.982, 0.999, dot(back, normalize(vec3(0.15, 1.0, -0.25))));
	float shore = smoothstep(RADIUS - 0.05, RADIUS - 0.01, length(at.xz - middle));
	ALBEDO = color * edge + vec3(0.55, 0.72, 0.70) * (glint * 0.16 + shore * 0.10);
	ALPHA = clamp(edge * 0.75 + glint * 0.10, 0.0, 0.9);
}
