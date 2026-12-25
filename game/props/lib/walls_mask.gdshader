shader_type canvas_item;
// What an eye at a small hole sees: a soft round of light in the dark.

/// How far open, from 0 to 1.
uniform float open = 1.0;
uniform float aspect = 1.78;

void fragment() {
	vec2 at = (UV - 0.5) * vec2(aspect, 1.0);
	// The rim is not quite round: brass, bored by hand.
	float turn = atan(at.y, at.x);
	float rim = 0.43 + 0.006 * sin(turn * 3.0 + 0.7) + 0.004 * sin(turn * 7.0);
	float away = length(at) / max(open, 0.001);
	float dark = smoothstep(rim - 0.06, rim, away);
	float glint = smoothstep(rim - 0.012, rim, away) * (1.0 - smoothstep(rim, rim + 0.03, away)) * open;
	COLOR = vec4(vec3(0.34, 0.24, 0.12) * glint * (0.6 + 0.4 * sin(turn + 2.2)), dark);
}
