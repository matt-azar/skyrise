shader_type spatial;
// The light leans: a beam from the heart to the seat that nobody has taken.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "d95.gdshaderinc"

uniform float power = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	vec3 view = normalize(at - eye);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float soft = pow(abs(dot(n, view)), 1.6);
	float rays = 0.6 + 0.4 * cloud(vec2(UV.x * 44.0, TIME * 0.1)) + 0.3 * cloud(vec2(UV.x * 120.0, 5.0));
	float dust = smoothstep(0.78, 1.0, cloud(vec2(UV.x * 90.0 + TIME * 0.2, UV.y * 260.0 - TIME * 1.2)));
	ALBEDO = vec3(1.0, 0.86, 0.6) * soft * (rays + dust * 1.5) * mix(1.0, 0.45, UV.y) * power;
}
