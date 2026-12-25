shader_type spatial;
// The flames behind the seraphs of each ring: tongues of fire laid like gold leaf, scored with fine rays.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "d95.gdshaderinc"

uniform float spin[9];
uniform float fire = 0.2;
uniform float wake = 0.0;

varying vec3 at;
varying flat float ring;

void vertex() {
	ring = COLOR.r * 16.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
}

void fragment() {
	// Still, the rings go on below the water. Once they move they rise out of it.
	float under = smoothstep(0.02, -0.02, at.y) * wake;
	if (under > 0.98) {
		discard;
	}
	if (is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	int which = int(ring + 0.5);
	float out_ = UV.y; // 0 at its inner edge, 1 at the tips.
	float round_ = UV.x * 6.28318 - spin[which];
	float many = 34.0 + floor(ring + 0.5) * 22.0;
	float x = round_ / 6.28318 * many;
	x += (cloud(vec2(x * 0.5, out_ * 2.0 - TIME * (0.35 + wake * 0.6))) - 0.5) * 2.6 * out_;
	float tongue = abs(fract(x) - 0.5) * 2.0;
	float high = 0.5 + 0.5 * dice(vec2(floor(x), ring)) + 0.12 * sin(TIME * 2.0 + floor(x));
	float flame = smoothstep(0.0, 0.25, high * (1.0 - tongue * tongue) - out_ * 0.95 + 0.08) * smoothstep(0.0, 0.08, out_);
	float rays = 0.55 + 0.45 * smoothstep(0.3, 0.7, abs(fract(round_ / 6.28318 * many * 3.0 + out_ * 1.5) - 0.5) * 2.0);
	rays = mix(0.8, rays * 0.5 + 0.4, clamp(1.4 - fwidth(round_) / 6.28318 * many * 7.0 * 2.0, 0.0, 1.0));
	float t = ring / 8.0;
	vec3 own = t < 0.5 ? mix(vec3(1.0, 0.58, 0.18), vec3(1.0, 0.5, 0.12), t * 2.0) : mix(vec3(1.0, 0.5, 0.12), vec3(0.7, 0.1, 0.04), t * 2.0 - 1.0);
	float line = smoothstep(0.05, 0.02, abs(out_ - 0.06)) * 1.3;
	ALBEDO = (mix(own, own.rgg * vec3(1.0, 0.85, 0.5), 0.3) * flame * rays * mix(0.8, 0.25, out_) + own * line) * fire * mix(1.0, 0.5, t * (1.0 - wake)) * (1.0 - under);
}
