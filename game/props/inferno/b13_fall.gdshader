shader_type spatial;
// Coins that fall and go on falling. Everything follows from the time. A copy's own data: when, a number of its
// own, how far it falls in meters over 20, and how wide the stream is.
render_mode cull_disabled, shadows_disabled;
#include "b13_glint.gdshaderinc"

varying vec3 at;
varying vec3 facing;
varying flat float gold;

void vertex() {
	float deep = INSTANCE_CUSTOM.b * 20.0;
	float long_ = sqrt(deep / 4.9);
	float own = INSTANCE_CUSTOM.g;
	float t = fract(TIME / long_ + INSTANCE_CUSTOM.r) * long_;
	float round_ = floor(TIME / long_ + INSTANCE_CUSTOM.r);
	float chance = fract(sin(round_ * 12.9 + own * 78.2) * 437.5);
	vec3 axis = normalize(vec3(sin(own * 91.0), 0.4 * cos(own * 37.0), cos(own * 91.0)));
	float a = t * (9.0 + own * 14.0) + own * 6.0;
	mat3 k = mat3(vec3(0.0, axis.z, -axis.y), vec3(-axis.z, 0.0, axis.x), vec3(axis.y, -axis.x, 0.0));
	mat3 spin = mat3(1.0) + sin(a) * k + (1.0 - cos(a)) * k * k;
	float wide = INSTANCE_CUSTOM.a;
	vec3 path = vec3(sin(own * 40.0 + round_) * wide * (0.35 + t), -4.9 * t * t, cos(own * 57.0 + round_ * 1.7) * wide * (0.35 + t));
	VERTEX = spin * VERTEX * step(0.12, chance) + path;
	NORMAL = spin * NORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
	gold = own;
}

void fragment() {
	vec3 n = normalize((FRONT_FACING ? facing : -facing) + vec3(1e-6));
	vec3 color = mix(vec3(0.30, 0.15, 0.03), vec3(0.62, 0.36, 0.09), gold);
	ALBEDO = color;
	METALLIC = 0.2;
	ROUGHNESS = 0.35;
	EMISSION = color * (0.03 + 4.0 * b13_glint(at, n, CAMERA_POSITION_WORLD, 14.0));
}
