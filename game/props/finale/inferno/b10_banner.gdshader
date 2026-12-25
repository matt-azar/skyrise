shader_type spatial;
// The banner that never stands still.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5);

varying vec3 at;
varying vec3 facing;

void vertex() {
	float out_ = UV.x;
	float t = TIME * 5.0;
	VERTEX.z += (sin(out_ * 9.0 - t) * 0.22 + sin(out_ * 17.0 - t * 1.7 + UV.y * 3.0) * 0.08) * out_;
	VERTEX.y -= out_ * out_ * 0.25 + sin(out_ * 6.0 - t * 0.8) * 0.06 * out_;
	NORMAL = normalize(vec3(-cos(out_ * 9.0 - t) * 0.9 * out_, 0.1, 1.0));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float torn = fract(sin(floor(UV.y * 23.0) * 91.7) * 437.5);
	if (UV.x > 0.72 + 0.28 * torn) {
		discard;
	}
	ALBEDO = color;
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	EMISSION = color * (finale_light(at, n, 0.9, vec2(0.7, 1.0), 0.3) + finale_light(at, -n, 0.5, vec2(0.3, 0.6), 0.2) * 0.4);
	ROUGHNESS = 0.9;
}
