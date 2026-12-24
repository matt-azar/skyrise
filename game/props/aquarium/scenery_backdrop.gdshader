shader_type spatial;
// A wall of a tank that does not look like one. The line of sight goes on past
// it over the sand and between far rocks until the water hides everything.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec3 sand : source_color = vec3(0.6, 0.55, 0.42);
uniform vec3 rock : source_color = vec3(0.2, 0.24, 0.22);
uniform float bank = 0.3; // Where the sand meets the wall, above the bottom.
uniform float ridge = 0.5; // How high the far rocks go, as a part of the height.
uniform float shafts = 0.3;

const float FAR = 45.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(float x, float period) {
	float i = floor(x);
	float f = smoothstep(0.0, 1.0, fract(x));
	return mix(fract(sin(mod(i, period) * 91.7) * 4375.85), fract(sin(mod(i + 1.0, period) * 91.7) * 4375.85), f);
}

// How much of a ring of far rocks covers this line of sight, and where.
float far_rocks(vec3 from, vec3 way, float ring, float seed, out vec3 at) {
	vec2 middle = (box_min.xz + box_max.xz) * 0.5;
	vec2 size = (box_max.xz - box_min.xz) * 0.5 + 1.0;
	vec2 p = (from.xz - middle) / size;
	vec2 d = way.xz / size;
	float a = dot(d, d);
	float b = dot(p, d);
	float inner = b * b - a * (dot(p, p) - ring * ring);
	float t = (-b + sqrt(max(inner, 0.0))) / max(a, 0.0001);
	at = from + way * t;
	float turn = atan(at.z - middle.y, at.x - middle.x) / TAU + 0.5;
	float high = wave(turn * 17.0 + seed, 17.0) * 0.6 + wave(turn * 47.0 + seed, 47.0) * 0.28 + wave(turn * 131.0 + seed, 131.0) * 0.12;
	high = box_min.y + (high * 1.5 - 0.25) * ridge * (box_max.y - box_min.y);
	return smoothstep(-0.12, 0.12, high - at.y) * step(0.0, inner);
}

void fragment() {
	vec3 camera = CAMERA_POSITION_WORLD;
	float to_wall = length(world - camera);
	vec3 way = (world - camera) / to_wall;
	float water = water_between(camera, world);
	float ground = box_min.y + bank;
	float beyond = FAR;
	if (way.y < -0.0005) {
		beyond = min(beyond, (ground - world.y) / way.y);
	} else if (way.y > 0.0005) {
		beyond = min(beyond, (box_max.y - world.y) / way.y);
	}
	beyond = max(beyond, 0.0);
	vec3 end = world + way * beyond;
	vec3 color = vec3(0.0);
	if (way.y < 0.0 && beyond < FAR) {
		color = sand * mix(1.0, 0.3 + 1.4 * texture(detail, end.xz * 0.7).a, 0.3) * light_under(vec3(0.0, 1.0, 0.0), end);
	} else if (beyond < FAR) {
		color = surface_from_below(way, end.xz);
	}
	color = veil(color, end, camera, water + beyond);
	for (int i = 2; i >= 1; i--) {
		vec3 at;
		float cover = far_rocks(world - way * 0.02, way, 1.0 + float(i) * 0.55, float(i) * 5.0, at);
		float away = max(dot(at - world, way), 0.0);
		if (away < beyond + 0.6) {
			vec3 stone = rock * (0.4 + 0.9 * texture(detail, vec2(at.x + at.z, at.y) * 0.21).r) * light_under(vec3(0.0, 0.3, 0.0), at);
			color = mix(color, veil(stone, at, camera, water + away), cover);
		}
	}
	if (shafts > 0.0) {
		vec3 deep = world + way * min(beyond, 3.0);
		float lean = deep.x + deep.z * 0.8 + (box_max.y - deep.y) * 0.32;
		float beams = wave(lean * 1.7 + TIME * 0.07, 512.0) * wave(lean * 4.3 - TIME * 0.11 + 400.0, 512.0);
		float high = clamp((deep.y - box_min.y) / (box_max.y - box_min.y), 0.0, 1.0);
		color += water_color * light_color * light_power * beams * shafts * high * high * (1.0 - exp(-murk * 2.0 * (water + 2.0)));
	}
	ALBEDO = color;
}
