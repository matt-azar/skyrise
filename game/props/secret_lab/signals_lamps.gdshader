shader_type spatial;
render_mode unshaded, shadows_disabled;
// Rows of small lamps behind a dark sheet. The top row can show a number.

uniform vec2 cells = vec2(24.0, 8.0);
uniform vec2 shape = vec2(0.9, 0.3);
uniform float busy = 0.0;
uniform int number = -1;
uniform float all_on = 0.0;
uniform float seed = 0.0;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453);
}

void fragment() {
	vec2 at = UV * cells;
	vec2 spot = floor(at);
	vec2 inside = (fract(at) - 0.5) * shape / cells;
	float radius = 0.3 * min(shape.x / cells.x, shape.y / cells.y);
	float away = length(inside);
	float soft = fwidth(away);
	float own = dice(spot);
	float beat = floor(TIME * mix(0.35, 9.0, busy) + own * 7.0);
	float lit = step(mix(0.8, 0.5, busy), dice(spot + beat * 0.37));
	if (number >= 0 && spot.y < 0.5) {
		int bit = int(cells.x - 1.0 - spot.x);
		lit = float((number >> bit) & 1);
	}
	lit = max(lit, all_on);
	float lens = 1.0 - smoothstep(radius - soft, radius + soft, away);
	vec3 lamp = mod(spot.x, 4.0) < 0.5 && spot.y > 0.5 ? vec3(1.0, 0.16, 0.06) : vec3(1.0, 0.45, 0.09);
	vec3 color = vec3(0.022);
	color = mix(color, mix(vec3(0.1, 0.065, 0.035), lamp * 1.15, lit), lens);
	color += lamp * lit * 0.1 * exp(-away / radius * 1.6);
	ALBEDO = color;
}
