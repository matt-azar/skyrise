// The smoke over the fires, walked through from the eye to what is behind it. For b15_haze and b15_haze_low.
#include "b15_fire.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform sampler3D lumps : repeat_enable, filter_linear;
uniform float thick = 0.015;
uniform vec3 far_color : source_color = vec3(0.07, 0.012, 0.005);

vec3 seen_at(vec2 uv, mat4 unproject, mat4 view) {
	vec4 p = unproject * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	return (view * vec4(p.xyz / p.w, 1.0)).xyz;
}

// Its light, and in w how much of what is behind still shows.
vec4 b15_smoke(vec3 eye, vec3 way, float far, vec2 pixel, int steps) {
	vec3 lit = vec3(0.0);
	float start = fract(52.98 * fract(dot(floor(pixel), vec2(0.0671, 0.00584))));
	float before = 0.0;
	float clear = 1.0;
	for (int i = 0; i < steps; i++) {
		float t = (float(i) + start) / float(steps);
		float went = far * t * t;
		vec3 p = eye + way * went;
		float high = p.y - origin.y;
		float dense = thick * (0.25 + 1.0 * exp(-max(high, 0.0) * 0.16)) * smoothstep(-3.0, -0.5, high);
		dense *= 0.55 + 0.9 * texture(lumps, p * vec3(0.045, 0.07, 0.045) + vec3(0.0, -TIME * 0.02, 0.0)).g;
		float soak = 1.0 - exp(-dense * (went - before));
		before = went;
		float amount = textureLod(glow, (p.xz - origin.xz - vec2(0.0, GLOW_MIDDLE)) / GLOW_SPAN + 0.5, 3.0 + 0.12 * max(high, 0.0)).r;
		amount = amount * amount * 2.5 / (1.0 + max(high, 0.0) * 0.10);
		lit += clear * soak * (far_color * 0.6 + vec3(1.0, 0.13, 0.025) * amount * 0.6) * fires;
		clear *= 1.0 - soak;
	}
	return vec4(lit, clear);
}
