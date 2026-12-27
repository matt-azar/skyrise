shader_type spatial;
// Mist that lies on the water in layers. It thins near the camera and where it meets something, and opens
// before one who stands still.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "b14_air.gdshaderinc"

uniform float thick = 0.5;
uniform float seed = 0.0;
uniform float level = 0.0; // 1 for a sheet that lies flat, 0 for a bank that stands.
uniform sampler2D depths : hint_depth_texture, filter_linear;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float drift = TIME * 0.05 + seed;
	vec2 p = level > 0.5 ? at.xz * vec2(0.085, 0.16) + seed : UV * vec2(5.0, 1.1) + seed;
	float body = b14_cloud(p + vec2(drift * 0.6, 0.0) + b14_cloud(p * 1.7 - drift * 0.4) * 0.9) * 0.55 + b14_cloud(p * 2.7 + vec2(-drift, drift * 0.4)) * 0.28 + (finale_detail > 0.0 ? b14_cloud(p * 6.3 + drift) : 0.5) * 0.17;
	float shape = level > 0.5 ? smoothstep(0.42, 0.78, body) : smoothstep(0.25, 0.8, body * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.72, UV.y) + 0.12) * pow(abs(sin(UV.x * 3.14159)), 2.0) * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.5, UV.y);
	vec3 way = at - CAMERA_POSITION_WORLD;
	float far = length(way);
	way /= far;
	float grazing = level > 0.5 ? smoothstep(0.0, 0.05, abs(way.y)) : smoothstep(0.2, 0.65, abs(dot(way, facing))); // Not from its side.
	// A lane toward the city opens in it.
	float lane = 1.0 - 0.85 * parted * exp(-pow(abs((at.x - 2.0 + (at.z + 30.0) * 0.12) / 13.0), 2.0));
	float most = thick * shape * lane * grazing * smoothstep(1.2, 9.0, far);
	if (most < 0.004) {
		discard;
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float room = -behind.z / behind.w + VERTEX.z;
	vec3 color = b14_air(way) * 1.7 + REEK * 1.3 + finale_key_a_color.rgb * 0.0035;
	for (int i = 0; i < 4; i++) { // The fires stand in a glow.
		if (flames[i].w < 0.001) {
			continue;
		}
		float d = distance(flames[i].xyz, at);
		color += FLAME * (i >= 2 ? vec3(1.0, 2.0, 2.2) : vec3(1.0, 1.2, 1.0)) * flames[i].w * (i == 0 ? 0.35 : 0.22) / (d * d * 0.12 + 2.0);
	}
	ALBEDO = color;
	ALPHA = clamp(most * smoothstep(0.0, 1.6, room), 0.0, 1.0);
}
