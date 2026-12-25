shader_type spatial;
render_mode unshaded, cull_back;
// The tuning oscilloscope: the Article's note, and the coils' note sliding over it.

uniform float power = 0.0;
uniform float shift = 0.0; // Turns between the two notes
uniform float glow = 1.6;
uniform bool tuned = false;

float trace(float y, float wanted, float slope) {
	float away = abs(y - wanted) / sqrt(1.0 + slope * slope);
	return smoothstep(0.03, 0.006, away) + 0.25 * smoothstep(0.12, 0.0, away);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(3.6, 2.0);
	vec2 cell = abs(fract(p * 2.5 + 0.5) - 0.5);
	float lines = smoothstep(0.03, 0.0, min(cell.x, cell.y)) * 0.12 + 0.03;
	float edge = smoothstep(0.0, 0.12, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y) * 0.6));
	float a = p.x * 5.2;
	float b = a + shift * TAU;
	float one = trace(p.y, -0.55 * sin(a), 2.86 * cos(a));
	float two = trace(p.y, -0.55 * sin(b) * 0.96, 2.75 * cos(b));
	vec3 green = vec3(0.3, 1.0, 0.45);
	vec3 seen = green * lines * 0.5 + (green * one * 0.7 + (tuned ? green : vec3(1.0, 0.7, 0.25)) * two) * power;
	ALBEDO = vec3(0.01, 0.03, 0.02) + seen * edge * glow * mix(0.35, 1.0, power);
}
