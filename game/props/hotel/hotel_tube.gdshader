shader_type spatial;
render_mode unshaded, shadows_disabled;
// The face of an old television: bulging glass, lines, a slow roll and snow.

uniform sampler2D picture : source_color, filter_linear;
uniform float power = 0.0; // 0 off, 1 warmed up.
uniform float snow = 0.0;
uniform float gray = 0.0;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 from = UV * 2.0 - 1.0;
	from *= 1.0 + 0.07 * dot(from.yx, from.yx);
	vec2 at = from * 0.5 + 0.5;
	float inside = smoothstep(1.0, 0.93, length(max(abs(from) - vec2(0.86, 0.82), 0.0)) / 0.14);
	// It opens from a line across the middle.
	inside *= step(abs(from.y), clamp(power * 3.0 - 0.6, 0.012, 1.0)) * step(abs(from.x), clamp(power * 6.0, 0.0, 1.0));
	float tick = floor(TIME * 24.0);
	at.x += (hash(vec2(floor(at.y * 120.0), tick)) - 0.5) * 0.006 * (0.3 + snow * 3.0);
	vec3 color = texture(picture, at).rgb;
	color = mix(color, vec3(dot(color, vec3(0.3, 0.6, 0.1))) * vec3(0.9, 1.0, 1.08), gray);
	float speck = hash(floor(at * vec2(230.0, 170.0)) + tick * 0.37);
	color = mix(color, vec3(speck * speck * 0.85) * vec3(0.92, 1.0, 1.08), snow);
	color += (speck - 0.5) * 0.09;
	color *= 0.82 + 0.18 * sin(at.y * 240.0 * 3.14159);
	color *= 0.92 + 0.16 * smoothstep(0.12, 0.0, abs(fract(at.y - TIME * 0.11) - 0.5));
	vec3 glass = vec3(0.018, 0.022, 0.02) + vec3(0.05) * smoothstep(0.5, 0.0, length(from - vec2(-0.45, -0.5)));
	ALBEDO = mix(glass, color * 1.5, inside * step(0.02, power));
}
