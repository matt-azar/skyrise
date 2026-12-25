shader_type spatial;
// The needles of the bent pine. Red is how open a place is, alpha how far out on its blade.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float sunlit = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// Green and blue are the way to the side. From far away a needle is drawn wider, or it would flicker.
	vec2 flat_ = COLOR.gb * 2.0 - 1.0;
	vec3 side = vec3(flat_, 1.0 - abs(flat_.x) - abs(flat_.y));
	if (side.z < 0.0) {
		side.xy = (1.0 - abs(side.yx)) * vec2(side.x < 0.0 ? -1.0 : 1.0, side.y < 0.0 ? -1.0 : 1.0);
	}
	VERTEX += normalize(side) * max(distance(at, CAMERA_POSITION_WORLD) * 0.00085 - 0.0036, 0.0) * (1.0 - COLOR.a);
	float gust = sin(TIME * 1.9 + at.x * 1.4 + at.z) * 0.5 + sin(TIME * 5.3 + at.x * 6.0 + at.y * 4.0) * 0.25;
	VERTEX += vec3(-0.018, 0.010, 0.008) * gust * smoothstep(0.6, 2.2, VERTEX.y) * (0.5 + COLOR.a);
}

void fragment() {
	vec3 color = mix(vec3(0.045, 0.075, 0.065), vec3(0.17, 0.22, 0.16), COLOR.a * COLOR.r);
	color = mix(color, color * vec3(1.5, 1.15, 0.6), sunlit * 0.7);
	ALBEDO = color;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	float through = pow(max(dot(normalize(at - CAMERA_POSITION_WORLD), normalize(finale_key_a.xyz)), 0.0), 3.0);
	EMISSION = color * (finale_light(at, facing, COLOR.r, vec2(1.0), 0.5) + finale_key_a_color.rgb * through * 0.7);
}
