shader_type spatial;
// The Moon's surface. Its shape and the sun's long shadows come from tools/moon/terrain.py.
render_mode ambient_light_disabled, specular_disabled, cull_back;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool is_far = false;
uniform float size = 615.0; // Of the map, in meters.
uniform vec3 middle; // Of the floor, in the world.
// For the Earthrise. The rest of the time these stay as they are here.
uniform float dusk = -100000.0; // How far east the shadow of the western hills has come, in meters.
uniform float earthlit = 0.0; // 1 when the Earth lights the land. She is high, so no hill's shadow counts.
uniform float glimmer = 1.0; // The faint light in the shadows.

varying vec2 plan;
varying float lit;
varying float dawn;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plan = at.xz - middle.xz;
	float drop = VERTEX.y; // Skirts hang below 0 and hide the seams.
	float high = textureLod(heights, plan / size + 0.5, 0.0).r;
	float away = length(plan);
	if (is_far) {
		high -= away * away / 3474800.0 + 1.2 * (1.0 - smoothstep(300.0, 420.0, away));
	}
	// High ground keeps the sun a little longer.
	dawn = dot(plan, vec2(0.9665, 0.2567)) + high * 7.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at.x, middle.y + high + drop, at.z, 1.0)).xyz;
}

void fragment() {
	vec4 map = texture(near_map, plan / size + 0.5);
	vec2 slope = map.rg * 2.0 - 1.0;
	float pale = map.a;
	lit = mix(map.b * smoothstep(dusk - 25.0, dusk + 45.0, dawn), 1.0, earthlit);
	if (!is_far) {
		vec3 fine = texture(detail, plan / 8.0).rgb;
		vec3 broad = texture(detail, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * plan / 53.0).rgb;
		float close = 1.0 - smoothstep(25.0, 90.0, length(VERTEX));
		slope += (fine.rg * 2.0 - 1.0) * mix(0.12, 0.42, close) + (broad.rg * 2.0 - 1.0) * 0.28;
		pale += (fine.b - 0.5) * 0.5 * close + (broad.b - 0.5) * 0.4;
	} else {
		vec3 broad = texture(detail, plan / 610.0).rgb;
		slope += (broad.rg * 2.0 - 1.0) * 0.6;
		pale += (broad.b - 0.5) * 0.4;
	}
	slope = clamp(slope, -0.95, 0.95);
	vec3 normal = normalize(vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.02)), slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = mix(vec3(0.150, 0.146, 0.140), vec3(0.42, 0.405, 0.38), clamp(pale, 0.0, 1.0));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.030, 0.035, 0.045) * glimmer * (0.6 + 0.4 * normal.y); // Earthshine
}

void light() {
	// Lamps light the ground also where the sun doesn't reach.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 1.0) * dust(NORMAL, LIGHT, VIEW) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : 2.0);
}
