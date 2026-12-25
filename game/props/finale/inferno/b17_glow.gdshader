shader_type spatial;
// The glowing breath that fills each ditch: rings one over the other, in the ditch's own color. From the ledge they are
// what makes the pit a picture of circles of light. The points' colors are the color, and their alpha how near the walls.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float strength = 0.1;

varying vec3 at;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.12;
	vec2 p = at.xz * 0.23 + at.y * 1.7;
	float thick = cloud(p + vec2(t, -t) + cloud(p * 1.9 - t) * 1.2) * 0.6 + cloud(p * 2.7 + t) * 0.4;
	vec3 way = CAMERA_POSITION_WORLD - at;
	float far = length(way);
	float steep = abs(way.y) / max(far, 0.01);
	ALBEDO = COLOR.rgb * strength * smoothstep(0.15, 0.85, thick) * COLOR.a * smoothstep(2.0, 12.0, far) * mix(1.6, 1.0, smoothstep(0.05, 0.5, steep)) * exp(-max(far - 60.0, 0.0) * 0.0035);
}
