shader_type canvas_item;
// Black net seen from very close, darker toward the edges.

void fragment() {
	vec2 at = FRAGCOORD.xy / 13.0;
	vec2 turned = vec2(at.x + at.y, at.x - at.y) * 0.7071;
	vec2 cell = abs(fract(turned) - 0.5);
	float thread = smoothstep(0.42, 0.5, max(cell.x, cell.y));
	vec2 spot = fract(turned / 9.0) - 0.5;
	float dot_ = smoothstep(0.075, 0.06, length(spot));
	float edge = smoothstep(0.35, 0.8, distance(UV, vec2(0.5, 0.55)));
	COLOR = vec4(0.01, 0.008, 0.012, clamp(0.2 + thread * 0.3 + dot_ * 0.6 + edge * 0.5, 0.0, 0.95));
}
