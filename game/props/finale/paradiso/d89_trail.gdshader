shader_type spatial;
// Fine gold lines: the whole circle of each ring as a painter would draw it, which becomes the
// tracery of the rose, and the tails that the quicker souls leave. UV.x runs along the line.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/props/finale/paradiso/d89_dance.gdshaderinc"

uniform float tails = 0.0; // 1 for tails, 0 for whole circles.
uniform float energy = 1.0;

varying vec4 tone;
varying float side;

vec3 along_it(int ring, float t, vec3 own, float start) {
	return tails > 0.5 ? soul_at(ring, start, t * abs(ring_state[ring].w) * 1.5, own) : soul_at(ring, t, 0.0, own);
}

void vertex() {
	int ring = int(INSTANCE_CUSTOM.x + 0.5);
	vec3 own = tails > 0.5 ? vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, fract(INSTANCE_CUSTOM.z * 7.3)) * 2.0 - 1.0 : vec3(0.0);
	float t = UV.x;
	side = UV.y * 2.0 - 1.0;
	vec3 at = (MODEL_MATRIX * vec4(along_it(ring, t, own, INSTANCE_CUSTOM.y), 1.0)).xyz;
	vec3 next = (MODEL_MATRIX * vec4(along_it(ring, t + 0.004, own, INSTANCE_CUSTOM.y), 1.0)).xyz;
	vec3 view = CAMERA_POSITION_WORLD - at;
	float far = length(view);
	vec3 aside = normalize(cross(next - at, view) + vec3(0.0, 0.00001, 0.0));
	float set_ = ring_state[ring].y;
	float half_wide = tails > 0.5 ? 0.035 * (1.0 - t) : mix(0.012, 0.045, set_);
	float drawn = max(half_wide, far * 0.0011);
	tone = ring_color[ring];
	if (tails > 0.5) {
		tone.a *= (1.0 - t) * (1.0 - t) * 0.55 * (1.0 - smoothstep(0.0, 0.3, set_)) + 0.0;
	} else {
		tone.rgb = mix(vec3(1.0, 0.66, 0.30), mix(tone.rgb, vec3(1.0, 0.72, 0.34), 0.55), set_);
		tone.a = mix(0.30 + 0.7 * ring_state[ring].z, 1.25, set_);
	}
	tone.a *= half_wide / drawn * 0.5 + 0.5;
	VERTEX = at + aside * side * drawn;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	ALBEDO = tone.rgb * tone.a * energy * smoothstep(1.0, 0.35, abs(side));
}
