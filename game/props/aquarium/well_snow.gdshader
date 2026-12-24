shader_type spatial;
// Bits drifting in the water, or bubbles going up it. They stay in a box around
// `middle`, and the box wraps, so they never run out.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "well_water.gdshaderinc"

uniform vec3 middle;
uniform vec3 room = vec3(6.0, 6.0, 5.4);
uniform vec3 drift = vec3(0.03, -0.05, 0.02);
uniform float bubble = 0.0;
uniform float amount = 1.0;
uniform float hollow = 0.0; // None this close to the middle, where the bell is.

varying vec3 world;
varying float strength;
varying float size;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	vec3 wander = vec3(sin(TIME * 0.4 + seed.y * 40.0), sin(TIME * 0.3 + seed.x * 30.0), cos(TIME * 0.35 + seed.z * 50.0)) * mix(0.12, 0.05, bubble);
	vec3 place = seed * room + drift * TIME * (0.6 + seed.z) + wander;
	vec3 low = middle - room * 0.5;
	world = low + mod(place - low, room);
	size = mix(0.0045, 0.012, bubble) * (0.5 + INSTANCE_CUSTOM.w);
	vec3 from_edge = room * 0.5 - abs(world - middle);
	strength = smoothstep(0.0, 0.5, min(from_edge.x, min(from_edge.y, from_edge.z)));
	strength *= step(seed.x * 0.999, amount) * step(hollow, length(world - middle)) * step(world.y, box_max.y - 0.05);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz + VERTEX * size * step(0.001, strength);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float disc = mix(1.0 - smoothstep(0.2, 1.0, away), smoothstep(0.55, 0.85, away) * smoothstep(1.0, 0.85, away) + smoothstep(0.3, 0.0, length(UV - vec2(0.36, 0.34)) * 2.0), bubble);
	float down = max(box_max.y - world.y, 0.0);
	vec3 light = light_color * light_power * exp(-vec3(2.4, 0.75, 0.55) * murk * down) * 0.5;
	if (lamp.w > 0.0) {
		float near = max(1.0 - length(lamp.xyz - world) / (lamp.w * 0.6), 0.0);
		light += lamp_color * near * near * 1.4;
	}
	float water = inside_box(CAMERA_POSITION_WORLD, world, box_min, box_max);
	ALBEDO = light * strength * disc * exp(-murk * 2.0 * water);
}
