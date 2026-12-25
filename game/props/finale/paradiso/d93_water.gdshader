shader_type spatial;
// The spring: 0 is still water with rings in it, 1 is what falls.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
#include "d93_light.gdshaderinc"

uniform int kind = 0;

varying vec3 at;
varying vec3 own;

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind == 1) {
		VERTEX.xz *= 1.0 + 0.25 * sin(VERTEX.y * 60.0 + TIME * 26.0);
	}
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	if (kind == 1) {
		float streak = 0.5 + 0.5 * sin(own.y * 70.0 + TIME * 30.0 + UV.x * 12.0);
		ALBEDO = mix(vec3(0.55, 0.62, 0.72), vec3(1.3, 1.25, 1.1), streak * streak);
		ALPHA = 0.35 + 0.45 * streak;
	} else {
		float r = length(UV * 2.0 - 1.0);
		vec2 from = own.xz + vec2(0.0, 0.085);
		float far = length(from);
		float wave = cos(far * 120.0 - TIME * 9.0) * exp(-far * 7.0);
		vec2 slope = from / max(far, 0.001) * wave * 0.22;
		vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
		float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
		vec3 deep = mix(vec3(0.03, 0.07, 0.22), vec3(0.22, 0.24, 0.30), smoothstep(0.55, 1.0, r));
		ALBEDO = mix(deep, d93_mirror(reflect(-view, n), 0.1), 0.06 + 0.55 * edge);
		ALPHA = 0.86 * step(r, 1.0);
	}
}
