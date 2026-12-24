shader_type canvas_item;
// Tracking noise over a tape's picture. At `snow` 1 nothing else is left.

uniform float rough = 0.05; // How badly the heads follow the tape.
uniform float snow = 0.0;
uniform float roll = 0.0; // Where the bars are, 0 to 1.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float beat = floor(TIME * 24.0);
	float line = floor(UV.y * 200.0);
	float grain = hash(vec2(floor(UV.x * 210.0) + beat * 3.0, line + beat));
	float streak = hash(vec2(floor(UV.x * 26.0 + hash(vec2(line, beat)) * 9.0), line + beat * 1.7));
	float bars = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = fract(roll + float(i) * 0.37);
		bars = max(bars, smoothstep(0.02 + rough * 0.09, 0.0, abs(UV.y - at)));
	}
	float foot = smoothstep(0.955, 0.985, UV.y);
	float bad = clamp(bars * (0.25 + rough * 1.6) + foot * 0.7 + rough * 0.22, 0.0, 1.0);
	float white = step(1.0 - bad * 0.6, streak) * (0.4 + 0.5 * grain);
	vec3 seen = mix(vec3(white) * vec3(0.9, 1.0, 0.96), vec3(grain * grain * 0.72) * vec3(0.86, 1.0, 0.96), snow);
	COLOR = vec4(seen, max(step(0.05, white) * bad, snow));
}
