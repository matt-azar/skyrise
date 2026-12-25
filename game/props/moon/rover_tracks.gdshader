shader_type spatial;
// Wheel tracks and boot prints, pressed into the dust. Each instance is a strip between two points:
// its matrix holds a.x a.z b.x / b.z side_a.x side_a.z / side_b.x side_b.z, and COLOR.r is how fresh
// or deep it is. It finds its own height from the ground's map.
render_mode ambient_light_disabled, specular_disabled, skip_vertex_transform, depth_draw_never;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 middle;
uniform bool boots = false;
// As in ground.gdshader. MoonRoverTrail keeps them alike.
uniform float dusk = -100000.0;
uniform float earthlit = 0.0;
uniform float glimmer = 1.0;

varying vec2 plan;
varying vec2 on; // -1 to 1 across, meters along
varying float lit;
varying float deep;
varying float dawn;
varying vec3 side_way;
varying vec3 long_way;

void vertex() {
	vec2 a = MODEL_MATRIX[0].xy;
	vec2 b = vec2(MODEL_MATRIX[0].z, MODEL_MATRIX[1].x);
	vec2 side_a = MODEL_MATRIX[1].yz;
	vec2 side_b = MODEL_MATRIX[2].xy;
	float t = VERTEX.z;
	plan = mix(a, b, t) + mix(side_a, side_b, t) * VERTEX.x;
	float high = textureLod(heights, near_uv(plan), 0.0).r;
	vec3 at = vec3(plan.x + middle.x, middle.y + high, plan.y + middle.z);
	dawn = dot(plan, vec2(0.9665, 0.2567)) + high * 7.0;
	side_way = normalize(vec3(side_a.x, 0.0, side_a.y));
	long_way = normalize(vec3(b.x - a.x, 0.0, b.y - a.y));
	on = vec2(VERTEX.x, INSTANCE_CUSTOM.y + t * length(b - a));
	deep = INSTANCE_CUSTOM.x;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float away = length(VERTEX);
	VERTEX *= 1.0 - min(0.012 + away * 0.0035, 0.4) / max(away, 0.3); // Nearer the eye, to lie on plainer land too.
}

void fragment() {
	vec4 map = texture(near_map, near_uv(plan));
	vec2 slope = map.rg * 2.0 - 1.0;
	vec3 grit = texture(detail, plan / 8.0).rgb; // The same grains as the ground around it.
	vec3 fine_grit = texture(detail, plan / 2.3).rgb;
	slope += (grit.rg * 2.0 - 1.0) * 0.25;
	lit = mix(map.b * smoothstep(dusk - 25.0, dusk + 45.0, dawn), 1.0, earthlit);
	float cover = 1.0;
	vec2 press = vec2(0.0); // How the pattern leans, across and along.
	float dark = 0.70;
	if (boots) {
		// A sole and a heel, with bars across.
		vec2 p = vec2(on.x, on.y / 0.33 * 2.0 - 1.0); // -1 at the heel, 1 at the toe
		float wide = p.y > -0.25 ? 0.95 - 0.42 * pow(abs(p.y - 0.42) / 0.62, 2.6) : 0.72 - 0.25 * pow(abs(p.y + 0.62) / 0.4, 3.0);
		wide = mix(wide, 0.62, smoothstep(0.16, 0.0, abs(p.y + 0.24)));
		float edge = min(wide - abs(p.x), (1.0 - abs(p.y)) * 1.6);
		cover = smoothstep(0.0, 0.10, edge);
		float seen = 1.0 - smoothstep(0.2, 0.7, fwidth(on.y) / 0.022);
		float bar = sin(on.y / 0.022 * TAU);
		press.y = bar * 0.26 * seen * step(0.12, edge);
		press.x = -sign(p.x) * (1.0 - smoothstep(0.0, 0.2, edge)) * 0.6;
		dark = 0.52 + 0.07 * bar * seen;
	} else {
		float x = abs(on.x);
		float inside = 1.0 - smoothstep(0.74, 0.84, x);
		float along = on.y + x * 0.07; // Chevrons
		float seen = 1.0 - smoothstep(0.25, 0.8, fwidth(along) / 0.09);
		float bar = sin(along / 0.09 * TAU);
		press = vec2(sign(on.x) * 0.35, 1.0) * bar * 0.22 * (0.5 + fine_grit.b) * seen * inside;
		press.x += sign(on.x) * (smoothstep(0.7, 0.8, x) * (1.0 - smoothstep(0.8, 0.9, x)) * -0.55 + smoothstep(0.86, 0.95, x) * 0.4);
		dark = mix(0.92, 0.68 + 0.09 * bar * seen, inside);
		cover = (1.0 - smoothstep(0.0, 0.14, x - 0.72 - fine_grit.b * 0.3)) * 0.85;
	}
	slope += press.x * side_way.xz + press.y * long_way.xz;
	slope = clamp(slope, -0.9, 0.9);
	vec3 normal = normalize(vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.04)), slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = mix(vec3(0.150, 0.146, 0.140), vec3(0.42, 0.405, 0.38), map.a + (grit.b - 0.5) * 0.5) * dark;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.030, 0.035, 0.045) * glimmer;
	ALPHA = cover * deep * (1.0 - smoothstep(110.0, 170.0, length(VERTEX)));
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 2.0) * dust(NORMAL, LIGHT, VIEW) / PI;
}
