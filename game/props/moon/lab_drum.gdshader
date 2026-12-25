shader_type spatial;
// The paper around the seismograph's drum. The trace is a picture that the pen draws in.

uniform sampler2D trace : filter_linear, repeat_enable;
uniform float half_long = 0.3;

varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 at = vec2(atan(p.x, p.z) / TAU, p.y / (2.0 * half_long) + 0.5);
	vec3 paper = vec3(0.86, 0.83, 0.73);
	float minute = smoothstep(0.006, 0.002, abs(fract(at.x * 8.0 + 0.5) - 0.5) / 8.0);
	paper = mix(paper, vec3(0.62, 0.74, 0.66), minute * 0.6);
	float ink = textureLod(trace, vec2(at.x, at.y), 0.0).r;
	ALBEDO = mix(paper, vec3(0.05, 0.07, 0.2), ink);
	ROUGHNESS = 0.9;
}
