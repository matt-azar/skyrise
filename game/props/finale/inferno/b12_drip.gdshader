shader_type spatial;
// Water that runs from the roof in a thread and breaks up on its way down.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
#include "b12_wet.gdshaderinc"

varying float bright;
varying float own;
varying float high;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	high = INSTANCE_CUSTOM.x;
	own = INSTANCE_CUSTOM.y;
	vec3 way = foot - CAMERA_POSITION_WORLD;
	way.y = 0.0;
	float far = length(way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way / max(far, 0.01)) + vec3(1e-12));
	VERTEX = foot + side * (UV.x - 0.5) * (0.05 + 0.13 * UV.y + far * 0.002) * INSTANCE_CUSTOM.z + vec3(0.0, (1.0 - UV.y) * high, 0.0);
	bright = 0.22 + 0.9 * pow(max(dot(way / max(far, 0.01), normalize(finale_key_a.xyz - CAMERA_POSITION_WORLD)), 0.0), 5.0);
	bright *= smoothstep(1.5, 7.0, far);
}

void fragment() {
	float y = sqrt(max(UV.y + 0.02, 0.0)) * high * 1.6; // It falls faster and faster.
	float x = (UV.x - 0.5 + (b12_cloud(vec2(own * 30.0, y * 0.7 - TIME * 2.6)) - 0.5) * 0.35 * UV.y) * 2.0;
	float broken = smoothstep(0.42 + 0.25 * UV.y, 0.95, b12_cloud(vec2(x * 1.5 + own * 9.0, y * 2.2 - TIME * 7.0)) + 0.35 * (1.0 - UV.y));
	float shape = smoothstep(1.0, 0.0, abs(x)) * mix(1.0, broken, smoothstep(0.0, 0.2, UV.y));
	ALBEDO = (finale_key_a_color.rgb * 0.07 + finale_sky.rgb * 1.2) * shape * bright * smoothstep(0.0, 0.05, UV.y);
}
