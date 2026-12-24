shader_type spatial;
render_mode unshaded;
// One picture from a sheet of late ones, on a big soft tube.

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform float on = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p *= 1.0 + 0.03 * dot(p.yx, p.yx);
	vec2 uv = p * 0.5 + 0.5;
	uv.x += 0.0015 * sin(uv.y * 40.0 + TIME * 3.0);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	uv = clamp(uv, 0.004, 0.996);
	vec2 grid = vec2(5.0, 4.0);
	vec3 c = texture(sheet, (cell + uv) / grid).rgb;
	c.r = mix(c.r, texture(sheet, (cell + clamp(uv + vec2(0.006, 0.0), 0.004, 0.996)) / grid).r, 0.7);
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.8) * vec3(0.95, 1.05, 1.1);
	c = pow(max(c, vec3(0.0)), vec3(0.82)) * 1.5 + 0.02;
	c *= 0.86 + 0.14 * sin(UV.y * 192.0 * 3.14159);
	c *= 1.0 - 0.3 * dot(p, p) * 0.5;
	float roll = smoothstep(0.03, 0.0, abs(fract(UV.y - TIME * 0.11) - 0.5) - 0.02);
	c += roll * 0.03;
	ALBEDO = mix(vec3(0.012, 0.014, 0.016), c * inside.x * inside.y, on);
}
