shader_type spatial;
// A television's glass: the late movie, a test card, snow, or a camera.
uniform sampler2D picture : source_color, filter_linear;
uniform float on = 0.0;
uniform int kind = 0;

float chance(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 57.3);
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	at *= 1.0 + 0.05 * dot(at, at);
	vec2 uv = at * 0.5 + 0.5;
	float snow = chance(floor(uv * vec2(200.0, 150.0)) + floor(TIME * 24.0) * 7.3);
	vec3 seen;
	if (kind == 1) {
		// Nobody drew this one. It is what is left when everybody goes home.
		float bar = floor(uv.x * 7.0);
		vec3 bars = vec3(mod(bar, 2.0) < 1.0 ? 0.75 : 0.1, bar < 4.0 ? 0.7 : 0.12, mod(floor(bar / 2.0), 2.0) < 1.0 ? 0.7 : 0.15);
		seen = uv.y < 0.68 ? bars : mix(vec3(0.02, 0.06, 0.09), vec3(0.8), step(0.5, uv.x) * step(uv.x, 0.72));
		seen = mix(seen, vec3(0.05), smoothstep(0.012, 0.004, abs(length((uv - 0.5) * vec2(1.33, 1.0)) - 0.36)));
		seen = mix(seen, vec3(snow), 0.08);
	} else if (kind == 2) {
		seen = vec3(snow * 0.6);
	} else {
		seen = texture(picture, uv).rgb;
		seen = mix(vec3(dot(seen, vec3(0.3, 0.6, 0.1))) * (kind == 3 ? vec3(1.7, 2.1, 2.1) : vec3(0.95, 1.0, 1.1)), vec3(snow), 0.1);
	}
	seen *= 0.86 + 0.14 * sin(uv.y * 480.0);
	float edge = smoothstep(1.02, 0.92, max(abs(at.x), abs(at.y)));
	ALBEDO = vec3(0.012);
	ROUGHNESS = 0.08;
	EMISSION = seen * edge * on * 1.15;
}
