shader_type spatial;
// The vampire squid's arms and the web between them, which it can turn inside
// out over itself. UV is around and along. UV2.x is 1 on a spine, and UV2.y how
// far out along the spine.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "soft_deep_skin.gdshaderinc"

uniform float turned = 0.0;
uniform float pulse = 0.0;
uniform float tips = 0.0;
uniform vec3 inner_color : source_color = vec3(0.05, 0.02, 0.045);
uniform vec3 tip_color : source_color = vec3(0.3, 0.65, 1.0);

varying vec3 world;
varying vec3 normal_out;
varying vec2 around;
varying float spine;

vec3 cloak(vec2 at) {
	float a = at.x * TAU;
	float between = 0.5 - 0.5 * cos(a * 8.0);
	float v = at.y * (1.0 - 0.26 * between);
	float long = mix(0.27, 0.31, turned);
	float start = mix(0.62 + 0.3 * pulse, 1.15, turned);
	float bend = mix(-0.75 - 0.5 * pulse, 2.35, turned);
	bend += 0.12 * sin(a * 3.0 + TIME * 0.5) + (abs(bend) < 0.05 ? 0.1 : 0.0);
	float r = 0.052 + long * (cos(start) - cos(start + bend * v)) / bend;
	float z = 0.035 + long * (sin(start + bend * v) - sin(start)) / bend;
	r *= 1.0 - 0.13 * between * smoothstep(0.1, 0.8, v);
	r += 0.006 * sin(a * 5.0 - TIME * 0.9 + v * 6.0) * v;
	return vec3(sin(a) * max(r, 0.004), cos(a) * max(r, 0.004), z);
}

void vertex() {
	around = UV;
	spine = UV2.x;
	const float NEAR = 0.008;
	vec3 at = cloak(UV);
	vec3 u = cloak(UV + vec2(NEAR, 0.0)) - cloak(UV - vec2(NEAR, 0.0));
	vec3 v = cloak(vec2(UV.x, UV.y + NEAR)) - cloak(vec2(UV.x, UV.y - NEAR));
	vec3 out_way = normalize(cross(v, u));
	if (dot(out_way, vec3(sin(UV.x * TAU), cos(UV.x * TAU), 0.0)) * (turned > 0.5 ? -1.0 : 1.0) < 0.0 && UV.y < 0.0) {
		out_way = -out_way;
	}
	NORMAL = out_way;
	if (spine > 0.5) {
		// Spines stand on the inside, which is the outside when it is turned.
		at += -out_way * UV2.y * (0.016 + 0.012 * turned) * (1.0 - UV.y * 0.4) + normalize(u) * VERTEX.x + normalize(v) * VERTEX.y;
	}
	VERTEX = at;
	world = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	bool inside = dot(normal, CAMERA_POSITION_WORLD - world) < 0.0;
	if (inside) {
		normal = -normal;
	}
	float on_arm = pow(0.5 + 0.5 * cos(around.x * TAU * 8.0), 6.0);
	vec3 color = inside ? inner_color : skin_color;
	color *= 0.65 + 0.7 * cloud(vec3(around * vec2(60.0, 24.0), 1.0));
	color = mix(color, color * 1.8, on_arm * 0.7);
	vec3 shine = deep_shine(normal, world, CAMERA_POSITION_WORLD);
	if (spine > 0.5) {
		color = vec3(0.5, 0.36, 0.42);
		shine += vec3(0.16, 0.09, 0.15) * seen * (0.4 + turned);
	}
	float tip = on_arm * smoothstep(0.88, 0.98, around.y);
	float glimmer = 0.6 + 0.4 * sin(TIME * 7.0 + floor(around.x * 8.0 + 0.5) * 2.4);
	shine += tip_color * tip * tips * glimmer * 1.7;
	shine += edge_color * on_arm * 0.18 * seen;
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD, shine);
}
