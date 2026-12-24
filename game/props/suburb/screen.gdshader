shader_type spatial;
render_mode unshaded, fog_disabled;
// The picture on an old television.

uniform sampler2D picture : source_color, filter_linear;
uniform float power = 0.0;
uniform float tint = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

void fragment() {
	vec2 p = UV - 0.5;
	p *= 1.0 + dot(p, p) * 0.16;
	vec2 at = p + 0.5;
	at.x += 0.0025 * sin(at.y * 90.0 + TIME * 5.0) * step(0.985, hash(vec2(floor(TIME * 9.0), 1.0)));
	vec3 seen = texture(picture, at).rgb;
	vec3 grey = vec3(dot(seen, vec3(0.35, 0.5, 0.15))) * vec3(0.82, 0.95, 1.08);
	vec3 color = mix(grey, seen, tint) * 1.25;
	color *= 0.86 + 0.14 * sin(at.y * 240.0 * PI);
	color += (hash(floor(at * vec2(320.0, 240.0)) + floor(TIME * 24.0)) - 0.5) * 0.1;
	color *= 1.0 - 0.09 * smoothstep(0.0, 0.12, fract(at.y * 0.7 - TIME * 0.11)) * 1.0;
	color *= 1.0 - smoothstep(0.35, 0.75, length(p));
	color *= step(abs(p.x), 0.5) * step(abs(p.y), 0.5);
	ALBEDO = mix(vec3(0.018, 0.022, 0.022), color + 0.02, power);
}
