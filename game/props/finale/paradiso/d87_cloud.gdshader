shader_type spatial;
// The cloud under the opening: "luminous, dense, consolidate and bright as adamant on which the sun
// is striking". From far off it is thin, and closes round whoever is in it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform float middle = 17.0; // Its height, and how far up and down it is felt.
uniform float thick = 9.0;
uniform float thin : hint_range(0.0, 1.0) = 0.1;
uniform float dense : hint_range(0.0, 1.0) = 0.6;

varying float own;
varying float near;
varying float shown;
varying vec3 look;

// Worked out in whole numbers, so that neighboring cells agree on every card. Whoever is inside the cloud sees each
// cell as large as a hand.
float chance(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) >> 8u) / 16777216.0;
}

float cloud(vec2 q) {
	if (grain_is_read()) {
		return grain_read(q);
	}
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	own = INSTANCE_CUSTOM.x;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at += vec3(sin(TIME * 0.07 + own * 40.0), sin(TIME * 0.09 + own * 70.0) * 0.4, cos(TIME * 0.06 + own * 90.0)) * 0.8;
	float size = length(MODEL_MATRIX[0].xyz);
	float eye = CAMERA_POSITION_WORLD.y - (NODE_POSITION_WORLD.y + middle);
	shown = mix(thin, dense, smoothstep(thick, thick * 0.35, abs(eye)));
	near = mix(0.6, 1.0, smoothstep(thick, thick * 0.35, abs(eye)));
	float far = distance(CAMERA_POSITION_WORLD, at);
	shown *= smoothstep(0.6, 4.5, far);
	if (finale_detail < 0.25) { // Fewer sheets over one another, each thicker.
		size *= own > 0.55 ? 0.0 : 1.12;
		shown = min(shown * 1.45, 0.85);
	}
	vec3 at_ = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y * 0.55) * size;
	look = normalize(at_ - CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at_, 1.0));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec2 w = q * 1.7 + own * 57.0 + vec2(TIME * 0.02, 0.0);
	float body = cloud(w) * 0.5 + cloud(w * 2.3 + 4.0) * 0.3 + (finale_detail > 0.25 ? 0.0 : 0.1);
	if (finale_detail > 0.25) {
		body += cloud(w * 5.1 + 9.0) * 0.2;
	}
	float lit = clamp(0.62 - q.y * 0.5 + (body - 0.5) * 0.9, 0.0, 1.0);
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (body * 1.3 + own + look.y * 0.7 + vec3(0.0, 0.36, 0.64)));
	vec3 color = mix(vec3(0.33, 0.4, 0.66), vec3(1.02, 1.02, 1.0), lit) * mix(vec3(1.0), film + 0.45, 0.16);
	ALBEDO = color * near;
	// Bright parts reach past the round shape, so it also ends before the sheet does.
	ALPHA = clamp(smoothstep(1.0, 0.1, r + (0.5 - body) * 0.75) * smoothstep(1.0, 0.8, r) * shown, 0.0, 1.0);
}
