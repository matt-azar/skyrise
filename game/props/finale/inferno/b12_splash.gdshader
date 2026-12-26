shader_type spatial;
// Where drops strike the mud. Each splash leaps to another place round the camera when it is over.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
#include "b12_wet.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform vec4 field;
uniform float base = 0.0;
uniform float water = -0.07;
uniform float room = 15.0;

varying float life;
varying float bright;
varying float own;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float beat = TIME * (2.4 + INSTANCE_CUSTOM.z) + INSTANCE_CUSTOM.w * 11.0;
	life = fract(beat);
	own = INSTANCE_CUSTOM.x + floor(beat) * 0.17;
	vec2 spot = vec2(b12_grain(INSTANCE_CUSTOM.xy * 911.0 + floor(beat)), b12_grain(INSTANCE_CUSTOM.yx * 577.0 + floor(beat) * 1.3)) * room;
	spot = mod(spot - eye.xz + room * 0.5, room) - room * 0.5 + eye.xz;
	float high = max(textureLod(heights, (spot - field.xy) / field.zw, 0.0).r, water) + base;
	vec3 at = vec3(spot.x, high, spot.y);
	vec3 way = normalize(at - eye);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way) + vec3(1e-12));
	float size = 0.12 + 0.12 * INSTANCE_CUSTOM.w;
	VERTEX = at + side * (UV.x - 0.5) * size * 1.6 + vec3(0.0, 1.0, 0.0) * (1.0 - UV.y) * size;
	float far = distance(eye, at);
	bright = smoothstep(room * 0.5, room * 0.25, far) * (0.35 + 1.4 * pow(max(dot(way, normalize(finale_key_a.xyz - eye)), 0.0), 4.0)) * step(abs(at.x), 19.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float light = 0.0;
	for (int i = 0; i < 6; i++) { // Droplets thrown up in a crown.
		float r = b12_grain(vec2(float(i) * 7.3, floor(own * 100.0)));
		float r2 = b12_grain(vec2(float(i) * 3.1 + 40.0, floor(own * 100.0)));
		float way = (float(i) - 2.5 + (r2 - 0.5) * 1.5) / 3.4;
		vec2 at = vec2(way * life * 0.95, life * (1.0 - life) * (0.9 + 2.9 * r)); // No two leap as high or as far.
		light += smoothstep(0.03 + 0.05 * r2, 0.01, length((p - at) * vec2(1.6, 1.0)));
	}
	light += smoothstep(0.12, 0.0, abs(length(p * vec2(1.0, 4.0)) - life * 0.9)) * 0.4 * (1.0 - life);
	ALBEDO = (finale_key_a_color.rgb * 0.09 + finale_sky.rgb * 1.1) * light * (1.0 - life) * bright;
}
