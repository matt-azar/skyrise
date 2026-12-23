shader_type spatial;
// Marine snow, or bubbles. Each fleck is a small square that always faces the
// camera. VERTEX is where it starts, UV its corner, UV2 its size and its luck.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.8, 0.9, 1.0);
uniform float rise = -0.03; // Meters a second. Bubbles go up.
uniform float wander = 0.15;
uniform float strength = 0.5;
uniform bool ring = false;

varying float lit;

void vertex() {
	vec3 low = box_min + 0.05;
	vec3 size = box_max - box_min - 0.1;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float luck = UV2.y;
	float speed = rise * (0.6 + 0.8 * luck);
	float bottom = ring ? at.y : low.y;
	float room = box_max.y - bottom;
	float climb = ring ? fract(luck * 7.3 + TIME * speed / room) * room : mod(at.y - low.y + TIME * speed, size.y);
	at.y = bottom + climb;
	float loose = wander * (ring ? min(climb, 1.0) : 1.0);
	at.x += sin(TIME * (ring ? 3.0 : 0.21) + luck * 40.0 + at.y * (ring ? 5.0 : 1.0)) * loose;
	at.z += cos(TIME * (ring ? 2.6 : 0.17) + luck * 70.0 + at.y * (ring ? 4.0 : 1.3)) * loose;
	if (!ring) {
		at.xz = low.xz + mod(at.xz - low.xz, size.xz);
	}
	bool dry = all(greaterThan(at, hollow_min - 0.05)) && all(lessThan(at, hollow_max + 0.05));
	float big = dry ? 0.0 : UV2.x * (ring ? 0.7 + 0.5 * climb / room : 1.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec2 corner = UV * 2.0 - 1.0;
	// Flecks right against the lens would be blots.
	float near = distance(at, CAMERA_POSITION_WORLD);
	big *= smoothstep(0.15, 0.5, near);
	vec3 world = at + (right * corner.x + up * corner.y) * big;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	float water = water_between(CAMERA_POSITION_WORLD, at);
	lit = exp(-murk * 1.1 * water) * (0.35 + 0.65 * exp(-murk * 0.6 * (box_max.y - at.y)));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	float shape = smoothstep(1.0, 0.2, away);
	if (ring) {
		shape = smoothstep(1.0, 0.86, away) * (0.18 + 0.8 * smoothstep(0.55, 0.9, away)) + 1.6 * smoothstep(0.3, 0.05, length(p - vec2(-0.35, 0.4)));
	}
	ALBEDO = color * light_color * (light_power + 0.02) * lit * shape * strength;
}
