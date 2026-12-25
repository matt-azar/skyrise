shader_type spatial;
// Drops that rise from the pool, spread among the leaves, and run together again to the rock.
// Each finds its own way in the vertex shader: INSTANCE_CUSTOM is when, how far round, how far out, and how large.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "p85_rise.gdshaderinc"

uniform float pace = 0.085;
uniform float thin = 0.0; // The part of the drops that is left out.

varying float bright;
varying vec2 across;

void vertex() {
	float t = fract(INSTANCE_CUSTOM.x + TIME * pace * mix(0.8, 1.25, INSTANCE_CUSTOM.w));
	float around = INSTANCE_CUSTOM.y * 6.28318;
	vec3 here = rising(t, around, INSTANCE_CUSTOM.z);
	vec3 next = rising(t + 0.006, around, INSTANCE_CUSTOM.z);
	// Each strays a little from its neighbors.
	vec3 stray = vec3(sin(INSTANCE_CUSTOM.x * 91.0 + t * 9.0), 0.0, cos(INSTANCE_CUSTOM.y * 77.0 + t * 11.0)) * 0.10 * smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.86, t);
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + here + stray;
	vec3 way = normalize(next - here);
	vec3 toward = CAMERA_POSITION_WORLD - at;
	float far = length(toward);
	toward /= far;
	vec3 side = normalize(cross(way, toward) + vec3(1e-12));
	float size = mix(0.005, 0.013, INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w);
	float wide = max(size, far * 0.0011);
	float tall = max(size * mix(2.0, 9.0, fract(INSTANCE_CUSTOM.x * 17.0)), wide * 1.5);
	float seen = sunlight(at, 0.12, 0);
	float into = pow(clamp(dot(-toward, sun_way), 0.0, 1.0), 2.0);
	float blink = 0.55 + 0.45 * sin(TIME * 9.0 * (0.6 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.y * 40.0);
	bright = (0.22 + seen * (1.9 + 5.0 * into) * blink) * min(1.0, size / wide * 1.5);
	bright *= smoothstep(0.0, 0.02, t) * smoothstep(1.0, 0.985, t) * step(thin, fract(INSTANCE_CUSTOM.w * 13.7));
	across = UV * 2.0 - 1.0;
	vec3 there = at + side * VERTEX.x * wide * 2.0 + way * VERTEX.y * tall * 2.0;
	VERTEX = there - MODEL_MATRIX[3].xyz; // Its node is never turned.
}

void fragment() {
	float body = max(1.0 - dot(across, across), 0.0);
	ALBEDO = finale_key_a_color.rgb * vec3(1.0, 1.02, 1.08) * bright * body * body * 0.8;
}
