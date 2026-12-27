shader_type spatial;
// The sand of the touch pool: ridges, grains, moving light, and the shadows of
// whatever swims or reaches over it.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "pool_ripples.gdshaderinc"

uniform vec3 color : source_color = vec3(0.9, 0.7, 0.46);
uniform vec4 shades[6]; // x and z in the world, size, darkness.

varying vec3 world;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(i), grain(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(grain(floor(i + vec2(0.0, 1.0) + 0.5)), grain(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 moved = bent(world, CAMERA_POSITION_WORLD, TIME);
	vec3 at = world + vec3(moved.x, 0.0, moved.y);
	float wide = length(fwidth(at.xz));
	float wander = cloud(at.xz * 2.6) * 5.0 + cloud(at.xz * 6.0) * 1.6;
	float ridge = sin(at.z * 62.0 + at.x * 14.0 + wander);
	vec3 normal = normalize(vec3(cos(at.z * 62.0 + at.x * 14.0 + wander) * -0.05, 1.0, cos(at.z * 62.0 + at.x * 14.0 + wander) * -0.24));
	vec3 base = color * (0.86 + 0.12 * ridge) * (0.82 + 0.34 * cloud(at.xz * 4.0));
	float fine = 1.0 - smoothstep(0.0008, 0.003, wide);
	float speck = grain(at.xz * 620.0);
	base *= 1.0 + (speck - 0.5) * 0.34 * fine;
	base = mix(base, vec3(0.13, 0.1, 0.08), step(0.985, grain(at.xz * 330.0)) * fine * 0.7);
	base *= COLOR.rgb * COLOR.rgb * 2.0;
	float light = 1.0;
	for (int i = 0; i < 6; i++) {
		if (shades[i].w > 0.0) {
			light *= 1.0 - shades[i].w * (1.0 - smoothstep(shades[i].z * 0.35, shades[i].z, distance(at.xz, shades[i].xy)));
		}
	}
	// A ring on the surface is a bright line on the sand.
	float line = clamp(dot(lean(at.xz, TIME), vec2(0.7)) * 1.5, -0.25, 0.5);
	base *= light * (1.0 + line);
	ALBEDO = underwater(base, normal, at, CAMERA_POSITION_WORLD, vec3(0.0));
}
