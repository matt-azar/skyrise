shader_type spatial;
render_mode unshaded;
// A television picture: lines, snow, a slow roll and a curved glass.

uniform sampler2D picture : filter_linear, repeat_disable;
uniform float quality = 1.0; // How well the dish hears the Earth.
uniform float upright = 1.0; // 1 the right way up, 0 as it came in.
uniform float lit = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	c *= 1.0 + 0.045 * dot(c, c);
	vec2 uv = c * 0.5 + 0.5;
	float bad = 1.0 - quality;
	float tick = floor(TIME * 24.0);
	float line = floor(uv.y * 240.0);
	float torn = step(0.93 - bad * 0.2, hash(vec2(floor(uv.y * 18.0), tick))) * bad;
	uv.x += (hash(vec2(line, tick)) - 0.5) * (0.004 + 0.05 * bad * bad) + torn * 0.06;
	uv.y = fract(uv.y + bad * bad * 0.25 * fract(TIME * 0.21));
	vec2 at = mix(1.0 - uv, uv, step(0.5, upright));
	float shade = texture(picture, at).r;
	float ghost = texture(picture, at + vec2(0.03, 0.0)).r;
	shade = mix(shade, ghost, 0.18 + 0.2 * bad);
	shade = smoothstep(0.02, 0.85, shade) * 1.05;
	float snow = hash(vec2(floor(uv.x * 320.0) + tick * 7.0, line + tick * 3.0));
	shade = mix(shade, snow, 0.06 + 0.62 * bad);
	shade *= 0.78 + 0.22 * sin(uv.y * 240.0 * PI * 2.0);
	shade *= 1.0 - 0.32 * dot(c, c);
	vec2 edge = smoothstep(vec2(1.0), vec2(0.96), abs(c));
	shade *= edge.x * edge.y * lit;
	ALBEDO = vec3(0.86, 0.95, 1.0) * shade * 1.25 + vec3(0.010, 0.012, 0.011);
}
