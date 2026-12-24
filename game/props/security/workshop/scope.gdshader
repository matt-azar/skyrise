shader_type spatial;
render_mode unshaded;
// An oscilloscope's face. Each input is a formula, so a live trace costs nothing.

uniform float power = 0.0;
uniform int channel = 0;
uniform float sweep = 1.0;
uniform float gain = 1.0;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float beat(float t) { // Two soft knocks, and a rest.
	float p = fract(t);
	return exp(-pow((p - 0.2) * 26.0, 2.0)) - 0.4 * exp(-pow((p - 0.25) * 24.0, 2.0)) + 0.45 * exp(-pow((p - 0.45) * 14.0, 2.0));
}

float wave(float x) {
	if (channel == 0) {
		return sin(x * 18.0 * sweep + TIME * 2.0) * 0.55 + sin(x * 54.0 * sweep + TIME * 6.0) * 0.07;
	}
	if (channel == 1) { // One line of a picture, and the pulse between two lines.
		float t = fract(x * 1.6 * sweep);
		float n = floor(t * 34.0);
		float step_ = mix(hash(n + floor(TIME * 3.0)), hash(n), 0.8);
		return t < 0.09 ? -0.62 : (t < 0.16 ? -0.3 : -0.2 + step_ * 0.75);
	}
	return beat(x * 1.4 * sweep - TIME * 0.42) * 0.8 - 0.15;
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.0, -2.0);
	float lit = 0.0;
	vec2 cells = abs(fract((UV - 0.5) * vec2(10.0, 8.0) + 0.5) - 0.5);
	float grid = max(smoothstep(0.035, 0.0, cells.x), smoothstep(0.035, 0.0, cells.y)) * 0.12;
	if (channel == 3) { // It opens. Now and then it shuts.
		float shut = smoothstep(0.0, 0.12, abs(fract(TIME / 9.0) - 0.5));
		float lid = max(0.0, 1.0 - at.x * at.x * 1.5 / gain) * 0.5 * shut;
		float edge = min(abs(at.y - lid), abs(at.y + lid));
		edge = abs(at.x) < 0.82 ? edge : 1.0;
		vec2 looking = at - vec2(sin(TIME * 0.7) * 0.25, 0.0);
		float iris = abs(length(looking * vec2(1.25, 1.0)) - 0.24);
		iris = abs(at.y) < lid ? iris : 1.0;
		lit = exp(-edge * 55.0) + exp(-iris * 60.0);
	} else {
		float here = wave(at.x) * gain;
		float slope = (wave(at.x + 0.004) * gain - here) / 0.004;
		float away = abs(at.y - here) / sqrt(1.0 + slope * slope * 0.7);
		lit = exp(-away * 62.0) * 1.15 + exp(-away * 12.0) * 0.22;
	}
	float head = fract(TIME * 0.7) * 2.0 - 1.0;
	lit *= 0.75 + 0.4 * exp(-fract((head - at.x) * 0.5) * 3.0);
	vec3 glow = vec3(0.35, 1.0, 0.62) * lit + vec3(0.3, 0.6, 0.45) * grid;
	ALBEDO = vec3(0.012, 0.03, 0.022) + glow * power;
}
