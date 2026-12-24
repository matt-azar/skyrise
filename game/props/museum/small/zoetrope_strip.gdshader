shader_type spatial;
// Twelve ink drawings of a moth. While the drum spins fast they hold still in
// space and change in place, which is what the eye makes of them.
render_mode cull_front;

uniform float smooth_by = 0.0;
uniform float turned = 0.0;

float oval(vec2 p, vec2 size) {
	return smoothstep(1.06, 0.94, length(p / size));
}

float moth(vec2 p, float phase) {
	p -= vec2(0.05 * sin(phase * 6.28318), 0.07 * cos(phase * 6.28318));
	float beat = cos(phase * 12.56636); // Two wingbeats a turn.
	float ink = oval(p, vec2(0.035, 0.13));
	ink = max(ink, oval(p - vec2(0.0, 0.15), vec2(0.035, 0.035)));
	float side = abs(p.x);
	float wide = 0.36 * (0.35 + 0.65 * abs(beat));
	float lift = 0.13 * beat;
	vec2 fore = vec2(side - wide * 0.5, p.y - 0.07 - lift * side / 0.3);
	vec2 hind = vec2(side - wide * 0.36, p.y + 0.09 - lift * 0.6 * side / 0.3);
	float wings = max(oval(fore, vec2(wide * 0.56, 0.12)), oval(hind, vec2(wide * 0.42, 0.095)));
	float spots = max(oval(fore - vec2(0.04, 0.01), vec2(0.03 + wide * 0.05, 0.035)), oval(hind - vec2(0.02, 0.0), vec2(0.025, 0.028)));
	ink = max(ink, wings * (1.0 - 0.85 * spots));
	ink = max(ink, smoothstep(0.012, 0.004, abs(side - 0.03 - (p.y - 0.17) * 0.5)) * step(0.17, p.y) * step(p.y, 0.29));
	return ink;
}

void fragment() {
	float held = UV.x + turned / 6.28318; // Where this place is in the room.
	float x = mix(UV.x, held, step(0.5, smooth_by)) * 12.0;
	float number = floor(x);
	float phase = step(0.5, smooth_by) > 0.5 ? floor(TIME * 12.0) / 12.0 + number / 12.0 : number / 12.0;
	vec2 p = vec2(0.5 - fract(x), 0.5 - UV.y * 2.0) * vec2(1.05, 1.0);
	float ink = moth(p, fract(phase));
	vec3 paper = vec3(0.80, 0.72, 0.56);
	ALBEDO = mix(paper, vec3(0.05, 0.04, 0.05), ink * 0.92);
	EMISSION = ALBEDO * 0.6;
	ROUGHNESS = 0.95;
}
