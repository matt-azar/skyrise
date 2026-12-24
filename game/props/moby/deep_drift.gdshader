shader_type spatial;
// Marine snow, or brit. Each fleck is a small square that faces the eye and never runs out:
// snow wraps in a box that goes with the camera, brit in a box that stays.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"

uniform vec3 color = vec3(0.5, 0.62, 0.62);
uniform vec3 middle = vec3(0.0); // Of brit's box
uniform vec3 room = vec3(10.0, 5.0, 10.0);
uniform bool stays = false;
uniform float size = 0.0035;

uniform vec4 dry[3]; // Rooms with no water in them: the middle, x and z, and half their size

varying vec3 shown;

bool in_sea(vec3 at) {
	for (int i = 0; i < 3; i++) {
		if (abs(at.x - dry[i].x) < dry[i].z + 0.02 && abs(at.z - dry[i].y) < dry[i].w + 0.02 && at.y < bed + 2.95) {
			return false;
		}
	}
	bool south = abs(at.x) < 19.8 && at.z > 1.55 && at.z < 14.8;
	bool stairs = at.x > 10.2 && at.x < 19.8 && at.z > -4.8 && at.z < 1.6;
	return (south || stairs) && at.y > bed + 0.05 && at.y < bed + 5.5;
}

void vertex() {
	vec3 luck = INSTANCE_CUSTOM.xyz;
	vec3 center = stays ? middle : CAMERA_POSITION_WORLD;
	vec3 at = luck * room;
	at.y -= TIME * (stays ? 0.004 : 0.022) * (0.5 + INSTANCE_CUSTOM.w);
	at += vec3(sin(TIME * 0.21 + luck.y * 40.0), 0.4 * sin(TIME * 0.27 + luck.x * 50.0), cos(TIME * 0.17 + luck.z * 60.0)) * 0.22;
	vec3 low = center - room * 0.5;
	at = low + mod(at - low, room);
	vec3 inside = 1.0 - abs(at - center) / (room * 0.5);
	float edge = smoothstep(0.0, stays ? 0.55 : 0.3, min(inside.x, inside.z)) * smoothstep(0.0, 0.25, inside.y);
	vec2 push = at.xz - swimmer.xz; // It parts before whoever wades through.
	float near = max(1.0 - length(push) / 0.95, 0.0) * step(abs(at.y - swimmer.y - 1.0), 1.4);
	at.xz += normalize(push + vec2(0.001)) * near * 0.6;
	float far = distance(at, CAMERA_POSITION_WORLD);
	float big = size * (0.5 + 1.2 * INSTANCE_CUSTOM.w) * (stays ? edge : 1.0) * smoothstep(0.12, 0.5, far);
	if (!in_sea(at)) {
		big = 0.0;
	}
	vec3 lean;
	vec3 light = lit_by(at, vec3(0.0, 1.0, 0.0), lean) * 1.4 + DAY * day_at(at) * 0.9;
	float stirred = near * min(swimmer.w, 1.0) + ringing(at) * 1.5;
	shown = (color * light * 2.2 + vec3(0.02, 0.3, 0.33) * stirred) * kept(far) * edge;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + VERTEX * max(big, step(0.00001, big) * far * 0.0009);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	ALBEDO = shown * smoothstep(1.0, 0.15, away);
}
