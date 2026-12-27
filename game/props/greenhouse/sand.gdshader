shader_type spatial;
// Raked sand. The heights come from a picture, with 0.5 for flat.

uniform sampler2D heights : filter_linear, repeat_disable;
// Meters across the sand, and its deepest groove.
uniform vec2 size = vec2(2.04, 1.12);
uniform float depth = 0.0072;
uniform vec3 paint : source_color = vec3(0.79, 0.74, 0.64);
// A front that crosses the sand and leaves it smooth behind, from 0 to 1.
uniform float smoothed = 0.0;

varying vec3 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

float height(vec2 uv) {
	float front = smoothed * 1.3 - uv.x - 0.06 * sin(uv.y * 9.0);
	float rest = smoothstep(0.0, 0.14, front);
	float push = smoothstep(-0.02, 0.0, front) * smoothstep(0.05, 0.0, front) * step(0.001, smoothed) * step(smoothed, 0.999);
	return mix(texture(heights, uv).r - 0.5, 0.0, rest) + push * 0.25;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(heights, 0));
	// A wider step than one dot keeps the slopes smooth.
	float left = height(UV - vec2(texel.x, 0.0)) + height(UV - vec2(texel.x * 0.5, 0.0));
	float right = height(UV + vec2(texel.x, 0.0)) + height(UV + vec2(texel.x * 0.5, 0.0));
	float back = height(UV - vec2(0.0, texel.y)) + height(UV - vec2(0.0, texel.y * 0.5));
	float front = height(UV + vec2(0.0, texel.y)) + height(UV + vec2(0.0, texel.y * 0.5));
	vec2 slope = vec2(right - left, front - back) * depth * 2.0 / (3.0 * texel * size);
	float middle = height(UV);
	// Every grain leans its own way, until they are too small to see.
	vec2 grain = at.xz * 1100.0;
	float near = 1.0 - smoothstep(0.4, 1.6, max(length(dFdx(grain)), length(dFdy(grain))));
	float dune = noise(at.xz * 7.0) * 0.5 + noise(at.xz * 23.0) * 0.3;
	vec2 lean = (vec2(hash(floor(grain)), hash(floor(grain) + 71.0)) - 0.5) * 0.7 * near;
	vec3 normal = normalize(vec3(-slope.x - lean.x, 1.0, -slope.y - lean.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);
	float speck = hash(floor(grain) + 13.0);
	vec3 color = paint * (0.9 + 0.12 * dune) * mix(1.0, 0.8 + 0.4 * speck, near);
	color = mix(color, color * vec3(0.55, 0.5, 0.45), step(0.965, speck) * near);
	// Soft light alone would flatten the grooves, so they keep some shade.
	color *= 1.0 + clamp(dot(slope, vec2(-0.55, -0.4)), -0.5, 0.45);
	color *= clamp(1.0 + middle * 0.75, 0.55, 1.2);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
