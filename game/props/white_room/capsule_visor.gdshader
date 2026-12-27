shader_type canvas_item;
// The world from inside the helmet: a wide, slightly green window with a padded
// edge, and breath on the glass.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float shape = 1.777;
uniform float breath : hint_range(0.0, 1.0) = 0.0;
uniform float lowered : hint_range(0.0, 1.0) = 1.0; // Coming down over the eyes.

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float haze(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(speck(cell), speck(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(speck(floor(cell + vec2(0, 1) + 0.5)), speck(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	at.y += (1.0 - lowered) * 2.6;
	// A window broader than high, with soft corners.
	vec2 far = abs(at * vec2(1.02, 1.04));
	float edge = pow(pow(far.x, 3.4) + pow(far.y, 3.0), 0.31);
	vec2 bent = SCREEN_UV - at * vec2(1, 1) * 0.02 * smoothstep(0.55, 1.05, edge);
	vec3 color = texture(screen, clamp(bent, 0.0, 1.0)).rgb;
	color *= mix(vec3(0.93, 0.99, 0.95), vec3(0.8, 0.9, 0.84), smoothstep(0.6, 1.0, edge));
	// Breath gathers low down.
	float low = smoothstep(0.1, 1.15, at.y + 0.25 * haze(at * vec2(shape, 1.0) * 3.0));
	color = mix(color, vec3(0.83, 0.88, 0.86), low * breath * 0.5);
	// Two old scratches and a lamp somewhere behind.
	float scratch = smoothstep(0.004, 0.0, abs(at.y - 0.34 * at.x + 0.31 + 0.02 * sin(at.x * 9.0))) * smoothstep(0.2, 0.5, at.x) * smoothstep(0.85, 0.6, at.x);
	color += scratch * 0.09;
	color += vec3(0.8, 0.95, 0.9) * 0.1 * smoothstep(0.03, 0.0, abs(edge - 0.9)) * smoothstep(-0.2, -0.9, at.y);
	// The rim, a green seal and then quilting in shadow.
	float soft = fwidth(edge) + 0.002;
	vec3 seal = vec3(0.16, 0.24, 0.19) * (0.6 + 0.5 * smoothstep(1.0, 1.03, edge) * smoothstep(1.07, 1.04, edge));
	vec3 lining = vec3(0.10, 0.11, 0.1) * (0.5 + 0.5 * abs(sin(atan(at.y, at.x * shape) * 22.0)));
	color = mix(color, seal, smoothstep(1.0, 1.0 + soft, edge));
	color = mix(color, lining * smoothstep(1.7, 1.05, edge), smoothstep(1.07, 1.07 + soft, edge));
	COLOR = vec4(color, 1.0);
}
