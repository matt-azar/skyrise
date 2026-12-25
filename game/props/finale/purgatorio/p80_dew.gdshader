shader_type canvas_item;
// Water on the face: drops that run down and clear what the dark has left on the eyes.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float stain : hint_range(0.0, 1.0) = 0.0;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55);
}

void fragment() {
	vec2 grid = vec2(17.0, 7.0);
	vec2 off = vec2(0.0);
	float shine = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 p = UV * grid * (1.0 + float(i) * 0.9);
		p.y -= TIME * (0.5 + 0.5 * dice(vec2(floor(p.x), float(i)))) * (1.0 + float(i));
		vec2 cell = floor(p);
		vec2 q = fract(p) - vec2(0.3 + 0.4 * dice(cell), 0.5);
		q *= vec2(1.0, 0.45 + 0.4 * dice(cell + 3.0));
		float r = length(q) / (0.10 + 0.16 * dice(cell + 7.0));
		float drop = smoothstep(1.0, 0.6, r) * step(0.45, dice(cell + 11.0));
		off += q * drop * 0.35;
		shine += drop * smoothstep(0.4, 0.0, length(q + vec2(0.05, 0.08)) * 9.0);
	}
	vec3 seen = textureLod(screen, SCREEN_UV - off * wet, wet * 1.5 * (1.0 - step(0.0001, length(off)))).rgb;
	float gray = dot(seen, vec3(0.3, 0.6, 0.1));
	float rim = smoothstep(0.25, 0.85, distance(UV, vec2(0.5)));
	seen = mix(seen, vec3(gray) * vec3(0.92, 0.88, 0.86), stain * (0.30 + 0.35 * rim));
	seen *= 1.0 - stain * (0.10 + 0.45 * rim);
	COLOR = vec4(seen + shine * wet * 0.5, 1.0);
}
