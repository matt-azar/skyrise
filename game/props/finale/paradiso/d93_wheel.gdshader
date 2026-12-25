shader_type spatial;
// A millstone of light: the furrows of a real one, which blur into rings as it turns faster.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float turned = 0.0;
uniform float speed = 0.0;

float furrows(float a, float r) {
	// Ten harps, each with four furrows that lie aslant.
	float part = 6.2831853 / 10.0;
	float own = mod(a, part) - part * 0.5;
	vec2 p = vec2(cos(own), sin(own)) * r;
	float line = 0.0;
	for (int i = 0; i < 4; i++) {
		line += smoothstep(0.013, 0.004, abs(p.y + 0.13 - float(i) * 0.085 - p.x * 0.10)) * step(0.17 + float(i) * 0.13, p.x);
	}
	return line;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) * 1.12;
	float a = atan(p.y, p.x) + turned;
	float blur = clamp(speed * 0.045, 0.0, 0.5);
	float cut = 0.0;
	for (int i = 0; i < 6; i++) {
		cut += furrows(a - blur * float(i) / 5.0, r) / 6.0;
	}
	float edge = exp(-pow(abs((r - 0.90) * 34.0), 2.0)) + 0.7 * exp(-pow(abs((r - 0.17) * 46.0), 2.0)) + 0.35 * exp(-pow(abs((r - 0.965) * 90.0), 2.0));
	float field = smoothstep(0.92, 0.80, r) * (0.05 + 0.05 * speed / 7.0);
	float sparks = pow(abs(sin(a * 9.0)), 40.0) * smoothstep(0.92, 0.97, r) * smoothstep(1.10, 0.95, r) * smoothstep(1.0, 7.0, speed);
	float much = cut * smoothstep(0.90, 0.86, r) * 0.95 + edge * 1.1 + field + sparks * 1.4;
	ALBEDO = mix(vec3(1.25, 0.66, 0.14), vec3(3.2, 2.7, 1.8), smoothstep(0.55, 1.4, much));
	ALPHA = clamp(much * 1.2, 0.0, 1.0);
}
