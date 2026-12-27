shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Colored stars thrown on whatever stands around the coffee can, from the depth picture.
// They cover a bright wall as well as light a dark one, as light through cellophane does.

uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
/// The lamp, in the world, and how far it has turned.
uniform vec3 lamp;
uniform float turned = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
/// The room it stands in. Nothing outside of it is lit.
uniform vec3 low = vec3(-1000.0);
uniform vec3 high = vec3(1000.0);

const float REACH = 9.0;
const float ACROSS = 4.0; // Cells along a side of the cube around the lamp.

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// How far a point is outside a star of five points.
float star(vec2 p, float size) {
	const float TURN = 1.2566371;
	float a = atan(p.x, p.y + 1e-6);
	a = abs(a - TURN * floor(a / TURN + 0.5));
	vec2 q = length(p) * vec2(cos(a), sin(a));
	const float INNER = 0.44;
	vec2 tip = vec2(size, 0.0);
	vec2 dent = size * INNER * vec2(0.809017, 0.587785);
	vec2 edge = dent - tip;
	vec2 across = normalize(vec2(-edge.y, edge.x));
	return dot(q - tip, across) * sign(dot(tip, across));
}

void fragment() {
	float depth = textureLod(deep, SCREEN_UV, 0.0).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 way = at - lamp;
	float far = length(way);
	if (depth <= 0.0 || far > REACH || far < 0.12 || any(lessThan(at, low)) || any(greaterThan(at, high))) {
		discard;
	}
	float c = cos(turned);
	float s = sin(turned);
	vec3 d = vec3(c * way.x - s * way.z, way.y, s * way.x + c * way.z) / far;
	// Which side of a cube it leaves by, and where.
	vec3 big = abs(d);
	vec2 uv;
	float side;
	if (big.y >= big.x && big.y >= big.z) {
		uv = d.xz / big.y;
		side = d.y > 0.0 ? 1.0 : 2.0;
	} else if (big.x >= big.z) {
		uv = d.zy / big.x;
		side = d.x > 0.0 ? 3.0 : 4.0;
	} else {
		uv = d.xy / big.z;
		side = d.z > 0.0 ? 5.0 : 6.0;
	}
	uv = (uv * 0.5 + 0.5) * ACROSS;
	vec2 cell = floor(clamp(uv, vec2(0.0), vec2(ACROSS - 0.001)));
	vec3 key = vec3(cell, side * 11.0);
	float a = hash(key + 0.5);
	float b = hash(key + 7.5);
	float e = hash(key + 23.5);
	float size = mix(0.13, 0.26, b);
	vec2 off = uv - cell - 0.5 - (vec2(b, e) - 0.5) * 2.0 * (0.46 - size);
	float lean = a * 6.2831853;
	off = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * off;
	float soft = 0.012 + 0.008 * far;
	float out_ = star(off, size);
	float lit = 1.0 - smoothstep(-soft, soft, out_);
	lit += 0.16 * (1.0 - smoothstep(0.0, 0.16, max(out_, 0.0))); // A little spill around it.
	lit *= step(e, 0.8) * step(side, 2.5) + step(e, 0.92) * step(2.5, side);
	lit *= strength * (1.0 - smoothstep(REACH * 0.6, REACH, far)) * smoothstep(0.12, 0.4, far);
	int pick = int(floor(fract(a * 17.0 + b * 3.0) * 5.0));
	vec3 gel = pick == 0 ? vec3(0.95, 0.10, 0.05) : pick == 1 ? vec3(0.05, 0.24, 0.95) : pick == 2 ? vec3(1.0, 0.56, 0.04) : pick == 3 ? vec3(0.06, 0.62, 0.17) : vec3(0.42, 0.10, 0.85);
	ALBEDO = gel * lit * 0.85;
	ALPHA = clamp(lit * 0.72, 0.0, 1.0);
}
