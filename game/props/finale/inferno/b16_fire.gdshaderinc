// The fire that falls on the desert of B16. Nothing of it is kept anywhere: where and when each flake
// lands follows from the time, so the flakes themselves and the sand they light agree.
// The ground is a net of cells. One flake lands in each cell every PERIOD seconds.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D high : filter_linear, repeat_disable; // The ground, from tools/finale/land/b16.py.
uniform vec4 high_rect; // Where it begins (x, z) and how large it is.
uniform float base = 0.0; // The floor's height in the world.

const float CELL = 5.0;
const float PERIOD = 6.4;
const float FLAKES = 3.0; // In the air over each cell.
const float MIDDLE = -108.0;
const float ABYSS = 46.0;
const vec3 FIRE = vec3(1.0, 0.30, 0.045);

float f_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Chance for the corners of a cloud's cells, worked out in whole numbers: the river takes its slope from
// f_cloud, and where two cells differ by a hair at the corner they share, a dark line runs along their edge.
float f_corner(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) >> 8u) / 16777216.0;
}

float f_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(f_corner(i), f_corner(floor(i + vec2(1, 0) + 0.5)), f.x), mix(f_corner(floor(i + vec2(0, 1) + 0.5)), f_corner(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float dike_bend(float z) {
	return 1.1 * sin((z + 10.0) * 0.085) * smoothstep(8.0, 20.0, -z) * smoothstep(-64.0, -50.0, z);
}

// Over the brook and its banks the flakes go out before they land.
float over_dike(vec2 p) {
	float u = p.x - dike_bend(p.y);
	return smoothstep(-2.6, -1.2, u) * smoothstep(9.0, 7.6, u) * step(MIDDLE, p.y);
}

float ground_at(vec2 p) {
	return base + textureLod(high, (p - high_rect.xy + 0.5) / high_rect.zw, 0.0).r;
}

// Where the n-th flake of a cell lands, and its size.
vec3 landing(vec2 cell, float n) {
	vec2 seed = cell + n * vec2(17.13, 7.71);
	float big = f_hash(seed + 5.1);
	return vec3((cell + 0.08 + 0.84 * vec2(f_hash(seed), f_hash(seed + 11.7))) * CELL, 0.5 + 1.25 * big * big);
}

// Does fire fall here at all?
float burns(vec2 p) {
	float r = distance(p, vec2(0.0, MIDDLE));
	return smoothstep(99.0, 96.0, r) * smoothstep(ABYSS, ABYSS + 1.0, r) * (1.0 - over_dike(p));
}

// The light of the flakes about to land and of those that burn out on the ground.
// w is how much a flake lies on this very spot.
vec4 fire_light(vec3 at, vec3 normal, float time) {
	vec4 sum = vec4(0.0);
	float r = distance(at.xz, vec2(0.0, MIDDLE));
	if (r > 103.0 || at.y - base > 8.0 || at.y - base < -8.0) {
		return sum;
	}
	vec2 here = floor(at.xz / CELL);
	// On Low a flake lights only half as far, so the cells on the far sides can be left out.
	bool few = finale_detail < 0.25;
	float reach = few ? CELL * 0.5 : CELL;
	ivec2 from = few ? ivec2(floor(at.xz / CELL - here - 0.5)) : ivec2(-1);
	ivec2 to = few ? from + 1 : ivec2(1);
	for (int x = from.x; x <= to.x; x++) {
		for (int y = from.y; y <= to.y; y++) {
			vec2 cell = floor(here + vec2(float(x), float(y)) + 0.5);
			float t = time / PERIOD + f_hash(cell * 1.7 + 3.0);
			float n = floor(t);
			float age = fract(t) * PERIOD;
			for (int k = 0; k < 2; k++) {
				vec3 spot = landing(cell, n + float(k));
				vec2 flat_ = at.xz - spot.xy;
				float near = dot(flat_, flat_);
				if (near > reach * reach) {
					continue;
				}
				float up = k == 0 ? 0.12 : (PERIOD - age) * 1.15;
				float strength = k == 0 ? exp(-age * 0.55) * (1.0 - age / PERIOD) : 1.0;
				vec3 way = vec3(-flat_.x, ground_at(spot.xy) + up + 0.2 - at.y, -flat_.y);
				float d2 = dot(way, way);
				float lit = clamp(dot(normal, way / sqrt(max(d2 + 0.01, 0.0))) * 0.75 + 0.25, 0.0, 1.0);
				float fades = 1.0 - near / (reach * reach);
				strength *= spot.z * burns(spot.xy) * fades * fades;
				sum.rgb += FIRE * lit * strength * 3.6 / (0.4 + d2);
				if (k == 0) {
					float edge = 0.30 * spot.z * (1.0 - 0.45 * age / PERIOD) + 0.10 * (f_cloud(at.xz * 9.0 + n) - 0.5);
					sum.w += strength * smoothstep(edge, edge * 0.35, sqrt(max(near, 0.0))) * step(at.y, ground_at(spot.xy) + 0.5);
				}
			}
		}
	}
	return sum;
}
