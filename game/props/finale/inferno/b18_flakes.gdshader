shader_type spatial;
// Grains of ice in the air near the eyes. They stay where they are in the world but for the wind.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 room = vec3(18.0, 8.0, 18.0);
uniform vec2 heart;
uniform float blown = 0.0;
uniform float fallen = 0.0;
uniform float strength = 1.0;

varying float bright;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 way = normalize(eye.xz - heart + vec2(0.001));
	vec3 p = INSTANCE_CUSTOM.xyz * room + vec3(way.x * blown, -fallen, way.y * blown) * (0.7 + 0.6 * INSTANCE_CUSTOM.w);
	p += vec3(sin(TIME * 1.7 + INSTANCE_CUSTOM.w * 40.0), sin(TIME * 2.3 + INSTANCE_CUSTOM.x * 30.0), cos(TIME * 1.3 + INSTANCE_CUSTOM.y * 50.0)) * 0.16;
	p = mod(p - eye + room * 0.5, room) - room * 0.5;
	float far = length(p);
	vec3 look = p / max(far, 0.01);
	vec3 along = normalize(vec3(way.x, -0.25, way.y));
	along = normalize(along - look * dot(along, look) + vec3(0.0001));
	vec3 side = normalize(cross(along, look) + vec3(1e-12));
	float size = 0.006 + 0.010 * INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w + far * 0.0009;
	VERTEX = eye + p + (side * (UV.x - 0.5) + along * (UV.y - 0.5) * (1.0 + 2.5 * strength)) * size;
	bright = smoothstep(0.5, 1.4, far) * smoothstep(room.x * 0.5, room.x * 0.3, far) * (0.3 + 0.7 * INSTANCE_CUSTOM.w) * step(INSTANCE_CUSTOM.y, 0.25 + 0.75 * strength);
	bright *= 1.0 + 2.5 * pow(max(dot(look, normalize(finale_key_a.xyz - eye)), 0.0), 4.0);
}

void fragment() {
	float shape = smoothstep(0.5, 0.1, length(UV - 0.5));
	ALBEDO = vec3(0.8, 0.9, 1.0) * (finale_sky.rgb * 2.2 + finale_key_a_color.rgb * 0.05 + 0.04);
	ALPHA = shape * min(bright, 1.0) * 0.85;
}
