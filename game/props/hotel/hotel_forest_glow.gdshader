shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;
// A soft round light seen from any side: fireflies, a spark, a far lantern.

#include "elsewhere.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.3);
uniform float power = 1.0;
uniform float core = 12.0; // How small the bright middle is.

varying vec3 world;
varying float shine;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	world = middle + (right * VERTEX.x + up * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	shine = COLOR.a;
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	float off = length(UV - 0.5) * 2.0;
	float light = exp(-off * off * core) + exp(-off * off * 5.0) * 0.16 * (1.0 - smoothstep(0.6, 1.0, off));
	ALBEDO = color * light * power * shine;
}
