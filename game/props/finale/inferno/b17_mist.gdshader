shader_type spatial;
// Breath that lies in the well and over the ditches: flat sheets that thin out at their edge.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform float strength = 0.4;
uniform float wide = 10.0;

varying vec3 at;
varying vec2 own;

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
	own = VERTEX.xz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = own * 0.16 + at.y * 3.1;
	float t = TIME * 0.05;
	float thick = cloud(p + vec2(t, -t) + cloud(p * 1.8 - t) * 1.3) * 0.65 + cloud(p * 3.7 + t) * 0.35;
	float near = smoothstep(0.6, 4.0, distance(CAMERA_POSITION_WORLD, at));
	ALBEDO = color * mix(0.6, 1.4, thick);
	ALPHA = strength * smoothstep(0.32, 0.85, thick) * smoothstep(1.0, 0.55, length(own) / wide) * near;
}
