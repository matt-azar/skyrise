// The firmament on level 34: a dome of painted canvas, lit by a pierced copper lamp under
// its middle. `turn` takes a place among the stars to a way out from the lamp.
#include "rome_weather.gdshaderinc"

uniform mat3 turn;
uniform float lit : hint_range(0.0, 1.0) = 1.0;

const vec3 LAMP = vec3(0.0, 1.3, 0.0);
const float HOOP = 2.95;
const vec3 DOME = vec3(5.45, 2.05, 5.45);

// Where light from the lamp lands on the canvas.
vec3 on_dome(vec3 way) {
	vec3 o = (LAMP - vec3(0.0, HOOP, 0.0)) / DOME;
	vec3 d = way / DOME;
	float a = dot(d, d);
	float b = dot(o, d);
	return LAMP + way * ((-b + sqrt(max(b * b - a * (dot(o, o) - 1.0), 0.0))) / a);
}

// Nothing shows below the hoop, and the lowest stars are faint.
float above(vec3 at) {
	return smoothstep(HOOP + 0.02, HOOP + 0.4, at.y);
}

float cover(vec3 way) {
	vec2 at = way.xz / (max(way.y, 0.0) + 0.35);
	float c = clouds(at * 1.5 + TIME * vec2(0.014, 0.006));
	return smoothstep(0.68 - storm * 0.38, 0.95 - storm * 0.3, c) * smoothstep(0.02, 0.15, storm);
}

// A comet, its head near the left of the card and its tail toward the right.
vec3 comet(vec2 uv, float grow) {
	vec2 p = vec2(uv.x - 0.12, (uv.y - 0.5) * 0.45);
	float along = max(p.x, 0.0);
	float wide = 0.012 + along * 0.13;
	float streaks = 0.6 + 0.4 * value(vec2(atan(p.y, along + 0.05) * 26.0, along * 3.0 - TIME * 0.25));
	float tail = exp(-pow(p.y / wide, 2.0)) * exp(-along * 3.4) * step(0.0, p.x) * smoothstep(grow * 0.95, grow * 0.55, along) * streaks;
	float d = length(p);
	float head = exp(-d * 90.0) * 2.4 + exp(-d * 26.0) * 0.5;
	return (vec3(1.0, 0.92, 0.78) * head + vec3(0.55, 0.72, 1.0) * tail * 0.9) * min(grow * 3.0, 1.0) * smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.9, uv.x);
}
