shader_type spatial;
// Snow that sinks, and hail that strikes the ground and leaps up again, over the drifts at the side.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
#include "b12_wet.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform vec4 field;
uniform float base = 0.0;
uniform vec4 area; // West, north, width and depth of where it falls, on the floor.
uniform bool hail = false;

varying float bright;

void vertex() {
	vec2 spot = area.xy + INSTANCE_CUSTOM.xy * area.zw;
	float top = 7.0;
	vec3 at;
	float size;
	if (hail) {
		float beat = TIME * 0.55 + INSTANCE_CUSTOM.z * 5.0;
		float life = fract(beat);
		spot = area.xy + fract(INSTANCE_CUSTOM.xy + floor(beat) * vec2(0.37, 0.61)) * area.zw;
		float ground = textureLod(heights, (spot - field.xy) / field.zw, 0.0).r;
		float falls = 0.45;
		vec2 leap = (INSTANCE_CUSTOM.zw - 0.5) * 1.6;
		if (life < falls) {
			at = vec3(spot.x, mix(top, ground, life / falls), spot.y);
		} else { // Two leaps, the second lower.
			float t = (life - falls) / (1.0 - falls);
			float high = t < 0.6 ? (t / 0.6) * (1.0 - t / 0.6) * 2.2 : ((t - 0.6) / 0.4) * (1.0 - (t - 0.6) / 0.4) * 0.5;
			at = vec3(spot.x + leap.x * t, ground + high + 0.02, spot.y + leap.y * t);
		}
		size = 0.03 + 0.045 * INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w;
	} else {
		float ground = textureLod(heights, (spot - field.xy) / field.zw, 0.0).r;
		float y = mix(top, ground, fract(TIME * (0.09 + 0.05 * INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.z));
		at = vec3(spot.x + sin(TIME * 0.7 + INSTANCE_CUSTOM.w * 40.0) * 0.4 + y * 0.12, y, spot.y + cos(TIME * 0.6 + INSTANCE_CUSTOM.x * 50.0) * 0.4);
		size = 0.035 + 0.04 * INSTANCE_CUSTOM.w;
	}
	at.y += base;
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way) + vec3(1e-12));
	vec3 up = cross(way, side);
	VERTEX = at + (side * (UV.x - 0.5) - up * (UV.y - 0.5)) * size;
	float far = distance(at, CAMERA_POSITION_WORLD);
	bright = smoothstep(0.6, 1.5, far) * smoothstep(34.0, 18.0, far) * (0.7 + 1.5 * pow(max(dot(way, normalize(finale_key_a.xyz - CAMERA_POSITION_WORLD)), 0.0), 4.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 white = vec3(0.62, 0.55, 0.44);
	float round_ = sqrt(max(0.0, 1.0 - r * r));
	ALBEDO = white * (finale_sky.rgb * 1.2 + finale_key_a_color.rgb * 0.07) * (hail ? 0.45 + 0.9 * clamp(round_ - p.y * 0.5, 0.0, 1.0) : 1.1);
	ALPHA = (hail ? smoothstep(1.0, 0.85, r) : smoothstep(1.0, 0.1, r) * 0.75) * clamp(bright, 0.0, 1.0);
}
