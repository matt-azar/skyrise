shader_type spatial;
// Rain near the eyes. The drops fall in a box that goes along with the camera, but stay where they are in the world.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
#include "b12_wet.gdshaderinc"

uniform vec3 room = vec3(17.0, 9.0, 17.0);
uniform vec2 slant = vec2(0.10, 0.05);
uniform float strength = 1.0;

varying float bright;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float speed = 8.0 + INSTANCE_CUSTOM.w * 4.0;
	vec3 p = INSTANCE_CUSTOM.xyz * room - vec3(0.0, TIME * speed, 0.0);
	p = mod(p - eye + room * 0.5, room) - room * 0.5;
	p.xz += slant * p.y;
	vec3 along = normalize(vec3(slant.x, 1.0, slant.y));
	float far = length(p);
	vec3 way = p / max(far, 0.01);
	vec3 side = normalize(cross(along, way) + vec3(1e-12));
	VERTEX = eye + p + along * (UV.y - 0.5) * (0.35 + 0.35 * INSTANCE_CUSTOM.w) + side * (UV.x - 0.5) * (0.005 + far * 0.0011);
	float toward = max(dot(way, normalize(finale_key_a.xyz - eye)), 0.0);
	bright = (0.16 + 1.3 * pow(abs(toward), 5.0)) * smoothstep(0.5, 1.6, far) * smoothstep(room.x * 0.52, room.x * 0.3, far) * strength;
}

void fragment() {
	float shape = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.6, UV.y);
	ALBEDO = (finale_key_a_color.rgb * 0.10 + finale_sky.rgb * 0.9) * bright * shape;
}
