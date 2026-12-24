shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, unshaded;
// The stream: dark, with a little sky on it. UV.y runs downstream in metres.

#include "elsewhere.gdshaderinc"
#include "forest_air.gdshaderinc"

uniform float ground = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	vec2 at = vec2(UV.x * 2.2, UV.y * 1.4);
	float ripple = soft_noise(at * vec2(5.0, 2.0) - vec2(0.0, TIME * 1.5)) * 0.6 + soft_noise(at * vec2(11.0, 5.0) + vec2(TIME * 0.4, -TIME * 2.2)) * 0.4;
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float skim = pow(1.0 - abs(way.y), 3.0);
	vec3 color = mix(vec3(0.006, 0.01, 0.012), mist(vec3(way.x, -way.y, way.z)) * 1.5, 0.25 + 0.6 * skim);
	color += MOONLIGHT * smoothstep(0.7, 0.92, ripple) * 0.3;
	float bank = abs(UV.x - 0.5) * 2.0;
	color += vec3(0.03, 0.036, 0.04) * smoothstep(0.8, 1.05, bank + (ripple - 0.5) * 0.5);
	float away = mist_share(world, CAMERA_POSITION_WORLD, ground);
	ALBEDO = mix(color, mist(way), away);
}
