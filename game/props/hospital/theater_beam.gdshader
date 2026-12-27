shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Lantern light in dusty air. The mesh is a cone one meter long, stretched to fit.

uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.84);
uniform float power = 0.0;
varying float along;
varying vec3 spot;

void vertex() {
	along = UV.y;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float soft(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float dust = 0.55 + 0.9 * soft(spot * 3.1 + vec3(TIME * 0.05, TIME * 0.09, 0.0)) * soft(spot * 7.0 - vec3(0.0, TIME * 0.07, TIME * 0.05));
	ALBEDO = tint * power * dust * pow(facing, 2.2) * mix(0.34, 0.07, along);
}
