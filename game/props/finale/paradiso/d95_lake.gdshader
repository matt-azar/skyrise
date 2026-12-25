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
	// Each turned against the others, or their grid shows.
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec2 r = mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p;
	return cloud(p * 0.35 + TIME * vec2(0.05, 0.08)) + 0.5 * cloud(q * 0.9 - TIME * vec2(0.09, 0.05)) + 0.22 * cloud(r * 2.6 + TIME * vec2(0.2, -0.14));
}

// The rose as it is seen from the water, simplified.
vec3 mirrored(vec3 way) {
	float up = asin(clamp(way.y, 0.0, 1.0));
	float whorl = pow(clamp(up / 0.66, 0.0, 1.2), 0.95) * WHORLS - 0.35;
	// Without hard edges: in moving water those would look like marble.
	float a = atan(way.x, -way.z);
	float l = 0.52 + 0.2 * sin(whorl * 6.28318 - 1.2) + 0.05 * sin(a * 26.0) * smoothstep(0.0, 0.3, up);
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
	float ripple = exp(-pow(abs((r - swell) * 0.35), 2.0)) * step(0.01, swell);
	vec2 out_ = (at.xz - MIDDLE.xz) / max(r, 0.01);
	slope += out_ * sin((r - swell) * 3.0) * ripple * 0.5;
	vec3 n = normalize(vec3(-slope.x * 0.055, 1.0, -slope.y * 0.055));
	vec3 way = normalize(at - eye);
	vec3 back = reflect(way, n);
	float glance = pow(1.0 - clamp(dot(-way, n), 0.0, 1.0), 3.0);
	// Light that stands in the water itself, in slow veils.
	float veil = cloud(at.xz * 0.16 + slope * 0.1 + TIME * 0.03) * 0.6 + cloud(at.xz * 0.5 - TIME * 0.05) * 0.4;
	vec3 depth = heaven(0.12 + 0.34 * veil + 0.34 * smoothstep(20.0, 0.0, r));
	vec3 bright = mix(depth, mirrored(back), 0.16 + 0.62 * glance);
	vec3 to_heart = normalize(HEART - at);
	bright += vec3(2.4, 1.9, 1.2) * pow(max(dot(back, to_heart), 0.0), 60.0);
	// In the dark only the slopes shine, toward the point.
	vec3 to_point = normalize(MIDDLE + vec3(0.0, 1.5, 0.0) - at);
	float shine = pow(max(dot(back, to_point), 0.0), 90.0) * step(pane.x, 0.0);
	vec3 dark = vec3(1.0, 0.86, 0.62) * (shine * 0.8 + ripple * 0.5) + LAPIS * 0.25 * glance;
	vec3 fires = vec3(1.0, 0.45, 0.12) * crown * pow(max(dot(back, vec3(0.0, 0.8, 0.0)), 0.0), 3.0) * 0.12;
	ALBEDO = mix(dark + fires, bright, day);
	ALPHA = pane.x > 0.0 ? 1.0 : mix(clamp(0.16 + glance * 0.5 + shine, 0.0, 0.85), 1.0, day);
}
