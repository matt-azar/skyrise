shader_type spatial;
// The course, marked on the dust in orange powder: a line down each side and arrows between.
// Instances are laid out as in rover_tracks.gdshader, and the custom value's z is 1 for an arrow and its y for the
// checkers of the start.
render_mode ambient_light_disabled, specular_disabled, skip_vertex_transform, depth_draw_never;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 middle;
// As in ground.gdshader. MoonRoverTrail keeps them alike.
uniform float dusk = -100000.0;
uniform float earthlit = 0.0;
uniform float glimmer = 1.0;

const vec3 POWDER = vec3(0.80, 0.17, 0.02);

varying vec2 plan;
varying vec2 on; // -1 to 1 across, 0 to 1 along
varying float dawn;
varying float lit;
varying flat float arrow;
varying flat float checkers;

void vertex() {
	vec2 a = MODEL_MATRIX[0].xy;
	vec2 b = vec2(MODEL_MATRIX[0].z, MODEL_MATRIX[1].x);
	vec2 side_a = MODEL_MATRIX[1].yz;
	vec2 side_b = MODEL_MATRIX[2].xy;
	float t = VERTEX.z;
	plan = mix(a, b, t) + mix(side_a, side_b, t) * VERTEX.x;
	float high = textureLod(heights, near_uv(plan), 0.0).r;
	dawn = dot(plan, vec2(0.9665, 0.2567)) + high * 7.0;
	on = vec2(VERTEX.x, t);
	arrow = INSTANCE_CUSTOM.z;
	checkers = INSTANCE_CUSTOM.y;
	VERTEX = (VIEW_MATRIX * vec4(plan.x + middle.x, middle.y + high, plan.y + middle.z, 1.0)).xyz;
	float away = length(VERTEX);
	VERTEX *= 1.0 - min(0.012 + away * 0.0035, 0.5) / max(away, 0.3); // Nearer the eye, to lie on plainer land too.
}

void fragment() {
	vec4 map = texture(near_map, near_uv(plan));
	vec3 grit = texture(detail, plan / 2.3).rgb;
	vec2 slope = clamp(map.rg * 2.0 - 1.0 + (grit.rg * 2.0 - 1.0) * 0.25, -0.9, 0.9);
	float inside = 1.0 - abs(on.x); // How far within the edge, in halves of the width.
	if (arrow > 0.5) {
		inside = min(inside * 2.0, (0.17 - abs(on.y - 0.80 + abs(on.x) * 0.60)) * 5.0);
	}
	vec3 powder = POWDER;
	if (checkers > 0.5) {
		inside = 1.0;
		vec2 square = floor(vec2(on.x * 0.5 + 0.5, on.y) * 2.0);
		powder = mod(square.x + square.y, 2.0) < 0.5 ? POWDER : vec3(0.85, 0.84, 0.80);
	}
	float soft = max(fwidth(inside), 0.12);
	lit = mix(map.b * smoothstep(dusk - 25.0, dusk + 45.0, dawn), 1.0, earthlit);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.04)), slope.y)), 0.0)).xyz);
	ALBEDO = powder * (0.75 + 0.5 * grit.b);
	ROUGHNESS = 1.0;
	EMISSION = powder * 0.05 * glimmer; // Seen in the shade of a rim too.
	ALPHA = smoothstep(0.0, soft, inside - grit.b * 0.25) * 0.92 * (1.0 - smoothstep(150.0, 220.0, length(VERTEX)));
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 2.0) * dust(NORMAL, LIGHT, VIEW) / PI;
}
