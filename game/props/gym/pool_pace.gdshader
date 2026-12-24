shader_type spatial;
// The dial of a swimmers' clock. The hands go round once a minute, a quarter apart.
render_mode shadows_disabled;

float hand(vec2 at, float turn, float wide, float width) {
	vec2 way = vec2(sin(turn), cos(turn));
	float along = dot(at, way);
	float off = abs(at.x * way.y - at.y * way.x);
	return (1.0 - smoothstep(wide - width, wide + width, off)) * step(-0.10, along) * step(along, 0.74);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float away = length(at);
	if (away > 1.0) {
		discard;
	}
	float width = max(fwidth(at.x), 0.002);
	float angle = atan(at.x, at.y) / TAU;
	float minute = abs(fract(angle * 60.0 + 0.5) - 0.5) / 60.0 * TAU * away;
	float five = abs(fract(angle * 12.0 + 0.5) - 0.5) / 12.0 * TAU * away;
	vec3 color = vec3(0.86, 0.84, 0.78);
	vec3 ink = vec3(0.012, 0.024, 0.07);
	color = mix(color, ink, (1.0 - smoothstep(0.006 - width, 0.006 + width, minute)) * step(0.90, away) * step(away, 0.97));
	color = mix(color, ink, (1.0 - smoothstep(0.016 - width, 0.016 + width, five)) * step(0.86, away) * step(away, 0.97));
	float turn = TIME * TAU / 60.0;
	color = mix(color, vec3(0.75, 0.55, 0.03), hand(at, turn + PI * 1.5, 0.02, width));
	color = mix(color, vec3(0.03, 0.20, 0.62), hand(at, turn + PI, 0.02, width));
	color = mix(color, ink, hand(at, turn + PI * 0.5, 0.02, width));
	color = mix(color, vec3(0.75, 0.07, 0.03), hand(at, turn, 0.024, width));
	color = mix(color, ink, 1.0 - smoothstep(0.05 - width, 0.05 + width, away));
	ALBEDO = color;
	ROUGHNESS = 0.3;
}
