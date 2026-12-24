shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// The plunge pool and the fish pool: small ripples, and bubbles when the jets run.

uniform vec3 tint : source_color = vec3(0.05, 0.16, 0.17);
uniform float clear : hint_range(0.0, 1.0) = 0.55;
uniform float ripple = 0.25;
uniform float froth = 0.0;
uniform float glow = 0.0;

varying vec2 at;

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	at = VERTEX.xz;
	VERTEX.y += (sin(at.x * 23.0 + TIME * 6.0) + sin(at.y * 27.0 - TIME * 7.0)) * 0.006 * froth;
}

void fragment() {
	float pull = length(at);
	vec2 slope = vec2(cos(at.x * 19.0 + TIME * 1.7 + sin(at.y * 9.0)), cos(at.y * 17.0 - TIME * 1.4 + sin(at.x * 11.0)));
	slope += normalize(at + 0.0001) * cos(pull * 42.0 - TIME * 4.0) * 1.3;
	slope += vec2(cos(at.x * 60.0 - TIME * 9.0), cos(at.y * 55.0 + TIME * 8.0)) * froth * 2.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * ripple * 0.22);
	// Froth is a scatter of round bubbles that come and go.
	vec2 cell = at * 34.0 + vec2(sin(TIME * 0.7 + at.y * 5.0), cos(TIME * 0.6 + at.x * 5.0)) * 1.5;
	vec2 spot = hash(floor(cell));
	float age = fract(TIME * (0.5 + spot.x) + spot.y);
	float bubble = smoothstep(0.45, 0.3, length(fract(cell) - 0.5) / (0.4 + age * 0.7)) * (1.0 - age);
	float cover = bubble * froth * smoothstep(-0.4, 1.2, sin(at.x * 7.0 + TIME) + sin(at.y * 6.0 - TIME * 1.3) + froth);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(tint, vec3(0.75, 0.82, 0.8), cover * 0.7);
	EMISSION = (vec3(0.35, 0.85, 0.75) * (0.12 + 0.5 * max(0.0, 1.0 - pull)) * (1.0 - cover * 0.5) + cover * 0.25) * glow;
	ROUGHNESS = mix(0.06, 0.6, cover);
	SPECULAR = 0.55;
	ALPHA = clamp(mix(1.0 - clear, 1.0, max(edge, cover)), 0.0, 1.0);
}
