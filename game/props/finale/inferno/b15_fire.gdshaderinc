// The light of hundreds of fires, from a map of it that tools/finale/land/b15.py draws.
// B15Field gives these values to every material of the level.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D glow : repeat_disable, filter_linear_mipmap; // Red is how much, green and blue where from.
uniform vec3 origin = vec3(0.0); // Of the level, in the world.
uniform float fires : hint_range(0.0, 1.0) = 1.0;

const float GLOW_SPAN = 96.0;
const float GLOW_MIDDLE = -6.0;

vec3 b15_red(float amount) {
	return mix(vec3(1.0, 0.10, 0.018), vec3(1.0, 0.40, 0.14), smoothstep(0.05, 1.5, amount));
}

float b15_flicker(vec2 at) {
	return 1.0 + 0.10 * sin(TIME * 7.3 + at.x * 1.1 + at.y * 0.7) + 0.08 * sin(TIME * 12.1 - at.x * 0.6 + at.y * 1.3) + 0.06 * sin(TIME * 3.1 + at.y * 2.0);
}

// How much light there is at a place, whatever faces it. Higher up, more fires share in it.
vec4 b15_there(vec3 at) {
	vec3 p = at - origin;
	float high = max(p.y - 1.2, 0.0);
	vec4 there = textureLod(glow, (p.xz - vec2(0.0, GLOW_MIDDLE)) / GLOW_SPAN + 0.5, clamp(log2(max(1.0 + high * 2.2, 1e-6)), 0.0, 7.0));
	float amount = there.r * there.r * 2.5 / (1.0 + high * 0.05) * smoothstep(-2.6, -0.2, p.y) * fires;
	return vec4(there.g * 2.0 - 1.0, clamp((1.3 - p.y) * 0.4, -1.3, 0.55), there.b * 2.0 - 1.0, amount);
}

// `there` is b15_there(at), for a shader that needs it itself too.
vec3 b15_light_of(vec4 there, vec3 at, vec3 normal, float open) {
	vec2 flat_way = there.xz;
	float one_way = clamp(length(flat_way), 0.0, 1.0);
	vec3 way = normalize(vec3(there.x, there.y * max(one_way, 0.35), there.z) + vec3(0.0001));
	float lit = clamp((dot(normal, way) + 0.12) / 1.12, 0.0, 1.0) * mix(0.55, 1.75, one_way);
	float around = (1.0 - one_way) * 0.22 + 0.03;
	float amount = there.w * (lit + around) * open;
	return b15_red(amount) * amount * 3.0 * b15_flicker(floor(at.xz * 0.4));
}

vec3 b15_light(vec3 at, vec3 normal, float open) {
	return b15_light_of(b15_there(at), at, normal, open);
}

// A picture laid on from three sides, with its sharpness worked out from how far off it is.
// Softer than three() where a surface is seen edge on, but it costs a slow card much less. `pixel` is how much of
// the world a pixel covers, in units of `p`.
vec3 b15_soft_three(sampler2D from, vec3 p, vec3 w, float pixel) {
	float level = log2(max(float(textureSize(from, 0).x) * pixel, 1.0));
	vec3 sum = vec3(0.0);
	if (w.x > 0.0) {
		sum += textureLod(from, p.zy, level).rgb * w.x;
	}
	if (w.y > 0.0) {
		sum += textureLod(from, p.xz, level).rgb * w.y;
	}
	if (w.z > 0.0) {
		sum += textureLod(from, p.xy, level).rgb * w.z;
	}
	return sum;
}

// What is within `reach` meters, for the four pixels that a card shades together alike, so that textures can be read there.
bool b15_within(float far, float reach) {
	return far - fwidth(far) < reach;
}
