shader_type spatial;
// Letters and petals in the whirl of B11. Custom data: how far out, height, where it began, a number of its own.
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "b11_cloth.gdshaderinc"

uniform vec2 reach = vec2(4.1, 6.4);
uniform bool petals = false;

varying vec3 at;
varying vec3 facing;
varying vec3 lamp;
varying float own;
varying float high;

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	float r = way.w;
	float beat = TIME * (0.16 + 0.16 * r);
	float turn = way.z * TAU - beat;
	float out_ = way.x + 0.09 * sin(TIME * 0.4 + r * 50.0);
	vec3 p = vec3(cos(turn) * reach.x * out_, way.y + 0.7 * sin(turn * 2.0 + r * 60.0) + 0.25 * sin(TIME * 1.1 + r * 90.0), sin(turn) * reach.y * out_);
	float s = TIME * (0.7 + 1.6 * fract(r * 7.0)) + r * 70.0;
	float q = TIME * (0.5 + 1.1 * fract(r * 19.0)) + r * 30.0;
	mat3 spin = mat3(vec3(cos(s), 0.0, -sin(s)), vec3(0.0, 1.0, 0.0), vec3(sin(s), 0.0, cos(s))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(q), sin(q)), vec3(0.0, -sin(q), cos(q)));
	vec3 own_ = VERTEX;
	own_.y += (petals ? 0.35 : 0.12) * (own_.x * own_.x + own_.z * own_.z) / 0.1; // Curled.
	at = MODEL_MATRIX[3].xyz + p + spin * own_ * (petals ? 0.7 + 0.8 * fract(r * 31.0) : 0.8 + 0.4 * fract(r * 31.0));
	facing = spin * NORMAL;
	vec2 away = normalize(p.xz + vec2(1e-4));
	lamp = MODEL_MATRIX[3].xyz + vec3(away.x * 8.6, 2.1 + 5.0 * floor((p.y + 0.4) / 5.0), away.y * 9.6);
	own = r;
	high = p.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * facing;
}

void fragment() {
	vec3 n = facing / max(length(facing), 0.0001); // Never of no length, which would spoil whatever mirrors it.
	n = dot(n, CAMERA_POSITION_WORLD - at) < 0.0 ? -n : n;
	vec3 color;
	if (petals) {
		vec2 q = UV * 2.0 - 1.0;
		if (length(q * vec2(1.0 + 0.45 * smoothstep(-0.2, 1.0, q.y), 1.0)) > 0.96) {
			discard;
		}
		color = mix(vec3(0.50, 0.05, 0.09), vec3(0.68, 0.28, 0.30), fract(own * 3.7)) * (0.8 + 0.4 * UV.y);
	} else {
		color = mix(vec3(0.80, 0.73, 0.58), vec3(0.86, 0.83, 0.76), fract(own * 3.7));
		// Lines of handwriting.
		float line = fract(UV.y * 15.0);
		float word = step(0.24, fract(sin(floor(UV.y * 15.0) * 7.1 + floor(UV.x * 9.0 + own * 5.0) * 3.3) * 43.7));
		float ink = smoothstep(0.32, 0.42, line) * smoothstep(0.68, 0.58, line) * step(0.12, UV.x) * step(UV.x, 0.88) * step(0.1, UV.y) * step(UV.y, 0.86) * word;
		color = mix(color, vec3(0.16, 0.13, 0.2), ink * 0.6);
	}
	float near = smoothstep(7.0, 2.5, abs(high - 1.6));
	ALBEDO = color * cloth_light(at, n, lamp, 3.4 * mix(0.35, 1.0, near), 1.1, 1.0);
}
