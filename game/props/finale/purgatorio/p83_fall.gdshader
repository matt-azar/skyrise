shader_type spatial;
// The waterfall in the cleft: UV.y runs down it in meters, UV.x across from 0 to 1. With `mist` it is the spray.
render_mode cull_disabled, shadows_disabled, depth_draw_never;
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform bool mist = false;

varying vec3 at;
varying vec3 facing;

void vertex() {
	if (!mist) {
		VERTEX += NORMAL * (sin(UV.y * 1.7 - TIME * 7.0 + UV.x * 9.0) * 0.05 * smoothstep(0.5, 5.0, UV.y));
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 light = finale_light(at, normalize(vec3(0.0, 0.7, 0.0) + facing * 0.5), 1.0, vec2(0.75, 0.8), 0.5);
	if (mist) {
		vec2 q = UV - 0.5;
		float soft = smoothstep(0.5, 0.05, length(q));
		float puff = texture(clouds, UV * 0.45 + vec2(TIME * 0.012, TIME * 0.05)).r * texture(clouds, UV * 0.8 + vec2(-TIME * 0.02, TIME * 0.08) + 0.4).g;
		ALBEDO = vec3(0.9, 0.95, 1.0);
		EMISSION = vec3(0.85, 0.92, 1.0) * light * 0.8;
		ALPHA = soft * smoothstep(0.08, 0.55, puff) * 0.42;
	} else {
		float fall = sqrt(max(UV.y, 0.0) + 0.3); // It draws out as it gains speed.
		float x = UV.x * 1.1;
		float strands = texture(clouds, vec2(x * 1.7, fall * 0.36 - TIME * 0.55)).g * 0.6 + texture(clouds, vec2(x * 4.3 + 0.3, fall * 0.55 - TIME * 0.85)).b * 0.55;
		float side = smoothstep(0.0, 0.16, UV.x + (strands - 0.5) * 0.22) * smoothstep(1.0, 0.84, UV.x - (strands - 0.5) * 0.22);
		float white = smoothstep(0.30, 0.78, strands);
		vec3 color = mix(vec3(0.20, 0.38, 0.44), vec3(0.93, 0.97, 1.0), white);
		ALBEDO = color;
		EMISSION = color * light;
		ALPHA = side * mix(0.42, 0.95, white) * smoothstep(0.0, 0.3, UV.y + 0.15);
		ROUGHNESS = 0.2;
	}
}
