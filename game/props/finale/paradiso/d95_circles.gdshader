shader_type spatial;
// The last vision: three circles of three colors and one size. The first is mirrored by the second as a
// rainbow by a rainbow, and the third is fire breathed by both. In the second is a window, and somebody who stands at it
// and looks out, a sculpted figure from behind (tools/finale/d95_sprites.py).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never;
#include "d95.gdshaderinc"

uniform sampler2D witness : filter_linear_mipmap, repeat_disable;
uniform float power = 0.0;
uniform float apart = 1.0; // How far from one another they stand.
uniform float image = 0.0; // How clearly the likeness is seen.
uniform float only = 0.0; // The circles go, the likeness stays.

vec3 iris(float x) {
	return clamp(vec3(1.5 - abs(x * 4.0 - 3.2), 1.45 - abs(x * 4.0 - 2.0), 1.5 - abs(x * 4.0 - 0.8)), 0.0, 1.0);
}

// A band from r = 0.56 to 0.7, with fine lines in it.
float band(float r, float a, float key) {
	float body = smoothstep(0.555, 0.575, r) * smoothstep(0.705, 0.685, r);
	float lines = 0.72 + 0.28 * sin(r * 420.0 + sin(a * 9.0 + key + TIME * 0.2) * 1.5);
	float glow = exp(-abs(r - 0.63) * 13.0) * 0.16;
	return body * lines + glow;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float turn = TIME * 0.22;
	vec2 step_ = vec2(cos(turn), sin(turn)) * 0.3 * apart;
	vec2 one = p - step_;
	vec2 two = p - vec2(-step_.x * 0.5 - step_.y * 0.866, step_.x * 0.866 - step_.y * 0.5);
	vec2 three = p - vec2(-step_.x * 0.5 + step_.y * 0.866, -step_.x * 0.866 - step_.y * 0.5);
	float a1 = atan(one.y, one.x);
	float a2 = atan(two.y, two.x);
	float a3 = atan(three.y, three.x);
	float r1 = length(one);
	float r2 = length(two);
	float r3 = length(three);
	vec3 rainbow = mix(vec3(0.16, 0.42, 1.0), iris((r1 - 0.56) / 0.14), 0.55);
	vec3 mirror = mix(vec3(0.3, 0.95, 0.55), iris(1.0 - (r2 - 0.56) / 0.14), 0.5);
	float lick = cloud(three / max(r3, 0.01) * 5.0 + vec2(r3 * 12.0 - TIME * 1.3, 0.0));
	vec3 flame = mix(vec3(1.0, 0.16, 0.03), vec3(1.0, 0.75, 0.25), lick);
	vec3 color = rainbow * band(r1, a1, 0.0) * 1.6 + mirror * band(r2, a2, 2.0) * 1.5 + flame * band(r3 + (lick - 0.5) * 0.03, a3, 4.0) * (1.3 + lick);
	color += vec3(1.0, 0.95, 0.85) * exp(-dot(p, p) * 7.0) * 0.12;
	color *= (1.0 - only) * smoothstep(1.0, 0.86, max(abs(p.x), abs(p.y)));
	// The likeness: a window with its cross, a dim city, and a head and shoulders before it.
	vec2 q = mix(two, p, only) / mix(0.36, 1.0, only);
	q /= vec2(1.0, 0.88);
	float open_ = smoothstep(1.02, 0.98, max(abs(q.x), abs(q.y)));
	float bars = max(smoothstep(0.05, 0.03, abs(q.y + 0.12)), smoothstep(0.95, 0.98, max(abs(q.x), abs(q.y))));
	float towers = step(q.y * 1.3 + 0.55, 0.65 * dice(vec2(floor(q.x * 13.0), 4.0)));
	float windows = step(0.9, dice(floor(vec2(q.x * 46.0, q.y * 34.0)))) * towers;
	// Whoever sits here, as they stand at that window. They go before the window does.
	vec2 where = vec2(q.x * 0.82 + 0.5, 0.985 - (q.y + 1.0) * 0.64);
	vec4 figure = texture(witness, where) * step(abs(where.x - 0.5), 0.49) * step(0.0, where.y) * step(where.y, 1.0);
	vec3 fn = vec3(figure.rg * 2.0 - 1.0, 0.0);
	float rim = smoothstep(0.55, 1.0, length(fn.xy)) * smoothstep(-0.5, 0.6, fn.y + 0.4);
	vec3 likeness = mix(vec3(0.05, 0.1, 0.3) * (0.8 + 0.4 * q.y), vec3(0.03, 0.05, 0.12), towers) + vec3(1.0, 0.7, 0.35) * windows * 0.8;
	likeness = mix(likeness, vec3(1.0, 0.86, 0.6), bars);
	vec3 person = vec3(0.03, 0.045, 0.12) * (0.5 + figure.b * 2.0) + vec3(1.0, 0.76, 0.46) * rim * 0.75;
	likeness = mix(likeness, person, smoothstep(0.3, 0.7, figure.a) * (1.0 - smoothstep(0.35, 0.95, only)));
	likeness *= 1.3;
	float has = open_ * image;
	ALBEDO = (color * (1.0 - has * 0.7) + likeness * has) * power;
	ALPHA = clamp(has * 0.96 + band(r1, a1, 0.0) * 0.4 * (1.0 - only), 0.0, 1.0) * smoothstep(0.0, 0.5, power);
}
