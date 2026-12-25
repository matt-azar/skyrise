shader_type spatial;
// Pale light that falls through the smoke in long shafts, and the river that falls over the cliff far behind it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6, 0.65, 0.72);
uniform float strength = 0.05;
uniform float water = 0.0;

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
	float side = abs(UV.x * 2.0 - 1.0);
	float far = distance(CAMERA_POSITION_WORLD, at);
	float shown;
	if (water > 0.5) {
		// It comes apart as it falls, and is only breath at the foot.
		float fell = UV.y;
		float drop = sqrt(max(fell, 0.0) + 0.02);
		vec2 p = vec2(UV.x * 9.0, drop * 7.0 - TIME * 0.42);
		float strands = cloud(vec2(p.x * 1.6, p.y * 0.8)) * 0.5 + cloud(vec2(p.x * 4.0, p.y * 1.7 + 4.0)) * 0.35 + cloud(p * vec2(9.0, 3.0)) * 0.15;
		float wide = mix(0.42, 0.95, drop) + (cloud(vec2(drop * 9.0 - TIME * 0.4, 3.0)) - 0.5) * 0.16;
		shown = smoothstep(wide, wide * 0.45, side) * smoothstep(0.22, 0.75, strands) * smoothstep(0.0, 0.02, fell) * mix(1.0, 0.55, fell) * smoothstep(1.0, 0.9, fell);
		shown += 0.45 * smoothstep(0.75, 0.97, fell) * smoothstep(1.0, 0.95, fell) * smoothstep(1.0, 0.1, side) * cloud(vec2(UV.x * 5.0, fell * 9.0 + TIME * 0.1));
	} else {
		float drift = cloud(vec2(UV.x * 6.0 + TIME * 0.015, 2.0)) * 0.6 + cloud(vec2(UV.x * 17.0 - TIME * 0.02, 7.0)) * 0.4;
		shown = pow(max(1.0 - side, 0.0), 1.3) * mix(0.35, 1.3, drift) * smoothstep(0.0, 0.12, UV.y) * pow(max(1.0 - UV.y, 0.0), 0.8) * smoothstep(8.0, 40.0, far);
	}
	ALBEDO = color * strength * shown;
}
