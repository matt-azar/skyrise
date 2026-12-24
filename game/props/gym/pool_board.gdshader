shader_type spatial;
// Three rows of light bulbs that write each lane's lengths and time.
render_mode unshaded, shadows_disabled;

uniform int text[30]; // Ten places in each row: 0 to 9, 10 blank, 11 colon, 12 point.

const vec2 DOTS = vec2(62.0, 29.0);
const int GLYPHS[91] = int[](
	14, 17, 19, 21, 25, 17, 14, 4, 12, 4, 4, 4, 4, 14, 14, 17, 1, 2, 4, 8, 31, 31, 2, 4, 2, 1, 17, 14,
	2, 6, 10, 18, 31, 2, 2, 31, 16, 30, 1, 1, 17, 14, 6, 8, 16, 30, 17, 17, 14, 31, 1, 2, 4, 8, 8, 8,
	14, 17, 17, 14, 17, 17, 14, 14, 17, 17, 15, 1, 2, 12, 0, 0, 0, 0, 0, 0, 0, 0, 4, 4, 0, 4, 4, 0, 0, 0, 0, 0, 0, 12, 12);

void fragment() {
	vec2 at = UV * DOTS;
	ivec2 dot_at = ivec2(floor(at));
	vec2 in_dot = fract(at) - 0.5;
	int row = dot_at.y / 10;
	int line = dot_at.y % 10 - 1;
	int place = (dot_at.x - 1) / 6;
	int column = (dot_at.x - 1) % 6;
	float lit = 0.0;
	bool there = line >= 0 && line < 7 && row < 3;
	if (there && dot_at.x >= 1 && place < 10 && column < 5) {
		int glyph = text[row * 10 + place];
		lit = float((GLYPHS[glyph * 7 + line] >> (4 - column)) & 1);
	}
	float width = max(fwidth(at.y), 0.001);
	float away = length(in_dot);
	float bulb = 1.0 - smoothstep(0.36 - width * 0.4, 0.40 + width * 0.6, away);
	bulb = mix(bulb, 0.45, smoothstep(0.6, 1.4, width));
	vec3 off = vec3(0.045, 0.05, 0.06) + vec3(0.05) * smoothstep(0.2, 0.0, length(in_dot + vec2(0.12, 0.14)));
	vec3 on = mix(vec3(3.2, 1.75, 0.55), vec3(4.2, 3.4, 2.2), smoothstep(0.35, 0.0, away));
	float halo = lit * exp(-away * 3.4) * 0.25;
	vec3 plate = vec3(0.010, 0.016, 0.034);
	ALBEDO = plate + vec3(1.0, 0.5, 0.15) * halo;
	if (there) {
		ALBEDO = mix(ALBEDO, mix(off, on, lit), bulb);
	}
}
