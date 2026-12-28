shader_type spatial;
// Linen that flies round and round in the shaft. Each piece follows the one way round, so a long one bends along it,
// rolls slowly over and ripples from its head to its tail. Its transform says only where the middle of the shaft is.
// Custom data: how far out it flies (1 is the edge), its height, where on the way round it began, a number of its own.
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "b11_cloth.gdshaderinc"

uniform vec3 color : source_color = vec3(0.88, 0.83, 0.75);
uniform vec3 color_rose : source_color = vec3(0.62, 0.3, 0.38);
uniform vec2 reach = vec2(3.75, 5.9); // Half the space that is free of stairs and rails, in x and z.
uniform float speed = 1.0;

varying vec3 at;
varying vec3 facing;
varying vec3 lamp;
varying float fold;
varying float own;
varying float high;

vec3 round_(float turn, float out_) {
	return vec3(cos(turn) * reach.x * out_, 0.0, sin(turn) * reach.y * out_);
}

vec3 flies(float u, float l, vec4 way, float long_, float wide, float time, out float crease) {
	float r = way.w;
	float size = (reach.x + reach.y) * 0.5 * way.x;
	// Against the clock seen from above, which is from +x to -z.
	float turn = way.z * TAU - time * speed * (0.21 + 0.05 * fract(r * 13.0)) + l / size;
	float share = l / long_;
	vec3 p = round_(turn, way.x + 0.05 * sin(turn * 2.0 + r * 30.0));
	p.y = way.y + 0.55 * sin(turn * 1.0 + r * 40.0) + 0.3 * sin(turn * 2.0 - time * 0.13 + r * 17.0) - 0.10 * l * (1.0 - 0.5 * share);
	vec3 along = normalize(vec3(-sin(turn) * reach.x, 0.0, cos(turn) * reach.y)); // Toward the tail.
	vec3 out_ = normalize(vec3(along.z, 0.0, -along.x));
	float roll = r * 60.0 + time * (0.28 + 0.2 * fract(r * 5.0)) * (fract(r * 3.0) > 0.5 ? 1.0 : -1.0) + (0.9 + 0.5 * fract(r * 9.0)) * sin(l * 0.95 - time * 0.9 + r * 20.0);
	vec3 across = cos(roll) * vec3(0.0, 1.0, 0.0) + sin(roll) * out_;
	vec3 off = normalize(cross(along, across));
	float t = u - 0.5;
	float spread = wide * mix(0.5, 1.0, smoothstep(0.0, 0.45, share)) * (1.0 - 0.18 * smoothstep(0.7, 1.0, share));
	float line = u * 24.0 + r * 50.0 + 1.5 * sin(l * 1.3 + r * 12.0 - time * 0.7);
	crease = sin(line) * (0.6 + 0.4 * sin(u * 7.0 + r * 80.0 + l));
	float pleat = crease * mix(0.055, 0.025, share);
	float wave = 0.24 * (0.25 + share) * sin(l * 3.0 - time * 3.0 + t * 1.8 + r * 33.0) + 0.09 * share * sin(l * 6.3 - time * 5.2 - t * 5.0 + r * 21.0);
	float cup = 0.42 * t * t * wide * sin(l * 1.1 + r * 15.0 + time * 0.4); // Filled by the wind from one side.
	return p + across * t * spread + off * (pleat + wave + cup);
}

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	float long_ = 1.7 + 2.3 * fract(way.w * 11.0) * fract(way.w * 11.0) + 0.5 * fract(way.w * 23.0);
	float wide = 0.95 + 0.6 * fract(way.w * 17.0);
	float l = UV.y * long_;
	float other;
	float crease;
	vec3 p = flies(UV.x, l, way, long_, wide, TIME, crease);
	fold = crease;
	vec3 a = flies(UV.x + 0.02, l, way, long_, wide, TIME, other) - p;
	vec3 c = flies(UV.x, l + 0.04, way, long_, wide, TIME, other) - p;
	at = MODEL_MATRIX[3].xyz + p;
	facing = normalize(cross(c, a) + vec3(1e-9));
	// The nearest gallery's lamps are on all sides, a little above its floor.
	vec2 out_ = normalize(p.xz + vec2(1e-4));
	lamp = MODEL_MATRIX[3].xyz + vec3(out_.x * 8.6, 2.1 + 5.0 * floor((p.y + 0.4) / 5.0), out_.y * 9.6);
	own = way.w;
	high = p.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * facing;
}

void fragment() {
	vec3 n = facing / max(length(facing), 0.0001); // Never of no length, which would spoil whatever mirrors it.
	vec3 view = normalize(CAMERA_POSITION_WORLD - at + vec3(0.00001));
	bool front = dot(n, view) > 0.0;
	n = front ? n : -n;
	float open_ = clamp(0.66 + 0.42 * (front ? fold : -fold), 0.0, 1.0);
	float hem = smoothstep(0.02, 0.012, UV.x) + smoothstep(0.98, 0.988, UV.x) + smoothstep(0.985, 0.99, UV.y) + smoothstep(0.015, 0.01, UV.y);
	vec3 cloth = mix(color, color_rose, step(0.82, fract(own * 5.7))) * (1.0 - 0.14 * min(hem, 1.0));
	float near = smoothstep(7.0, 2.5, abs(high - 1.6)); // The lamps of this level.
	vec3 light = cloth_light(at, n, lamp, 3.6 * mix(0.35, 1.0, near), 1.1, open_);
	float rim = pow(1.0 - clamp(abs(dot(n, view)), 0.0, 1.0), 3.0);
	ALBEDO = cloth * (light + dusk * rim * 0.3);
}
