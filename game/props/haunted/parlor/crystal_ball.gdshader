shader_type spatial;
// A glass ball. Asleep it holds slow fog; awake, a room turned upside down and righted.
render_mode specular_schlick_ggx;

uniform sampler2D scene : source_color, filter_linear, repeat_disable;
uniform float awake : hint_range(0.0, 1.0) = 0.0;
uniform float peek : hint_range(0.0, 1.0) = 0.0;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(random(cell), random(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(random(floor(cell + vec2(0, 1) + 0.5)), random(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	vec2 flat_at = n.xy;
	float far = length(flat_at);
	vec2 at = flat_at * (0.42 + 0.16 * far * far);
	float turn = TIME * 0.15;
	vec2 swirl = mat2(vec2(cos(turn + far * 2.0), sin(turn + far * 2.0)), vec2(-sin(turn + far * 2.0), cos(turn + far * 2.0))) * flat_at;
	float fog = noise(swirl * 3.0 + TIME * 0.12) * 0.6 + noise(swirl * 7.0 - TIME * 0.2) * 0.4;
	vec3 mist = mix(vec3(0.05, 0.08, 0.13), vec3(0.42, 0.55, 0.62), fog * fog) * (0.35 + 0.65 * awake);
	vec3 seen = texture(scene, vec2(0.5 + at.x, 0.5 - at.y)).rgb;
	float clear = peek * smoothstep(0.98, 0.55, far + (fog - 0.5) * 0.35);
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
	EMISSION = mix(mist * 0.6, seen * 1.35 + mist * 0.05, clear) + vec3(0.25, 0.4, 0.5) * pow(edge, 3.0) * (0.25 + awake * 0.5);
}
