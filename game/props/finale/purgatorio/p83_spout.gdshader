shader_type spatial;
// Water from the spout, and with `pool` the water in its basin.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform bool pool = false;
uniform float held = 0.0; // A hand is in it.

varying vec3 at;
varying vec3 own;

void vertex() {
	own = VERTEX;
	if (!pool) {
		VERTEX += NORMAL * sin(UV.y * 26.0 - TIME * 22.0) * 0.0035;
		VERTEX.x += held * 0.05 * sin(TIME * 31.0) * smoothstep(0.45, 0.6, UV.y);
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (pool) {
		float far = length(own.xz);
		float wave = sin(far * 90.0 - TIME * 13.0) * exp(-far * 7.0) * 0.22 + sin(own.x * 40.0 + TIME * 3.0) * 0.03;
		n = normalize(vec3(own.x / max(far, 0.01) * wave, 1.0, own.z / max(far, 0.01) * wave));
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = 0.04 + 0.96 * pow(abs(1.0 - abs(dot(n, view))), 4.0);
	vec3 sky = mix(finale_ground.rgb, finale_sky.rgb, clamp(reflect(-view, n).y * 0.5 + 0.5, 0.0, 1.0));
	float glint = pow(max(dot(n, normalize(view + finale_key_a.xyz)), 0.0), 60.0);
	float moon = pow(max(dot(n, normalize(view + finale_key_b.xyz)), 0.0), 60.0);
	ALBEDO = vec3(0.10, 0.20, 0.22);
	EMISSION = mix(vec3(0.05, 0.12, 0.13) * finale_light(at, vec3(0.0, 1.0, 0.0), 1.0, vec2(1.0), 0.5), sky * 1.3, edge) + (finale_key_a_color.rgb * glint + finale_key_b_color.rgb * moon) * 0.8;
	ALPHA = pool ? 0.82 : mix(0.35, 0.9, edge);
	ROUGHNESS = 0.05;
}
