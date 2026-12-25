shader_type spatial;
// The floor: first a black water that only shows itself in rings, then the lake of light, in which
// the rose mirrors itself as a hill does in the water at its base.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_opaque;
#include "d95.gdshaderinc"

uniform float day = 0.0;
uniform float swell = 0.0; // A ring that runs out from the point after the touch, in meters.
uniform float crown = 0.0; // How much of the rings' light lies on it.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
}

float wave(vec2 p) {
	return cloud(p * 0.35 + TIME * vec2(0.05, 0.08)) + 0.5 * cloud(p * 0.9 - TIME * vec2(0.09, 0.05)) + 0.22 * cloud(p * 2.6 + TIME * vec2(0.2, -0.14));
}

// The rose as it is seen from the water, simplified.
vec3 mirrored(vec3 way) {
	float up = asin(clamp(way.y, 0.0, 1.0));
	float whorl = pow(clamp(up / 0.66, 0.0, 1.2), 0.95) * WHORLS - 0.35;
	float which = floor(whorl);
	float many = 8.0 + which;
	float a = atan(way.x, -way.z) / 6.28318 * many + 0.5 * mod(which, 2.0);
	float part = fract(whorl);
	float petal = part + 0.45 * pow(abs(fract(a) - 0.5) * 2.0, 2.0);
	float l = mix(0.28, 0.86, smoothstep(0.1, 0.95, petal)) * mix(0.6, 1.0, fract(a));
	l = mix(l, 1.0, smoothstep(0.62, 1.0, up)) * mix(0.35, 1.0, glory);
	return heaven(l);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	float r = distance(at.xz, MIDDLE.xz);
	float far = distance(at, eye);
	float calm = exp(-far * 0.03);
	float e = 0.12 + far * 0.012;
	float h = wave(at.xz);
	vec2 slope = vec2(wave(at.xz + vec2(e, 0.0)) - h, wave(at.xz + vec2(0.0, e)) - h) / e;
	float ripple = exp(-pow((r - swell) * 0.35, 2.0)) * step(0.01, swell);
	vec2 out_ = (at.xz - MIDDLE.xz) / max(r, 0.01);
	slope += out_ * sin((r - swell) * 3.0) * ripple * 0.5;
	vec3 n = normalize(vec3(-slope.x * 0.09, 1.0, -slope.y * 0.09));
	vec3 way = normalize(at - eye);
	vec3 back = reflect(way, n);
	float glance = pow(1.0 - clamp(dot(-way, n), 0.0, 1.0), 3.0);
	// Light that stands in the water itself, in slow veils.
	float veil = cloud(at.xz * 0.16 + slope * 0.4 + TIME * 0.03) * 0.6 + cloud(at.xz * 0.5 - TIME * 0.05) * 0.4;
	float threads = smoothstep(0.08, 0.0, abs(cloud(at.xz * 0.8 + slope * 0.6 + TIME * 0.05) - 0.5));
	vec3 depth = heaven(0.3 + 0.42 * veil + 0.12 * threads * calm + 0.22 * smoothstep(26.0, 0.0, r));
	vec3 bright = mix(depth, mirrored(back), 0.32 + 0.6 * glance);
	vec3 to_heart = normalize(HEART - at);
	bright += vec3(2.4, 1.9, 1.2) * pow(max(dot(back, to_heart), 0.0), 60.0);
	// In the dark only the slopes shine, toward the point.
	vec3 to_point = normalize(MIDDLE + vec3(0.0, 1.5, 0.0) - at);
	float shine = pow(max(dot(back, to_point), 0.0), 90.0);
	vec3 dark = vec3(1.0, 0.86, 0.62) * (shine * 0.8 + ripple * 0.5) + LAPIS * 0.25 * glance;
	vec3 fires = vec3(1.0, 0.45, 0.12) * crown * pow(max(dot(back, vec3(0.0, 0.8, 0.0)), 0.0), 3.0) * 0.12;
	ALBEDO = mix(dark + fires, bright, day);
	ALPHA = mix(clamp(0.16 + glance * 0.5 + shine, 0.0, 0.85), 1.0, day);
}
