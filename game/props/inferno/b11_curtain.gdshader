shader_type spatial;
// Curtains and sheets that hang from their upper edge and are carried off by the wind. Each instance's axes are the
// edge (x), up and the way out (z). Its custom data: length, width, how high the wind lifts it, a number of its own.
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "b11_cloth.gdshaderinc"

uniform vec3 color : source_color = vec3(0.86, 0.8, 0.7);
uniform vec3 color_sheer : source_color = vec3(0.7, 0.6, 0.72);

varying vec3 at;
varying vec3 facing;
varying vec3 lamp;
varying float fold;
varying float own;
varying float middle;

// Where a point is, by its share across and how far down the cloth it is, in meters.
vec3 hangs(float u, float l, vec4 way, float time, out float crease) {
	float share = l / way.x;
	float gust = sin(time * 0.55 + way.w * 19.0) * 0.5 + sin(time * 0.31 + way.w * 7.0) * 0.5;
	float lift = way.z * (1.0 + 0.16 * gust) + 0.24 * sin(time * 1.9 - l * 1.5 + way.w * 31.0) * share + 0.12 * share;
	// Folds run down from the edge and wander and widen on their way.
	float turn = u * 23.0 + 2.6 * sin(u * 5.0 + way.w * 17.0) + way.w * 40.0 + 1.6 * sin(l * 0.9 - time * 0.8 + way.w * 9.0) + 0.9 * sin(u * 9.0 + l * 1.7 + time * 0.5);
	crease = sin(turn) * (0.55 + 0.45 * sin(u * 8.0 + way.w * 51.0 - l * 0.6));
	float pleat = crease * mix(0.05, 0.10, share) * (1.0 - 0.35 * share);
	float wave = 0.20 * share * sin(l * 3.1 - time * 3.4 + u * 2.6 + way.w * 23.0) + 0.09 * share * sin(l * 5.7 - time * 5.1 - u * 4.0 + way.w * 11.0);
	vec3 down = vec3(-0.62 * sin(lift), -cos(lift), 0.8 * sin(lift)); // The wind goes round, so it takes them along the wall as well as away from it.
	down = normalize(down);
	vec3 side = normalize(vec3(-0.3, sin(lift), cos(lift)));
	float wide = way.y * mix(1.0, 1.28, smoothstep(0.0, 0.7, share));
	return vec3((u - 0.5) * wide, -0.03 * (1.0 - pow(abs(u * 2.0 - 1.0), 2.0)) * step(1.2, lift + 0.2), 0.0) + down * l + side * (pleat + wave);
}

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	float u = UV.x;
	float l = UV.y * way.x;
	float other;
	float crease;
	vec3 p = hangs(u, l, way, TIME, crease);
	fold = crease;
	vec3 a = hangs(u + 0.012, l, way, TIME, other) - p;
	vec3 c = hangs(u, l + 0.03, way, TIME, other) - p;
	mat3 turn = mat3(MODEL_MATRIX);
	at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	facing = turn * normalize(cross(c, a) + vec3(1e-9));
	lamp = (MODEL_MATRIX * vec4(0.0, -0.95, -1.7, 1.0)).xyz;
	own = way.w;
	middle = smoothstep(12.5, 6.0, length(at.xz - vec2(0.0, 15.0)));
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * facing;
}

void fragment() {
	// Where the cloth would cover the eyes of someone who walks through it, it thins out.
	float near = distance(CAMERA_POSITION_WORLD, at);
	if (smoothstep(0.35, 1.1, near) < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	vec3 n = facing / max(length(facing), 0.0001); // Never of no length, which would spoil whatever mirrors it.
	vec3 view = normalize(CAMERA_POSITION_WORLD - at + vec3(0.00001));
	bool front = dot(n, view) > 0.0;
	n = front ? n : -n;
	float open_ = clamp(0.62 + 0.5 * (front ? fold : -fold), 0.0, 1.0);
	float weave = 0.94 + 0.06 * sin(UV.x * 900.0) * sin(UV.y * 1700.0) * smoothstep(5.0, 1.0, distance(CAMERA_POSITION_WORLD, at));
	float hem = smoothstep(0.985, 0.99, UV.y) + smoothstep(0.02, 0.012, UV.x) + smoothstep(0.98, 0.988, UV.x);
	vec3 cloth = mix(color, color_sheer, step(0.72, fract(own * 7.3)) * 0.6) * weave * (1.0 - 0.12 * min(hem, 1.0));
	vec3 light = cloth_light(at, n, lamp, 1.5, 0.35 + 0.65 * middle, open_);
	float rim = pow(1.0 - clamp(abs(dot(n, view)), 0.0, 1.0), 3.0);
	ALBEDO = cloth * (light + dusk * rim * 0.25 * open_);
}
