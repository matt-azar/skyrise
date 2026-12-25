shader_type spatial;
// The panes of the great rose: light of one color within each petal's edge, drawn in fine lines.
// UV.x is along the edge, UV.y from the petal's middle to it.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/props/finale/paradiso/d89_dance.gdshaderinc"

varying vec4 tone;
varying float beat;
varying float pitch;

float line(float x, float half_wide) {
	float s = max(fwidth(x), 0.0005);
	return smoothstep(half_wide + s, half_wide - s, abs(x)) * clamp(half_wide * 2.5 / s, 0.0, 1.0);
}

void vertex() {
	int ring = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 goal = ring_goal[ring];
	vec2 edge = petal_edge(goal.y, goal.z, goal.w, UV.x);
	vec2 heart = petal_edge(goal.y, goal.z, goal.w, 0.0);
	vec2 tip = petal_edge(goal.y, goal.z, goal.w, 0.5);
	vec2 axis = mix(heart, tip, 0.5 - 0.5 * cos(UV.x * TURN) * 0.72);
	VERTEX = in_rose(mix(axis, edge, UV.y) * (1.0 + 0.05 * ring_state[ring].z)) + vec3(0.0, 0.0, -0.06);
	tone = ring_color[ring];
	beat = ring_state[ring].z;
	pitch = goal.z;
	tone.a = smoothstep(0.82, 1.0, ring_state[ring].y);
	if (tone.a <= 0.0) VERTEX = vec3(0.0); // Nothing to draw yet.
}

void fragment() {
	float s = UV.y;
	float along = UV.x;
	float ribs = line((fract(along * 24.0) - 0.5) / 24.0 * (0.2 + s) * 9.0, 0.016) * smoothstep(0.30, 0.45, s) * step(s, 0.80);
	float gold = max(max(line(s - 0.86, 0.012), line(s - 0.80, 0.005)), max(line(s - 0.42, 0.012), ribs * 0.4));
	vec2 bead = vec2((fract(along * 40.0) - 0.5) / 40.0 * 14.0, (s - 0.92) * 1.6);
	gold = max(gold, smoothstep(0.075, 0.05, length(bead)));
	vec3 deep = tone.rgb * tone.rgb;
	vec3 color = mix(tone.rgb * 0.72, deep * 0.40, smoothstep(0.1, 0.95, s));
	color *= 0.92 + 0.12 * sin(along * TURN * 6.0 + s * 9.0);
	color = mix(color, vec3(1.0, 0.70, 0.40) * 1.1, step(s, 0.42) * 0.30 * (1.0 - s));
	color = mix(color, vec3(1.0, 0.50, 0.13) * 0.95, gold);
	ALBEDO = color * (1.0 + beat * 1.2 + rose_beat * 0.35);
	ALPHA = tone.a * mix(0.93, 1.0, gold);
}
